# 界面设计说明（v1.2.0）

本次改版参考 [FlClash](https://github.com/chen08209/FlClash) 与其界面库
[prism_ui](https://github.com/chen08209/prism_ui) 的设计语言，对「落·乾坤」做整体视觉重设计。
不改变任何排盘、卦例、AI 解卦与设置功能，只替换外观与导航骨架。

## 1. 设计语言映射

| FlClash / prism_ui | 落·乾坤 对应实现 |
|---|---|
| `ColorScheme.fromSeed` + `ColorStyle.soft` | `AppTheme` 用 `ColorScheme.fromSeed(seedColor: 传统色, brightness)` 生成整套 Material 3 色板 |
| `AppCorner`（16 / 20 / 24 / 26 / 28） | `AppRadii`（sm 12 / md 16 / lg 20 / xl 24 / group 26 / dialog 28 / pill 999） |
| `SurfaceLevel` 表面层级 | `surface`（页）→ `surfaceContainerLow`（卡片）→ `surfaceContainerHigh`（输入/分段底）→ `surfaceContainerHighest`（次级块） |
| `InfoHeader` + 分组列表 | `SectionHeader` + `SettingsGroup` / `SettingsRow` |
| `Card` 按压高亮、无阴影 | `SectionCard`：无阴影、无重边框、`InkWell` 按压 |
| `SegmentedControl` | `SegmentedPill<T>`：浮起胶囊选中态 + 200ms 缓动 |
| `NavigationDock` 悬浮底栏 | 移动端悬浮胶囊 `NavigationBar` + `AppGlass` 毛玻璃；可切回停靠底栏 |
| 桌面侧栏（分组导航） | `_SidebarTile`：品牌区 + 胶囊选中项 + 底部主题切换 |
| `pureBlack` 纯黑模式 | 主题设置新增「纯黑模式」，覆盖全部 surface 层级 |
| 子页转场、克制动效 | 子页淡入 + 轻微上移；首页切 Tab 220ms 淡入，保留各页状态 |
| 大标题页头 / 图标动作 | `AppPage` + `AppActionButton`（40px 圆形 tonal 按钮） |

## 2. 色彩与主题

- 八套传统配色（玄紫 / 藏青 / 赤红 / 墨绿 / 秋黄 / 胭脂 / 青蓝 / 松烟）不再只决定 `primary`，
  而是作为种子色推导出 primary / secondary / tertiary / container / outline / surface 系列，
  浅色、深色与纯黑模式共用同一套角色。
- 卡片从「白底 + 1px 暖色描边」改为 FlClash 式分层底色：页面 `surface`，卡片 `surfaceContainerLow`，
  输入与分段控件底座 `surfaceContainerHigh`。
- 语义色（五行木火土金水、旺相休囚死、吉凶）保留原有色值，不随主题变化。

## 3. 组件库

新增 `lib/core/ui/app_ui.dart`（全部只读取主题，不硬编码颜色）：

- `AppPage`：大标题页头 + 副标题 + 动作按钮 + 可选 `bottom` 插槽（分段控件 / TabBar）+ 内容区。
- `AppActionButton`：40px 圆形 tonal 图标按钮，用于页头导出 / 导入 / 搜索 / 主题切换等。
- `SectionHeader`：卡片外分组标题（`onSurfaceVariant`、12px、w600）。
- `SectionCard`：圆角分组卡片。
- `SettingsGroup` / `SettingsRow`：分组设置列表；行内左侧 34px 圆角图标底座（`primaryContainer`），
  标题 / 副标题 / 尾部控件或箭头，分隔线内缩 60。
- `SegmentedPill<T>` / `AppSegment<T>`：胶囊分段控件。
- `AppGlass`：`BackdropFilter` 毛玻璃底板。
- `AppEmptyState`：空状态（圆形图标 + 标题 + 说明 + 动作）。
- `AppBadge`：小号状态胶囊。

## 4. 导航骨架

`lib/app.dart` 中的 `MainShell`：

- **桌面（≥ 900px）**：236px 侧栏，品牌区（应用图标 + 名称 + 副标题）→ 5 个导航项
  （`primaryContainer` 选中胶囊 + 右侧圆点）→ 底部主题切换按钮；右侧内容区。
- **移动**：底部悬浮胶囊导航。`NavigationBar` 透明底，外套 `AppGlass`（毛玻璃 + 细描边 + 全圆角），
  外层 SafeArea 留出底部安全区；关闭「浮动导航栏」时回退为 Material 停靠底栏。
- **切换动画**：`_FadeIndexedStack` 用 `IndexedStack` 保留页面状态，切换时 220ms 淡入。
- 聚光灯引导的 5 个 `GlobalKey` 仍挂在导航图标上，桌面侧栏 / 移动胶囊导航二选一渲染，引导与 `1`–`5`
  快捷键保持可用；沉浸模式（隐藏导航与页头）保持原行为。

## 5. 页面改造

| 页面 | 改造 |
|---|---|
| 排盘 | `AppPage` 大标题「排盘」+ 主题切换按钮；五种术数切换改为 `SegmentedPill`；内容限宽 960；沉浸模式保留右上角 FAB 切换；术数面板内颜色参数改为主题色板 |
| 卦例 | `AppPage` 大标题 + 导出 / 导入 / 搜索圆形动作按钮；空状态改用 `AppEmptyState`；卡片与详情弹窗底色改为主题层级 |
| 日历 | `AppPage` 大标题 + 「回到今天」动作按钮；页面底色改用主题 `surface` |
| 参考 | `AppPage` 大标题 + 入门手册动作按钮；9 个分类 Tab 保留（测试依赖），颜色跟随主题 |
| 百宝箱 | `AppPage` 大标题；分组标题、卡片、设置行统一替换为 `SectionHeader` / `SectionCard` / 新设置行样式；新增「纯黑模式」「浮动导航栏」开关 |
| 关于 / 罗盘 / 年月选择器 / 保存图片弹窗 | 硬编码暖色底与文字色替换为主题色板 |

## 6. 主题设置新增项

- **纯黑模式**：仅深色主题生效，`surface` 到 `surfaceContainerHighest` 全部压黑，文字对比增强。
- **浮动导航栏**：移动端底部导航在悬浮胶囊与停靠底栏之间切换。

两项均持久化到 `SharedPreferences`（`pure_black` / `floating_nav_bar`），与既有主题模式、配色、
亚克力开关一起由 `ThemeProvider` 管理。

## 7. 验证方式

本项目按约定不在本地运行 Flutter 工具链，改版通过仓库 CI 验证：

1. 推送到 `main` 触发「全平台编译（已签名 Release APK）」。
2. `analyze` 作业执行 `flutter analyze --no-fatal-infos` 与 `flutter test`。
3. 通过后由后续 Android / 桌面 / iOS 作业产出安装包。

## 8. v1.3.x 界面修复（2027-01）

- **竖屏只剩导航栏**：`Scaffold.bottomNavigationBar` 给子组件的是「宽固定、高 0..整屏」的宽松约束，
  悬浮 Dock 外层原先用 `Center` 会撑满整屏，把 body 挤成 0 高。现改用 `Align(heightFactor: 1)` 收紧高度。
- **毛玻璃生效**：主框架 `Scaffold.extendBody = true`，页面内容延伸到 Dock 下方，`AppGlass` 的
  `BackdropFilter` 直接模糊滚动中的页面内容；桌面侧栏改用 `AppGlass` + 内置光斑底纹（`_SidebarAurora`），
  亚克力开关开启/关闭有可见差异。
- **底部让位**：五个主页面滚动区按 `MediaQuery.padding.bottom` 追加底部留白；`AppPage` 把多出的底部
  padding 同步到 `viewPadding`，内层 Scaffold 的 FAB 与浮动 SnackBar 自动避开 Dock。
- **性能**：`AppTheme` 缓存 ThemeData（不再每次重建都 `ColorScheme.fromSeed`）；`QianKunYiApp` 改用
  `Selector2` 只订阅外观字段；主页面与五种术数改为 `AppLazyIndexedStack` 懒加载（访问后保留状态，
  非当前页 `TickerMode` 关闭）；滚动条常显仅桌面端；排盘页只订阅用到的 ThemeProvider 字段。
- **图标**：基于 CyanAutumn 原画重出 1024 母版，Android 增加自适应图标（mipmap-anydpi-v26）与
  108dp 前景，iOS 按 Contents.json 全量重出（无 alpha），macOS 与 Windows 多尺寸 ico 同步更新；
  应用内图标使用 `FilterQuality.high`。
- **应用内更新**：检查更新、一键更新与内置镜像站见 [update.md](update.md)。
