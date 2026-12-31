// 排盘结果文本格式化（复制结果 / 分享 / AI 解卦上下文共用）
//
// 六爻、梅花、八字、小六壬、大六壬各有一套纯文本描述，
// 结果页「复制结果」、卦例详情「复制结果」与 AI 解卦提示词都调用这里，
// 避免同一套格式化逻辑在页面 / 详情 / AI 三处各写一遍。

import 'dart:convert';

import '../../cases/models/case_models.dart';
import '../../cases/utils/custom_paipan_json.dart';
import '../engines/daliuren_engine.dart';
import '../engines/meihua_engine.dart';
import '../engines/xiaoliuren_engine.dart';
import '../models/bazi_models.dart';
import '../models/gua_model.dart';
import '../models/paipan_result.dart';
import '../models/yao_model.dart';

const _wuXingCN = <WuXing, String>{
  WuXing.jin: '金',
  WuXing.mu: '木',
  WuXing.shui: '水',
  WuXing.huo: '火',
  WuXing.tu: '土',
};

const _liuQinCN = <LiuQin, String>{
  LiuQin.parent: '父母',
  LiuQin.brother: '兄弟',
  LiuQin.officer: '官鬼',
  LiuQin.wife: '妻财',
  LiuQin.child: '子孙',
  LiuQin.none: '',
};

const _zhiHourNames = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];

String _fmtDateTime(DateTime t) =>
    '${t.year}年${t.month}月${t.day}日 '
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// 八字结果文本（供复制 / AI 上下文使用）。
String buildBaziInfoText(BaziResult r) {
  final sb = StringBuffer();
  final b = r.birth.toLocal();
  sb.writeln('八字排盘：');
  sb.writeln('出生时间：${b.year}年${b.month}月${b.day}日 '
      '${b.hour.toString().padLeft(2, '0')}:${b.minute.toString().padLeft(2, '0')}');
  sb.writeln('性别：${r.isMale ? '男（乾造）' : '女（坤造）'}');
  sb.writeln('四柱：');
  sb.writeln('  年柱 ${r.yearZhu.ganZhi}（${r.yearZhu.wuXing}）');
  sb.writeln('  月柱 ${r.monthZhu.ganZhi}（${r.monthZhu.wuXing}）');
  sb.writeln('  日柱 ${r.dayZhu.ganZhi}（${r.dayZhu.wuXing}，日元）');
  sb.writeln('  时柱 ${r.hourZhu.ganZhi}（${r.hourZhu.wuXing}）');
  if (r.kongWang.isNotEmpty) {
    sb.writeln('旬空：${r.kongWang.join('、')}');
  }
  if (r.wuXingCounts.isNotEmpty) {
    sb.write('五行统计：');
    for (final e in r.wuXingCounts.entries) {
      sb.write('${e.key} ${e.value}  ');
    }
    sb.writeln();
  }
  if (r.wuXingWangShuai.isNotEmpty) {
    sb.write('五行旺衰：');
    for (final e in r.wuXingWangShuai.entries) {
      sb.write('${e.key}${e.value}  ');
    }
    sb.writeln();
  }
  if (r.shiShenMap.isNotEmpty) {
    sb.write('十神：');
    final labels = r.shiShenMap.entries
        .where((e) => e.key != '日主')
        .map((e) => e.key.contains(':')
            ? '${e.key.split(':')[1]}(${e.value})'
            : '${e.key}(${e.value})');
    for (final s in labels) {
      sb.write('$s  ');
    }
    sb.writeln();
  }
  if (r.daYun.isNotEmpty) {
    sb.write('大运：');
    for (final d in r.daYun) {
      sb.write('${d.startAge}岁${d.ganZhi}  ');
    }
    sb.writeln();
  }
  if (r.liuNian != null && r.liuNian!.isNotEmpty) {
    sb.writeln('流年：${r.liuNian}');
  }
  return sb.toString().trimRight();
}

/// 六爻 / 梅花排盘文本（供复制 / AI 上下文使用）。
String buildPaipanInfoText(PaipanResult result) {
  final bn = guaNameCN[result.benGua.name] ?? result.benGua.name.name;
  final bg = guaGongCN[result.benGua.gong] ?? '';
  final bw = _wuXingCN[result.benGua.wuXing] ?? '';
  final isMeihua =
      result.benGua.yaos.every((y) => y.liuQin == LiuQin.none);
  final sb = StringBuffer();
  sb.writeln('${isMeihua ? '梅花易数' : '六爻'}排盘：');
  sb.writeln('本卦：$bn（$bg宫，五行$bw）');
  sb.writeln('起卦方式：${methodToCN(result.method)}');
  sb.writeln('起卦时间：${_fmtDateTime(result.paipanTime)}');
  if (result.monthGanZhi != null) sb.writeln('月令（月建）：${result.monthGanZhi}');
  if (result.dayGanZhi != null) sb.writeln('日辰：${result.dayGanZhi}');
  if (result.kongWang != null && result.kongWang!.isNotEmpty) {
    sb.writeln('旬空：${result.kongWang!.join('、')}');
  }
  if (result.shenSha.isNotEmpty) {
    sb.writeln('神煞（按日辰）：${result.shenSha.join('、')}');
  }
  if (result.naYin != null) {
    sb.writeln('世爻纳音：${result.naYin}');
  }
  sb.writeln('${isMeihua ? '本卦' : '六爻排盘'}（自下而上）：');
  for (final y in result.benGua.yaos.reversed) {
    final line = y.yinYang == YaoYinYang.yang ? '———' : '— —';
    final parts = <String>['${y.positionName}爻 $line'];
    if (y.isMoving) parts.add('动');
    if (y.liuQin != LiuQin.none) parts.add(_liuQinCN[y.liuQin] ?? '');
    if (y.liuShen != null) parts.add(liuShenCN[y.liuShen] ?? '');
    if (y.wangShuai != null) parts.add(y.wangShuai!.label);
    if (y.isShi) parts.add('世');
    if (y.isYing) parts.add('应');
    if (y.isKongWang) parts.add('旬空');
    if (y.isYuePo) parts.add('月破');
    if (y.isRiPo) parts.add('日破');
    if (y.isAnDong) parts.add('暗动');
    if (y.huaJinTui != null) parts.add(y.huaJinTui!.label);
    if (y.naYin != null) parts.add('纳音${y.naYin}');
    if (y.shenSha.isNotEmpty) parts.add('神煞${y.shenSha.join('、')}');
    sb.writeln('  ${parts.join(' ')}');
  }
  if (result.bianGua != null) {
    final bian = result.bianGua!;
    final bn2 = guaNameCN[bian.name] ?? bian.name.name;
    final bg2 = guaGongCN[bian.gong] ?? '';
    sb.writeln('变卦：$bn2（$bg2宫；变卦六亲以本卦之宫论）');
    sb.writeln('变卦六爻（自下而上）：');
    for (final y in bian.yaos.reversed) {
      final line = y.yinYang == YaoYinYang.yang ? '———' : '— —';
      final parts = <String>['${y.positionName}爻 $line'];
      if (y.isMoving) parts.add('动');
      if (y.liuQin != LiuQin.none) parts.add(_liuQinCN[y.liuQin] ?? '');
      if (y.isShi) parts.add('世');
      if (y.isYing) parts.add('应');
      sb.writeln('  ${parts.join(' ')}');
    }
    // 动爻化出关系（如「官鬼化父母」）
    final huaLines = <String>[];
    for (var i = 0; i < result.benGua.yaos.length; i++) {
      final by = result.benGua.yaos[i];
      if (!by.isMoving) continue;
      final a = _liuQinCN[by.liuQin] ?? '';
      final b = _liuQinCN[bian.yaos[i].liuQin] ?? '';
      if (a.isEmpty && b.isEmpty) continue;
      huaLines.add('${by.positionName}爻 $a化$b');
    }
    if (huaLines.isNotEmpty) sb.writeln('动爻化出：${huaLines.join('；')}');
  }
  if (result.huGua != null) {
    final bn3 = guaNameCN[result.huGua!.name] ?? result.huGua!.name.name;
    sb.writeln('互卦：$bn3');
  }
  if (result.fuShen.isNotEmpty) {
    sb.writeln('藏爻（伏神）：${result.fuShen.map((f) => f.describe).join('；')}');
  }
  if (isMeihua) {
    sb.writeln(MeihuaEngine.getTiYong(result));
    if (result.bianGua != null) sb.writeln(MeihuaEngine.getBianTiYong(result));
  }
  return sb.toString().trimRight();
}

/// 小六壬结果文本。
String buildXiaoLiuRenInfoText(XiaoLiuRenResult r) {
  final palm = r.resultPalm;
  final hourName =
      _zhiHourNames[r.hour >= 0 && r.hour < _zhiHourNames.length ? r.hour : 0];
  final sb = StringBuffer();
  sb.writeln('小六壬排盘：');
  sb.writeln('起课：农历${r.month}月${r.day}日 $hourName时（${r.method}）');
  sb.writeln('月落位：${r.monthPalm.name}（${r.monthPalm.goodBad}）');
  sb.writeln('日落位：${r.dayPalm.name}（${r.dayPalm.goodBad}）');
  sb.writeln('最终落位：${palm.name}（${palm.goodBad}，${palm.element}，${palm.direction}）');
  sb.writeln('象义：${palm.meaning}');
  sb.writeln('断语：${palm.advice}');
  sb.writeln('六掌诀顺序：大安 → 留连 → 速喜 → 赤口 → 小吉 → 空亡（月→日→时顺数）');
  return sb.toString().trimRight();
}

/// 大六壬结果文本。
String buildDaLiuRenInfoText(DaLiuRenResult r) {
  final sb = StringBuffer();
  sb.writeln('大六壬排盘：');
  if (r.siZhu.isNotEmpty) sb.writeln('四柱：${r.siZhu.join(' ')}');
  final yueJiangName = r.yueJiang >= 0 && r.yueJiang < daliurenYueJiang.length
      ? daliurenYueJiang[r.yueJiang]
      : '—';
  sb.writeln('月将：$yueJiangName（临${r.yueJiangZhi}） · 起课：${r.method}');
  final hourName = _zhiHourNames[
      r.hourIndex >= 0 && r.hourIndex < _zhiHourNames.length ? r.hourIndex : 0];
  final isDay = r.hourIndex >= 3 && r.hourIndex <= 8;
  sb.writeln('占时：$hourName时（${isDay ? '昼占' : '夜占'}）');
  sb.writeln('四课（一课→四课）：');
  for (var i = 0; i < r.siKeShang.length && i < r.siKeXia.length; i++) {
    final shang = r.siKeShang[i];
    final xia = r.siKeXia[i];
    final jiang = DaLiuRenEngine.tianJiangOf(r, shang);
    final ke = i < r.keRelation.length ? r.keRelation[i] : '';
    final lq = i < r.keLiuQin.length ? r.keLiuQin[i] : '';
    sb.writeln('  ${i + 1}课：下神$xia → 上神$shang'
        '${jiang.isNotEmpty ? ' · 天将$jiang' : ''}'
        '${lq.isNotEmpty ? ' · $lq' : ''}'
        '${ke.isNotEmpty ? ' · 克$ke' : ''}');
  }
  final chuan = <String>[];
  for (var i = 0; i < r.shiYong.length; i++) {
    final zhi = r.shiYong[i];
    final jiang = DaLiuRenEngine.tianJiangOf(r, zhi);
    final lq = i < r.chuanLiuQin.length ? r.chuanLiuQin[i] : '';
    final dun = i < r.chuanDunGan.length ? r.chuanDunGan[i] : '';
    chuan.add('${['初传', '中传', '末传'][i < 3 ? i : 2]}$zhi'
        '${lq.isNotEmpty ? '($lq)' : ''}'
        '${jiang.isNotEmpty ? '·$jiang' : ''}'
        '${dun.isNotEmpty && dun != '空' ? '(遁$dun)' : ''}');
  }
  sb.writeln('三传：${chuan.join(' → ')}');
  sb.writeln('取传：${r.chuanFa}${r.keTi.isNotEmpty ? ' · 课体${r.keTi}' : ''}');
  if (r.quChuanNote.isNotEmpty) sb.writeln('取传说明：${r.quChuanNote}');
  sb.writeln('贵人：${r.guiRen}（临地盘${r.guiRenGong}位，天将${r.shunBu ? '顺布' : '逆布'}）');
  if (r.xunKong.isNotEmpty) sb.writeln('旬空：${r.xunKong.join(' ')}');
  if (r.shenSha.isNotEmpty) sb.writeln('神煞：${r.shenSha.join('、')}');
  if (r.chuanRelation.isNotEmpty) {
    sb.writeln('传间关系：${r.chuanRelation.join('；')}');
  }
  return sb.toString().trimRight();
}

/// 六爻 / 梅花结果复制文本。
String buildPaipanResultText(PaipanResult result) {
  final isMeihua =
      result.benGua.yaos.every((y) => y.liuQin == LiuQin.none);
  return '【落·乾坤】${isMeihua ? '梅花易数' : '六爻'}排盘结果\n'
      '━━━━━━━━━━━━━━\n'
      '${buildPaipanInfoText(result)}\n'
      '━━━━━━━━━━━━━━\n'
      '—— 来自「落·乾坤」';
}

/// 八字结果复制文本。
String buildBaziResultText(BaziResult r) {
  return '【落·乾坤】八字排盘结果\n'
      '━━━━━━━━━━━━━━\n'
      '${buildBaziInfoText(r)}\n'
      '━━━━━━━━━━━━━━\n'
      '—— 来自「落·乾坤」';
}

/// 小六壬结果复制文本。
String buildXiaoLiuRenResultText(XiaoLiuRenResult r) {
  return '【落·乾坤】小六壬排盘结果\n'
      '━━━━━━━━━━━━━━\n'
      '${buildXiaoLiuRenInfoText(r)}\n'
      '━━━━━━━━━━━━━━\n'
      '—— 来自「落·乾坤」';
}

/// 大六壬结果复制文本。
String buildDaLiuRenResultText(DaLiuRenResult r) {
  return '【落·乾坤】大六壬排盘结果\n'
      '━━━━━━━━━━━━━━\n'
      '${buildDaLiuRenInfoText(r)}\n'
      '━━━━━━━━━━━━━━\n'
      '—— 来自「落·乾坤」';
}

/// 从自定义排盘 JSON 解析小六壬结果（兼容历史坏数据）。
XiaoLiuRenResult? parseXiaoLiuRenResult(String? paipanData) {
  final map = decodeCustomPaipanJson(paipanData);
  final raw = map?['xiaoLiuRen'];
  if (raw is! Map) return null;
  try {
    return XiaoLiuRenResult.fromJson(raw.cast<String, dynamic>());
  } catch (_) {
    return null;
  }
}

/// 从自定义排盘 JSON 解析大六壬结果（兼容历史坏数据）。
DaLiuRenResult? parseDaLiuRenResult(String? paipanData) {
  final map = decodeCustomPaipanJson(paipanData);
  final raw = map?['daLiuRen'];
  if (raw is! Map) return null;
  try {
    return DaLiuRenResult.fromJson(raw.cast<String, dynamic>());
  } catch (_) {
    return null;
  }
}

String _caseTypeLabel(CaseType type) {
  switch (type) {
    case CaseType.liuyao:
      return '六爻';
    case CaseType.meihua:
      return '梅花易数';
    case CaseType.bazi:
      return '八字';
    case CaseType.xiaoliuren:
      return '小六壬';
    case CaseType.daliuren:
      return '大六壬';
  }
}

/// 卦例详情「复制结果」文本（按卦例类型解析排盘数据）。
String buildCaseResultText(CaseModel c) {
  final sb = StringBuffer();
  sb.writeln('【落·乾坤】${_caseTypeLabel(c.caseType)}卦例');
  if (c.title.isNotEmpty) sb.writeln('标题：${c.title}');
  if (c.askObject != null && c.askObject!.isNotEmpty) {
    sb.writeln('占问对象：${c.askObject}');
  }
  if (c.askEvent != null && c.askEvent!.isNotEmpty) {
    sb.writeln('占问事件：${c.askEvent}');
  }
  sb.writeln('━━━━━━━━━━━━━━');

  var printed = false;
  switch (c.caseType) {
    case CaseType.bazi:
      try {
        final r = BaziResult.fromJson(
            jsonDecode(c.paipanData) as Map<String, dynamic>);
        sb.writeln(buildBaziInfoText(r));
        printed = true;
      } catch (_) {}
      break;
    case CaseType.xiaoliuren:
      final r = parseXiaoLiuRenResult(c.paipanData);
      if (r != null) {
        sb.writeln(buildXiaoLiuRenInfoText(r));
        printed = true;
      }
      break;
    case CaseType.daliuren:
      final r = parseDaLiuRenResult(c.paipanData);
      if (r != null) {
        sb.writeln(buildDaLiuRenInfoText(r));
        printed = true;
      }
      break;
    case CaseType.liuyao:
    case CaseType.meihua:
      try {
        final r = PaipanResult.fromJson(
            jsonDecode(c.paipanData) as Map<String, dynamic>);
        sb.writeln(buildPaipanInfoText(r));
        printed = true;
      } catch (_) {}
      break;
  }

  if (!printed) {
    // 兼容旧数据：尝试按 JSON 形态自动识别（旧版八字卦例 caseType 会落成 liuyao）
    try {
      final r = PaipanResult.fromJson(
          jsonDecode(c.paipanData) as Map<String, dynamic>);
      sb.writeln(buildPaipanInfoText(r));
      printed = true;
    } catch (_) {}
  }
  if (!printed) {
    try {
      final r = BaziResult.fromJson(
          jsonDecode(c.paipanData) as Map<String, dynamic>);
      sb.writeln(buildBaziInfoText(r));
      printed = true;
    } catch (_) {}
  }
  if (!printed) {
    final maps = decodeCustomPaipanJson(c.paipanData);
    if (maps != null) {
      final summary = maps['xiaoLiuRen'] != null
          ? '小六壬：${maps['xiaoLiuRen']}'
          : '大六壬：${maps['daLiuRen']}';
      sb.writeln(summary);
    } else {
      sb
        ..writeln('卦名：${c.guaName}')
        ..writeln('起卦方式：${methodToCN(c.method)}')
        ..writeln('（排盘数据较早，仅显示基本信息）');
    }
  }
  sb.writeln('━━━━━━━━━━━━━━');
  sb.writeln('—— 来自「落·乾坤」');
  return sb.toString();
}
