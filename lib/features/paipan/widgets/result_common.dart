// 排盘结果通用版式组件
//
// 统一六爻 / 梅花 / 八字 / 小六壬 / 大六壬的结果展示语言：
//   · ResultHeader      结果标题行（图标 + 标题 + 右侧信息）
//   · ResultInfoWrap    结果信息标签条（月建/日辰/空亡/方式等）
//   · ResultTag         单个信息标签
//   · ResultActionGrid  2×2 操作区（清空排盘 / 复制结果 / 保存卦例 / 保存图片）
//   · ResultHint        保存引导提示
//
// 所有组件只读主题色板，与六爻结果页（v1.2 起）保持同一视觉样式。

import 'package:flutter/material.dart';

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
    return Container(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: scheme.primary.withAlpha(60)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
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
    this.margin = const EdgeInsets.only(bottom: 10),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      margin: margin,
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary.withAlpha(28)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 5,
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.primary.withAlpha(16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.primary.withAlpha(32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label.isNotEmpty) ...[
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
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
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 40,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          '💡 $text',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: Theme.of(context).colorScheme.onSurfaceVariant.withAlpha(170),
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
      padding: const EdgeInsets.only(top: 2, bottom: 6),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: scheme.primary),
            const SizedBox(width: 5),
          ],
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
