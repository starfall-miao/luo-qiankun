// 排盘结果通用版式组件
//
// 统一六爻 / 梅花 / 八字 / 小六壬 / 大六壬的结果展示语言：
//   · ResultHeader      结果标题行（图标 + 标题 + 右侧信息）
//   · ResultInfoWrap    结果信息标签条（月建/日辰/空亡/方式等）
//   · ResultTag         单个信息标签
//   · ResultActionGrid  2×2 操作区（清空排盘 / 复制结果 / 保存卦例 / 保存图片）
//   · ResultHint        保存引导提示
//   · ResultSectionTitle 结果页小节标题（旧样式）
//   · ResultSection     平铺小节（标题行 + 内容 + 细分隔线）
//   · ResultKvRow       平铺键值行（定宽标签 + 自动换行的值）
//
// 所有组件只读主题色板，与六爻结果页（v1.2 起）保持同一视觉样式。

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// 结果标题行：左侧圆角图标底座 + 标题，右侧可放时间/状态。
class ResultHeader extends StatelessWidget {
  const ResultHeader({
    super.key,
    required this.title,
    this.icon = Icons.auto_awesome,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(AppRadii.badge),
            ),
            child: Icon(icon, size: 18, color: scheme.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// 信息标签条：主色浅底 + Wrap 自动换行，长内容不溢出。
class ResultInfoWrap extends StatelessWidget {
  const ResultInfoWrap({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.only(bottom: 12),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      margin: margin,
      decoration: BoxDecoration(
        color: AppSurfaces.inset(scheme),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: children,
      ),
    );
  }
}

/// 单个信息标签：`标签 值`，标签用主色，值用正文色。
class ResultTag extends StatelessWidget {
  const ResultTag({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(16),
        borderRadius: BorderRadius.circular(AppRadii.badge),
        border: Border.all(color: scheme.primary.withAlpha(32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label.isNotEmpty) ...[
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              height: 1.25,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// 结果操作区：2×2 按钮网格（与六爻一致）。
class ResultActionGrid extends StatelessWidget {
  const ResultActionGrid({
    super.key,
    required this.onClear,
    required this.onCopy,
    required this.onSaveCase,
    required this.onSaveImage,
    this.savingImage = false,
  });

  final VoidCallback? onClear;
  final VoidCallback? onCopy;
  final VoidCallback? onSaveCase;
  final VoidCallback? onSaveImage;
  final bool savingImage;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _ResultActionButton(
                icon: Icons.refresh_rounded,
                label: '清空排盘',
                onPressed: onClear,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ResultActionButton(
                icon: Icons.copy_outlined,
                label: '复制结果',
                onPressed: onCopy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ResultActionButton(
                icon: Icons.bookmark_add_outlined,
                label: '保存卦例',
                onPressed: onSaveCase,
                filled: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ResultActionButton(
                icon: Icons.image_outlined,
                label: savingImage ? '生成中…' : '保存图片',
                onPressed: savingImage ? null : onSaveImage,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ResultActionButton extends StatelessWidget {
  const _ResultActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = filled ? scheme.onPrimary : scheme.onSurface;
    return SizedBox(
      height: 44,
      child: Material(
        color: filled ? scheme.primary : AppSurfaces.card(scheme),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Opacity(
            opacity: onPressed == null ? 0.45 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 保存引导提示（结果页底部）。
class ResultHint extends StatelessWidget {
  const ResultHint({super.key, this.text = '保存为卦例后可在详情页使用 AI 解卦与人工断语'});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(
          '💡 $text',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: Theme.of(context).colorScheme.onSurfaceVariant.withAlpha(180),
          ),
        ),
      ),
    );
  }
}

/// 结果页内的小节标题（比页面 SectionHeader 更紧凑）。
class ResultSectionTitle extends StatelessWidget {
  const ResultSectionTitle({super.key, required this.title, this.icon});

  final String title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: scheme.primary),
            const SizedBox(width: 6),
          ],
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// 平铺小节：标题行（可选图标 / 说明 / 右侧控件）+ 内容 + 细分隔线。
///
/// 与六爻结果一致：小节直接排在页面背景上，不用圆角卡片包裹；
/// 小节之间用 1px 细分隔线分段。subtitle 过长时自动换行/省略，不撑破标题行。
class ResultSection extends StatelessWidget {
  const ResultSection({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    required this.child,
    this.showDivider = true,
    this.padding = const EdgeInsets.only(top: 14),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final bool showDivider;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon!, size: 17, color: scheme.primary),
                const SizedBox(width: 6),
              ],
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant.withAlpha(160),
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        child,
        if (showDivider)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Divider(
              height: 1,
              thickness: 1,
              color: scheme.outlineVariant.withAlpha(70),
            ),
          ),
      ],
    );
  }
}

/// 平铺键值行：左侧定宽标签 + 右侧自动换行的值（上下留 3px 呼吸间距）。
class ResultKvRow extends StatelessWidget {
  const ResultKvRow({
    super.key,
    required this.label,
    required this.value,
    this.labelWidth = 64,
    this.valueStyle,
  });

  final String label;
  final String value;
  final double labelWidth;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant.withAlpha(180),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: scheme.onSurface.withAlpha(230),
              ).merge(valueStyle),
            ),
          ),
        ],
      ),
    );
  }
}
