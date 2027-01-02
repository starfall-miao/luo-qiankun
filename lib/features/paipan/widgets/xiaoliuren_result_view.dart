// 小六壬结果视图（排盘页与卦例详情共用）
//
// 只渲染结果内容：最终落位、三盘掌诀、象义、断语、六掌诀位置。
// 标题由调用方用 ResultHeader 提供；视图内部是平铺小节（标题 + 内容 + 分隔线），
// 不使用卡片/圆角背景，与六爻结果风格一致。
// 点击任意位置或单个掌诀可打开掌诀详情弹窗。

import 'package:flutter/material.dart';

import '../engines/xiaoliuren_engine.dart';
import 'result_common.dart';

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
                              fontSize: 32,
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
                                fontSize: 13,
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
                        fontSize: 12,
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
          const SizedBox(height: 8),

          // ── 月 / 日 / 时三盘：平铺三列，列间细竖线 ──
          Row(
            children: [
              _palmColumn(context, '月', result.monthPalm),
              Container(
                width: 1,
                height: 34,
                color: scheme.outlineVariant.withAlpha(70),
              ),
              _palmColumn(context, '日', result.dayPalm),
              Container(
                width: 1,
                height: 34,
                color: scheme.outlineVariant.withAlpha(70),
              ),
              _palmColumn(context, '时', palm),
            ],
          ),

          // ── 象义 ──
          ResultSection(
            title: '象义',
            child: Text(
              palm.meaning,
              style: TextStyle(
                fontSize: 15,
                height: 1.65,
                color: scheme.onSurface,
              ),
            ),
          ),

          // ── 断语 ──
          ResultSection(
            title: '断语',
            child: Text(
              palm.advice,
              style: TextStyle(
                fontSize: 15,
                height: 1.65,
                color: scheme.onSurface,
              ),
            ),
          ),

          // ── 六掌诀位置 ──
          ResultSection(
            title: '六掌诀位置',
            subtitle: '自大安顺时针起课：月 → 日 → 时，最终落"终"',
            showDivider: false,
            child: _palmRing(context),
          ),
        ],
      ),
    );
  }

  /// 三盘单列（月/日/时）：无背景、无圆角、无边框，点击可看该掌诀详情。
  Widget _palmColumn(BuildContext context, String label, XiaoLiuRenName n) {
    final scheme = Theme.of(context).colorScheme;
    final color = palmColor(n.goodBad);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showPalmDetail(context, n),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    n.goodBad,
                    style: TextStyle(
                      fontSize: 11.5,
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

  /// 六掌诀环：平铺六列（列间细竖线），当前落位用吉凶色 + 加粗 + 底部强调线。
  /// 标注月/日/终落点（同落一宫时合并不覆盖）。
  Widget _palmRing(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resultIdx = result.resultPos;
    final marks = <int, List<String>>{};
    marks.putIfAbsent(result.monthPos, () => []).add('月');
    marks.putIfAbsent(result.dayPos, () => []).add('日');
    marks.putIfAbsent(result.resultPos, () => []).add('终');

    final children = <Widget>[];
    for (var i = 0; i < 6; i++) {
      if (i > 0) {
        children.add(Container(
          width: 1,
          height: 30,
          color: scheme.outlineVariant.withAlpha(70),
        ));
      }
      final palm = xiaoliurenPalms[i];
      final isResult = i == resultIdx;
      final color = palmColor(palm.goodBad);
      children.add(
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _showPalmDetail(context, palm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
              child: Column(
                children: [
                  Text(
                    palm.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isResult ? FontWeight.w700 : FontWeight.w500,
                      color: isResult
                          ? color
                          : scheme.onSurfaceVariant.withAlpha(190),
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 16,
                    child: Center(
                      child: marks.containsKey(i)
                          ? Text(
                              marks[i]!.join('/'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isResult ? color : scheme.primary,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // 当前落位底部 2px 强调线；非当前落位用透明色占位，保证各列底部对齐
                  Container(
                    width: 18,
                    height: 2,
                    color: isResult ? color : color.withAlpha(0),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Row(children: children);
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
                      fontSize: 13,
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
                    fontSize: 15,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '象义',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  palm.meaning,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.65,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '断语',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  palm.advice,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.65,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '起课：农历${result.month}月${result.day}日 $hourName时 · ${result.method}',
                  style: TextStyle(
                    fontSize: 13,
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
