// 落·乾坤 - 应用内更新：平台安装 / 应用逻辑
//
// · Android：通过 MethodChannel(`luo_qiankun/updater`) 调原生 FileProvider 安装 APK；
// · Linux：解压 zip → 生成 .sh helper（等待进程退出后替换安装目录并重启）；
// · Windows：解压 zip → 生成 UTF-8 BOM 的 .ps1 helper（robocopy 覆盖后重启）；
// · macOS：仅用访达定位 zip，由用户手动替换 .app（zip 较大，不在内存里解压）；
// · iOS：不支持应用内安装，仅提示手动下载 ipa。

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'update_models.dart';

/// 原生端 MethodChannel 名称（MainActivity.kt 中对应实现）
const String kUpdaterChannel = 'luo_qiankun/updater';

/// 应用更新的结果类型
enum UpdateInstallOutcome {
  /// Android：系统安装器已打开
  installStarted,

  /// Android：需要先在系统设置中允许安装未知应用
  permissionRequired,

  /// 桌面：替换脚本已启动，调用方应退出应用（helper 会等待退出后替换并重启）
  restartScheduled,

  /// 需要用户手动完成（macOS / iOS）
  manualAction,

  /// 失败：应用继续运行，保留下载包
  failed,
}

/// 安装 / 应用更新的结果
class UpdateInstallResult {
  const UpdateInstallResult({
    required this.outcome,
    required this.message,
    this.path,
  });

  final UpdateInstallOutcome outcome;
  final String message;
  final String? path;
}

/// 按平台执行更新：Android 拉起安装器；Windows/Linux 生成替换脚本；
/// macOS 定位 zip；iOS 仅提示。调用方根据 [UpdateInstallResult.outcome] 决定
/// 是否退出应用（仅 restartScheduled 需要退出）。
Future<UpdateInstallResult> applyUpdate({
  required UpdateTarget target,
  required File file,
  required String tagName,
}) async {
  switch (target.platform) {
    case UpdatePlatforms.android:
      return installAndroidApk(file);
    case UpdatePlatforms.windows:
    case UpdatePlatforms.linux:
      return prepareDesktopUpdate(
        archiveFile: file,
        tagName: tagName,
        platform: target.platform,
      );
    case UpdatePlatforms.macos:
      return revealDownloadedUpdate(file);
    case UpdatePlatforms.ios:
      return const UpdateInstallResult(
        outcome: UpdateInstallOutcome.manualAction,
        message: 'iOS 不支持应用内安装：请复制下载链接，在 Safari 中打开并手动安装 ipa。',
      );
    default:
      return const UpdateInstallResult(
        outcome: UpdateInstallOutcome.failed,
        message: '当前平台不支持应用内更新，请复制发布页链接手动下载。',
      );
  }
}

/// Android：把下载好的 APK 交给原生侧安装（FileProvider + 未知来源授权）
Future<UpdateInstallResult> installAndroidApk(File apkFile) async {
  const channel = MethodChannel(kUpdaterChannel);
  try {
    final result = await channel.invokeMethod<String>(
      'installApk',
      <String, dynamic>{'path': apkFile.path},
    );
    if (result == 'started') {
      return UpdateInstallResult(
        outcome: UpdateInstallOutcome.installStarted,
        message: '已打开系统安装器，请按提示完成安装。',
        path: apkFile.path,
      );
    }
    if (result == 'permission_required') {
      return UpdateInstallResult(
        outcome: UpdateInstallOutcome.permissionRequired,
        message: '请在系统设置中允许「落·乾坤」安装未知应用，返回后再次点击安装即可。',
        path: apkFile.path,
      );
    }
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.failed,
      message: '系统安装器返回了未知结果：$result。可手动打开安装包：${apkFile.path}',
      path: apkFile.path,
    );
  } on MissingPluginException {
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.failed,
      message: '当前安装包未集成应用内安装通道，请手动打开安装包：${apkFile.path}',
      path: apkFile.path,
    );
  } on PlatformException catch (e) {
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.failed,
      message: '无法启动系统安装器：${e.message ?? e.code}',
      path: apkFile.path,
    );
  } catch (e) {
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.failed,
      message: '无法启动系统安装器：${shortErrorText(e)}',
      path: apkFile.path,
    );
  }
}

/// macOS：在访达中定位已下载的 zip（不解压、不自动退出），由用户手动替换 .app
Future<UpdateInstallResult> revealDownloadedUpdate(File zipFile) async {
  try {
    final result = await Process.run('open', <String>['-R', zipFile.path]);
    if (result.exitCode == 0) {
      return UpdateInstallResult(
        outcome: UpdateInstallOutcome.manualAction,
        message: '更新包已下载并在访达中定位：\n${zipFile.path}\n\n'
            '请退出应用，解压 zip 后用新的 qiankunyi_app.app 替换「应用程序」中的旧版本'
            '（macOS 版本不支持自动替换）。',
        path: zipFile.path,
      );
    }
    final stderrText = '${result.stderr}'.trim();
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.manualAction,
      message: '更新包已下载：\n${zipFile.path}\n\n'
          '无法自动打开访达（$stderrText）。'
          '请手动解压并替换 qiankunyi_app.app。',
      path: zipFile.path,
    );
  } catch (e) {
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.manualAction,
      message: '更新包已下载：\n${zipFile.path}\n\n'
          '无法自动打开访达（${shortErrorText(e)}）。'
          '请手动解压并替换 qiankunyi_app.app。',
      path: zipFile.path,
    );
  }
}

/// Linux / Windows：解压更新包并生成替换脚本（脚本 detach 运行）。
///
/// 安装目录不可写、解压失败、脚本启动失败时返回 [UpdateInstallOutcome.failed]，
/// 不退出应用，并在 message 中给出手动路径。成功时返回
/// [UpdateInstallOutcome.restartScheduled]，调用方随后 `exit(0)`。
Future<UpdateInstallResult> prepareDesktopUpdate({
  required File archiveFile,
  required String tagName,
  required String platform,
}) async {
  if (platform != UpdatePlatforms.windows && platform != UpdatePlatforms.linux) {
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.failed,
      message: '当前平台不支持桌面自动更新：$platform',
      path: archiveFile.path,
    );
  }
  try {
    final tagDir = archiveFile.parent;
    final extractedDir = Directory(p.join(tagDir.path, 'extracted'));
    if (await extractedDir.exists()) {
      await extractedDir.delete(recursive: true);
    }
    await extractedDir.create(recursive: true);
    final fileCount = await extractZipSafely(archiveFile, extractedDir);
    if (fileCount == 0) {
      return UpdateInstallResult(
        outcome: UpdateInstallOutcome.failed,
        message: '版本 $tagName 的更新包为空或解压失败，已保留下载包：${archiveFile.path}',
        path: archiveFile.path,
      );
    }
    final exeName = platform == UpdatePlatforms.windows
        ? 'qiankunyi_app.exe'
        : 'qiankunyi_app';
    final newExe = File(p.join(extractedDir.path, exeName));
    if (!await newExe.exists()) {
      return UpdateInstallResult(
        outcome: UpdateInstallOutcome.failed,
        message: '更新包中未找到 $exeName，无法自动替换。'
            '已解压到：${extractedDir.path}\n下载包：${archiveFile.path}',
        path: extractedDir.path,
      );
    }
    final installDir = File(Platform.resolvedExecutable).parent;
    if (!await _isWritableDirectory(installDir)) {
      return UpdateInstallResult(
        outcome: UpdateInstallOutcome.failed,
        message: '安装目录不可写：${installDir.path}\n'
            '请手动将 ${extractedDir.path} 中的内容复制到安装目录'
            '（系统目录可能需要 sudo / 管理员权限）。',
        path: extractedDir.path,
      );
    }
    final temp = await getTemporaryDirectory();
    final logFile = File(p.join(temp.path, 'update.log'));
    final backupDir = p.join(tagDir.path, 'backup');
    final oldPid = pid;

    if (platform == UpdatePlatforms.windows) {
      final script = File(p.join(tagDir.path, 'apply_update.ps1'));
      await _writeUtf8Bom(
        script,
        _buildWindowsUpdateScript(
          targetDir: installDir.path,
          sourceDir: extractedDir.path,
          backupDir: backupDir,
          logFile: logFile.path,
          oldPid: oldPid,
        ),
      );
      await Process.start(
        'powershell',
        <String>[
          '-NoProfile',
          '-ExecutionPolicy',
          'Bypass',
          '-WindowStyle',
          'Hidden',
          '-File',
          script.path,
        ],
        mode: ProcessStartMode.detached,
      );
    } else {
      final script = File(p.join(tagDir.path, 'apply_update.sh'));
      await script.writeAsString(
        _buildLinuxUpdateScript(
          targetDir: installDir.path,
          sourceDir: extractedDir.path,
          backupDir: backupDir,
          logFile: logFile.path,
          oldPid: oldPid,
        ),
        flush: true,
      );
      try {
        await Process.run('chmod', <String>['755', script.path]);
      } catch (_) {
        // 即使 chmod 失败，下面用 `sh <script>` 仍可执行
      }
      await Process.start(
        'sh',
        <String>[script.path],
        mode: ProcessStartMode.detached,
      );
    }
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.restartScheduled,
      message: '正在退出应用并替换为新版本，稍后会自动重新启动。',
      path: extractedDir.path,
    );
  } catch (e) {
    return UpdateInstallResult(
      outcome: UpdateInstallOutcome.failed,
      message: '自动更新准备失败：${shortErrorText(e)}\n已保留下载包：${archiveFile.path}',
      path: archiveFile.path,
    );
  }
}

/// 安装目录是否可写（写入并删除一个探针文件）
Future<bool> _isWritableDirectory(Directory dir) async {
  try {
    if (!await dir.exists()) return false;
    final probe = File(
      p.join(dir.path, '.luo_update_write_test_${DateTime.now().microsecondsSinceEpoch}'),
    );
    await probe.writeAsString('ok', flush: true);
    await probe.delete();
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> _writeUtf8Bom(File file, String content) async {
  final bytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(content)];
  await file.writeAsBytes(bytes, flush: true);
}

/// 压缩包条目路径是否安全（防 zip-slip）：拒绝绝对路径、盘符、`..`、NUL
bool isSafeZipEntryName(String name) {
  final normalized = name.replaceAll('\\', '/');
  if (normalized.isEmpty || normalized.startsWith('/')) return false;
  if (normalized.contains('\u0000')) return false;
  if (RegExp(r'^[A-Za-z]:').hasMatch(normalized)) return false;
  for (final segment in normalized.split('/')) {
    if (segment == '..') return false;
  }
  return true;
}

/// 安全解压 zip：拒绝绝对路径 / `..` / 符号链接条目，并校验落点仍在目标目录内。
/// 返回解压出的文件数量。
Future<int> extractZipSafely(File zipFile, Directory destination) async {
  final bytes = await zipFile.readAsBytes();
  final archive = ZipDecoder().decodeBytes(bytes);
  final root = p.normalize(destination.absolute.path);
  final rootPrefix =
      root.endsWith(Platform.pathSeparator) ? root : '$root${Platform.pathSeparator}';
  var count = 0;
  for (final file in archive.files) {
    final rawName = file.name.replaceAll('\\', '/');
    if (rawName.isEmpty || rawName.endsWith('/')) continue;
    if (!file.isFile) continue;
    if (file.isSymbolicLink) {
      throw FormatException('更新包包含符号链接条目，已拒绝：$rawName');
    }
    if (!isSafeZipEntryName(rawName)) {
      throw FormatException('更新包包含不安全的路径：$rawName');
    }
    final targetPath = p.normalize(p.join(root, rawName));
    if (!targetPath.startsWith(rootPrefix)) {
      throw FormatException('更新包条目越出解压目录：$rawName');
    }
    final dynamic rawContent = file.content;
    final List<int> content;
    if (rawContent is List<int>) {
      content = rawContent;
    } else {
      throw FormatException('无法读取更新包条目：$rawName');
    }
    final outFile = File(targetPath);
    await outFile.parent.create(recursive: true);
    await outFile.writeAsBytes(content, flush: false);
    count++;
  }
  return count;
}

/// Linux 自动更新脚本（路径用单引号包裹并转义；日志写入 temp/update.log）
String _buildLinuxUpdateScript({
  required String targetDir,
  required String sourceDir,
  required String backupDir,
  required String logFile,
  required int oldPid,
}) {
  final template = r'''#!/bin/sh
# 落·乾坤 自动更新脚本（由应用生成：等待旧进程退出后替换安装目录并重启）
TARGET_DIR=@TARGET_DIR@
SOURCE_DIR=@SOURCE_DIR@
BACKUP_DIR=@BACKUP_DIR@
LOG_FILE=@LOG_FILE@
OLD_PID=@OLD_PID@
NEW_EXE="$TARGET_DIR/qiankunyi_app"

mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null
exec >> "$LOG_FILE" 2>&1

echo "== 落·乾坤 自动更新 $(date '+%Y-%m-%d %H:%M:%S') =="
echo "安装目录: $TARGET_DIR"
echo "新版目录: $SOURCE_DIR"

# 1. 等待旧进程退出（最长约 20 秒）
i=0
while kill -0 "$OLD_PID" 2>/dev/null && [ "$i" -lt 100 ]; do
  sleep 0.2
  i=$((i + 1))
done
sleep 1

# 2. 备份旧版本关键文件，便于回退
mkdir -p "$BACKUP_DIR" 2>/dev/null
if [ -d "$TARGET_DIR/lib" ]; then cp -a "$TARGET_DIR/lib" "$BACKUP_DIR/" 2>/dev/null; fi
if [ -d "$TARGET_DIR/data" ]; then cp -a "$TARGET_DIR/data" "$BACKUP_DIR/" 2>/dev/null; fi
if [ -f "$NEW_EXE" ]; then cp -a "$NEW_EXE" "$BACKUP_DIR/qiankunyi_app.old" 2>/dev/null; fi

# 3. 先把新版复制到目标目录内的临时目录，确认复制完整
rm -rf "$TARGET_DIR/.luo_update_new"
if ! cp -a "$SOURCE_DIR" "$TARGET_DIR/.luo_update_new"; then
  echo "❌ 复制新版文件失败，已保留旧版本"
  exit 1
fi

# 4. 替换 data/lib 与可执行文件
rm -rf "$TARGET_DIR/data" "$TARGET_DIR/lib" "$NEW_EXE"
if ! cp -a "$TARGET_DIR/.luo_update_new/." "$TARGET_DIR/"; then
  echo "❌ 覆盖安装目录失败，旧版本备份位于 $BACKUP_DIR"
  rm -rf "$TARGET_DIR/.luo_update_new"
  exit 1
fi
rm -rf "$TARGET_DIR/.luo_update_new"
chmod +x "$NEW_EXE" 2>/dev/null

# 5. 启动新版本
if [ -x "$NEW_EXE" ]; then
  echo "✅ 更新完成，正在启动新版本……"
  cd "$TARGET_DIR" || exit 1
  nohup "$NEW_EXE" >/dev/null 2>&1 </dev/null &
  echo "启动命令已发出（pid $!）"
else
  echo "❌ 新版本可执行文件不存在或不可执行：$NEW_EXE"
  exit 1
fi
''';
  return template
      .replaceAll('@TARGET_DIR@', _shQuote(targetDir))
      .replaceAll('@SOURCE_DIR@', _shQuote(sourceDir))
      .replaceAll('@BACKUP_DIR@', _shQuote(backupDir))
      .replaceAll('@LOG_FILE@', _shQuote(logFile))
      .replaceAll('@OLD_PID@', '$oldPid');
}

/// Windows 自动更新脚本（UTF-8 BOM；路径单引号转义；robocopy 覆盖后重启）
String _buildWindowsUpdateScript({
  required String targetDir,
  required String sourceDir,
  required String backupDir,
  required String logFile,
  required int oldPid,
}) {
  final template = r'''
# 落·乾坤 自动更新脚本（由应用生成：等待旧进程退出后覆盖安装目录并重启）
$ErrorActionPreference = 'Continue'
$target = @TARGET_DIR@
$source = @SOURCE_DIR@
$backup = @BACKUP_DIR@
$log = @LOG_FILE@
$oldPid = @OLD_PID@

function Write-UpdateLog([string]$message) {
  try {
    Add-Content -LiteralPath $log -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ' ' + $message) -Encoding UTF8
  } catch { }
}

Write-UpdateLog '== 落·乾坤 自动更新开始 =='
Write-UpdateLog ('安装目录: ' + $target)
Write-UpdateLog ('新版目录: ' + $source)

# 1. 等待旧进程退出
try { Wait-Process -Id $oldPid -Timeout 20 -ErrorAction SilentlyContinue } catch { }
Start-Sleep -Seconds 2

# 2. 备份旧版本（失败不阻塞更新）
try {
  New-Item -ItemType Directory -Force -Path $backup | Out-Null
  robocopy $target $backup /E /NFL /NDL /NJH /NJS /NP | Out-Null
  Write-UpdateLog ('旧版本备份完成: ' + $backup + '（退出码 ' + $LASTEXITCODE + '）')
} catch {
  Write-UpdateLog ('备份失败（忽略）: ' + $_.Exception.Message)
}

# 3. 覆盖复制新版本（/E 含子目录，/IS /IT 覆盖同名文件）
robocopy $source $target /E /IS /IT /NFL /NDL /NJH /NJS /NP | Out-Null
$code = $LASTEXITCODE
Write-UpdateLog ('robocopy 退出码: ' + $code)
if ($code -ge 8) {
  Write-UpdateLog '复制失败，保留旧版本，未重启'
  exit 1
}

# 4. 启动新版本
$exe = Join-Path $target 'qiankunyi_app.exe'
try {
  Start-Process -FilePath $exe -WorkingDirectory $target
  Write-UpdateLog '新版本已启动'
} catch {
  Write-UpdateLog ('启动失败: ' + $_.Exception.Message)
}

# 5. 删除自身
Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue
''';
  return template
      .replaceAll('@TARGET_DIR@', _psQuote(targetDir))
      .replaceAll('@SOURCE_DIR@', _psQuote(sourceDir))
      .replaceAll('@BACKUP_DIR@', _psQuote(backupDir))
      .replaceAll('@LOG_FILE@', _psQuote(logFile))
      .replaceAll('@OLD_PID@', '$oldPid');
}

/// shell 单引号字符串转义
String _shQuote(String value) => "'${value.replaceAll("'", "'\\''")}'";

/// PowerShell 单引号字符串转义
String _psQuote(String value) => "'${value.replaceAll("'", "''")}'";

/// 用系统默认程序打开发布页（仅桌面调用成功；失败返回 false）
Future<bool> openExternalUrl(String url) async {
  try {
    ProcessResult result;
    if (Platform.isWindows) {
      result = await Process.run('cmd', <String>['/c', 'start', '', url]);
    } else if (Platform.isMacOS) {
      result = await Process.run('open', <String>[url]);
    } else if (Platform.isLinux) {
      result = await Process.run('xdg-open', <String>[url]);
    } else {
      return false;
    }
    return result.exitCode == 0;
  } catch (_) {
    return false;
  }
}
