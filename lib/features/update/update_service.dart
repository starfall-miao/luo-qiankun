// 落·乾坤 - 检查更新 / 下载服务
//
// · 检查：GitHub Releases API；直连失败后按 gh-proxy.com → 其它内置镜像 →
//   自定义 的顺序回退；结果缓存 10 分钟（SharedPreferences: update_cache_json）。
// · 下载：流式写入临时目录 luo_qiankun_updates/<tag>/<assetName>；校验
//   content-length 与 ZIP 魔数（PK，apk/ipa 同为 zip 容器）；自动模式失败自动
//   切换下一个镜像；支持取消（关闭连接 + 删除半截文件）。

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/utils/constants.dart';
import '../../core/utils/logger.dart';
import 'update_mirrors.dart';
import 'update_models.dart';

/// 当前构建号（CI 通过 --dart-define=APP_BUILD_NUMBER 注入；未注入时为 0）
int currentBuildNumber() => int.tryParse(AppConstants.appBuildNumber.trim()) ?? 0;

/// 单次 API 请求超时
const Duration kUpdateRequestTimeout = Duration(seconds: 15);

/// 流式下载空闲超时（超过该时间没有新数据视为失败）
const Duration kUpdateStreamTimeout = Duration(seconds: 30);

/// 检查结果缓存有效期
const Duration kUpdateCacheTtl = Duration(minutes: 10);

/// 请求 User-Agent（GitHub API 要求带 UA）
const String kUpdateUserAgent =
    'LuoQianKun-Updater/1.0 (github.com/starfall-miao/luo-qiankun)';

/// 检查更新失败（所有 API 源都不可用 / 无有效 Release）
class UpdateCheckException implements Exception {
  const UpdateCheckException(this.message, {this.attempts = const <String>[]});

  final String message;
  final List<String> attempts;

  @override
  String toString() => message;
}

/// 下载失败（所有镜像源都不可用 / 校验失败）
class UpdateDownloadException implements Exception {
  const UpdateDownloadException(this.message, {this.attempts = const <String>[]});

  final String message;
  final List<String> attempts;

  @override
  String toString() => message;
}

/// 用户主动取消下载
class UpdateCancelledException implements Exception {
  const UpdateCancelledException();

  @override
  String toString() => '已取消下载';
}

/// 下载取消句柄：cancel() 标记取消并关闭当前下载连接
class UpdateDownloadHandle {
  bool _cancelled = false;
  http.Client? _client;

  bool get isCancelled => _cancelled;

  /// 取消下载：后续循环检测到后停止，并立即关闭连接中断阻塞读取
  void cancel() {
    _cancelled = true;
    final client = _client;
    _client = null;
    try {
      client?.close();
    } catch (_) {
      // 关闭失败不影响取消语义
    }
  }

  /// 由下载服务在当前尝试的 http.Client 上挂载（供 cancel 关闭）
  void attachClient(http.Client client) {
    _client = client;
    if (_cancelled) {
      try {
        client.close();
      } catch (_) {
        // 忽略
      }
    }
  }

  void detachClient() {
    _client = null;
  }
}

/// 下载成功的结果
class UpdateDownload {
  const UpdateDownload({
    required this.file,
    required this.asset,
    required this.mirror,
    required this.bytes,
  });

  final File file;
  final ReleaseAsset asset;
  final UpdateMirror mirror;
  final int bytes;
}

/// 检查更新 / 下载安装包服务（http.Client 可注入以便测试）
class UpdateService {
  UpdateService({
    http.Client? client,
    http.Client Function()? downloadClientFactory,
    Duration cacheTtl = kUpdateCacheTtl,
    Duration requestTimeout = kUpdateRequestTimeout,
  })  : _client = client,
        _downloadClientFactory = downloadClientFactory ?? _defaultDownloadClient,
        _cacheTtl = cacheTtl,
        _requestTimeout = requestTimeout;

  static http.Client _defaultDownloadClient() {
    final io = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..idleTimeout = const Duration(seconds: 30);
    return IOClient(io);
  }

  static http.Client _newCheckClient() {
    final io = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..idleTimeout = const Duration(seconds: 15);
    return IOClient(io);
  }

  http.Client? _client;
  final http.Client Function() _downloadClientFactory;
  final Duration _cacheTtl;
  final Duration _requestTimeout;

  http.Client _httpClient() => _client ??= _newCheckClient();

  /// 关闭检查用 HTTP 客户端（页面 dispose 时调用）
  void dispose() {
    final client = _client;
    _client = null;
    try {
      client?.close();
    } catch (_) {
      // 忽略
    }
  }

  // ──────────────── 偏好设置 ────────────────

  Future<SharedPreferences?> _prefsOrNull() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      // 测试 / 插件不可用时降级为无持久化
      return null;
    }
  }

  /// 读取下载源选择（auto / direct / 内置镜像 id / custom）
  Future<String> readMirrorSelection() async {
    final prefs = await _prefsOrNull();
    final id = prefs?.getString(kUpdateMirrorKey) ?? kMirrorAutoId;
    if (id == kMirrorAutoId || id == kMirrorDirectId || id == kMirrorCustomId) {
      return id;
    }
    for (final mirror in kBuiltInMirrors) {
      if (mirror.id == id) return id;
    }
    return kMirrorAutoId;
  }

  /// 读取自定义镜像前缀（已规范化，未设置为空字符串）
  Future<String> readCustomMirrorPrefix() async {
    final prefs = await _prefsOrNull();
    return normalizeMirrorPrefix(prefs?.getString(kUpdateCustomMirrorKey) ?? '');
  }

  /// 保存下载源选择；[customPrefix] 非空时同步保存自定义前缀
  Future<void> saveMirrorSelection(String id, {String? customPrefix}) async {
    final prefs = await _prefsOrNull();
    if (prefs == null) return;
    try {
      await prefs.setString(kUpdateMirrorKey, id);
      if (customPrefix != null) {
        await prefs.setString(
          kUpdateCustomMirrorKey,
          normalizeMirrorPrefix(customPrefix),
        );
      }
    } catch (_) {
      // 持久化失败不影响本次使用
    }
  }

  // ──────────────── 检查更新缓存 ────────────────

  /// 读取 10 分钟内的缓存结果；过期 / 损坏返回 null
  Future<ReleaseInfo?> readCachedRelease({DateTime? now}) async {
    final prefs = await _prefsOrNull();
    if (prefs == null) return null;
    final raw = prefs.getString(kUpdateCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return null;
      final fetchedAt = DateTime.tryParse((data['fetched_at'] ?? '').toString());
      if (fetchedAt == null) return null;
      final age = (now ?? DateTime.now()).difference(fetchedAt);
      if (age.isNegative || age > _cacheTtl) return null;
      final releaseJson = data['release'];
      if (releaseJson is! Map) return null;
      return ReleaseInfo.fromJson(Map<String, dynamic>.from(releaseJson));
    } catch (_) {
      return null;
    }
  }

  /// 写入最近一次检查结果缓存
  Future<void> writeCachedRelease(ReleaseInfo release, {DateTime? at}) async {
    final prefs = await _prefsOrNull();
    if (prefs == null) return;
    try {
      await prefs.setString(
        kUpdateCacheKey,
        jsonEncode(<String, dynamic>{
          'fetched_at': (at ?? DateTime.now()).toUtc().toIso8601String(),
          'release': release.toJson(),
        }),
      );
    } catch (_) {
      // 忽略缓存写入失败
    }
  }

  // ──────────────── 拉取 Releases ────────────────

  /// 依次尝试直连 + 内置镜像 + 自定义前缀拉取 Releases；全部失败抛
  /// [UpdateCheckException]（message 内包含每个源的失败原因）。
  Future<ReleaseInfo> fetchLatestRelease({String customPrefix = ''}) async {
    final client = _httpClient();
    final mirrors = resolveMirrors(
      selectedId: kMirrorAutoId,
      customPrefix: customPrefix,
    );
    final attempts = <String>[];
    for (final mirror in mirrors) {
      final url = joinMirrorUrl(mirror.prefix, kReleasesApiUrl);
      try {
        final response = await client.get(
          Uri.parse(url),
          headers: <String, String>{
            'Accept': 'application/vnd.github+json',
            'User-Agent': kUpdateUserAgent,
          },
        ).timeout(_requestTimeout);
        if (response.statusCode != 200) {
          attempts.add('${mirror.name}: HTTP ${response.statusCode}');
          continue;
        }
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        final release = parseLatestRelease(decoded);
        if (release == null) {
          attempts.add('${mirror.name}: 未找到有效的 Release');
          continue;
        }
        Logger.instance.info('检查更新成功', 'API 来源：${mirror.name}');
        return release;
      } on TimeoutException {
        attempts.add('${mirror.name}: 请求超时');
      } catch (e) {
        attempts.add('${mirror.name}: ${shortErrorText(e)}');
      }
    }
    throw UpdateCheckException(
      '检查更新失败：所有下载源均不可用（${attempts.join('；')}）',
      attempts: attempts,
    );
  }

  /// 检查最新版本并与当前版本比较。
  ///
  /// [force] 为 true 时忽略缓存强制刷新；[target]/[currentBuild]/[currentVersion]
  /// 可注入以便测试或预览。所有参数都为空时使用运行平台与编译期常量。
  Future<UpdateCheckResult> checkLatest({
    bool force = false,
    UpdateTarget? target,
    int? currentBuild,
    String? currentVersion,
    String? customMirror,
  }) async {
    final resolvedTarget = target ?? currentUpdateTarget();
    final build = currentBuild ?? currentBuildNumber();
    final version = currentVersion ?? AppConstants.appVersion;

    ReleaseInfo? release;
    var fromCache = false;
    if (!force) {
      release = await readCachedRelease();
      fromCache = release != null;
    }
    if (release == null) {
      final custom = customMirror ?? await readCustomMirrorPrefix();
      release = await fetchLatestRelease(customPrefix: custom);
      await writeCachedRelease(release);
    }

    final latestBuild = parseBuildNumber(release.tagName);
    final latestVersion = releaseVersion(release);
    final hasUpdate = isNewer(
      latestBuild: latestBuild,
      currentBuild: build,
      latestVersion: latestVersion,
      currentVersion: version,
    );
    final asset = selectAssetFor(
      platform: resolvedTarget.platform,
      abi: resolvedTarget.arch,
      assets: release.assets,
    );
    return UpdateCheckResult(
      release: release,
      target: resolvedTarget,
      asset: asset,
      hasUpdate: hasUpdate,
      currentBuild: build,
      currentVersion: version,
      latestBuild: latestBuild,
      latestVersion: latestVersion,
      fromCache: fromCache,
      checkedAt: DateTime.now(),
    );
  }

  // ──────────────── 流式下载 ────────────────

  /// 流式下载资产到 `<temp>/luo_qiankun_updates/<tag>/<assetName>`。
  ///
  /// · 下载前会清空同 tag 目录，避免旧文件占空间；
  /// · [mirrorId] 为 auto 时按内置镜像顺序自动回退，指定镜像时只尝试该源；
  /// · [onProgress] 每次收到数据块回调 (received, total)，UI 侧自行节流；
  /// · [onStatus] 通知镜像切换 / 下载完成等状态文案；
  /// · [handle] 用于取消下载（cancel 后抛 [UpdateCancelledException]）。
  Future<UpdateDownload> download({
    required ReleaseInfo release,
    required ReleaseAsset asset,
    required String mirrorId,
    String customPrefix = '',
    required void Function(int received, int total) onProgress,
    void Function(String message)? onStatus,
    UpdateDownloadHandle? handle,
  }) async {
    final temp = await getTemporaryDirectory();
    final updatesRoot = Directory(p.join(temp.path, 'luo_qiankun_updates'));
    final tagDir = Directory(
      p.join(updatesRoot.path, _safePathSegment(release.tagName)),
    );
    try {
      if (await tagDir.exists()) {
        await tagDir.delete(recursive: true);
      }
      await tagDir.create(recursive: true);
    } catch (e) {
      throw UpdateDownloadException(
        '无法创建下载目录：${tagDir.path}（${shortErrorText(e)}）',
      );
    }
    final fileName = _safeFileName(asset.name);
    if (fileName.isEmpty) {
      throw const UpdateDownloadException('发布资产文件名为空，无法下载。');
    }
    final targetFile = File(p.join(tagDir.path, fileName));
    final partFile = File('${targetFile.path}.part');
    final mirrors = resolveMirrors(
      selectedId: mirrorId,
      customPrefix: customPrefix,
    );
    final attempts = <String>[];

    for (var i = 0; i < mirrors.length; i++) {
      final mirror = mirrors[i];
      if (handle?.isCancelled ?? false) {
        await _deleteIfExists(partFile);
        throw const UpdateCancelledException();
      }
      if (i > 0) {
        onStatus?.call('${mirrors[i - 1].name} 下载失败，正在切换 ${mirror.name} …');
      }
      final client = _downloadClientFactory();
      handle?.attachClient(client);
      IOSink? rawSink;
      try {
        final url = joinMirrorUrl(mirror.prefix, asset.downloadUrl);
        final request = http.Request('GET', Uri.parse(url));
        request.headers['User-Agent'] = kUpdateUserAgent;
        request.headers['Accept'] = 'application/octet-stream, */*';
        final response = await client.send(request).timeout(_requestTimeout);
        if (response.statusCode != 200) {
          try {
            await response.stream.drain<void>().timeout(kUpdateStreamTimeout);
          } catch (_) {
            // 错误页正文读取失败可忽略
          }
          throw UpdateDownloadException('HTTP ${response.statusCode}');
        }
        final contentLength = response.contentLength;
        final total = (contentLength != null && contentLength > 0)
            ? contentLength
            : (asset.size > 0 ? asset.size : 0);
        final head = <int>[];
        var received = 0;
        final sink = partFile.openWrite();
        rawSink = sink;
        await for (final chunk in response.stream.timeout(kUpdateStreamTimeout)) {
          if (handle?.isCancelled ?? false) {
            throw const UpdateCancelledException();
          }
          if (chunk.isEmpty) continue;
          if (head.length < 2) {
            head.addAll(chunk.take(2 - head.length));
          }
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, total);
        }
        await sink.flush();
        await sink.close();
        rawSink = null;

        if (handle?.isCancelled ?? false) {
          throw const UpdateCancelledException();
        }
        if (contentLength != null &&
            contentLength > 0 &&
            received != contentLength) {
          throw UpdateDownloadException(
            '文件大小不一致（收到 $received 字节，期望 $contentLength 字节）',
          );
        }
        if ((contentLength == null || contentLength <= 0) &&
            asset.size > 0 &&
            received != asset.size) {
          throw UpdateDownloadException(
            '文件大小与发布记录不一致（收到 $received 字节，期望 ${asset.size} 字节）',
          );
        }
        if (head.length < 2 || head[0] != 0x50 || head[1] != 0x4B) {
          throw const UpdateDownloadException(
            '下载内容不是有效的压缩包（镜像可能返回了错误页面）',
          );
        }
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await partFile.rename(targetFile.path);
        onStatus?.call('已通过 ${mirror.name} 下载完成');
        return UpdateDownload(
          file: targetFile,
          asset: asset,
          mirror: mirror,
          bytes: received,
        );
      } on UpdateCancelledException {
        await _safeCloseSink(rawSink);
        await _deleteIfExists(partFile);
        rethrow;
      } on TimeoutException {
        await _safeCloseSink(rawSink);
        await _deleteIfExists(partFile);
        attempts.add('${mirror.name}: 请求超时');
      } catch (e) {
        await _safeCloseSink(rawSink);
        await _deleteIfExists(partFile);
        if (handle?.isCancelled ?? false) {
          throw const UpdateCancelledException();
        }
        attempts.add('${mirror.name}: ${shortErrorText(e)}');
      } finally {
        handle?.detachClient();
        try {
          client.close();
        } catch (_) {
          // 忽略
        }
      }
    }

    throw UpdateDownloadException(
      '下载失败：所有下载源均不可用（${attempts.join('；')}）',
      attempts: attempts,
    );
  }
}

// ──────────────── 文件 / 路径辅助 ────────────────

/// 把 tag 清洗为安全的单级目录名（防目录穿越）
String _safePathSegment(String raw) {
  final cleaned = raw.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return 'release';
  return cleaned;
}

/// 取资产文件名的最后一段并清洗（防目录穿越）；无效时返回空字符串
String _safeFileName(String raw) {
  final base = raw.replaceAll('\\', '/').split('/').last.trim();
  final cleaned = base.replaceAll(RegExp(r'[^A-Za-z0-9._+-]'), '_');
  if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return '';
  return cleaned;
}

Future<void> _deleteIfExists(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } catch (_) {
    // 删除失败不影响主流程
  }
}

Future<void> _safeCloseSink(IOSink? sink) async {
  if (sink == null) return;
  try {
    await sink.close();
  } catch (_) {
    // 已关闭或连接中断，忽略
  }
}
