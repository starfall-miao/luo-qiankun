/// 万年历页面
///   - 响应式布局：窄屏竖排 / 宽屏并排
///   - 基于 tyme4dart 的丰富黄历信息
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tyme/tyme.dart' as tyme;

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_ui.dart';
import '../models/calendar_models.dart';
import '../providers/calendar_provider.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).colorScheme.onSurface;

    return ChangeNotifierProvider(
      create: (_) => CalendarProvider(),
      child: Consumer<CalendarProvider>(
        builder: (ctx, cal, _) {
          return AppPage(
            title: '日历',
            actions: [
              AppActionButton(
                icon: Icons.today_rounded,
                tooltip: '回到今天',
                onPressed: () => cal.goToToday(),
              ),
            ],
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                final isWide = constraints.maxWidth >= 600;
                return Column(
                  children: [
                    _buildMonthNav(ctx, cal, p, t),
                    _buildWeekdayHeader(t),
                    Expanded(
                      child: isWide
                          ? _buildWideLayout(ctx, cal, p, t)
                          : _buildNarrowLayout(ctx, cal, p, t),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// 窄屏：网格在上，详情在下
  Widget _buildNarrowLayout(
      BuildContext ctx, CalendarProvider cal, Color p, Color t) {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildMonthGrid(cal, p, t),
          if (cal.selectedDay != null)
            _DayDetailPanel(day: cal.selectedDay!, p: p, t: t),
          // 让出底部悬浮导航高度（extendBody 下内容会延伸到 Dock 下方）
          SizedBox(height: 16 + MediaQuery.paddingOf(ctx).bottom),
        ],
      ),
    );
  }

  /// 宽屏：网格在左，详情在右，详情可滚动
  Widget _buildWideLayout(
      BuildContext ctx, CalendarProvider cal, Color p, Color t) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(ctx).bottom + 8),
            child: _buildMonthGrid(cal, p, t),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 4,
          child: cal.selectedDay != null
              ? SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                      8, 0, 8, MediaQuery.paddingOf(ctx).bottom + 16),
                  child: _DayDetailPanel(
                    day: cal.selectedDay!,
                    p: p,
                    t: t,
                  ),
                )
              : Center(child: Text('选择日期', style: TextStyle(color: t.withAlpha(120)))),
        ),
      ],
    );
  }

  /// 月份导航条
  Widget _buildMonthNav(
      BuildContext ctx, CalendarProvider cal, Color p, Color t) {
    final scheme = Theme.of(ctx).colorScheme;
    Widget arrow(IconData icon, String tip, VoidCallback onTap) {
      return IconButton(
        onPressed: onTap,
        tooltip: tip,
        icon: Icon(icon, size: 22),
        style: IconButton.styleFrom(
          backgroundColor: AppSurfaces.card(scheme),
          foregroundColor: scheme.onSurfaceVariant,
          minimumSize: const Size(40, 40),
          shape: const CircleBorder(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          arrow(Icons.chevron_left_rounded, '上月', cal.goToPrevMonth),
          Expanded(
            child: Center(
              child: Material(
                color: AppSurfaces.card(scheme),
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _showYearMonthPicker(ctx, cal),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${cal.year}年 ${cal.month}月',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: t,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(Icons.arrow_drop_down_rounded, size: 22, color: p),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          arrow(Icons.chevron_right_rounded, '下月', cal.goToNextMonth),
        ],
      ),
    );
  }

  /// 星期表头
  Widget _buildWeekdayHeader(Color t) {
    final scheme = Theme.of(context).colorScheme;
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppSurfaces.card(scheme),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: weekdays.asMap().entries.map((e) {
          final i = e.key;
          final name = e.value;
          final isWeekend = i >= 5;
          return Expanded(
            child: Center(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isWeekend ? Colors.red.withAlpha(220) : t.withAlpha(190),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 月视图网格
  Widget _buildMonthGrid(CalendarProvider cal, Color p, Color t) {
    final days = cal.days;
    final firstW = cal.firstWeekday;

    final cells = <Widget>[];
    for (int i = 0; i < firstW; i++) {
      cells.add(const SizedBox());
    }
    for (final day in days) {
      final isSelected = cal.selectedDay?.gregorianDate == day.gregorianDate;
      cells.add(_DayCell(
        day: day,
        isSelected: isSelected,
        primary: p,
        textColor: t,
        onTap: () => cal.selectDay(day),
      ));
    }
    while (cells.length < 42) {
      cells.add(const SizedBox());
    }

    return GridView.count(
      crossAxisCount: 7,
      childAspectRatio: 0.8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: cells,
    );
  }

  /// 年月选择器
  void _showYearMonthPicker(BuildContext ctx, CalendarProvider cal) {
    int y = cal.year;
    int m = cal.month;

    showDialog(
      context: ctx,
      builder: (context) => AlertDialog(
        title: const Text('选择年月'),
        content: SizedBox(
          width: 280,
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: y,
                  decoration: const InputDecoration(
                    labelText: '年',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: List.generate(201, (i) => DropdownMenuItem(
                    value: 1900 + i,
                    child: Text('${1900 + i}'),
                  )),
                  onChanged: (v) => y = v ?? y,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: m,
                  decoration: const InputDecoration(
                    labelText: '月',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items:
                      List.generate(12, (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text('${i + 1}月'),
                  )),
                  onChanged: (v) => m = v ?? m,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              cal.goToYearMonth(y, m);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 日期格子组件
// ============================================================================

class _DayCell extends StatelessWidget {
  final CalendarDayInfo day;
  final bool isSelected;
  final Color primary;
  final Color textColor;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.isSelected,
    required this.primary,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isWeekend = day.weekday >= 5;
    final isToday = day.isToday;

    final Color dateColor = isSelected
        ? scheme.onPrimary
        : isToday
            ? scheme.primary
            : isWeekend
                ? Colors.red.withAlpha(220)
                : (day.lunarDate.day == 1 ? primary : textColor);
    final Color subColor = isSelected
        ? scheme.onPrimary.withAlpha(220)
        : isToday
            ? scheme.primary.withAlpha(210)
            : textColor.withAlpha(140);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: isSelected
              ? scheme.primary
              : (isToday ? scheme.primaryContainer : null),
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: isToday && !isSelected
              ? Border.all(color: scheme.primary, width: 1.5)
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.gregorianDate.day}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight:
                        (isToday || isSelected) ? FontWeight.w700 : FontWeight.w500,
                    color: dateColor,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  day.lunarDate.dayChinese,
                  style: TextStyle(fontSize: 10, color: subColor),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  day.dayGanZhi,
                  style: TextStyle(
                    fontSize: 9,
                    color: isSelected
                        ? subColor
                        : textColor.withAlpha(105),
                  ),
                ),
                if (day.solarTerm != null)
                  Text(
                    day.solarTerm!,
                    style: TextStyle(
                      fontSize: 8.5,
                      color: isSelected
                          ? scheme.onPrimary
                          : Colors.orange.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 日期详情面板 - 增强黄历信息
// ============================================================================

class _DayDetailPanel extends StatelessWidget {
  final CalendarDayInfo day;
  final Color p;
  final Color t;

  const _DayDetailPanel({
    required this.day,
    required this.p,
    required this.t,
  });

  /// 详情卡片容器
  Widget _card(BuildContext context, String title, Widget child) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppSurfaces.card(scheme),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant.withAlpha(204),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: child,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 获取 Tyme 丰富数据
    final solarDay = tyme.SolarDay.fromYmd(
      day.gregorianDate.year,
      day.gregorianDate.month,
      day.gregorianDate.day,
    );
    final lunarDay = solarDay.getLunarDay();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // === 日期头 ===
        _buildHeader(context, solarDay, lunarDay),
        const SizedBox(height: 12),
        // === 干支 ===
        _card(context, '干支', _buildGanZhi(context)),
        // === 宜/忌 ===
        _buildYiJi(context, lunarDay),
        // === 黄历条目 ===
        _buildHuangLi(context, lunarDay),
        // === 吉时 ===
        _buildJiShi(context, lunarDay),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, tyme.SolarDay solarDay,
      tyme.LunarDay lunarDay) {
    final scheme = Theme.of(context).colorScheme;
    final weekName = CalendarDayInfo.weekdayNames[day.weekday];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppSurfaces.card(scheme),
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Row(
        children: [
          // 日期大号
          Column(
            children: [
              Text(
                '${day.gregorianDate.day}',
                style: TextStyle(
                    fontSize: 42, fontWeight: FontWeight.w700, color: t),
              ),
              Text(
                '${day.gregorianDate.month}月',
                style: TextStyle(fontSize: 15, color: t.withAlpha(160)),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 农历 + 星期
                Text(
                  '${day.lunarDate.monthChinese}${day.lunarDate.dayChinese} 周$weekName',
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600, color: t),
                ),
                const SizedBox(height: 4),
                // 干支 + 生肖
                Text(
                  '${day.yearGanZhi}年 ${day.monthGanZhi}月 ${day.dayGanZhi}日  ·  ${day.zodiac}年',
                  style: TextStyle(fontSize: 15, color: t.withAlpha(200)),
                ),
                const SizedBox(height: 8),
                // 节气 + 第几天
                Row(
                  children: [
                    if (day.solarTerm != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.orange.withAlpha(30),
                          borderRadius: BorderRadius.circular(AppRadii.badge),
                        ),
                        child: Text(day.solarTerm!,
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.orange.shade700,
                                fontWeight: FontWeight.w600)),
                      ),
                    const SizedBox(width: 8),
                    Text('第${day.dayOfYear}天',
                        style:
                            TextStyle(fontSize: 13, color: t.withAlpha(150))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGanZhi(BuildContext context) {
    return Row(
      children: [
        _pillar(context, '年柱', day.yearGanZhi, day.zodiac),
        const SizedBox(width: 8),
        _pillar(context, '月柱', day.monthGanZhi, null),
        const SizedBox(width: 8),
        _pillar(context, '日柱', day.dayGanZhi, null),
      ],
    );
  }

  Widget _pillar(
      BuildContext context, String label, String value, String? sub) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppSurfaces.block(scheme),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Column(
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface)),
            if (sub != null)
              Text(sub,
                  style: TextStyle(
                      fontSize: 13, color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Widget _buildYiJi(BuildContext context, tyme.LunarDay lunarDay) {
    final recommends = lunarDay.getRecommends();
    final avoids = lunarDay.getAvoids();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppSurfaces.card(scheme),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 宜
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(30),
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: const Text('宜',
                    style: TextStyle(
                        color: Colors.red,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  children: [
                    if (recommends.isEmpty)
                      Text('诸事不宜',
                          style: TextStyle(fontSize: 15, color: t.withAlpha(170)))
                    else
                      ...recommends.take(12).map((r) => _tag(r.getName(), Colors.red.shade700)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 忌
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: Text('忌',
                    style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  children: avoids.take(12).map((r) => _tag(r.getName(), Colors.grey.shade600)).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(AppRadii.badge),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 13, color: color)),
    );
  }

  Widget _buildHuangLi(BuildContext context, tyme.LunarDay lunarDay) {
    final duty = lunarDay.getDuty().getName(); // 建除十二值神
    final sixStar = lunarDay.getSixStar().getName(); // 六曜
    final star28 = lunarDay.getTwentyEightStar().getName(); // 二十八宿
    final fetusDay = lunarDay.getFetusDay(); // 胎神

    // 冲煞：日冲
    final dayBranch = lunarDay.getSixtyCycle().getEarthBranch();
    final oppositeBranchIndex = (dayBranch.getIndex() + 6) % 12;
    final oppositeZodiac = tyme.Zodiac(oppositeBranchIndex).getName();

    // 彭祖百忌
    final pengZu = lunarDay.getSixtyCycle().getPengZu().getName();

    // 神煞
    final gods = lunarDay.getGods();

    return _card(context, '黄历', Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoRow('值神', duty, p, t),
        _infoRow('六曜', sixStar, p, t),
        _infoRow('二十八宿', star28, p, t),
        _infoRow('冲煞', '冲$oppositeZodiac(${tyme.EarthBranch(oppositeBranchIndex).getName()})', p, t),
        _infoRow('胎神', fetusDay.getName(), p, t),
        _infoRow('彭祖百忌', pengZu, p, t),
        if (gods.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('吉神宜趋',
                    style: TextStyle(fontSize: 13, color: p, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  children: gods
                      .where((g) => g.getLuck().getIndex() == 0)
                      .take(8)
                      .map((g) => _tag(g.getName(), Colors.green.shade700))
                      .toList(),
                ),
                if (gods.any((g) => g.getLuck().getIndex() != 0)) ...[
                  const SizedBox(height: 4),
                  Text('凶煞宜忌',
                      style: TextStyle(fontSize: 13, color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 4,
                    runSpacing: 2,
                    children: gods
                        .where((g) => g.getLuck().getIndex() != 0)
                        .take(8)
                        .map((g) => _tag(g.getName(), Colors.red.shade700))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
      ],
    ));
  }

  Widget _infoRow(String label, String value, Color p, Color t) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 74,
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, color: p, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(fontSize: 15, color: t)),
          ),
        ],
      ),
    );
  }

  Widget _buildJiShi(BuildContext context, tyme.LunarDay lunarDay) {
    final hours = lunarDay.getHours();
    return _card(context, '吉时', Column(
      children: [
        // 两列网格：每列6行
        ...List.generate(6, (row) {
          final left = hours[row * 2];
          final right = hours[row * 2 + 1];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(child: _hourCell(left)),
                const SizedBox(width: 8),
                Expanded(child: _hourCell(right)),
              ],
            ),
          );
        }),
      ],
    ));
  }

  Widget _hourCell(tyme.LunarHour hour) {
    final sc = hour.getSixtyCycle();
    final recommends = hour.getRecommends();
    final avoids = hour.getAvoids();

    final isGood = recommends.isNotEmpty;
    final isBad = avoids.isNotEmpty && !isGood;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isGood
            ? Colors.green.withAlpha(16)
            : (isBad ? Colors.red.withAlpha(12) : t.withAlpha(8)),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Row(
        children: [
          Text(sc.getName(),
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isGood
                      ? Colors.green.shade700
                      : (isBad ? Colors.red.shade700 : t.withAlpha(160)))),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              isGood ? '吉·宜' : (isBad ? '凶·忌' : '平'),
              style: TextStyle(
                  fontSize: 13,
                  color: isGood
                      ? Colors.green.shade600
                      : (isBad ? Colors.red.shade600 : t.withAlpha(130))),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
