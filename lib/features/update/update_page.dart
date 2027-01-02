// 落·乾坤 - 检查更新 / 一键更新页面
//
// 入口：设置页「信息」分区 → 检查更新；关于页也有入口。
// 流程：进入页面 → 检查 GitHub Releases（带 10 分钟缓存）→ 展示新版本与更新说明
// → 选择下载源（自动 / 直连 / 内置镜像 / 自定义）→ 流式下载（进度 / 取消 / 校验）
// → 按平台应用更新（Android 安装 APK；Windows/Linux 脚本替换并重启；macOS 手动；
//   iOS 仅复制链接）。

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/app_ui.dart';
import '../../core/utils/constants.dart';
import '../../core/utils/logger.dart';
import 'update_installer.dart';
import 'update_mirrors.dart';
import 'update_models.dart';
import 'update_service.dart';

/// 检查更新页面
class UpdatePage extends StatefulWidget {
  const UpdatePage({super.key, this.service});

  /// 可注入服务（测试 / 预览用）；为空时使用默认实现
  final UpdateService? service;

  @override
  State<UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<UpdatePage> {
  late final UpdateService _service;
  late UpdateTarget _target;

  UpdateCheckResult? _result;
  bool _checking = false;
  String? _checkError;
  bool _fromCache = false;

  // 下载源选择
  String _mirrorId = kMirrorAutoId;
  String _customPrefix = '';

  // 下载 / 安装状态
  bool _downloading = false;
  bool _cancelling = false;
  bool _installing = false;
  int _received = 0;
  int _total = 0;
  String? _downloadError;
  String? _downloadStatus;
  UpdateDownloadHandle? _downloadHandle;
  File? _downloadedFile;
  String? _downloadedTag;
  DateTime _lastProgressUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  int _lastProgressPercent = -1;

  bool _bodyExpanded = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? UpdateService();
    _target = currentUpdateTarget();
    _checking = true;
    _loadPrefs();
    _runCheck(force: false);
  }

  @override
  void dispose() {
    _downloadHandle?.cancel();
    _downloadHandle = null;
    _service.dispose();
    super.dispose();
  }

  // ──────────────── 数据加载 ────────────────

  Future<void> _loadPrefs() async {
    final id = await _service.readMirrorSelection();
    final prefix = await _service.readCustomMirrorPrefix();
    if (!mounted) return;
    setState(() {
      _mirrorId = id;
      _customPrefix = prefix;
    });
  }

  Future<void> _check({required bool force}) async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _checkError = null;
    });
    await _runCheck(force: force);
  }

  Future<void> _runCheck({required bool force}) async {
    try {
      final result = await _service.checkLatest(force: force);
      if (!mounted) return;
      setState(() {
        _result = result;
        _checking = false;
        _checkError = null;
        _fromCache = result.fromCache;
      });
      Logger.instance.info(
        '检查更新完成',
        '最新：${result.release.tagName} · 有更新：${result.hasUpdate}',
      );
    } catch (e) {
      if (!mounted) return;
      final message = shortErrorText(e, maxLength: 300);
      setState(() {
        _checking = false;
        _checkError = message;
      });
      Logger.instance.warn('检查更新失败', message);
    }
  }

  // ──────────────── 更新流程 ────────────────

  Future<void> _startUpdate() async {
    final result = _result;
    if (result == null || !result.hasUpdate) return;
    if (_checking || _downloading || _installing) return;
    final target = result.target;
    if (target.isIOS) {
      await _copyDownloadLink(result);
      _toast('iOS 不支持应用内安装：下载链接已复制，请在 Safari 中打开并手动安装 ipa。');
      return;
    }
    if (target.isUnknown) {
      _toast('当前平台不支持应用内更新，请复制发布页链接手动下载。');
      return;
    }
    if (result.asset == null) {
      _toast(result.unavailableReason ?? '未找到适用于当前平台的安装包');
      return;
    }

    File? file;
    final existing = _downloadedFile;
    if (existing != null &&
        _downloadedTag == result.release.tagName &&
        await existing.exists()) {
      file = existing;
    } else {
      file = await _download(result);
    }
    if (file == null || !mounted) return;
    await _install(result, file);
  }

  Future<File?> _download(UpdateCheckResult result) async {
    final asset = result.asset;
    if (asset == null) return null;
    final handle = UpdateDownloadHandle();
    _downloadHandle = handle;
    _lastProgressUpdate = DateTime.fromMillisecondsSinceEpoch(0);
    _lastProgressPercent = -1;
    if (!mounted) return null;
    setState(() {
      _downloading = true;
      _cancelling = false;
      _received = 0;
      _total = asset.size > 0 ? asset.size : 0;
      _downloadError = null;
      _downloadStatus = '准备下载 ${asset.name} …';
    });
    try {
      final download = await _service.download(
        release: result.release,
        asset: asset,
        mirrorId: _mirrorId,
        customPrefix: _customPrefix,
        handle: handle,
        onProgress: (received, total) {
          final now = DateTime.now();
          final percent = total > 0 ? (received * 100 ~/ total) : -1;
          final finished = total > 0 && received >= total;
          final elapsed = now.difference(_lastProgressUpdate);
          if (!finished &&
              elapsed < const Duration(milliseconds: 200) &&
              percent == _lastProgressPercent) {
            return;
          }
          _lastProgressUpdate = now;
          _lastProgressPercent = percent;
          if (!mounted) return;
          setState(() {
            _received = received;
            if (total > 0) _total = total;
          });
        },
        onStatus: (message) {
          if (!mounted) return;
          setState(() {
            _downloadStatus = message;
          });
        },
      );
      if (!mounted) return download.file;
      setState(() {
        _downloading = false;
        _cancelling = false;
        _downloadHandle = null;
        _received = download.bytes;
        if (download.bytes > 0) _total = download.bytes;
        _downloadedFile = download.file;
        _downloadedTag = result.release.tagName;
        _downloadStatus = '已通过 ${download.mirror.name} 下载完成';
      });
      return download.file;
    } on UpdateCancelledException {
      if (mounted) {
        setState(() {
          _downloading = false;
          _cancelling = false;
          _downloadHandle = null;
          _downloadStatus = '已取消下载';
          _downloadError = null;
        });
      }
      return null;
    } catch (e) {
      final message = shortErrorText(e, maxLength: 400);
      if (mounted) {
        setState(() {
          _downloading = false;
          _cancelling = false;
          _downloadHandle = null;
          _downloadError = _mirrorId == kMirrorAutoId
              ? message
              : '$message\n当前指定了固定下载源，可在「下载源」中改为「自动」或切换其它镜像后重试。';
        });
      }
      Logger.instance.warn('更新下载失败', message);
      return null;
    }
  }

  void _cancelDownload() {
    if (!_downloading) return;
    _downloadHandle?.cancel();
    if (!mounted) return;
    setState(() {
      _cancelling = true;
      _downloadStatus = '正在取消下载…';
    });
  }

  Future<void> _install(UpdateCheckResult result, File file) async {
    if (!mounted) return;
    setState(() {
      _installing = true;
      _downloadError = null;
    });
    UpdateInstallResult installResult;
    try {
      installResult = await applyUpdate(
        target: result.target,
        file: file,
        tagName: result.release.tagName,
      );
    } catch (e) {
      installResult = UpdateInstallResult(
        outcome: UpdateInstallOutcome.failed,
        message: '应用更新失败：${shortErrorText(e)}',
        path: file.path,
      );
    }
    if (!mounted) return;
    setState(() {
      _installing = false;
    });
    Logger.instance.info(
      '应用更新',
      '${installResult.outcome.name} · ${shortErrorText(installResult.message)}',
    );
    switch (installResult.outcome) {
      case UpdateInstallOutcome.installStarted:
      case UpdateInstallOutcome.permissionRequired:
        _toast(installResult.message);
        break;
      case UpdateInstallOutcome.manualAction:
        await _showMessageDialog(title: '需要手动完成更新', message: installResult.message);
        break;
      case UpdateInstallOutcome.restartScheduled:
        // 桌面 helper 已启动：本进程退出后由脚本替换文件并重启
        _toast(installResult.message);
        await Future<void>.delayed(const Duration(milliseconds: 400));
        exit(0);
      case UpdateInstallOutcome.failed:
        await _showMessageDialog(title: '自动更新未完成', message: installResult.message);
        break;
    }
  }

  Future<void> _copyDownloadLink(UpdateCheckResult? result) async {
    final current = result ?? _result;
    var link = kReleasesPageUrl;
    if (current != null) {
      final assetUrl = current.asset?.downloadUrl ?? '';
      if (assetUrl.isNotEmpty) {
        link = assetUrl;
      } else if (current.release.htmlUrl.isNotEmpty) {
        link = current.release.htmlUrl;
      }
    }
    await Clipboard.setData(ClipboardData(text: link));
    _toast('下载链接已复制：$link');
  }

  Future<void> _copyReleasePage(UpdateCheckResult? result) async {
    final current = result ?? _result;
    final link = (current != null && current.release.htmlUrl.isNotEmpty)
        ? current.release.htmlUrl
        : kReleasesPageUrl;
    await Clipboard.setData(ClipboardData(text: link));
    _toast('发布页链接已复制：$link');
  }

  Future<void> _openReleasePage() async {
    final current = _result;
    final url = (current != null && current.release.htmlUrl.isNotEmpty)
        ? current.release.htmlUrl
        : kReleasesPageUrl;
    final ok = await openExternalUrl(url);
    if (ok) return;
    await Clipboard.setData(ClipboardData(text: url));
    _toast('无法自动打开浏览器，已复制发布页链接：$url');
  }

  // ──────────────── 下载源选择 ────────────────

  UpdateMirror get _currentMirror {
    if (_mirrorId == kMirrorAutoId) return kAutoMirror;
    if (_mirrorId == kMirrorCustomId) return kCustomMirror;
    for (final mirror in kBuiltInMirrors) {
      if (mirror.id == _mirrorId) return mirror;
    }
    return kAutoMirror;
  }

  String _mirrorDescription(UpdateMirror mirror) {
    if (mirror.isCustom) {
      if (_customPrefix.isNotEmpty) {
        return '当前前缀：$_customPrefix（选择后可修改）';
      }
      return '手动填写 GitHub 加速前缀，如 https://your-mirror.com/';
    }
    return mirror.description;
  }

  IconData _mirrorIcon(UpdateMirror mirror) {
    if (mirror.isAuto) return Icons.auto_mode;
    if (mirror.isDirect) return Icons.public;
    if (mirror.isCustom) return Icons.tune;
    return Icons.swap_horiz;
  }

  Future<void> _showMirrorSheet() async {
    if (_downloading || _installing) return;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.78,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    '选择下载源',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                for (final option in kMirrorChoices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: option.id == _mirrorId
                          ? scheme.primaryContainer
                          : AppSurfaces.card(scheme),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(sheetContext).pop(option.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                option.id == _mirrorId
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                size: 20,
                                color: option.id == _mirrorId
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      option.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _mirrorDescription(option),
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (chosen == null || !mounted) return;
    await _selectMirror(chosen);
  }

  Future<void> _selectMirror(String id) async {
    if (id == kMirrorCustomId) {
      final prefix = await _promptCustomPrefix();
      if (prefix == null) return;
      await _service.saveMirrorSelection(id, customPrefix: prefix);
      if (!mounted) return;
      setState(() {
        _mirrorId = id;
        _customPrefix = prefix;
        _downloadError = null;
      });
      _toast('已使用自定义镜像：$prefix');
      return;
    }
    await _service.saveMirrorSelection(id);
    if (!mounted) return;
    setState(() {
      _mirrorId = id;
      _downloadError = null;
    });
    var selected = kAutoMirror;
    for (final mirror in kBuiltInMirrors) {
      if (mirror.id == id) {
        selected = mirror;
        break;
      }
    }
    _toast('已选择下载源：${selected.name}');
  }

  Future<String?> _promptCustomPrefix() async {
    var text = _customPrefix;
    final input = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('自定义镜像前缀'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '填写 GitHub 加速前缀，下载时拼在原始地址前（例如 https://gh-proxy.com/）。'
                '未写协议时会自动补 https://。',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: _customPrefix,
                autofocus: true,
                keyboardType: TextInputType.url,
                onChanged: (value) => text = value,
                decoration: const InputDecoration(
                  hintText: 'https://your-mirror.com/',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(text.trim()),
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    if (input == null) return null;
    final normalized = normalizeMirrorPrefix(input);
    if (!isValidMirrorPrefix(normalized)) {
      _toast('镜像前缀无效，请填写 http:// 或 https:// 开头的地址');
      return null;
    }
    return normalized;
  }

  // ──────────────── 提示 / 弹窗 ────────────────

  void _toast(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
  }

  Future<void> _showMessageDialog({
    required String title,
    required String message,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: SelectableText(message)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  // ──────────────── 构建 ────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = _result;
    final target = result?.target ?? _target;

    return Scaffold(
      appBar: AppBar(
        title: const Text('检查更新'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          _buildVersionCard(theme, result),
          const SizedBox(height: 12),
          _buildStatusCard(theme),
          if (result != null && result.hasUpdate) ...<Widget>[
            const SizedBox(height: 12),
            _buildReleaseCard(theme, result),
          ],
          const SizedBox(height: 12),
          _buildMirrorCard(theme),
          const SizedBox(height: 12),
          _buildActionCard(theme, result, target),
          const SizedBox(height: 12),
          _buildFooter(theme),
        ],
      ),
    );
  }

  Widget _buildVersionCard(ThemeData theme, UpdateCheckResult? result) {
    final scheme = theme.colorScheme;
    final build = result?.currentBuild ?? currentBuildNumber();
    final target = result?.target ?? _target;
    return SectionCard(
      radius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: Icon(Icons.apps_outlined, size: 18, color: scheme.onPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '当前版本',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoRow(theme, '版本', 'v${AppConstants.appVersion}'),
          _infoRow(
            theme,
            '构建号',
            build > 0 ? '$build' : '未知（未注入 APP_BUILD_NUMBER）',
          ),
          _infoRow(theme, '运行平台', target.label),
          _infoRow(theme, '更新通道', 'GitHub Releases · 含 Beta 预发布'),
        ],
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme) {
    final scheme = theme.colorScheme;
    final result = _result;
    Widget content;
    if (_checking && result == null) {
      content = Row(
        children: <Widget>[
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '正在检查更新…',
              style: TextStyle(fontSize: 14, color: scheme.onSurface),
            ),
          ),
        ],
      );
    } else if (_checkError != null) {
      content = _statusBlock(
        theme,
        icon: Icons.error_outline,
        title: '检查更新失败',
        message: result == null
            ? _checkError!
            : '$_checkError\n（下方仍显示上次的检查结果）',
        accent: scheme.error,
      );
    } else if (_checking) {
      content = Row(
        children: <Widget>[
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '正在重新检查更新…',
              style: TextStyle(fontSize: 14, color: scheme.onSurface),
            ),
          ),
        ],
      );
    } else if (result != null && result.hasUpdate) {
      content = _statusBlock(
        theme,
        icon: Icons.new_releases_outlined,
        title: '发现新版本',
        message: _newVersionSummary(result),
        accent: scheme.primary,
      );
    } else if (result != null) {
      content = _statusBlock(
        theme,
        icon: Icons.verified_outlined,
        title: '已是最新版本',
        message: '当前 v${result.currentVersion}'
            '${result.currentBuild > 0 ? ' · 构建 ${result.currentBuild}' : ''} 已是最新'
            '${_fromCache ? '（缓存结果，10 分钟内有效）' : ''}',
        accent: scheme.primary,
      );
    } else {
      content = _statusBlock(
        theme,
        icon: Icons.system_update_outlined,
        title: '准备检查更新',
        message: '点击「重新检查」获取最新版本信息。',
        accent: scheme.primary,
      );
    }
    return SectionCard(
      radius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      child: content,
    );
  }

  Widget _statusBlock(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String message,
    required Color accent,
  }) {
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: accent.withAlpha(26),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  height: 1.45,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReleaseCard(ThemeData theme, UpdateCheckResult result) {
    final scheme = theme.colorScheme;
    final release = result.release;
    final asset = result.asset;
    final body = release.body.trim();
    final longBody = body.length > 420 || '\n'.allMatches(body).length >= 8;
    final hintStyle = TextStyle(fontSize: 13, color: scheme.onSurfaceVariant);

    return SectionCard(
      radius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: Icon(
                  Icons.new_releases_outlined,
                  size: 18,
                  color: scheme.onPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '新版本详情',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _infoRow(theme, '标签', release.tagName),
          if (release.name.isNotEmpty) _infoRow(theme, '名称', release.name),
          _infoRow(theme, '发布时间', _formatDateTime(release.publishedAt)),
          _infoRow(
            theme,
            '安装包',
            asset == null
                ? '未找到适配 ${result.target.label} 的安装包'
                : '${asset.name}'
                    '${asset.size > 0 ? ' · ${formatBytes(asset.size)}' : ''}',
          ),
          if (release.prerelease) _infoRow(theme, '通道', '预发布（Beta / RC）'),
          const SizedBox(height: 10),
          Text(
            '更新说明',
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          if (body.isEmpty)
            Text('该版本未填写更新说明。', style: hintStyle)
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(scheme),
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SelectableText(
                    body,
                    maxLines: (!longBody || _bodyExpanded) ? null : 8,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.55,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (longBody)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            _bodyExpanded = !_bodyExpanded;
                          });
                        },
                        child: Text(_bodyExpanded ? '收起' : '展开全部'),
                      ),
                    ),
                ],
              ),
            ),
          if (asset == null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.error.withAlpha(20),
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Text(
                result.unavailableReason ?? '未找到适用于当前平台的安装包。',
                style: TextStyle(fontSize: 12.5, height: 1.45, color: scheme.error),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMirrorCard(ThemeData theme) {
    final scheme = theme.colorScheme;
    final current = _currentMirror;
    final busy = _checking || _downloading || _installing;
    return SectionCard(
      radius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: Icon(
                  Icons.cloud_download_outlined,
                  size: 18,
                  color: scheme.onPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '下载源（镜像）',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '检查更新始终按「直连 → gh-proxy.com → 其它内置镜像 → 自定义」依次尝试；'
            '这里选择的是安装包下载源。',
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: AppSurfaces.inset(scheme),
            borderRadius: BorderRadius.circular(AppRadii.sm),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: busy ? null : _showMirrorSheet,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: <Widget>[
                    Icon(_mirrorIcon(current), size: 18, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            current.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _mirrorDescription(current),
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_customPrefix.isNotEmpty && !current.isCustom)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '已保存的自定义前缀（自动模式下作为最后兜底）：$_customPrefix',
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
              ),
            ),
          if (busy)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _downloading ? '下载过程中不能切换下载源，可先取消下载。' : '处理中，请稍候…',
                style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
    ThemeData theme,
    UpdateCheckResult? result,
    UpdateTarget target,
  ) {
    final scheme = theme.colorScheme;
    final hasUpdate = result != null && result.hasUpdate;
    final asset = result?.asset;
    final isIOS = target.isIOS;
    final busy = _checking || _downloading || _installing;
    final mainEnabled = hasUpdate && !busy && (asset != null || isIOS);
    final ready = _isPackageReady(result);
    final hintStyle = TextStyle(
      fontSize: 12,
      height: 1.45,
      color: scheme.onSurfaceVariant,
    );

    return SectionCard(
      radius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_downloading) ..._buildProgress(theme),
          if (!_downloading) ...<Widget>[
            if (_installing) ...<Widget>[
              const LinearProgressIndicator(minHeight: 4),
              const SizedBox(height: 8),
              Text('正在启动安装 / 更新流程…', style: hintStyle),
              const SizedBox(height: 10),
            ],
            if (_downloadError != null) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.error.withAlpha(20),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Text(
                  _downloadError!,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: scheme.error,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy ? null : _showMirrorSheet,
                  icon: const Icon(Icons.swap_horiz, size: 16),
                  label: const Text('切换下载源后重试'),
                ),
              ),
            ],
            if (ready && hasUpdate) ...<Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '安装包已下载完成，再次点击将直接继续安装 / 更新。',
                        style: hintStyle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (hasUpdate) ...<Widget>[
              FilledButton.icon(
                onPressed: mainEnabled ? _startUpdate : null,
                icon: Icon(_mainActionIcon(target), size: 18),
                label: Text(updateActionLabelFor(target.platform)),
              ),
              if (asset == null && !isIOS) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  result?.unavailableReason ?? '未找到适用于当前平台的安装包。',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: scheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _check(force: true),
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('重新检查'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _copyDownloadLink(result),
                  icon: const Icon(Icons.copy_all_outlined, size: 17),
                  label: const Text('复制下载链接'),
                ),
                if (target.isDesktop)
                  OutlinedButton.icon(
                    onPressed: busy ? null : _openReleasePage,
                    icon: const Icon(Icons.open_in_browser, size: 17),
                    label: const Text('打开发布页'),
                  ),
                if (asset == null)
                  OutlinedButton.icon(
                    onPressed: () => _copyReleasePage(result),
                    icon: const Icon(Icons.link, size: 17),
                    label: const Text('复制发布页链接'),
                  ),
              ],
            ),
            if (_fromCache && result != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                '当前显示的是 10 分钟内的缓存结果，点「重新检查」可强制刷新。',
                style: hintStyle,
              ),
            ],
            if (hasUpdate && target.isIOS) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'iOS 不支持应用内安装：请复制下载链接，在 Safari 中打开并手动安装 ipa'
                '（可配合 AltStore 等工具 sideload）。',
                style: hintStyle,
              ),
            ],
            if (hasUpdate && target.isAndroid) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '首次安装需在系统设置中允许「落·乾坤」安装未知应用；授权后返回本页再次点击即可。',
                style: hintStyle,
              ),
            ],
            if (hasUpdate && target.isMacOS) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'macOS 版会下载 zip 并在访达中定位，需退出应用后手动用新的 '
                'qiankunyi_app.app 覆盖旧版本。',
                style: hintStyle,
              ),
            ],
            if (hasUpdate &&
                (target.platform == UpdatePlatforms.windows ||
                    target.platform == UpdatePlatforms.linux)) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                '下载完成后应用会自动退出，由更新脚本替换文件并重新启动；'
                '若安装目录不可写会保留下载包并给出手动路径。',
                style: hintStyle,
              ),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _buildProgress(ThemeData theme) {
    final scheme = theme.colorScheme;
    final fraction = _total > 0
        ? (_received / _total).clamp(0.0, 1.0).toDouble()
        : null;
    final percent =
        _total > 0 ? ((_received * 100) / _total).clamp(0, 100).floor() : null;
    return <Widget>[
      Row(
        children: <Widget>[
          Icon(Icons.downloading, size: 18, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '正在下载更新包',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (percent != null)
            Text(
              '$percent%',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: LinearProgressIndicator(
          value: fraction,
          minHeight: 8,
          backgroundColor: scheme.surfaceContainerHighest,
          color: scheme.primary,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        _progressDetail(),
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      ),
      if (_downloadStatus != null) ...<Widget>[
        const SizedBox(height: 4),
        Text(
          _downloadStatus!,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: _cancelling ? null : _cancelDownload,
          icon: const Icon(Icons.close, size: 16),
          label: Text(_cancelling ? '正在取消…' : '取消下载'),
        ),
      ),
    ];
  }

  Widget _buildFooter(ThemeData theme) {
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '版本信息来自 GitHub Releases（starfall-miao/luo-qiankun）。'
          'API 检查顺序：直连 → gh-proxy.com → 其它内置镜像 → 自定义。',
          style: TextStyle(
            fontSize: 11.5,
            height: 1.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        SelectableText(
          kReleasesPageUrl,
          style: TextStyle(fontSize: 11.5, color: scheme.primary),
        ),
      ],
    );
  }

  // ──────────────── 小工具 ────────────────

  Widget _infoRow(ThemeData theme, String label, String value) {
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isPackageReady(UpdateCheckResult? result) {
    if (result == null) return false;
    final file = _downloadedFile;
    return file != null &&
        _downloadedTag == result.release.tagName &&
        _downloadError == null &&
        !_downloading;
  }

  String _newVersionSummary(UpdateCheckResult result) {
    final parts = <String>[];
    if (result.latestVersion.isNotEmpty) {
      parts.add('v${result.latestVersion}');
    }
    if (result.latestBuild > 0) {
      parts.add('构建 ${result.latestBuild}');
    }
    final latest = parts.isEmpty ? result.release.tagName : parts.join(' · ');
    final current = '当前 v${result.currentVersion}'
        '${result.currentBuild > 0 ? ' · 构建 ${result.currentBuild}' : ''}';
    return '$latest（$current）';
  }

  IconData _mainActionIcon(UpdateTarget target) {
    if (target.isIOS) return Icons.open_in_browser;
    if (target.isAndroid) return Icons.system_update;
    if (target.isMacOS) return Icons.folder_open;
    return Icons.download_for_offline_outlined;
  }

  String _progressDetail() {
    if (_total > 0) {
      return '${formatBytes(_received)} / ${formatBytes(_total)}';
    }
    return '已下载 ${formatBytes(_received)}';
  }

  String _formatDateTime(DateTime time) {
    if (time.millisecondsSinceEpoch == 0) return '未知';
    final local = time.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }
}
