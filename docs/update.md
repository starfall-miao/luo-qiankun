# 应用内检查更新 · 一键更新 · 镜像站

> 适用范围：落·乾坤 1.3.0（Android / iOS / Windows / Linux / macOS）
> 入口：设置页「信息」分区 →「检查更新」；关于页也在版本号下方提供入口。
> 代码位置：`lib/features/update/**`，单元测试 `test/update_service_test.dart`。

## 1. 功能概览

- **检查更新**：拉取 GitHub Releases（`starfall-miao/luo-qiankun`，`per_page=10`），过滤 `draft`，按 `published_at` 取最新一条（含 `prerelease`）。
- **版本判定**：当前构建号由 CI 通过 `--dart-define=APP_BUILD_NUMBER=...` 注入；最新构建号从 tag `beta-v<构建号>` 解析。双方构建号都已知时按构建号比较；否则回退比较语义版本（release 的 tag / 名称 / 资产文件名中的 `vX.Y.Z` 与 `AppConstants.appVersion`）。
- **资产匹配**：按平台 + 架构自动挑选正确的发布资产；Android 找不到拆分架构包时回退 `-android-universal.apk`，再回退旧命名 `app-release.apk`；其它平台无匹配时展示原因并给出可复制的发布页链接。
- **镜像站**：内置 GitHub 直连与 6 个加速代理，支持「自动（直连优先，失败自动切换）」「指定某个镜像」「自定义前缀」；选择持久化到 SharedPreferences。
- **流式下载**：边下边写临时文件，带进度回调（UI 按 200ms / 1% 节流刷新）、取消、`content-length` 与 ZIP 魔数（`PK`）校验。
- **一键安装 / 应用**：
  - Android：下载 APK → 原生 `FileProvider` + 系统安装器（未知来源授权引导）；
  - Windows / Linux：下载 zip → 解压 → 生成 helper 脚本 → 应用退出后替换安装目录并重启；
  - macOS：下载 zip → 访达定位，提示手动替换 `.app`；
  - iOS：不支持应用内安装，复制链接并提示在 Safari 手动安装 ipa。

## 2. 检查更新流程

1. 进入「检查更新」页后 `initState` 触发一次检查（强制刷新 / 缓存命中见下）。
2. 读取约定：
   - GitHub API：`https://api.github.com/repos/starfall-miao/luo-qiankun/releases?per_page=10`
   - 请求头：`Accept: application/vnd.github+json`、`User-Agent: LuoQianKun-Updater/1.0 (...)`
   - 单次请求超时 15 秒。
3. API 候选源**固定**按以下顺序依次尝试（与下载源选择无关）：
   1. GitHub 直连
   2. `https://gh-proxy.com/` + 原始 API URL
   3. 其它内置镜像代理（`ghfast.top`、`ghproxy.net`、`gh.llkk.cc`、`github.moeyy.xyz`、`ghproxy.cc`）
   4. 自定义镜像前缀（若已设置且有效）
   全部失败时抛出 `UpdateCheckException`，消息中带上每个源的失败原因（HTTP 状态码 / 超时 / 解析失败）。
4. 解析后与当前版本比较（`parseBuildNumber` / `isNewer`），并由 `selectAssetFor` 选出安装包。
5. **缓存**：成功结果写入 SharedPreferences `update_cache_json`，记录 `fetched_at` 与 release JSON，**10 分钟**内有效。进入页面默认复用缓存；点「重新检查」`force: true` 强制刷新。
6. 发布页：`https://github.com/starfall-miao/luo-qiankun/releases`，用于无匹配资产 / 手动下载场景。

### 构建号与版本比较规则

| 输入 | 结果 |
| --- | --- |
| tag `beta-v418` | 构建号 418 |
| tag `beta-v1.3.0` / `v1.3.0` | 构建号 0（回退语义版本比较） |
| `APP_BUILD_NUMBER` 未注入（本地构建） | 当前构建号 0（未知） |
| 最新构建号 419 / 当前 418 | 有更新 |
| 最新 418 / 当前 418 | 无更新 |
| 构建号无法解析，最新 1.4.0 / 当前 1.3.0 | 有更新（语义版本） |
| 最新构建号 > 0，当前构建号 = 0（本地构建） | 回退语义版本；`APP_BUILD_NUMBER` 注入后恢复按构建号比较 |

> 说明：`beta-v<构建号>` 由 `.github/workflows/build-apk.yml` 在 `main` 分支 push 时自动创建（prerelease），release 名称 `Beta v<构建号>`；资产命名形如
> `luo-qiankun-v1.3.0-beta.<构建号>-<平台>-<架构>.<扩展名>`。
> 语义版本在 tag / release 名称找不到时会回退查看资产名（资产名里带 `v1.3.0`），保证本地未注入构建号时也能判断大版本升级。

### 资产选择规则（`selectAssetFor(platform, abi, assets)`）

| 平台 | 首选 | 回退 |
| --- | --- | --- |
| Android | `-android-<abi>.apk`，abi ∈ `arm64-v8a` / `armeabi-v7a` / `x86_64` | `-android-universal.apk` → `app-release.apk`；不会选 `-android-debug.apk` |
| Android（ABI 未知 / universal） | `-android-universal.apk` | `app-release.apk` |
| iOS | `-ios.ipa` | 无（返回 null，提示手动下载） |
| Windows | `-windows-x64.zip` | 无 |
| Linux | `-linux-x64.zip` | 无 |
| macOS | `-macos-arm64.zip` 或 `-macos-x64.zip`（按 `Abi.current()`） | 无 |

Android 的 ABI 映射（`androidAssetArchForAbi`）：`androidArm64 → arm64-v8a`、`androidArm → armeabi-v7a`、`androidX64 → x86_64`、其它 → `universal`。
macOS 的 ABI 映射（`macosAssetArchForAbi`）：`macosArm64 → arm64`，其它 → `x64`。

## 3. 镜像站

镜像前缀直接拼在原始 GitHub URL 前面（**不**做 URL 编码），例如：

```
https://gh-proxy.com/https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk
```

### 内置镜像（顺序即「自动」模式的尝试顺序）

| 序号 | 名称 | 前缀 | 说明 |
| --- | --- | --- | --- |
| 1 | GitHub 直连 | （空） | 官方源，海外网络 / 可直连 GitHub 时最快 |
| 2 | gh-proxy.com | `https://gh-proxy.com/` | GitHub 加速代理（CDN） |
| 3 | ghfast.top | `https://ghfast.top/` | GitHub 加速代理 |
| 4 | ghproxy.net | `https://ghproxy.net/` | GitHub 加速代理 |
| 5 | gh.llkk.cc | `https://gh.llkk.cc/` | GitHub 加速代理 |
| 6 | github.moeyy.xyz | `https://github.moeyy.xyz/` | GitHub 加速代理 |
| 7 | ghproxy.cc | `https://ghproxy.cc/` | GitHub 加速代理 |

### 下载源模式（更新页「下载源（镜像）」）

- **自动（直连优先，失败自动切换镜像）**：按上表 1→7 依次尝试，最后追加自定义前缀（若有效）。某个源返回非 200、超时、大小不符、非 ZIP（镜像错误页）时自动切换下一个，并在页面上提示「xx 下载失败，正在切换 yy …」。
- **指定某个镜像**：只尝试该镜像；失败时提示可切换为「自动」或换源重试（页面提供「切换下载源后重试」）。
- **自定义前缀**：填写形如 `https://your-mirror.com/` 的地址；未写协议自动补 `https://`，自动补末尾 `/`。仅接受 `http://` / `https://` 且主机名非空。

选择持久化在 SharedPreferences：
- `update_mirror`：`auto` / `direct` / 内置镜像 id（如 `gh-proxy.com`）/ `custom`
- `update_custom_mirror`：规范化后的自定义前缀
- `update_cache_json`：最近一次检查结果缓存（10 分钟）

## 4. 下载与校验

- 下载目录：`<getTemporaryDirectory()>/luo_qiankun_updates/<tag>/<assetName>`（Android 即应用缓存目录，桌面即系统临时目录）。
- **下载前清空同 tag 目录**，避免旧版本 / 半截文件占空间；文件先写入 `<assetName>.part`，校验通过后重命名。
- 进度回调：`onProgress(received, total)`，`total` 优先取响应 `content-length`，否则取 Release API 的 `size`；UI 侧按 200ms 或 1% 节流 `setState`。
- **校验**：
  1. HTTP 状态必须为 200；
  2. 响应带 `content-length` 时，实际接收字节数必须一致；未带 `content-length` 时与 Release API 的 `size` 比对（`size > 0` 时）；
  3. 文件头前两字节必须是 `0x50 0x4B`（`PK`）——APK / IPA / 桌面 zip 都是 ZIP 容器；不满足视为镜像返回的错误页，删除半截文件并尝试下一个源。
- **取消**：UI 点「取消下载」→ `UpdateDownloadHandle.cancel()` 关闭当前下载连接并标记取消；下载循环检测后删除 `.part` 文件，抛出 `UpdateCancelledException`。
- **超时**：检查请求 15 秒；下载连接 15 秒、空闲 30 秒、流式读取 30 秒无数据视为失败。
- **错误展示**：自动模式下失败信息包含每个源的失败原因；固定源模式下额外提示切换为自动或换源。
- 下载成功后再次点击主按钮会直接复用已下载的安装包（同 tag 且文件存在），不重复下载（例如 Android 授权「安装未知应用」后返回再点安装）。

## 5. 各平台一键更新行为

### Android（下载并安装）

- 下载 `-android-<abi>.apk`（回退 `-android-universal.apk` / `app-release.apk`）到应用缓存 `getTemporaryDirectory()/luo_qiankun_updates/<tag>/`。
- Flutter 通过 `MethodChannel('luo_qiankun/updater')` 调用原生 `installApk(path)`：
  - `MainActivity.kt` 使用 `FileProvider.getUriForFile(this, "$packageName.fileprovider", file)` 生成 `content://` URI；
  - `Intent(ACTION_VIEW)` + `application/vnd.android.package-archive` + `FLAG_GRANT_READ_URI_PERMISSION | FLAG_ACTIVITY_NEW_TASK` 拉起系统安装器；
  - Android 8.0+ 若 `packageManager.canRequestPackageInstalls()` 为 false，先跳转 `Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES`（本应用包名），返回 `permission_required` → 页面提示授权后再次点击；成功返回 `started`。
  - 异常时 `result.error("INSTALL_FAILED", ...)`；Flutter 侧捕获 `MissingPluginException` / `PlatformException` 给出可读提示。
- AndroidManifest 增加：
  - `<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES"/>`
  - `<provider android:name="androidx.core.content.FileProvider" android:authorities="${applicationId}.fileprovider" android:exported="false" android:grantUriPermissions="true">`，meta-data 指向 `@xml/file_paths`。
- `res/xml/file_paths.xml` 只暴露 `<cache-path name="luo_qiankun_updates" path="luo_qiankun_updates/"/>`（即 `getTemporaryDirectory()` 下的更新目录）。
- 未新增 Android 插件依赖；`androidx.core.content.FileProvider` 来自 Flutter embedding 的传递依赖（`androidx.core:core`）。

### Linux（下载并更新，自动重启）

1. 下载 `-linux-x64.zip` 并解压到 `<tag>/extracted`（`archive` 包 `ZipDecoder`，带 zip-slip 防护：拒绝绝对路径 / `..` / 符号链接条目，并校验落点仍在解压目录内）。
2. 安装目录 = `File(Platform.resolvedExecutable).parent`；检查其中有 `qiankunyi_app`，并写入探针文件确认安装目录可写。
3. 生成 `<tag>/apply_update.sh`（`chmod 755`），内容：
   - 等待旧进程退出（按 PID 轮询，最长约 20 秒）+ 1 秒缓冲；
   - 备份旧版 `lib/`、`data/` 与 `qiankunyi_app` 到 `<tag>/backup/`；
   - 先把新版 `cp -a` 到安装目录内 `.luo_update_new` 确认复制成功，再 `rm -rf data lib qiankunyi_app` 并覆盖；
   - `chmod +x` 后 `nohup` 启动 `qiankunyi_app`；
   - 全流程日志追加到 `<temp>/update.log`。
4. Dart 侧 `Process.start('sh', [script], mode: ProcessStartMode.detached)` 成功后 `exit(0)`；helper 检测到本进程退出后替换并重启。
5. 安装目录不可写 / 解压失败 / spawn 失败：**不退出应用**，保留已解压文件与下载包，弹窗给出路径与手动操作说明。

### Windows（下载并更新，自动重启）

1. 下载 `-windows-x64.zip` 解压到 `<tag>/extracted`（同样 zip-slip 防护），确认存在 `qiankunyi_app.exe`、安装目录可写。
2. 生成 `<tag>/apply_update.ps1`（**UTF-8 BOM**；路径用单引号包裹并转义 `'` → `''`），内容：
   - `Wait-Process -Id <旧 PID> -Timeout 20`（失败忽略）+ `Start-Sleep -Seconds 2`；
   - 备份旧版本到 `<tag>/backup`（robocopy，失败不阻塞）；
   - `robocopy <源> <安装目录> /E /IS /IT`；退出码 ≥ 8 视为失败并记录日志、不重启；
   - `Start-Process <安装目录>\qiankunyi_app.exe -WorkingDirectory <安装目录>`；
   - 删除自身脚本；日志写入 `<temp>/update.log`。
3. Dart 侧 `Process.start('powershell', ['-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File', script], mode: ProcessStartMode.detached)` 成功后 `exit(0)`。
4. 任一步失败：不退出应用，保留下载包并弹窗提示手动路径。

### macOS（下载更新包，手动替换）

- 下载 `-macos-arm64.zip` / `-macos-x64.zip`（仅流式写盘，**不在内存里解压**、不自动退出）。
- 使用 `open -R <zip>` 在访达中定位更新包；失败时给出文件路径。
- 弹窗提示：退出应用 → 解压 zip → 用新的 `qiankunyi_app.app` 覆盖「应用程序」里的旧版本。
- 页面主按钮文案为「下载更新包（手动替换）」。

### iOS（手动安装）

- 不支持应用内安装；主按钮文案为「前往 Release 下载 ipa 手动安装」，点击后复制下载链接（无匹配资产时复制发布页链接），并提示在 Safari 中打开 / 通过 AltStore 等工具 sideload。
- iOS 资产为 `-ios.ipa`（自签名，安装后需在「设置 → 通用 → VPN 与设备管理」信任开发者）。

## 6. 权限与安全

- Android：`REQUEST_INSTALL_PACKAGES` 仅用于安装更新 APK；实际安装仍需用户在系统设置中明确授权「安装未知应用」。
- FileProvider 只暴露缓存目录下的 `luo_qiankun_updates/`，`exported=false`、`grantUriPermissions=true`，URI 只授予系统安装器读权限。
- 下载文件名与 tag 目录名都会做字符清洗，防止路径穿越；zip 解压拒绝绝对路径、`..`、符号链接，并再次校验解析后的落点。
- 下载内容必须通过 ZIP 魔数（`PK`）与大小校验，避免把镜像错误页当作安装包。
- 所有更新包均为 GitHub Release 上的原始资产（或经镜像代理的同一文件），本功能不引入额外的签名校验步骤；Android 安装器会校验 APK 签名与当前安装包的一致性。

## 7. CI 如何注入构建号

`.github/workflows/build-apk.yml` 中所有 `flutter build` 命令均追加：

```
--dart-define=APP_BUILD_NUMBER=${{ env.BUILD_NUMBER }}
```

（workflow 顶层 `env.BUILD_NUMBER: ${{ github.run_number }}`，覆盖 Android fat / split / debug、Linux、Windows、iOS、macOS 共 7 条构建命令。）

- Release tag：`beta-v${{ env.BUILD_NUMBER }}`（prerelease=true），release 名称 `Beta v<构建号>`；
- 资产命名前缀：`luo-qiankun-v<version>-beta.<构建号>-<平台>-<架构>.<扩展名>`（另有 `app-release.apk`）；
- 应用内读取：`AppConstants.appBuildNumber = String.fromEnvironment('APP_BUILD_NUMBER')`，解析失败 / 未注入时为 0（未知）。

本地调试时可手动注入：

```
flutter run --dart-define=APP_BUILD_NUMBER=418
flutter build apk --release --dart-define=APP_BUILD_NUMBER=418
```

发布新版本时：更新 `pubspec.yaml` 的 `version` 与 `AppConstants.appVersion`，提交并触发 `main` 分支的 workflow 即可；构建号由 CI run number 自动增长。

## 8. 新增依赖

- `archive: ^3.6.1`（仅用于 Windows / Linux 桌面端解压 release zip；`ZipDecoder().decodeBytes(...)`）。
- `pubspec.lock` 由 CI 的 `flutter pub get` 自动更新，无需手改。
- 未新增任何 Flutter 插件；Android 安装通过既有 `MainActivity` 的 MethodChannel 实现。

## 9. 已知限制

- **iOS**：Apple 限制第三方应用自更新，只能复制链接手动安装 ipa。
- **macOS**：不做自动替换 `.app`（zip 较大，且替换运行中的 App Bundle 风险高），仅下载并定位到访达，由用户手动替换。
- **Linux / Windows**：安装目录不可写（如 `/opt`、`C:\Program Files`）时无法自动替换，会保留下载包并提示手动路径 / 使用管理员权限。
- **Linux**：安装目录必须保留 `data/` 与 `lib/`（Flutter 运行所需）；helper 替换 `data`、`lib` 与可执行文件，旧版备份在 `<temp>/luo_qiankun_updates/<tag>/backup/`（临时目录可能被系统清理）。
- **Windows**：`robocopy /E /IS /IT` 不删除旧版本中多出的文件（避免误删用户数据）；如需彻底干净覆盖请手动清空安装目录后重装。
- **Android**：需要「安装未知应用」授权；部分厂商 ROM 可能额外要求关闭安全扫描。Debug / 自签名 APK 与已安装版本签名不一致时系统安装器会拒绝覆盖（需先卸载）。
- **校验**：不做 SHA-256 校验（GitHub Release API 未提供资产摘要）；仅校验大小与 ZIP 魔数。镜像返回的必须是完整原始文件。
- **缓存**：检查结果 10 分钟内复用；「重新检查」可强制刷新。下载的旧 tag 目录不会自动清理（同 tag 下载前会清空），系统可能自动清理临时目录。
- **网络**：`api.github.com` 与 `github.com` 的资产下载均依赖 GitHub Releases；若所有镜像均不可用，需要手动通过发布页下载。
