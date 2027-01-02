// 落·乾坤 - 应用内更新：数据模型与纯逻辑
//
// 本文件不依赖 Flutter / 网络 / 插件，便于单元测试直接验证：
//   · 构建号解析与版本比较（parseBuildNumber / isNewer / compareSemver）
//   · 发布资产选择（selectAssetFor）
//   · 平台与动作文案（updateActionLabelFor / platformDisplayName 等）

import 'dart:ffi' show Abi;
import 'dart:io' show Platform;

/// 平台标识常量（与 GitHub Release 资产命名对应）
class UpdatePlatforms {
  UpdatePlatforms._();

  static const String android = 'android';
  static const String ios = 'ios';
  static const String windows = 'windows';
  static const String linux = 'linux';
  static const String macos = 'macos';
  static const String unknown = 'unknown';
}

/// 当前运行平台 + 架构
class UpdateTarget {
  const UpdateTarget({required this.platform, required this.arch});

  final String platform;

  /// Android: arm64-v8a / armeabi-v7a / x86_64 / universal；
  /// macOS: arm64 / x64；其它平台: x64 / universal。
  final String arch;

  bool get isAndroid => platform == UpdatePlatforms.android;
  bool get isIOS => platform == UpdatePlatforms.ios;
  bool get isMacOS => platform == UpdatePlatforms.macos;

  bool get isDesktop =>
      platform == UpdatePlatforms.windows ||
      platform == UpdatePlatforms.linux ||
      platform == UpdatePlatforms.macos;

  /// 平台键无法识别（未知系统）
  bool get isUnknown => platform == UpdatePlatforms.unknown;

  String get label => '${platformDisplayName(platform)} · $arch';
}

/// 平台中文展示名
String platformDisplayName(String platform) {
  switch (platform) {
    case UpdatePlatforms.android:
      return 'Android';
    case UpdatePlatforms.ios:
      return 'iOS';
    case UpdatePlatforms.windows:
      return 'Windows';
    case UpdatePlatforms.linux:
      return 'Linux';
    case UpdatePlatforms.macos:
      return 'macOS';
    default:
      return '未知平台';
  }
}

/// dart:ffi 的 Abi → Android 发布资产里的架构标签
String androidAssetArchForAbi(Abi abi) {
  if (abi == Abi.androidArm64) return 'arm64-v8a';
  if (abi == Abi.androidArm) return 'armeabi-v7a';
  if (abi == Abi.androidX64) return 'x86_64';
  return 'universal';
}

/// dart:ffi 的 Abi → macOS 发布资产里的架构标签
String macosAssetArchForAbi(Abi abi) {
  return abi == Abi.macosArm64 ? 'arm64' : 'x64';
}

/// 检测当前运行目标（平台 + 架构）
UpdateTarget currentUpdateTarget() {
  if (Platform.isAndroid) {
    return UpdateTarget(
      platform: UpdatePlatforms.android,
      arch: androidAssetArchForAbi(Abi.current()),
    );
  }
  if (Platform.isIOS) {
    return const UpdateTarget(platform: UpdatePlatforms.ios, arch: 'universal');
  }
  if (Platform.isWindows) {
    return const UpdateTarget(platform: UpdatePlatforms.windows, arch: 'x64');
  }
  if (Platform.isLinux) {
    return const UpdateTarget(platform: UpdatePlatforms.linux, arch: 'x64');
  }
  if (Platform.isMacOS) {
    return UpdateTarget(
      platform: UpdatePlatforms.macos,
      arch: macosAssetArchForAbi(Abi.current()),
    );
  }
  return const UpdateTarget(platform: UpdatePlatforms.unknown, arch: 'universal');
}

/// 发布资产（GitHub Release asset）
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.size,
  });

  final String name;

  /// 原始下载地址（browser_download_url）
  final String downloadUrl;

  /// 字节大小（API 未返回时为 0）
  final int size;

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) {
    final rawSize = json['size'];
    return ReleaseAsset(
      name: (json['name'] ?? '').toString(),
      downloadUrl: (json['browser_download_url'] ?? '').toString(),
      size: rawSize is num ? rawSize.toInt() : (int.tryParse('$rawSize') ?? 0),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'browser_download_url': downloadUrl,
        'size': size,
      };
}

/// 一个 GitHub Release（含 prerelease）
class ReleaseInfo {
  const ReleaseInfo({
    required this.tagName,
    required this.name,
    required this.body,
    required this.publishedAt,
    required this.htmlUrl,
    required this.assets,
    required this.prerelease,
  });

  final String tagName;
  final String name;
  final String body;
  final DateTime publishedAt;
  final String htmlUrl;
  final List<ReleaseAsset> assets;
  final bool prerelease;

  factory ReleaseInfo.fromJson(Map<String, dynamic> json) {
    var published = DateTime.fromMillisecondsSinceEpoch(0);
    final rawDate = json['published_at'] ?? json['created_at'];
    if (rawDate is String) {
      published = DateTime.tryParse(rawDate) ?? published;
    }
    final rawAssets = json['assets'];
    final assets = <ReleaseAsset>[];
    if (rawAssets is List) {
      for (final item in rawAssets) {
        if (item is Map) {
          assets.add(ReleaseAsset.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return ReleaseInfo(
      tagName: (json['tag_name'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      publishedAt: published,
      htmlUrl: (json['html_url'] ?? '').toString(),
      assets: List<ReleaseAsset>.unmodifiable(assets),
      prerelease: json['prerelease'] == true,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'tag_name': tagName,
        'name': name,
        'body': body,
        'published_at': publishedAt.toUtc().toIso8601String(),
        'html_url': htmlUrl,
        'prerelease': prerelease,
        'assets': <Map<String, dynamic>>[
          for (final asset in assets) asset.toJson(),
        ],
      };
}

/// 解析 releases 数组（过滤 draft；保留 prerelease）并按发布时间倒序返回
List<ReleaseInfo> parseReleases(dynamic json) {
  if (json is! List) return const <ReleaseInfo>[];
  final releases = <ReleaseInfo>[];
  for (final item in json) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    if (map['draft'] == true) continue;
    final release = ReleaseInfo.fromJson(map);
    // 忽略明显无效的条目（无 tag、无资产、无发布页）
    if (release.tagName.isEmpty &&
        release.assets.isEmpty &&
        release.htmlUrl.isEmpty) {
      continue;
    }
    releases.add(release);
  }
  return releases;
}

/// 取 published_at 最新的非 draft release（含 prerelease）
ReleaseInfo? parseLatestRelease(dynamic json) {
  final releases = parseReleases(json);
  if (releases.isEmpty) return null;
  releases.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  return releases.first;
}

// 仅匹配以 `beta` 开头的 tag（如 beta-v418 / Beta v420 / beta.421），
// 数字后不能紧跟 `.` 或其它数字，避免把 `beta-v1.3.0` 误解析成 1。
final RegExp _betaBuildPattern =
    RegExp(r'^beta[-_. ]?v?(\d+)(?![\d.])', caseSensitive: false);
final RegExp _plainBuildPattern = RegExp(r'^v?(\d+)$');

/// 从 tag 解析构建号：`beta-v418` → 418；无法解析（如语义版本 tag）返回 0
int parseBuildNumber(String? tag) {
  final text = (tag ?? '').trim();
  if (text.isEmpty) return 0;
  final beta = _betaBuildPattern.firstMatch(text);
  if (beta != null) {
    return int.tryParse(beta.group(1) ?? '') ?? 0;
  }
  final plain = _plainBuildPattern.firstMatch(text);
  if (plain != null) {
    return int.tryParse(plain.group(1) ?? '') ?? 0;
  }
  return 0;
}

final RegExp _semverPattern = RegExp(r'(\d+\.\d+\.\d+)');

/// 从任意文本中提取第一处 vX.Y.Z（不含 v 前缀）；没有则返回空字符串
String extractVersion(String text) {
  final match = _semverPattern.firstMatch(text);
  return match?.group(1) ?? '';
}

List<int> _versionParts(String version) {
  final match = RegExp(r'(\d+(?:\.\d+){0,2})').firstMatch(version.trim());
  if (match == null) return const <int>[];
  return match
      .group(1)!
      .split('.')
      .map((e) => int.tryParse(e) ?? 0)
      .toList(growable: false);
}

/// 比较语义版本：a > b 返回 1，a < b 返回 -1，相等返回 0。
/// 缺省段按 0 处理；无法解析视为 0.0.0。
int compareSemver(String a, String b) {
  final pa = _versionParts(a);
  final pb = _versionParts(b);
  final length = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < length; i++) {
    final va = i < pa.length ? pa[i] : 0;
    final vb = i < pb.length ? pb[i] : 0;
    if (va != vb) return va > vb ? 1 : -1;
  }
  return 0;
}

/// 是否存在更新：双方构建号均已知时按构建号比较；
/// 否则回退语义版本比较（latestVersion vs currentVersion）。
bool isNewer({
  required int latestBuild,
  required int currentBuild,
  required String latestVersion,
  required String currentVersion,
}) {
  if (latestBuild > 0 && currentBuild > 0) {
    return latestBuild > currentBuild;
  }
  return compareSemver(latestVersion, currentVersion) > 0;
}

/// 从 release 的 tag / 名称 / 资产文件名中提取语义版本（依次尝试）
String releaseVersion(ReleaseInfo release) {
  final fromTag = extractVersion(release.tagName);
  if (fromTag.isNotEmpty) return fromTag;
  final fromName = extractVersion(release.name);
  if (fromName.isNotEmpty) return fromName;
  for (final asset in release.assets) {
    final fromAsset = extractVersion(asset.name);
    if (fromAsset.isNotEmpty) return fromAsset;
  }
  return '';
}

String _normalizeAndroidArch(String arch) {
  switch (arch) {
    case 'arm64':
    case 'aarch64':
      return 'arm64-v8a';
    case 'arm':
    case 'armv7':
    case 'armeabi-v7a':
      return 'armeabi-v7a';
    case 'x64':
    case 'x86_64':
      return 'x86_64';
    default:
      return arch;
  }
}

/// 按平台/架构选择发布资产；Android 无拆分架构包时依次回退：
/// `-android-universal.apk` → `app-release.apk`；其它平台匹配不到返回 null。
///
/// [platform] 取 [UpdatePlatforms] 中的平台键；[abi] 为架构标签
/// （Android: arm64-v8a / armeabi-v7a / x86_64 / universal；
/// macOS: arm64 / x64；iOS 不区分架构）。
ReleaseAsset? selectAssetFor({
  required String platform,
  required String abi,
  required List<ReleaseAsset> assets,
}) {
  if (assets.isEmpty) return null;
  var arch = abi.trim().toLowerCase();

  ReleaseAsset? bySuffix(String suffix) {
    final lowerSuffix = suffix.toLowerCase();
    for (final asset in assets) {
      if (asset.name.toLowerCase().endsWith(lowerSuffix)) return asset;
    }
    return null;
  }

  ReleaseAsset? byExactName(String name) {
    for (final asset in assets) {
      if (asset.name == name) return asset;
    }
    return null;
  }

  switch (platform) {
    case UpdatePlatforms.android:
      arch = _normalizeAndroidArch(arch);
      if (arch.isNotEmpty && arch != 'universal') {
        final split = bySuffix('-android-$arch.apk');
        if (split != null) return split;
      }
      final universal = bySuffix('-android-universal.apk');
      if (universal != null) return universal;
      // 兼容旧产物命名：app-release.apk 即通用 release 包
      return byExactName('app-release.apk');
    case UpdatePlatforms.ios:
      return bySuffix('-ios.ipa');
    case UpdatePlatforms.windows:
      return bySuffix('-windows-x64.zip');
    case UpdatePlatforms.linux:
      return bySuffix('-linux-x64.zip');
    case UpdatePlatforms.macos:
      final macArch = arch == 'x64' ? 'x64' : 'arm64';
      return bySuffix('-macos-$macArch.zip');
    default:
      return null;
  }
}

/// 一键更新主按钮文案（按平台区分）
String updateActionLabelFor(String platform) {
  switch (platform) {
    case UpdatePlatforms.android:
      return '下载并安装';
    case UpdatePlatforms.windows:
    case UpdatePlatforms.linux:
      return '下载并更新（自动重启）';
    case UpdatePlatforms.macos:
      return '下载更新包（手动替换）';
    case UpdatePlatforms.ios:
      return '前往 Release 下载 ipa 手动安装';
    default:
      return '下载更新包';
  }
}

/// 字节数格式化（进度 / 安装包大小展示）
String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
  final gb = mb / 1024;
  return '${gb.toStringAsFixed(2)} GB';
}

/// 错误信息压缩成一行（日志 / 提示用）
String shortErrorText(Object error, {int maxLength = 120}) {
  var text = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.startsWith('Exception: ')) {
    text = text.substring('Exception: '.length);
  }
  if (text.length > maxLength) {
    text = '${text.substring(0, maxLength)}…';
  }
  return text;
}

/// 一次“检查更新”的结果（含是否更新、匹配到的资产）
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.release,
    required this.target,
    required this.asset,
    required this.hasUpdate,
    required this.currentBuild,
    required this.currentVersion,
    required this.latestBuild,
    required this.latestVersion,
    required this.fromCache,
    required this.checkedAt,
  });

  final ReleaseInfo release;
  final UpdateTarget target;
  final ReleaseAsset? asset;
  final bool hasUpdate;
  final int currentBuild;
  final String currentVersion;
  final int latestBuild;
  final String latestVersion;

  /// 是否来自本地缓存（10 分钟内）
  final bool fromCache;
  final DateTime checkedAt;

  /// 没有匹配资产时的原因说明
  String? get unavailableReason {
    if (asset != null) return null;
    return '发布资产中没有适用于 ${target.label} 的安装包，请复制发布页链接手动下载。';
  }
}
