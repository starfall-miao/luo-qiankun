// 梅花易数结果通用组件（排盘页与卦例详情共用）
//
// 之前排盘页与卦例详情各有一套「梅花结果」实现，样式与信息都不一致；
// 这里统一为：
//   · MeihuaAnnotationView  卦象标注（上下卦五行 / 动爻 / 体用归属）
//   · MeihuaTiYongView      体用生克（本卦 + 变卦）

import 'package:flutter/material.dart';

import '../engines/meihua_engine.dart';
import '../models/paipan_result.dart';

/// 梅花卦象标注：上/下卦五行、动爻、体用归属、三卦定位。
class MeihuaAnnotationView extends StatelessWidget {
  const MeihuaAnnotationView({super.key, required this.result});

  final PaipanResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final ben = MeihuaEngine.trigramInfo(result.benGua);
    final mv = MeihuaEngine.movingYaoInfo(result.benGua);
    const posCN = ['初', '二', '三', '四', '五', '上'];

    String? tiSide;
    String? yongSide;
    String tiDesc = '';
    String yongDesc = '';
    if (mv != null) {
      tiSide = mv.inUpper ? '下卦' : '上卦';
      yongSide = mv.inUpper ? '上卦' : '下卦';
      tiDesc = mv.inUpper
          ? '${ben.lowerName}（${ben.lowerWx}）'
          : '${ben.upperName}（${ben.upperWx}）';
      yongDesc = mv.inUpper
          ? '${ben.upperName}（${ben.upperWx}）'
          : '${ben.lowerName}（${ben.lowerWx}）';
    }

    final green = isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
    final red = isDark ? const Color(0xFFEF9A9A) : const Color(0xFFB71C1C);

    Widget row(String label, String value, {Color? color}) => Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 68,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: color ?? scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        );

    final huInfo = result.huGua == null
        ? null
        : MeihuaEngine.trigramInfo(result.huGua!);
    final bianInfo = result.bianGua == null
        ? null
        : MeihuaEngine.trigramInfo(result.bianGua!);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withAlpha(120)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.label_outline, size: 14, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                '卦象标注',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          row('本卦',
              '上卦 ${ben.upperName}（${ben.upperWx}）　下卦 ${ben.lowerName}（${ben.lowerWx}）'),
          if (mv != null)
            row('动爻',
                '${posCN[mv.index]}爻（${mv.inUpper ? '上' : '下'}卦）→ 该卦为用、另一卦为体',
                color: scheme.primary)
          else
            row('动爻', '无动爻（静卦），不分体用'),
          if (mv != null) ...[
            row('体（自身）', '$tiSide $tiDesc', color: green),
            row('用（所测）', '$yongSide $yongDesc［动］', color: red),
          ],
          if (huInfo != null)
            row('互卦（过程）',
                '上${huInfo.upperName}（${huInfo.upperWx}）　下${huInfo.lowerName}（${huInfo.lowerWx}）'),
          if (bianInfo != null)
            row('变卦（结局）',
                '上${bianInfo.upperName}（${bianInfo.upperWx}）　下${bianInfo.lowerName}（${bianInfo.lowerWx}）'),
        ],
      ),
    );
  }
}

/// 梅花体用生克卡片（本卦体用 + 变卦体用结局）。
class MeihuaTiYongView extends StatelessWidget {
  const MeihuaTiYongView({super.key, required this.result});

  final PaipanResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final desc = MeihuaEngine.getTiYong(result);

    Color accent;
    IconData icon;
    String relationLabel;
    if (desc.contains('比和')) {
      accent = isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
      icon = Icons.check_circle_outline;
      relationLabel = '体用比和 · 顺遂';
    } else if (desc.contains('用生体') || desc.contains('进益')) {
      accent = isDark ? const Color(0xFF81C784) : const Color(0xFF2E7D32);
      icon = Icons.trending_up;
      relationLabel = '用生体 · 进益之喜';
    } else if (desc.contains('用克体') || desc.contains('凶险')) {
      accent = isDark ? const Color(0xFFEF9A9A) : const Color(0xFFD32F2F);
      icon = Icons.warning_amber_outlined;
      relationLabel = '用克体 · 凶险多阻';
    } else if (desc.contains('体克用')) {
      accent = isDark ? const Color(0xFFFFB74D) : const Color(0xFFEF6C00);
      icon = Icons.auto_fix_high;
      relationLabel = '体克用 · 费力可成';
    } else if (desc.contains('体生用')) {
      accent = isDark ? const Color(0xFF90CAF9) : const Color(0xFF1565C0);
      icon = Icons.call_made;
      relationLabel = '体生用 · 有耗损';
    } else {
      accent = scheme.onSurfaceVariant;
      icon = Icons.info_outline;
      relationLabel = desc;
    }

    String tiPart = '';
    String yongPart = '';
    final tiMatch = RegExp(r'体卦：(.+?)[）)]').firstMatch(desc);
    final yongMatch = RegExp(r'用卦：(.+?)[—]').firstMatch(desc);
    if (tiMatch != null) tiPart = tiMatch.group(1) ?? '';
    if (yongMatch != null) yongPart = yongMatch.group(1) ?? '';
    if (tiPart.isEmpty && desc.contains('体卦：')) {
      tiPart = desc.split('体卦：')[1].split(' ')[0];
    }
    if (yongPart.isEmpty && desc.contains('用卦：')) {
      yongPart = desc.split('用卦：')[1].split(' —')[0];
    }
    final hasLabels = tiPart.isNotEmpty || yongPart.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withAlpha(isDark ? 26 : 16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withAlpha(90), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 8),
              Text(
                '体用生克',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasLabels)
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 6, horizontal: 10),
                    decoration: BoxDecoration(
                      color: accent.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tiPart,
                      style: TextStyle(
                        fontSize: 15,
                        color: accent,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.swap_horiz,
                      color: accent.withAlpha(140), size: 18),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 6, horizontal: 10),
                    decoration: BoxDecoration(
                      color: accent.withAlpha(20),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      yongPart,
                      style: TextStyle(
                        fontSize: 15,
                        color: accent,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          if (hasLabels) const SizedBox(height: 10),
          Center(
            child: Text(
              relationLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
          if (result.bianGua != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: accent.withAlpha(14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                MeihuaEngine.getBianTiYong(result),
                style: TextStyle(fontSize: 15, height: 1.5, color: accent),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
