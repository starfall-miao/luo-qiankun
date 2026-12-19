/// 八字排盘引擎 — 基于 tyme4dart
library;

import 'package:tyme/tyme.dart' as tyme;

import '../models/bazi_models.dart';
import '../../reference/data/reference_data.dart';

/// 天干中文字符列表（按顺序索引 0-9）
const _tianGanCN = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];

/// 地支中文字符列表（按顺序索引 0-11）
const _diZhiCN = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];

/// 天干五行映射
const _tianGanWuXing = {
  '甲': '木', '乙': '木', '丙': '火', '丁': '火',
  '戊': '土', '己': '土', '庚': '金', '辛': '金',
  '壬': '水', '癸': '水',
};

/// 天干阴阳（true=阳，false=阴）
const _tianGanYinYang = {'甲': true, '乙': false, '丙': true, '丁': false, '戊': true, '己': false, '庚': true, '辛': false, '壬': true, '癸': false};

/// 藏干对应表（每宫地支藏天干）
/// - 本气：地支主气
/// - 中气：地支中气
/// - 余气：地支余气
const _cangGanMap = {
  '子': {'本气': '癸', '中气': '无', '余气': '无'},
  '丑': {'本气': '己', '中气': '癸', '余气': '辛'},
  '寅': {'本气': '甲', '中气': '丙', '余气': '戊'},
  '卯': {'本气': '乙', '中气': '无', '余气': '无'},
  '辰': {'本气': '戊', '中气': '乙', '余气': '癸'},
  '巳': {'本气': '丙', '中气': '庚', '余气': '戊'},
  '午': {'本气': '丁', '中气': '己', '余气': '无'},
  '未': {'本气': '己', '中气': '丁', '余气': '乙'},
  '申': {'本气': '庚', '中气': '壬', '余气': '戊'},
  '酉': {'本气': '辛', '中气': '无', '余气': '无'},
  '戌': {'本气': '戊', '中气': '辛', '余气': '丁'},
  '亥': {'本气': '壬', '中气': '甲', '余气': '无'},
};

/// 五行相生顺序（用于旺衰推算）
const _wuXingOrder = ['木', '火', '土', '金', '水'];

/// 月令五行映射（地支 → 五行）
const _monthZhiWuXing = {
  '寅': '木', '卯': '木',
  '巳': '火', '午': '火',
  '申': '金', '酉': '金',
  '亥': '水', '子': '水',
  '辰': '土', '戌': '土', '丑': '土', '未': '土',
};

/// 计算大运（顺排/逆排）
/// - [birth] 公历出生日期（用于真实起运年龄计算）
/// - [yearGan] 年干，用于阳年/阴年判定
/// - [monthGan] 月干，大运干支起点
/// - [monthZhi] 月支，大运干支起点
/// - [isMale] true=男 false=女
List<DaYun> _calcDaYun(
  String yearGan,
  String monthGan,
  String monthZhi,
  bool isMale,
  DateTime birth,
) {
  // 阳年/阴年判定（年干阴阳）
  final yangGan = ['甲', '丙', '戊', '庚', '壬'];
  final isYangYear = yangGan.contains(yearGan);

  // 顺排：阳男阴女，逆排：阴男阳女
  final shunNi = isYangYear ^ !isMale;

  // 真实起运年龄（出生日到最近节的整数天数 ÷ 3，向下取整）
  final qiYunAge = _calcQiYunAge(birth, shunNi);

  final result = <DaYun>[];
  final baseGanIdx = _tianGanCN.indexOf(monthGan);
  final baseZhiIdx = _diZhiCN.indexOf(monthZhi);

  for (var i = 1; i <= 8; i++) {
    // 大运以月柱为基点顺/逆推：第一步大运是月柱的下一干支（顺排）/
    // 上一干支（逆排），月柱本身永不是大运。
    final ganIdx = shunNi ? (baseGanIdx + i) % 10 : (baseGanIdx - i + 20) % 10;
    final zhiIdx = shunNi ? (baseZhiIdx + i) % 12 : (baseZhiIdx - i + 24) % 12;
    final gan = _tianGanCN[ganIdx];
    final zhi = _diZhiCN[zhiIdx];
    final startAge = qiYunAge + (i - 1) * 10;
    // 大运纳音（六十甲子纳音）
    final naYin = getNaYin(ganIdx, zhiIdx)?.naYin;
    result.add(DaYun(
      startAge: startAge,
      ganZhi: '$gan$zhi',
      tianGan: gan,
      diZhi: zhi,
      naYin: naYin,
    ));
  }
  return result;
}

/// 计算真实起运年龄（整数岁，向下取整）
/// 命理规则：3 天折合 1 岁，1 天折合 4 个月。
/// - 顺排（阳男阴女）：从出生日算到**下一个节**（立春/惊蛰/清明等 12 节，非中气）的天数 ÷ 3
/// - 逆排（阴男阳女）：从出生日算到**上一个节**的天数 ÷ 3
/// 出生日恰逢节气时，顺排取下一个节、逆排取上一个节（从偏移 1 天开始扫描）。
/// 返回整数岁（余数月份向下取整舍弃）；计算失败时回退默认值 10。
int _calcQiYunAge(DateTime birth, bool shunNi) {
  try {
    // 节气间隔约 15 天，前后扫描 45 天必然能覆盖到最近的节
    const maxScanDays = 45;
    for (var offset = 1; offset <= maxScanDays; offset++) {
      final dt = birth.add(Duration(days: shunNi ? offset : -offset));
      final solar = tyme.SolarDay.fromYmd(dt.year, dt.month, dt.day);
      final termDay = solar.getTermDay();
      // dayIndex == 0 表示当天是节气日；isJie() 表示是 12 节之一（非中气）
      if (termDay.dayIndex == 0 && termDay.getSolarTerm().isJie()) {
        return offset ~/ 3;
      }
    }
  } catch (_) {
    // 节气数据异常时回退到旧默认值，避免排盘失败
  }
  return 10;
}

/// 计算五行旺衰（根据月令）
/// - 当令者旺，我生者相，生我者休，克我者囚，我克者死
Map<String, String> _calcWuXingWangShuai(String monthZhi) {
  final seasonWx = _monthZhiWuXing[monthZhi] ?? '土';
  final seasonIdx = _wuXingOrder.indexOf(seasonWx);
  if (seasonIdx < 0) return {};

  const statusLabels = ['旺', '相', '休', '囚', '死'];
  final result = <String, String>{};

  for (var i = 0; i < 5; i++) {
    final wx = _wuXingOrder[i];
    if (i == seasonIdx) {
      // 当令者旺
      result[wx] = statusLabels[0];
    } else if ((i - seasonIdx + 5) % 5 == 1) {
      // 我生者相
      result[wx] = statusLabels[1];
    } else if ((i - seasonIdx + 5) % 5 == 4) {
      // 生我者休
      result[wx] = statusLabels[2];
    } else if ((i - seasonIdx + 5) % 5 == 3) {
      // 克我者囚
      result[wx] = statusLabels[3];
    } else {
      // 我克者死
      result[wx] = statusLabels[4];
    }
  }
  return result;
}

/// 计算十神（以日干为基准）
/// - 同我：比肩（同阴阳）、劫财（异阴阳）
/// - 我生：食神（同阴阳）、伤官（异阴阳）
/// - 生我：偏印（同阴阳）、正印（异阴阳）
/// - 我克：偏财（同阴阳）、正财（异阴阳）
/// - 克我：七杀（同阴阳）、正官（异阴阳）
String _calcShiShen(String dayGan, String targetGan) {
  final dIdx = _tianGanCN.indexOf(dayGan);
  final tIdx = _tianGanCN.indexOf(targetGan);
  if (dIdx < 0 || tIdx < 0) return '未知';

  final dWx = _tianGanWuXing[dayGan] ?? '';
  final tWx = _tianGanWuXing[targetGan] ?? '';
  final dYang = _tianGanYinYang[dayGan] ?? true;
  final tYang = _tianGanYinYang[targetGan] ?? true;

  final dWxIdx = _wuXingOrder.indexOf(dWx);
  final tWxIdx = _wuXingOrder.indexOf(tWx);
  if (dWxIdx < 0 || tWxIdx < 0) return '未知';

  final sameYy = dYang == tYang;

  if (dWx == tWx) {
    // 同我
    return sameYy ? '比肩' : '劫财';
  }

  final diff = (tWxIdx - dWxIdx + 5) % 5;

  if (diff == 1) {
    // 我生之五行（日干生目标）
    return sameYy ? '食神' : '伤官';
  }
  if (diff == 4) {
    // 生我之五行（目标生日干）
    return sameYy ? '偏印' : '正印';
  }
  if (diff == 2) {
    // 我克之五行（日干克目标）
    return sameYy ? '偏财' : '正财';
  }
  // diff == 3: 克我之五行（目标克日干）
  return sameYy ? '七杀' : '正官';
}

/// 统计八字中五行数量
Map<String, int> _countWuXing(String yearGan, String yearZhi, String monthGan,
    String monthZhi, String dayGan, String dayZhi, String hourGan, String hourZhi) {
  final result = <String, int>{'木': 0, '火': 0, '土': 0, '金': 0, '水': 0};

  void addGan(String gan) {
    final wx = _tianGanWuXing[gan];
    if (wx != null) result[wx] = (result[wx] ?? 0) + 1;
  }

  void addZhi(String zhi) {
    // 地支中藏干取本气五行
    final cang = _cangGanMap[zhi] ?? {};
    final benQi = cang['本气'] ?? '';
    if (benQi.isNotEmpty && benQi != '无') {
      final wx = _tianGanWuXing[benQi];
      if (wx != null) result[wx] = (result[wx] ?? 0) + 1;
    }
  }

  addGan(yearGan);
  addZhi(yearZhi);
  addGan(monthGan);
  addZhi(monthZhi);
  addGan(dayGan);
  addZhi(dayZhi);
  addGan(hourGan);
  addZhi(hourZhi);

  return result;
}

/// 八字排盘引擎
class BaiZiEngine {
  /// 排盘计算
  /// - [birth] 公历出生日期（[preciseTime] 为 true 时含准确时分，用于交节判定）
  /// - [isMale] true=男 false=女
  /// - [hourIndex] 时辰索引 0=子时 … 11=亥时
  /// - [preciseTime] birth 是否带精确时刻（默认 false：按日+时辰推算）
  /// - [wanZiShi] 晚子时换日：23:00-23:59 出生按**次日**取日柱与时柱
  ///   （传统「子初换日」派，默认开启；关闭则按当日「子正换日」派）
  /// - [isLateZi] 时辰为子时且属晚子（23:00-23:59）；preciseTime 为 true 时
  ///   由 birth.hour 自动判定，此参数仅在不精确时使用
  static BaziResult calc({
    required DateTime birth,
    required bool isMale,
    required int hourIndex,
    bool preciseTime = false,
    bool wanZiShi = true,
    bool isLateZi = false,
  }) {
    // 使用 tyme 获取公历日及六十甲子
    final solar = tyme.SolarDay.fromYmd(birth.year, birth.month, birth.day);

    // ── 交节精确时刻判定 ──
    // 年柱/月柱以**节气**为界；tyme 的 SixtyCycleDay 按「节气日 0 点」换柱，
    // 出生在交节当日但早于交节时刻者，实际仍属上一节气，需回退一日判定。
    var termSource = solar;
    if (preciseTime) {
      try {
        final termDay = solar.getTermDay();
        if (termDay.dayIndex == 0) {
          final termTime =
              termDay.getSolarTerm().getJulianDay().getSolarTime();
          final birthTime = tyme.SolarTime.fromYmdHms(
              birth.year, birth.month, birth.day, birth.hour, birth.minute, 0);
          // JulianDay 无 isBefore：直接比较儒略日数值
          if (birthTime.getJulianDay().getDay() < termTime.getJulianDay().getDay()) {
            termSource = solar.next(-1);
          }
        }
      } catch (_) {
        // 节气数据异常时按日粒度处理
      }
    }
    final termScd = termSource.getSixtyCycleDay();

    // ── 晚子时换日 ──
    final lateZi = hourIndex == 0 &&
        wanZiShi &&
        (preciseTime ? birth.hour >= 23 : isLateZi);
    final daySource = lateZi ? solar.next(1) : solar;
    final scd = daySource.getSixtyCycleDay();

    // 四柱干支
    final yearGZ = termScd.getYear().getName();
    final monthGZ = termScd.getMonth().getName();
    final dayGZ = scd.getSixtyCycle().getName();
    // 时柱：根据日干和时辰索引推算（五鼠遁）
    final hourGZ = _calcHourGanZhi(dayGZ, hourIndex);

    // 解析天干地支（干支字符串首字为天干，次字为地支）
    final yearGan = yearGZ[0];
    final yearZhi = yearGZ[1];
    final monthGan = monthGZ[0];
    final monthZhi = monthGZ[1];
    final dayGan = dayGZ[0];
    final dayZhi = dayGZ[1];
    final hourGan = hourGZ[0];
    final hourZhi = hourGZ[1];

    // 藏干
    final cangGanYear = Map<String, String>.from(_cangGanMap[yearZhi] ?? {});
    final cangGanMonth = Map<String, String>.from(_cangGanMap[monthZhi] ?? {});
    final cangGanDay = Map<String, String>.from(_cangGanMap[dayZhi] ?? {});
    final cangGanHour = Map<String, String>.from(_cangGanMap[hourZhi] ?? {});

    // 日干五行
    final dayWuXing = _tianGanWuXing[dayGan] ?? '';

    // 纳音计算辅助
    String? naYin(String gan, String zhi) {
      final ganIdx = _tianGanCN.indexOf(gan);
      final zhiIdx = _diZhiCN.indexOf(zhi);
      if (ganIdx < 0 || zhiIdx < 0) return null;
      return getNaYin(ganIdx, zhiIdx)?.naYin;
    }

    // 四柱
    final yearZhu = SiZhu(
      ganZhi: yearGZ,
      tianGan: yearGan,
      diZhi: yearZhi,
      tianGanCN: yearGan,
      diZhiCN: yearZhi,
      wuXing: _tianGanWuXing[yearGan] ?? '',
      cangGan: cangGanYear,
      naYin: naYin(yearGan, yearZhi),
    );
    final monthZhu = SiZhu(
      ganZhi: monthGZ,
      tianGan: monthGan,
      diZhi: monthZhi,
      tianGanCN: monthGan,
      diZhiCN: monthZhi,
      wuXing: _tianGanWuXing[monthGan] ?? '',
      cangGan: cangGanMonth,
      naYin: naYin(monthGan, monthZhi),
    );
    final dayZhu = SiZhu(
      ganZhi: dayGZ,
      tianGan: dayGan,
      diZhi: dayZhi,
      tianGanCN: dayGan,
      diZhiCN: dayZhi,
      wuXing: dayWuXing,
      cangGan: cangGanDay,
      naYin: naYin(dayGan, dayZhi),
    );
    final hourZhu = SiZhu(
      ganZhi: hourGZ,
      tianGan: hourGan,
      diZhi: hourZhi,
      tianGanCN: hourGan,
      diZhiCN: hourZhi,
      wuXing: _tianGanWuXing[hourGan] ?? '',
      cangGan: cangGanHour,
      naYin: naYin(hourGan, hourZhi),
    );

    // 大运（传入出生日期以计算真实起运年龄）
    final daYun = _calcDaYun(yearGan, monthGan, monthZhi, isMale, birth);

    // 流年（当年）
    final now = DateTime.now();
    final nowSolar = tyme.SolarDay.fromYmd(now.year, now.month, now.day);
    final nowScd = nowSolar.getSixtyCycleDay();
    final liuNian = nowScd.getYear().getName();

    // 五行旺衰（根据月令）
    final wuXingWangShuai = _calcWuXingWangShuai(monthZhi);

    // 五行数量
    final wuXingCounts = _countWuXing(
      yearGan, yearZhi, monthGan, monthZhi,
      dayGan, dayZhi, hourGan, hourZhi,
    );

    // 十神（以日干为基准计算各天干）
    final shiShenMap = <String, String>{
      yearGan: _calcShiShen(dayGan, yearGan),
      monthGan: _calcShiShen(dayGan, monthGan),
      '日主': '日元',
      hourGan: _calcShiShen(dayGan, hourGan),
    };
    // 藏干十神
    for (final entry in cangGanYear.entries) {
      if (entry.value != '无') {
        shiShenMap['${entry.key}:${entry.value}'] = _calcShiShen(dayGan, entry.value);
      }
    }
    for (final entry in cangGanMonth.entries) {
      if (entry.value != '无') {
        shiShenMap['${entry.key}:${entry.value}'] = _calcShiShen(dayGan, entry.value);
      }
    }
    for (final entry in cangGanDay.entries) {
      if (entry.value != '无') {
        shiShenMap['${entry.key}:${entry.value}'] = _calcShiShen(dayGan, entry.value);
      }
    }
    for (final entry in cangGanHour.entries) {
      if (entry.value != '无') {
        shiShenMap['${entry.key}:${entry.value}'] = _calcShiShen(dayGan, entry.value);
      }
    }

    // 旬空（空亡）：日干支索引 → 旬首 → 空亡地支
    final dayGzIdx = scd.getSixtyCycle().getIndex();
    final xunShou = dayGzIdx - (dayGzIdx % 10);
    // 旬首 0→甲子, 10→甲戌, 20→甲申, 30→甲午, 40→甲辰, 50→甲寅
    const xunKong = {
      0: ['戌', '亥'],
      10: ['申', '酉'],
      20: ['午', '未'],
      30: ['辰', '巳'],
      40: ['寅', '卯'],
      50: ['子', '丑'],
    };
    final kongWang = xunKong[xunShou] ?? <String>[];

    return BaziResult(
      birth: birth,
      isMale: isMale,
      yearZhu: yearZhu,
      monthZhu: monthZhu,
      dayZhu: dayZhu,
      hourZhu: hourZhu,
      daYun: daYun,
      liuNian: liuNian,
      wuXingCounts: wuXingCounts,
      wuXingWangShuai: wuXingWangShuai,
      shiShenMap: shiShenMap,
      kongWang: kongWang,
    );
  }

  // ──────────── 仅供 UI/测试复用的规则入口（内部实现同一份代码） ────────────

  /// 十神：以 [dayGan] 日干推算 [targetGan] 的十神（比肩/劫财/食神/伤官/
  /// 偏财/正财/七杀/正官/偏印/正印）
  static String shiShenOf(String dayGan, String targetGan) =>
      _calcShiShen(dayGan, targetGan);

  /// 地支藏干（本气/中气/余气；无则值恒为 '无'）
  static Map<String, String> cangGanOf(String zhi) =>
      Map<String, String>.from(_cangGanMap[zhi] ?? const {});

  /// 五鼠遁：日干支 + 时辰索引（0=子 … 11=亥）→ 时柱干支
  static String hourGanZhiOf(String dayGanZhi, int hourIndex) =>
      _calcHourGanZhi(dayGanZhi, hourIndex);

  /// 五行旺衰（按月支）
  static Map<String, String> wangShuaiOf(String monthZhi) =>
      Map<String, String>.from(_calcWuXingWangShuai(monthZhi));

  /// 日上起时法（五鼠遁）计算时辰干支
  /// [dayGanZhi] 日干支，如 "甲子"
  /// [hourIndex] 时辰索引 0=子时 … 11=亥时
  static String _calcHourGanZhi(String dayGanZhi, int hourIndex) {
    final dayGan = dayGanZhi[0];
    final dayGanIdx = _tianGanCN.indexOf(dayGan);
    if (dayGanIdx < 0) return dayGanZhi;

    // 五鼠遁口诀：甲己还加甲，乙庚丙作初，丙辛从戊起，丁壬庚子居，戊癸何方发，壬子是真途
    // 子时起的天干根据日干确定
    final startHourGan = (dayGanIdx % 5) * 2;
    final hourGanIdx = (startHourGan + hourIndex) % 10;
    final hourGan = _tianGanCN[hourGanIdx];
    final hourZhi = _diZhiCN[hourIndex];

    return '$hourGan$hourZhi';
  }
}
