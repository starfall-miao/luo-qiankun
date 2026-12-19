import 'dart:math';

import 'package:tyme/tyme.dart' as tyme;

// 小六壬排盘引擎
// 纯 Dart 实现，离线运行
//
// 小六壬：以月、日、时（或三个数字）起课，
// 在"大安→留连→速喜→赤口→小吉→空亡"六个掌诀中顺数定位，
// 以最终落位掌诀断吉凶。

/// 六掌诀定义
class XiaoLiuRenName {
  final int index;      // 0-5
  final String name;    // 名称
  final String element; // 五行
  final String goodBad; // 吉/凶/平
  final String meaning; // 象义
  final String direction; // 所属方位
  final String advice;   // 断语/建议
  const XiaoLiuRenName(
      this.index, this.name, this.element, this.goodBad, this.meaning,
      {this.direction = '', this.advice = ''});
}

/// 六个掌诀（从大安起顺数）
const xiaoliurenPalms = [
  XiaoLiuRenName(0, '大安', '木', '吉',
      '身不动时，属木青龙，谋事主一、五、七。有身安、平安之意。',
      direction: '东方',
      advice: '身安事顺，求谋皆宜；出行平安，失物东方可见；病轻可愈，诉讼可解。宜静不宜动，诸事平稳。'),
  XiaoLiuRenName(1, '留连', '水', '凶',
      '卒未归时，属水玄武，谋事主二、八、十。有拖延、滞留之意。',
      direction: '南方',
      advice: '事有拖延，谋事难成；出行不吉，失物南方寻；病主拖延，婚姻迟滞。凡事反复，急求不得，宜耐心等待。'),
  XiaoLiuRenName(2, '速喜', '火', '吉',
      '人便至时，属火朱雀，谋事主三、六、九。有迅速、喜事之意。',
      direction: '南方',
      advice: '喜事将至，谋事速成；出行顺利，失物南方速寻；病可速愈，诉讼有理。凡事迅速，宜趁热打铁。'),
  XiaoLiuRenName(3, '赤口', '金', '凶',
      '官事凶时，属金白虎，谋事主四、七、十。有口舌、是非之意。',
      direction: '西方',
      advice: '口舌是非，官讼不利；出行有惊，失物西方寻；病主凶险，注意刀伤口舌。凡事谨慎，防小人，忌争强。'),
  XiaoLiuRenName(4, '小吉', '木', '吉',
      '人来喜时，属木六合，谋事主一、五、七。有和合、顺利之意。',
      direction: '东南方',
      advice: '和合顺遂，谋事有成；行人将至，失物东南寻；病可速愈，婚姻和合。凡事皆吉，贵人相助。'),
  XiaoLiuRenName(5, '空亡', '土', '凶',
      '音信稀时，属土勾陈，谋事主三、六、九。有落空、无结果之意。',
      direction: '西北方',
      advice: '谋事落空，所求无果；行人未至，失物难寻；病恐难愈，诉讼多虚。凡事空耗，不宜强求，转圜再议。'),
];

/// 小六壬排盘结果
class XiaoLiuRenResult {
  final int month;       // 起课月（1-12）
  final int day;         // 起课日（1-30）
  final int hour;        // 起课时辰（0-11，0=子时）
  final int monthPos;    // 月落位掌诀索引
  final int dayPos;      // 日落位掌诀索引
  final int resultPos;   // 最终落位掌诀索引
  final String method;   // 起课方式：月日时 / 随机 / 数字

  XiaoLiuRenResult({
    required this.month,
    required this.day,
    required this.hour,
    required this.monthPos,
    required this.dayPos,
    required this.resultPos,
    required this.method,
  });

  XiaoLiuRenName get resultPalm => xiaoliurenPalms[resultPos];
  XiaoLiuRenName get monthPalm => xiaoliurenPalms[monthPos];
  XiaoLiuRenName get dayPalm => xiaoliurenPalms[dayPos];

  Map<String, dynamic> toJson() => {
        'month': month,
        'day': day,
        'hour': hour,
        'monthPos': monthPos,
        'dayPos': dayPos,
        'resultPos': resultPos,
        'method': method,
      };

  factory XiaoLiuRenResult.fromJson(Map<String, dynamic> j) =>
      XiaoLiuRenResult(
        month: j['month'] as int,
        day: j['day'] as int,
        hour: j['hour'] as int,
        monthPos: j['monthPos'] as int,
        dayPos: j['dayPos'] as int,
        resultPos: j['resultPos'] as int,
        method: j['method'] as String? ?? '数字',
      );
}

/// 小六壬引擎
class XiaoLiuRenEngine {
  /// 从月日时起课（月1-12、日1-30、时辰0-11，0=子时）
  static XiaoLiuRenResult byMonthDayHour(
      int month, int day, int hour) {
    // 正月起大安(0)，顺数至月（负数安全：0 月/0 日不再产生负索引越界）
    final monthPos = ((month - 1) % 6 + 6) % 6;
    // 月上起日：从月落位开始，顺数 day-1 位
    final dayPos = (monthPos + ((day - 1) % 6 + 6) % 6) % 6;
    // 日上起时：从日落位开始，顺数 hour 位（子时=0）
    final resultPos = (dayPos + (hour % 6 + 6) % 6) % 6;
    return XiaoLiuRenResult(
      month: month,
      day: day,
      hour: hour,
      monthPos: monthPos,
      dayPos: dayPos,
      resultPos: resultPos,
      method: '月日时',
    );
  }

  /// 按公历日期起课（内部自动换算为农历月日）。
  /// 小六壬以农历月日起课（正月起大安），闰月按本月计。
  static XiaoLiuRenResult byDateTime(DateTime date, int hour) {
    var month = date.month;
    var day = date.day;
    try {
      final solar = tyme.SolarDay.fromYmd(date.year, date.month, date.day);
      final lunar = solar.getLunarDay();
      month = lunar.getMonth().abs();
      day = lunar.getDay();
    } catch (_) {
      // 历法数据异常时回退用公历，保证不崩
    }
    return byMonthDayHour(month, day, hour);
  }

  /// 从三个数字起课（数字1起大安顺数）
  static XiaoLiuRenResult byNumbers(int n1, int n2, int n3) {
    final monthPos = ((n1 - 1) % 6 + 6) % 6;
    final dayPos = (monthPos + ((n2 - 1) % 6 + 6) % 6) % 6;
    final resultPos = (dayPos + ((n3 - 1) % 6 + 6) % 6) % 6;
    return XiaoLiuRenResult(
      month: n1,
      day: n2,
      hour: n3 % 12,
      monthPos: monthPos,
      dayPos: dayPos,
      resultPos: resultPos,
      method: '数字',
    );
  }

  /// 随机起课（三数各自独立随机；seed 非 0 时用于可复现的测试）
  static XiaoLiuRenResult random({int seed = 0}) {
    final rnd = seed == 0 ? Random() : Random(seed);
    final n1 = rnd.nextInt(12) + 1;
    final n2 = rnd.nextInt(30) + 1;
    final n3 = rnd.nextInt(6) + 1;
    return byNumbers(n1, n2, n3);
  }
}
