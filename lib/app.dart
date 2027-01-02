// 落·乾坤 - 应用入口

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/ui/app_ui.dart';
import 'features/paipan/views/paipan_page.dart';

import 'features/cases/views/case_page.dart';
import 'features/reference/views/reference_page.dart';
import 'features/settings/settings_page.dart';
import 'features/settings/settings_provider.dart';
import 'features/calendar/views/calendar_page.dart';
import 'features/onboarding/views/onboarding_page.dart';
import 'shared/widgets/spotlight_overlay.dart';

typedef _AppAppearance = ({
  ThemeMode themeMode,
  ColorSchemeType colorSchemeType,
  bool acrylic,
  double acrylicOpacity,
  bool pureBlack,
  bool loaded,
  bool onboardingDone,
});

/// 落·乾坤 应用入口 Widget
class QianKunYiApp extends StatelessWidget {
  const QianKunYiApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 只在本页真正关心的外观字段变化时重建 MaterialApp；侧栏展开、
    // 字号等设置变化不再触发整套主题重算与整棵路由树重建。
    return Selector2<ThemeProvider, SettingsProvider, _AppAppearance>(
      selector: (_, tp, sp) => (
        themeMode: tp.themeMode,
        colorSchemeType: tp.colorSchemeType,
        acrylic: tp.acrylicEffect,
        acrylicOpacity: tp.acrylicOpacity,
        pureBlack: tp.pureBlack,
        loaded: sp.loaded,
        onboardingDone: sp.onboardingDone,
      ),
      builder: (context, s, _) {
        return MaterialApp(
          title: '落·乾坤',
          debugShowCheckedModeBanner: false,
          // 三端滚动适配：桌面端支持鼠标/触控板拖拽，显示滚动条
          scrollBehavior: const AppScrollBehavior(),
          theme: AppTheme.lightTheme(s.colorSchemeType,
              useAcrylic: s.acrylic,
              acrylicOpacity: s.acrylicOpacity,
              pureBlack: s.pureBlack),
          darkTheme: AppTheme.darkTheme(s.colorSchemeType,
              useAcrylic: s.acrylic,
              acrylicOpacity: s.acrylicOpacity,
              pureBlack: s.pureBlack),
          themeMode: s.themeMode,
          builder: (ctx, child) => _FontScaled(child: child!),
          home: !s.loaded
              ? const _AppBootSplash()
              : !s.onboardingDone
                  ? OnboardingPage(
                      onDone: () {
                        // 等待 onboarding_done 落盘后再切主界面，避免桌面端
                        // 刚点完就关闭导致下次启动重复出现引导页
                        context.read<SettingsProvider>().completeOnboarding();
                      },
                    )
                  : const MainShell(),
        );
      },
    );
  }
}

/// 字体缩放 — 读取 SettingsProvider 并应用 textScaleFactor
class _FontScaled extends StatelessWidget {
  final Widget child;
  const _FontScaled({required this.child});

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SettingsProvider>();
    final scale = sp.loaded ? sp.fontSize / 16.0 : 1.0;
    // ignore: deprecated_member_use
    return MediaQuery(
      // ignore: deprecated_member_use
      data: MediaQuery.of(context).copyWith(textScaleFactor: scale),
      child: child,
    );
  }
}

/// 设置加载中的启动占位（避免设置未读完时先闪现主界面或引导页）
class _AppBootSplash extends StatelessWidget {
  const _AppBootSplash();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '落·乾坤',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}

/// 主框架（响应式布局）
///   · 移动端：悬浮胶囊底部导航（可切换为停靠底栏）
///   · 桌面端：左侧分组侧栏
///   · 页面切换淡入，保留各页状态
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  // 聚光灯引导：5 个导航项的目标 key + 步骤文案
  final _navKeys = List.generate(5, (_) => GlobalKey());
  bool _spotlightVisible = false;
  // 计划在本帧结束后检查是否要显示引导
  bool _guideCheckScheduled = false;

  List<SpotlightStep> get _spotlightSteps => [
        // 引导设计原则：每步只讲一件事、可直接照做；共 10 步一屏一步
        SpotlightStep(
            title: '欢迎使用落·乾坤',
            tabIndex: 0,
            desc: '这是离线易学工具：六爻 / 梅花 / 八字 / 小六壬 / 大六壬排盘，'
                '外加万年历、二十四山罗盘与六十四卦资料。\n'
                '下面用 10 步走一遍核心流程，随时可点「跳过」。'),
        SpotlightStep(
            targetKey: _navKeys[0],
            title: '① 排盘：一切从这里开始',
            tabIndex: 0,
            desc: '点这个 Tab 进入排盘。顶部可切换五种术数：\n'
                '· 六爻：铜钱摇卦，问具体事（如"这笔款能收回吗"）\n'
                '· 梅花：数字 / 时间起卦，看体用生克\n'
                '· 八字：输入出生时间排四柱\n'
                '· 小六壬 / 大六壬：掌诀与三式起课'),
        SpotlightStep(
            title: '② 选起卦方式',
            tabIndex: 0,
            desc: '六爻有四种：手工摇卦（自选六爻）、机器摇卦（三枚铜钱概率）、'
                '时间起卦（梅花通行法）、数字起卦（两数定卦 + 动爻）。\n'
                '想动爻多通常选机器摇卦；想指定卦象选手工或数字。'),
        SpotlightStep(
            title: '③ 看懂排盘结果',
            tabIndex: 0,
            desc: '结果区依次是：月建日辰旬空神煞 → 本卦 / 变卦 / 互卦 → '
                '每爻的六亲、六神、旺衰、月破、化进退化、纳音与神煞。\n'
                '点任意一爻可看该项的白话详解。'),
        SpotlightStep(
            targetKey: _navKeys[1],
            title: '④ 卦例：保存与回看',
            tabIndex: 1,
            desc: '排盘后可「保存卦例」，这里集中管理：搜索、编辑标题与占问事件、'
                '导出 JSON / 导入合并。'),
        SpotlightStep(
            title: '⑤ AI 解卦与追问',
            tabIndex: 1,
            desc: '打开卦例详情点「开始 AI 解卦」，AI 会结合卦象、占问对象与你的人'
                '物画像分析；结果可连续追问，也能保存成图片分享。\n'
                'AI 提供商与提示词在「百宝箱 → AI 解卦配置」。'),
        SpotlightStep(
            targetKey: _navKeys[2],
            title: '⑥ 日历：万年历与宜忌',
            tabIndex: 2,
            desc: '公历 / 农历 / 干支 / 节气 / 宜忌 / 值神 / 六曜 / 二十八宿，'
                '点任意日期看当日详情。'),
        SpotlightStep(
            targetKey: _navKeys[3],
            title: '⑦ 参考：易学资料库',
            tabIndex: 3,
            desc: '六十四卦爻辞、京房八宫、神煞、纳音、二十八宿、象意、禽星、'
                '动变等分类资料，顶部搜索框可直接查卦名。'),
        SpotlightStep(
            targetKey: _navKeys[4],
            title: '⑧ 百宝箱：设置与画像',
            tabIndex: 4,
            desc: '用户画像（多用户、八字画像供 AI 参考）、易学教程、AI 配置、'
                '测算显示项、字体与主题、数据管理与本引导的重新播放。'),
        SpotlightStep(
            title: '完成！随时可再看引导',
            tabIndex: 0,
            desc: '核心流程：排盘 → 卦例 → AI 解卦 → 日历 → 参考 → 百宝箱。\n'
                '想重看本引导：百宝箱 → 使用引导 → 播放实操引导。祝易学顺利！'),
      ];

  static const _pages = [
    PaipanPage(),
    CasePage(),
    CalendarPage(),
    ReferencePage(),
    SettingsPage(),
  ];

  // 导航栏配置（Lucide 简约有活力图标）
  static const _icons = [
    LucideIcons.compass, LucideIcons.bookmark, LucideIcons.calendar,
    LucideIcons.book, LucideIcons.settings,
  ];
  static const _labels = ['排盘', '卦例', '日历', '参考', '百宝箱'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleGuideCheck(context.watch<SettingsProvider>());
  }

  /// 自动聚光灯引导只在“首次引导完成 && 尚未看过实操引导”时展示一次；
  /// 设置页手动请求则每次都响应。统一放到帧后执行，避免在 build /
  /// didChangeDependencies 阶段 notifyListeners（桌面端曾因此重复弹出/报错）。
  void _scheduleGuideCheck(SettingsProvider sp) {
    if (!mounted || _spotlightVisible || _guideCheckScheduled) return;
    final wantsGuide = sp.showSpotlightGuide ||
        (sp.loaded && sp.onboardingDone && !sp.spotlightDone);
    if (!wantsGuide) return;
    _guideCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _guideCheckScheduled = false;
      if (!mounted) return;
      final current = context.read<SettingsProvider>();
      if (_spotlightVisible) {
        // 引导展示期间收到的手动请求直接消费，避免结束后又弹一次
        if (current.showSpotlightGuide) current.consumeSpotlightGuide();
        return;
      }
      if (current.showSpotlightGuide) {
        // 先置为可见再消费请求，防止 consume 的 notify 再次排队显示
        setState(() => _spotlightVisible = true);
        current.consumeSpotlightGuide();
      } else if (current.loaded &&
          current.onboardingDone &&
          !current.spotlightDone) {
        setState(() => _spotlightVisible = true);
      }
    });
  }

  void _finishSpotlight() {
    if (_spotlightVisible) {
      setState(() => _spotlightVisible = false);
    }
    // 完成/跳过都持久化，桌面端下次启动不再重复出现
    context.read<SettingsProvider>().completeSpotlight();
  }

  void _onTabSelected(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    // 沉浸模式只隐藏导航，不隐藏切换能力；一旦切页就自动退出沉浸，
    // 避免其它页面没有退出按钮而困住用户。
    final tp = context.read<ThemeProvider>();
    if (tp.immersiveMode) tp.setImmersiveMode(false);
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<ThemeProvider>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;
    final showMobileNav = !isDesktop && !tp.immersiveMode;

    return PopScope(
      // 聚光灯引导期间拦截系统返回键，避免误退出应用
      canPop: !_spotlightVisible,
      child: Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (_spotlightVisible) {
          // 引导是模态层：数字快捷键不穿透；Esc 可跳过引导
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            _finishSpotlight();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }
        if (event is KeyDownEvent) {
          // 正在输入文本（如数字起卦、日期/数字输入框）时，数字键必须交给
          // 输入框，不能在桌面端误触切换主 Tab。
          final focusContext = FocusManager.instance.primaryFocus?.context;
          final editingText = focusContext != null &&
              (focusContext.widget is EditableText ||
                  focusContext.findAncestorStateOfType<EditableTextState>() !=
                      null);
          if (editingText) return KeyEventResult.ignored;
          final key = event.logicalKey;
          if (key == LogicalKeyboardKey.digit1) { _onTabSelected(0); return KeyEventResult.handled; }
          if (key == LogicalKeyboardKey.digit2) { _onTabSelected(1); return KeyEventResult.handled; }
          if (key == LogicalKeyboardKey.digit3) { _onTabSelected(2); return KeyEventResult.handled; }
          if (key == LogicalKeyboardKey.digit4) { _onTabSelected(3); return KeyEventResult.handled; }
          if (key == LogicalKeyboardKey.digit5) { _onTabSelected(4); return KeyEventResult.handled; }
        }
        return KeyEventResult.ignored;
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppSurfaces.page(scheme),
            // 内容延伸到导航下方：悬浮 Dock 的毛玻璃才有可模糊的页面内容，
            // 页面底部会按 MediaQuery.padding.bottom 自行让出 Dock 高度。
            extendBody: showMobileNav,
            body: Row(
              children: [
                // 桌面端：左侧导航侧栏
                if (isDesktop && !tp.immersiveMode)
                  _buildSidebar(theme, tp),
                // 内容区
                Expanded(
                  child: _FadeIndexedStack(
                    index: _currentIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
            // 移动端：悬浮胶囊导航 / 停靠底栏
            bottomNavigationBar:
                showMobileNav ? _buildMobileNav(theme, tp) : null,
          ),
          // 聚光灯引导
          if (_spotlightVisible)
            SpotlightOverlay(
              steps: _spotlightSteps,
              onFinish: _finishSpotlight,
              onSkip: _finishSpotlight,
              fallbackNavKeys: _navKeys,
              onStepChanged: (i) {
                // 画面随引导步骤切换对应 Tab
                final tab = i >= 0 && i < _spotlightSteps.length
                    ? _spotlightSteps[i].tabIndex
                    : null;
                if (tab != null && tab != _currentIndex) {
                  setState(() => _currentIndex = tab);
                }
              },
            ),
        ],
      ),
      ),
    );
  }

  // ═══════════════════ 桌面侧栏 ═══════════════════

  Widget _buildSidebar(ThemeData theme, ThemeProvider tp) {
    final scheme = theme.colorScheme;
    final expanded = tp.sidebarExpanded;
    final chrome = AppSurfaces.chrome(scheme);

    // 侧栏内容单独抽出来，便于套在 AppGlass 里；BackdropFilter 只能模糊
    // 背后真实存在的绘制内容，所以亚克力开启时在底部铺一层彩色光斑底纹，
    // 模糊后就是毛玻璃质感（关闭时保持原来的纯色 chrome）。
    final Widget content = ClipRect(
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 品牌区
              Padding(
                padding: EdgeInsets.fromLTRB(
                    expanded ? 16 : 12, 16, expanded ? 12 : 6, 8),
                child: Row(
                  mainAxisAlignment: expanded
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.badge),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: expanded ? 34 : 30,
                        height: expanded ? 34 : 30,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                    if (expanded) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '落·乾坤',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '离线易学工具',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // 折叠按钮（FlClash 侧栏顶部的 sidebar toggle）
              Padding(
                padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
                child: _SidebarButtonShell(
                  tooltip: expanded ? '收起侧栏' : '展开侧栏',
                  onTap: () => tp.setSidebarExpanded(!expanded),
                  child: Row(
                    mainAxisAlignment: expanded
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      Icon(
                        expanded
                            ? Icons.menu_open_rounded
                            : Icons.menu_rounded,
                        size: 22,
                        color: scheme.onSurfaceVariant,
                      ),
                      if (expanded) ...[
                        const SizedBox(width: 12),
                        Text(
                          '收起侧栏',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // 导航项
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(horizontal: expanded ? 12 : 8),
                  children: [
                    for (var i = 0; i < 5; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _SidebarTile(
                          icon: _icons[i],
                          iconKey: _navKeys[i],
                          label: _labels[i],
                          selected: i == _currentIndex,
                          expanded: expanded,
                          onTap: () => _onTabSelected(i),
                        ),
                      ),
                  ],
                ),
              ),
              // 底部：主题切换
              Padding(
                padding: EdgeInsets.fromLTRB(
                    expanded ? 12 : 8, 8, expanded ? 12 : 8, 14),
                child: _SidebarButtonShell(
                  tooltip:
                      tp.isDarkMode ? '浅色模式' : '深色模式',
                  background: AppSurfaces.card(scheme),
                  onTap: () => tp.toggleTheme(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tp.isDarkMode
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      if (expanded) ...[
                        const SizedBox(width: 8),
                        Text(
                          tp.isDarkMode ? '浅色模式' : '深色模式',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

    final Widget panel = tp.acrylicEffect
        ? AppGlass(
            borderRadius: BorderRadius.zero,
            blur: 22,
            opacity: tp.acrylicOpacity,
            tintColor: scheme.surface,
            borderColor: Colors.transparent,
            backdrop: _SidebarAurora(scheme: scheme),
            child: content,
          )
        : ColoredBox(color: chrome, child: content);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      width: expanded ? 220 : 56,
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(
            color: scheme.outlineVariant.withAlpha(120),
            width: 1,
          ),
        ),
      ),
      child: ClipRect(child: panel),
    );
  }

  // ═══════════════════ 移动端导航 ═══════════════════

  Widget _buildMobileNav(ThemeData theme, ThemeProvider tp) {
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomMargin = bottomInset > 21 ? bottomInset : 21.0;
    final dock = _MobileDock(
      key: const ValueKey('app-mobile-dock'),
      icons: _icons,
      labels: _labels,
      navKeys: _navKeys,
      selectedIndex: _currentIndex,
      onSelected: _onTabSelected,
    );

    // 停靠式底栏（关闭悬浮导航时的回退样式）
    if (!tp.floatingNav) {
      return ColoredBox(
        color: AppSurfaces.chrome(scheme),
        child: SafeArea(
          top: false,
          child: SizedBox(height: 62, child: dock),
        ),
      );
    }

    final radius = BorderRadius.circular(AppRadii.pill);
    final floating = tp.acrylicEffect
        ? AppGlass(
            borderRadius: radius,
            opacity: tp.acrylicOpacity,
            // 内容从 Dock 下方滚过时每帧都会重新模糊，20 在观感与开销间更均衡
            blur: 20,
            child: dock,
          )
        : ClipRRect(
            borderRadius: radius,
            child: ColoredBox(
              color: AppSurfaces.floating(scheme),
              child: dock,
            ),
          );

    return Padding(
      padding: EdgeInsets.fromLTRB(21, 0, 21, bottomMargin),
      // 必须用带 heightFactor 的 Align 让高度收紧到 Dock 本身：
      // Scaffold 给 bottomNavigationBar 的是「宽固定、高 0..整屏」的宽松约束，
      // 普通 Center 会撑满整屏，body 高度变 0（竖屏只剩导航栏）。
      child: Align(
        alignment: Alignment.center,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 398),
          child: SizedBox(
            height: 62,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(
                        theme.brightness == Brightness.dark ? 70 : 18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: floating,
            ),
          ),
        ),
      ),
    );
  }
}

/// 侧栏亚克力底纹：几团彩色光斑被 BackdropFilter 模糊成柔和的毛玻璃色块。
/// 关闭亚克力时不构建，侧栏保持纯色 chrome。
class _SidebarAurora extends StatelessWidget {
  const _SidebarAurora({required this.scheme});

  final ColorScheme scheme;

  Widget _blob(
    double size,
    Color color, {
    double? top,
    double? left,
    double? right,
    double? bottom,
  }) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: scheme.surface)),
          _blob(230, scheme.primary.withAlpha(86), top: -80, left: -80),
          _blob(180, scheme.tertiary.withAlpha(70), top: 170, right: -70),
          _blob(160, scheme.secondary.withAlpha(58), bottom: 150, left: -50),
          _blob(110, scheme.primaryContainer.withAlpha(90),
              bottom: -30, right: 12),
        ],
      ),
    );
  }
}

/// 桌面侧栏通用按钮容器（40 高、圆角 10、悬浮/按下反馈）。
class _SidebarButtonShell extends StatelessWidget {
  const _SidebarButtonShell({
    required this.child,
    required this.onTap,
    required this.tooltip,
    this.background,
  });

  final Widget child;
  final VoidCallback onTap;
  final String tooltip;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background ?? Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 桌面侧栏导航项：FlClash 风格（8% onSurface 选中底 + 3px 主色指示条 + 15pt 标签）。
class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.iconKey,
    required this.label,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final IconData icon;
  final Key iconKey;
  final String label;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final Widget iconWidget = KeyedSubtree(
      key: iconKey,
      child: Icon(
        icon,
        size: 22,
        color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
      ),
    );

    final content = expanded
        ? Row(
            children: [
              const SizedBox(width: 14),
              iconWidget,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          )
        : Center(child: iconWidget);

    return Tooltip(
      message: label,
      child: Material(
        color: selected ? scheme.onSurface.withAlpha(20) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                if (selected)
                  Positioned(
                    left: 0,
                    top: 12,
                    bottom: 12,
                    child: Container(
                      width: 3,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                SizedBox(height: 40, child: content),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 移动端悬浮 Dock（对齐 FlClash NavigationDock：62 高、4 内边距、28 图标、10 标签）。
class _MobileDock extends StatelessWidget {
  const _MobileDock({
    super.key,
    required this.icons,
    required this.labels,
    required this.navKeys,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<IconData> icons;
  final List<String> labels;
  final List<GlobalKey> navKeys;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final lensColor = isDark
        ? AppSurfaces.inset(scheme)
        : AppSurfaces.block(scheme);

    return Padding(
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / icons.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: selectedIndex * itemWidth,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: lensColor,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.shadow.withAlpha(isDark ? 90 : 18),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < icons.length; i++)
                    Expanded(
                      child: _MobileDockItem(
                        icon: icons[i],
                        label: labels[i],
                        iconKey: navKeys[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MobileDockItem extends StatelessWidget {
  const _MobileDockItem({
    required this.icon,
    required this.label,
    required this.iconKey,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final GlobalKey iconKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            KeyedSubtree(
              key: iconKey,
              child: Icon(icon, size: 26, color: color),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.15,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 保留各页状态，切换时整体淡入。
class _FadeIndexedStack extends StatefulWidget {
  const _FadeIndexedStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      // 懒加载：未访问过的主页面先不挂载，访问过后保留状态；
      // 非当前页关闭 Ticker，避免离屏动画/加载圈驱动帧。
      child: AppLazyIndexedStack(
        index: widget.index,
        children: widget.children,
      ),
    );
  }
}

/// 全局滚动行为（三端适配）：
/// - 桌面端允许鼠标 / 触控板 / 手写笔拖拽滚动（默认 Material 不支持鼠标拖拽）
/// - 桌面端滚动条常显（thumbVisibility），移动端保持自动
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  /// 桌面端允许鼠标 / 触控板 / 手写笔拖拽滚动（默认 Material 不支持鼠标拖拽）
  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}
