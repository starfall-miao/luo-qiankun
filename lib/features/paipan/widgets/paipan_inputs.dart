// 排盘输入区统一控件
//
// 六爻 / 梅花 / 八字 / 小六壬 / 大六壬 共用：
//   · PaipanDateField        日期选择框（可带「现在」快捷按钮）
//   · PaipanOptionChips      胶囊选项（单行/多行 Wrap）
//   · PaipanHourChips        十二时辰选择（子 23-01 … 亥 21-23）
//   · PaipanTimeOfDayField   精确时刻选择（八字「精确时刻」模式）
//   · PaipanSubmitButton     统一提交按钮（ElevatedButton，文案「排盘」）
//
// 所有颜色只读主题色板（colorScheme / AppSurfaces / AppRadii），
// 与输入区 Card、结果页平铺小节保持同一视觉语言。

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../calendar/views/calendar_picker_dialog.dart';

/// 统一日期选择框。
///
/// 未选日期（[date] 为 null）时显示 [hint]；点击弹出 [CalendarPickerDialog]，
/// 选中后保留原时间的时/分（[date] 为空时取当前时刻）。
/// [onNow] 非空时右侧显示「现在」图标按钮，由调用方决定填什么时间。
class PaipanDateField extends StatelessWidget {
  const PaipanDateField({
    super.key,
    required this.date,
    required this.onChanged,
    this.hint = '请选择日期',
    this.onNow,
    this.nowTooltip = '使用当前时间',
  });

  /// 当前选中的日期；null 时显示 [hint]。
  final DateTime? date;

  /// 选择日期后的回调（已保留原时/分）。
  final ValueChanged<DateTime> onChanged;

  /// 未选日期时的占位文案。
  final String hint;

  /// 非空则在右侧显示「现在」快捷按钮。
  final VoidCallback? onNow;

  /// 「现在」按钮的 Tooltip 文案。
  final String nowTooltip;

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDialog<DateTime>(
      context: context,
      useSafeArea: true,
      builder: (_) => const CalendarPickerDialog(),
    );
    if (picked == null || !context.mounted) return;
    final base = date ?? DateTime.now();
    onChanged(DateTime(
      picked.year,
      picked.month,
      picked.day,
      base.hour,
      base.minute,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final field = Material(
      color: AppSurfaces.inset(scheme),
      borderRadius: BorderRadius.circular(AppRadii.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _pickDate(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  date == null
                      ? hint
                      : '${date!.year}年${date!.month}月${date!.day}日',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    color: date == null ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
              ),
              Icon(Icons.expand_more_rounded, size: 20, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );

    if (onNow == null) return field;
    return Row(
      children: [
        Expanded(child: field),
        const SizedBox(width: 8),
        Tooltip(
          message: nowTooltip,
          child: Material(
            color: scheme.primary.withAlpha(15),
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onNow,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.my_location_rounded, size: 18, color: scheme.primary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 统一胶囊选项：一行可换行的 ChoiceChip 组。
///
/// [selectedIndex] 不在 [options] 范围内时视为无选中项。
class PaipanOptionChips extends StatelessWidget {
  const PaipanOptionChips({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.label,
    this.runSpacing = 4,
    this.spacing = 4,
    this.fontSize = 12,
  });

  /// 选项文案。
  final List<String> options;

  /// 当前选中项下标；越界 / 负数表示无选中。
  final int selectedIndex;

  /// 选中项变化回调。
  final ValueChanged<int> onChanged;

  /// 非空则在选项上方显示小标签。
  final String? label;

  /// Wrap 行间距。
  final double runSpacing;

  /// Wrap 列间距。
  final double spacing;

  /// 选项文字大小。
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
        ],
        Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: List.generate(options.length, (i) {
            final selected = i == selectedIndex;
            return ChoiceChip(
              label: Text(
                options[i],
                style: TextStyle(
                  fontSize: fontSize,
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                ),
              ),
              selected: selected,
              onSelected: (_) => onChanged(i),
              selectedColor: scheme.primary,
              backgroundColor: AppSurfaces.inset(scheme),
              side: BorderSide.none,
              shape: const StadiumBorder(),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              showCheckmark: false,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            );
          }),
        ),
      ],
    );
  }
}

/// 统一十二时辰选择：以「子 23-01」的紧凑格式展示。
class PaipanHourChips extends StatelessWidget {
  const PaipanHourChips({
    super.key,
    required this.hourIndex,
    required this.onChanged,
    this.label = '时辰',
    this.fontSize = 12,
  });

  /// 当前时辰下标（0=子 … 11=亥）。
  final int hourIndex;

  /// 选中时辰变化回调。
  final ValueChanged<int> onChanged;

  /// 上方小标签；传 null 可隐藏。
  final String? label;

  /// 选项文字大小。
  final double fontSize;

  static const List<String> hourNames = [
    '子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥',
  ];

  static const List<String> hourRanges = [
    '23-01', '01-03', '03-05', '05-07', '07-09', '09-11',
    '11-13', '13-15', '15-17', '17-19', '19-21', '21-23',
  ];

  @override
  Widget build(BuildContext context) {
    return PaipanOptionChips(
      label: label,
      options: [
        for (var i = 0; i < hourNames.length; i++) '${hourNames[i]} ${hourRanges[i]}',
      ],
      selectedIndex: hourIndex,
      onChanged: onChanged,
      fontSize: fontSize,
    );
  }
}

/// 统一精确时刻选择（八字「精确时刻」模式）。
///
/// 未选时显示「请选择时刻」；点击弹出 [showTimePicker]。
class PaipanTimeOfDayField extends StatelessWidget {
  const PaipanTimeOfDayField({
    super.key,
    required this.time,
    required this.onChanged,
    this.label = '出生时刻',
  });

  /// 当前时刻；null 时显示占位文案。
  final TimeOfDay? time;

  /// 选择后的回调。
  final ValueChanged<TimeOfDay> onChanged;

  /// 上方小标签；传 null 可隐藏。
  final String? label;

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: time ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (picked == null || !context.mounted) return;
    onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final field = Material(
      color: AppSurfaces.inset(scheme),
      borderRadius: BorderRadius.circular(AppRadii.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _pickTime(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.schedule_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  time == null
                      ? '请选择时刻'
                      : '${time!.hour.toString().padLeft(2, '0')}:'
                          '${time!.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 15,
                    color: time == null ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
              ),
              Icon(Icons.expand_more_rounded, size: 20, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );

    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label!,
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 6),
        field,
      ],
    );
  }
}

/// 统一提交按钮：ElevatedButton，loading 时禁用并显示进度圈。
///
/// 不覆盖按钮 shape / 颜色，沿用主题的胶囊按钮样式。
class PaipanSubmitButton extends StatelessWidget {
  const PaipanSubmitButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.label = '排盘',
  });

  /// 点击回调；为 null 时禁用。
  final VoidCallback? onPressed;

  /// 是否正在排盘。
  final bool loading;

  /// 按钮文案。
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: loading ? null : onPressed,
        icon: loading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onPrimary,
                ),
              )
            : const Icon(Icons.auto_awesome, size: 18),
        label: Text(
          loading ? '排盘中…' : label,
          style: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }
}
