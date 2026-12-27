// 小六壬结果视图（排盘页与卦例详情共用）
//
// 只渲染结果内容：最终落位、三盘掌诀、象义、断语、六掌诀位置。
// 标题由调用方用 ResultHeader 提供，外层 Card 也由调用方决定。
// 点击任意位置或单个掌诀可打开掌诀详情弹窗。

import 'package:flutter/material.dart';

import '../engines/xiaoliuren_engine.dart';

class XiaoLiuRenResultView extends StatelessWidget {
  const XiaoLiuRenResultView({super.key, required this.result});

  final XiaoLiuRenResult result;

  static const _hourNames = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];

  /// 吉/凶/平 的语义色（不随主题改变）
  static Color palmColor(String goodBad) {
    if (goodBad == '吉') return const Color(0xFF2E7D32);
    if (goodBad == '凶') return const Color(0xFFC62828);
    return const Color(0xFFEF6C00);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palm = result.resultPalm;
    final color = palmColor(palm.goodBad);
    final hourName = _hourNames[result.hour >= 0 && result.hour < 12 ? result.hour : 0];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showPalmDetail(context, palm),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 最终落位 ──
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '最终落位',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          palm.name,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            height: 1.05,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withAlpha(24),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: color.withAlpha(70)),
                          ),
                          child: Text(
                            palm.goodBad,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 点击提示（整块内容可点开详情）
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app_outlined,
                      size: 13, color: scheme.onSurfaceVariant.withAlpha(150)),
                  const SizedBox(width: 3),
                  Text(
                    '掌诀详解',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: scheme.onSurfaceVariant.withAlpha(150),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '农历${result.month}月${result.day}日 ${hourName}时 · ${result.method}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),

        // ── 月 / 日 / 时三盘 ──
        Row(
          children: [
            _miniPalm(context, '月', result.monthPalm),
            const SizedBox(width: 6),
            _miniPalm(context, '日', result.dayPalm),
            const SizedBox(width: 6),
            _miniPalm(context, '时', palm),
          ],
        ),
        const SizedBox(height: 12),

        // ── 象义 ──
        _infoBlock(
          context,
          title: '象义',
          text: palm.meaning,
          background: color.withAlpha(14),
          border: color.withAlpha(45),
        ),
        const SizedBox(height: 10),

        // ── 断语 ──
        _infoBlock(
          context,
          title: '断语',
          text: palm.advice,
          background: scheme.surfaceContainerHighest,
          border: scheme.outlineVariant.withAlpha(80),
        ),
        const SizedBox(height: 14),

        // ── 六掌诀位置 ──
        _palmRing(context),
      ],
      ),
    );
  }

  Widget _infoBlock(
    BuildContext context, {
    required String title,
    required String text,
    required Color background,
    required Color border,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              height: 1.65,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPalm(BuildContext context, String label, XiaoLiuRenName n) {
    final scheme = Theme.of(context).colorScheme;
    final color = palmColor(n.goodBad);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showPalmDetail(context, n),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant.withAlpha(80)),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant.withAlpha(160),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      n.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    n.goodBad,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: color.withAlpha(190),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 六掌诀环：当前落位高亮，标注月/日/时落点（同落一宫时合并不覆盖）。
  Widget _palmRing(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resultIdx = result.resultPos;
    final marks = <int, List<String>>{};
    marks.putIfAbsent(result.monthPos, () => []).add('月');
    marks.putIfAbsent(result.dayPos, () => []).add('日');
    marks.putIfAbsent(result.resultPos, () => []).add('终');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '六掌诀位置',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(6, (i) {
            final palm = xiaoliurenPalms[i];
            final isResult = i == resultIdx;
            final color = palmColor(palm.goodBad);
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showPalmDetail(context, palm),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                  decoration: BoxDecoration(
                    color: isResult
                        ? color.withAlpha(32)
                        : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isResult
                          ? color
                          : scheme.outlineVariant.withAlpha(80),
                      width: isResult ? 1.6 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        palm.name,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              isResult ? FontWeight.w700 : FontWeight.w500,
                          color: isResult
                              ? color
                              : scheme.onSurfaceVariant.withAlpha(190),
                        ),
                      ),
                      if (marks.containsKey(i))
                        Text(
                          marks[i]!.join('/'),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isResult ? color : scheme.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 5),
        Text(
          '自大安顺时针起课：月 → 日 → 时，最终落"终"',
          style: TextStyle(
            fontSize: 10,
            color: scheme.onSurfaceVariant.withAlpha(140),
          ),
        ),
      ],
    );
  }

  /// 掌诀详情弹窗（单个掌诀也可点开）。
  void _showPalmDetail(BuildContext context, XiaoLiuRenName palm) {
    final color = palmColor(palm.goodBad);
    final isCurrent = palm.index == result.resultPalm.index;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final hourName =
            _hourNames[result.hour >= 0 && result.hour < 12 ? result.hour : 0];
        return AlertDialog(
          title: Row(
            children: [
              Expanded(
                child: Text(
                  '${palm.name}（${palm.goodBad}）',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
              ),
              if (isCurrent)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withAlpha(24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '本次落位',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '五行：${palm.element}'
                  '${palm.direction.isNotEmpty ? ' · 方位：${palm.direction}' : ''}',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '象义',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  palm.meaning,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.65,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '断语',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  palm.advice,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.65,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '起课：农历${result.month}月${result.day}日 $hourName时 · ${result.method}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant.withAlpha(160),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('关闭'),
            ),
          ],
        );
      },
    );
  }
}
