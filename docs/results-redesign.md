# 排盘结果与卦例体系重构（v1.3.0）

本次把梅花、八字、小六壬、大六壬的排盘结果与卦例保存/详情，统一到六爻的版式与交互上，
并处理了离屏截图模板、图片编码与重复代码带来的性能/维护问题。

## 1. 与六爻对齐的统一结果版式

新增 `lib/features/paipan/widgets/result_common.dart`：

| 组件 | 作用 | 使用位置 |
|---|---|---|
| `ResultHeader` | 结果标题行（圆角图标底座 + 标题 + 右侧信息） | 六爻 / 梅花 / 八字 / 小六壬 / 大六壬 |
| `ResultInfoWrap` + `ResultTag` | 主色浅底信息标签条（方式、月日、空亡、神煞等） | 五种术数 |
| `ResultActionGrid` | 统一 2×2 操作区：清空排盘 / 复制结果 / 保存卦例 / 保存图片 | 五种术数 |
| `ResultHint` | 保存卦例引导提示 | 五种术数 |
| `ResultSectionTitle` | 结果内部小节标题 | 供新组件复用 |

- 六爻：原 `☯` 装饰标题/信息条/手写 2×2 按钮改为共享组件，信息标签补「方式」。
- 梅花：`🔮` 装饰标题改为 `ResultHeader`，并加方式/时间标签；卦象标注与体用生克改为
  `MeihuaAnnotationView` / `MeihuaTiYongView`（深色/浅色自适应）。
- 八字：结果区增加 `ResultHeader('八字命盘 · 排盘结果')` 与出生/性别标签；操作区改共享 2×2 网格，
  保存弹窗统一标题「保存卦例」。
- 小六壬：结果卡片内容抽为 `XiaoLiuRenResultView`；页面结果区改为
  Header → 信息标签 → Card(结果视图) → 操作网格 → 提示。
- 大六壬：盘面抽为 `DaLiuRenResultView`；页面只保留标题/标签/卡片/操作区，
  内部重复的标题行与四柱卡外的重复信息行已去掉。

## 2. 卦例保存统一

新增 `lib/features/cases/widgets/save_case_dialog.dart`：

- 五种术数共用同一个保存弹窗：标题（必填校验）+ 占问对象 + 占问事件 + 备注。
- 内容包在 `SingleChildScrollView` + `Form` 中，软键盘弹出不溢出；空标题就地提示。
- 弹窗内统一 `await provider.addCase()`、成功 SnackBar 与失败提示。
- 保存模型统一走工厂：`CaseModel.fromPaipanResult`（六爻/梅花）、`fromBaziResult`、
  **新增** `fromXiaoLiuRenResult` / `fromDaLiuRenResult`（`case_models.dart`）。
- 大小六壬保存不再手拼 JSON，保证 `{"xiaoLiuRen": {...}}` / `{"daLiuRen": {...}}` 结构一致。

## 3. 卦例详情对齐

- 卦例列表搜索覆盖：标题 / 卦名 / 宫位 / 方式 / 占问对象 / 占问事件 / 备注 / 标签。
- 梅花详情显示 `MeihuaAnnotationView` + `MeihuaTiYongView`（与排盘页同一实现）。
- 小六壬/大六壬详情不再只显示一段摘要，而是直接复用排盘页同款
  `XiaoLiuRenResultView` / `DaLiuRenResultView`，并在卡片上方加「小六壬排盘 / 大六壬排盘」标题；
  旧格式坏 JSON 仍走修复解析，再失败才回落文本摘要。
- 卦例「复制结果」改由 `buildCaseResultText` 按类型生成完整文本；
  「保存图片」模板按需构建，提示文案与排盘页一致。
- AI 解卦上下文改由 `result_text.dart` 统一生成：
  - 六爻/梅花：完整六爻排盘（六亲/六神/旺衰/旬空/藏爻/动爻化出，梅花附体用）。
  - 八字：四柱/五行统计与旺衰/十神/大运/流年。
  - 小六壬：月/日/时三盘 + 落位掌诀的五行、方位、象义、断语。
  - 大六壬：四柱/月将/四课/三传/取传法与课体/贵人/旬空/神煞/传间关系/遁干。
- 系统提示词按术数类型选择：六爻/梅花、八字、小六壬、大六壬各有默认模板；
  用户自定义提示词仍优先生效。追问也按类型切换默认提示词。
- 小六壬/大六壬截图提示复用 `daliurenDuanKeHints`（原页面与详情两处重复实现合并）。

## 4. 交互与状态保持

- 排盘页五种术数改为 `IndexedStack` + `TickerMode`：
  切换术数时小六壬/大六壬/八字的输入与结果不再丢失；非当前术数暂停动画 ticker。
- 保存图片期间按钮显示「生成中…」且忽略重复点击（`savingImage`）。
- 所有术数操作区按钮名称与位置一致（清空排盘 / 复制结果 / 保存卦例 / 保存图片）。

## 5. 性能优化

- **离屏截图模板按需构建**：六爻、梅花、八字、小六壬、大六壬、卦例详情六个位置原本每次
  build 都会渲染一份固定 400 宽的离屏截图模板；现在只在点「保存图片」时 `setState` 构建，
  `await WidgetsBinding.instance.endOfFrame` 后截图，再立即收回。
- **图片倍率自适应**：新增 `lib/shared/widgets/screenshot_utils.dart` 的
  `screenshotPixelRatio` / `captureBoundaryPng`：按最大像素数（默认 500 万）反推 pixelRatio
  （上限 2.5x、下限 1x），长图不再固定 3x 渲染；`ui.Image` 用 `finally` 释放。
- 卦例详情 AI 对话截图同样改用安全截取工具。
- 可见结果区保留 `RepaintBoundary`；离屏页通过 `TickerMode` 暂停动画。
- 清掉页面中因迁移而不再使用的旧方法、旧常量、旧 import，减少无谓维护成本。

## 6. 主要改动文件

- 新增：`lib/features/paipan/widgets/result_common.dart`、
  `lib/features/paipan/widgets/meihua_widgets.dart`、
  `lib/features/paipan/widgets/xiaoliuren_result_view.dart`、
  `lib/features/paipan/widgets/daliuren_result_view.dart`、
  `lib/features/paipan/utils/result_text.dart`、
  `lib/features/cases/widgets/save_case_dialog.dart`、
  `lib/shared/widgets/screenshot_utils.dart`
- 修改：`lib/features/paipan/views/paipan_page.dart`、
  `xiaoliuren_page.dart`、`daliuren_page.dart`、
  `lib/features/cases/views/case_page.dart`、
  `lib/features/cases/models/case_models.dart`、
  `lib/features/cases/providers/case_provider.dart`
