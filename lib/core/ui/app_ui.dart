// 落·乾坤 - 设计系统组件
//
// 对齐 FlClash / prism_ui 的界面语汇：
//   · AppPage：大标题页头 + 安全区，替代传统 AppBar
//   · SectionCard / SettingsGroup / SettingsRow：分组圆角列表
//   · SegmentedPill：胶囊分段控件
//   · AppGlass：毛玻璃悬浮底板
//   · AppActionButton / AppEmptyState：页头动作与空状态
//
// 所有组件只读取主题色板，不硬编码颜色，深浅色与纯黑模式自动适配。

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// 表面层级作用域：卡片 / 控件按 FlClash 的 SurfaceLevel 逐级抬升。
class AppSurfaceScope extends InheritedWidget {
  const AppSurfaceScope({super.key, required this.level, required super.child});

  final AppSurfaceLevel level;

  static AppSurfaceLevel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppSurfaceScope>()?.level ??
      AppSurfaceLevel.page;

  @override
  bool updateShouldNotify(AppSurfaceScope oldWidget) => level != oldWidget.level;
}

/// 页面主体：大标题页头 + 可选分区/顶栏插槽 + 内容。
///
/// 子页面（排盘 / 卦例 / 日历 / 参考 / 百宝箱）使用它统一版式，
/// 页头固定在顶部，内容区自行滚动。
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.actions = const [],
    this.bottom,
    required this.child,
    this.showHeader = true,
    this.floatingActionButton,
    this.maxWidth = 1040,
    this.background,
  });

  final String title;
  final List<Widget> actions;

  /// 页头下方插槽（如参考资料的 TabBar）。
  final Widget? bottom;
  final Widget child;
  final bool showHeader;
  final Widget? floatingActionButton;

  /// 页头最大宽度（桌面端居中）。
  final double maxWidth;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    // 主框架开启 extendBody 后，页面拿到的 padding.bottom 包含悬浮导航高度，
    // 但内层 Scaffold 的 FAB 与悬浮 SnackBar 只按 viewPadding 定位。
    // 把 viewPadding.bottom 抬到与 padding.bottom 一致，二者都会自动避开 Dock。
    final liftedViewPadding = media.padding.bottom > media.viewPadding.bottom
        ? media.viewPadding.copyWith(bottom: media.padding.bottom)
        : media.viewPadding;
    return MediaQuery(
      data: media.copyWith(viewPadding: liftedViewPadding),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: AppSurfaces.page(scheme),
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background ?? AppSurfaces.page(scheme),
        floatingActionButton: floatingActionButton,
        body: AppSurfaceScope(
          level: AppSurfaceLevel.page,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showHeader)
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
                        child: SizedBox(
                          height: 52,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.headlineLarge
                                      ?.copyWith(color: scheme.onSurface),
                                ),
                              ),
                              if (actions.isNotEmpty) ...[
                                // FlClash 风格：多个页头动作共用一个 raised 胶囊底
                                Material(
                                  color: AppSurfaces.card(scheme),
                                  shape: const StadiumBorder(),
                                  clipBehavior: Clip.antiAlias,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: actions,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (bottom != null)
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: bottom!,
                    ),
                  ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// 页头/工具条上的圆形动作按钮（FlClash 的图标按钮样式）。
class AppActionButton extends StatelessWidget {
  const AppActionButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 22,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = SizedBox(
      width: 44,
      height: 44,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Icon(icon, size: size, color: scheme.onSurfaceVariant),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

/// 分组标题（卡片外的说明文字）。
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 22, 6, 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant.withAlpha(204),
              ),
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Text(
                actionLabel!,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 圆角分组卡片：无阴影、无重边框、按表面层级取色。
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.radius = AppRadii.md,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final nextLevel = AppSurfaceScope.of(context).next;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    final content = Padding(padding: padding, child: child);
    return Material(
      color: color ?? nextLevel.colorOf(scheme),
      shape: shape,
      clipBehavior: clipBehavior,
      child: AppSurfaceScope(
        level: nextLevel,
        child: onTap == null
            ? content
            : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// 设置分组（FlClash 风格的分组列表）：内部行由 [SettingsRow] 组成。
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children, this.padding});

  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      radius: AppRadii.group,
      padding: padding ?? EdgeInsets.zero,
      color: AppSurfaces.card(scheme),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 56,
                endIndent: 16,
                color: scheme.outlineVariant.withAlpha(100),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// 分组列表行：左侧圆角图标底座 + 标题/副标题 + 尾部动作或箭头。
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron = true,
    this.padding,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool showChevron;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = destructive ? scheme.error : scheme.onSurface;
    final hasLeading = leading != null || icon != null;
    final hasSubtitle = subtitle != null && subtitle!.isNotEmpty;
    final row = Padding(
      padding: padding ??
          EdgeInsets.symmetric(
            horizontal: 16,
            vertical: hasSubtitle ? 10 : 15.5,
          ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            if (leading != null)
              leading!
            else if (icon != null)
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: destructive
                      ? scheme.error
                      : scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: destructive
                      ? scheme.onError
                      : scheme.onPrimary,
                ),
              ),
            if (hasLeading) const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      color: foreground,
                    ),
                  ),
                  if (hasSubtitle)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        subtitle!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ] else if (onTap != null && showChevron)
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: row,
    );
  }
}

/// 分段控件中的一项。
class AppSegment<T> {
  const AppSegment({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// 胶囊分段控件（FlClash 的 SegmentedControl 简化版）。
///
/// 选中项为浮起的 surface 胶囊，未选中项透明；用于术数切换、主题模式等。
class SegmentedPill<T> extends StatelessWidget {
  const SegmentedPill({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.padding = const EdgeInsets.all(4),
  });

  final List<AppSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final track = scheme.surfaceContainerHigh;
    return Container(
      height: 44,
      padding: padding,
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final segment in segments)
            _Segment(
              segment: segment,
              selected: segment.value == value,
              onTap: () => onChanged(segment.value),
              scheme: scheme,
              textStyle: Theme.of(context).textTheme.labelLarge,
            ),
        ],
      ),
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.selected,
    required this.onTap,
    required this.scheme,
    required this.textStyle,
  });

  final AppSegment<T> segment;
  final bool selected;
  final VoidCallback onTap;
  final ColorScheme scheme;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: scheme.shadow.withAlpha(18),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (segment.icon != null) ...[
              Icon(
                segment.icon,
                size: 16,
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              segment.label,
              style: textStyle?.copyWith(
                fontSize: 15,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 毛玻璃底板（亚克力）：悬浮导航、侧栏与浮层的共用背景。
class AppGlass extends StatelessWidget {
  const AppGlass({
    super.key,
    required this.child,
    this.borderRadius =
        const BorderRadius.all(Radius.circular(AppRadii.pill)),
    this.blur = 26,
    this.opacity = 0.72,
    this.borderColor,
    this.tintColor,
    this.backdrop,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double blur;
  final double opacity;
  final Color? borderColor;

  /// 玻璃底色，默认取主题 surface（浮层/导航用）。
  final Color? tintColor;

  /// 可选的“后方底纹”：会被 [BackdropFilter] 模糊，用于侧栏这类
  /// 背后没有真实页面内容的玻璃面板。
  final Widget? backdrop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final alpha = (opacity * 255).round().clamp(0, 255).toInt();
    final glass = BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: (tintColor ?? scheme.surface).withAlpha(alpha),
          borderRadius: borderRadius,
          border: Border.all(
            color: (borderColor ?? scheme.outlineVariant).withAlpha(110),
            width: 0.8,
          ),
        ),
        child: child,
      ),
    );
    if (backdrop == null) {
      return ClipRRect(borderRadius: borderRadius, child: glass);
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: backdrop!),
          glass,
        ],
      ),
    );
  }
}

/// 懒加载版 IndexedStack：未访问过的页面先不挂载，访问过后保留状态。
/// 非当前页关闭 Ticker，避免离屏动画/加载圈持续驱动帧。
class AppLazyIndexedStack extends StatefulWidget {
  const AppLazyIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<AppLazyIndexedStack> createState() => _AppLazyIndexedStackState();
}

class _AppLazyIndexedStackState extends State<AppLazyIndexedStack> {
  late final Set<int> _mounted;

  @override
  void initState() {
    super.initState();
    _mounted = <int>{widget.index};
  }

  @override
  void didUpdateWidget(covariant AppLazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _mounted.add(widget.index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          TickerMode(
            enabled: i == widget.index,
            child: _mounted.contains(i)
                ? widget.children[i]
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// 空状态：圆形图标底座 + 标题 + 说明 + 可选动作。
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 小号状态胶囊（标签 / 计数 / 状态指示）。
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.foregroundColor,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = foregroundColor ?? scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color ?? scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadii.badge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
