// 大六壬盘面展示组件（排盘结果页与卦例详情共用）
//
// 从 daliuren_page.dart 抽取：只负责盘面内容（四柱 / 三传四课 / 天地盘 /
// 神煞 / 事态推演 / 断课提示 / 地支详解弹窗），不包含外层卡片与标题行。
// 标题与信息标签条由调用方用 result_common.dart 的 ResultHeader / ResultInfoWrap 提供。

import 'package:flutter/material.dart';

import '../engines/daliuren_engine.dart';

const daliurenZhiDetail = {
  '子': ('水', '北方', '聪明流动，藏癸水', '孩童、妇女、水性人；利智谋财帛', '利财智，防暗耗'),
  '丑': ('土', '东北', '晦暗之库，藏己癸辛', '田产、库房、老人；利守成置业', '稳中有滞，防郁结'),
  '寅': ('木', '东北', '刚毅阳木，藏甲丙戊', '公门、车马、壮年男；利开创官讼', '奋发，利开创'),
  '卯': ('木', '东方', '柔顺阴木，藏乙', '门庭、舟车、文士；利婚嫁文书', '顺遂，利合作'),
  '辰': ('土', '东南', '水库，藏戊乙癸', '龙潭、牢狱、渔人；利积蓄防争讼', '藏机，宜蓄势'),
  '巳': ('火', '东南', '驿马阳火，藏丙戊庚', '驿路、炉冶、远行客；利出行变动', '动变，利出行'),
  '午': ('火', '南方', '明丽阳火，藏丁己', '文书、殿堂、文秀；利名声升迁', '光明，防急躁'),
  '未': ('土', '西南', '木库，藏己丁乙', '园林、酒食、妇人；利宴乐积累', '平缓，利积累'),
  '申': ('金', '西南', '肃杀阳金，藏庚壬戊', '道路、兵戈、武人；利决断争胜', '果断，防锋芒'),
  '酉': ('金', '西方', '娇艳阴金，藏辛', '刀剑、珠玉、少女；利婚配修饰', '精致，防固执'),
  '戌': ('土', '西北', '火库，藏戊辛丁', '城墙、狱牢、僧道；利收敛防灾', '收敛，宜守成'),
  '亥': ('水', '西北', '汪洋阴水，藏壬甲', '江海、舟楫、谋士；利流通远谋', '润泽，利流动'),
};

/// 天将简称
const _jiangShort = {
  '贵人': '贵', '螣蛇': '蛇', '朱雀': '雀', '六合': '合', '勾陈': '勾',
  '青龙': '龙', '天空': '空', '白虎': '虎', '太常': '常', '玄武': '玄',
  '太阴': '阴', '天后': '后',
};

const _zhiWxMap = {
  '子': '水', '丑': '土', '寅': '木', '卯': '木', '辰': '土', '巳': '火',
  '午': '火', '未': '土', '申': '金', '酉': '金', '戌': '土', '亥': '水',
};

String _safeAt(List<String> list, int index, [String fallback = '']) =>
    index >= 0 && index < list.length ? list[index] : fallback;

String _jiangOf(DaLiuRenResult r, String tianPanZhi) {
  final pos = r.tianPan.indexOf(tianPanZhi);
  if (pos < 0) return '';
  return _jiangShort[r.tianJiang[pos]] ?? r.tianJiang[pos];
}


/// 贵人所临地盘宫是否阳位（卯辰巳午未申，索引 3~8；
/// 与引擎天将布法、昼夜贵人「卯至申为昼」同界）
bool _isYangGong(String zhi) {
  final idx = daliurenZhi.indexOf(zhi);
  return idx >= 3 && idx <= 8;
}


/// 断课提示（规则化要点，非断语结论）
List<String> daliurenDuanKeHints(DaLiuRenResult r) {
  final hints = <String>[];
  // 课体
  if (r.chuanFa.contains('伏吟')) {
    hints.add('伏吟课：天地盘重合，主静、主迟滞，事多原地不动或旧事重提，宜守不宜进。');
  } else if (r.chuanFa.contains('返吟')) {
    hints.add('返吟课：天地盘全冲，主动、主反复，事多变故、来回翻覆，宜静观其变。');
  } else if (r.chuanFa.contains('八专')) {
    hints.add('八专课：日干寄宫与日支同位，主私情、暧昧，事多牵连自身。');
  } else if (r.chuanFa.contains('别责')) {
    hints.add('别责课：四课不全，主事不顺、须借外力方成。');
  } else if (r.chuanFa.contains('昴星')) {
    hints.add('昴星课：无克无遥，主事由他动、被动应对，宜守。');
  } else if (r.chuanFa.contains('涉害')) {
    hints.add('涉害课：克多而取涉害深者为用，主事涉多方纠葛，须细辨主次。');
  } else if (r.chuanFa.contains('比用')) {
    hints.add('比用课：多课相克而取与日干比者为用，主事有同类相争，择其近者。');
  } else if (r.chuanFa.contains('贼克')) {
    hints.add('贼克课：以克取用，主事有约束冲击，忌硬碰、宜化解。');
  } else if (r.chuanFa.contains('遥克')) {
    hints.add('遥克课：无近克而取遥克，主事隔位相制，影响间接。');
  }
  // 三传天将吉凶统计
  var jiCount = 0;
  var xiongCount = 0;
  String generalOf(String chuan) {
    // 三传支为天盘支：反查天盘位再取天将（直接用地盘位仅伏吟时碰巧对）
    final tianPos = r.tianPan.indexOf(chuan);
    if (tianPos < 0) return '';
    return r.tianJiang[tianPos];
  }

  final generals = [generalOf(r.chuChuan), generalOf(r.zhongChuan), generalOf(r.moChuan)];
  for (final g in generals) {
    final info = daliurenGenerals.where((e) => e.$1 == g);
    if (info.isEmpty) continue;
    if (info.first.$2 == '吉') {
      jiCount++;
    } else {
      xiongCount++;
    }
  }
  hints.add('三传天将：${generals.join(' → ')}（吉 $jiCount / 凶 $xiongCount）'
      '${jiCount > xiongCount ? '，吉多凶少，事可为' : (xiongCount > jiCount ? '，凶多吉少，宜谨慎' : '，吉凶相当')}。');
  // 贵人
  hints.add('贵人临地盘 ${r.guiRenGong} 位（${r.guiRen}）：'
      '${_isYangGong(r.guiRenGong) ? '阳位顺布，贵人明助' : '阴位逆布，贵人暗助'}；'
      '所临之宫即为贵人所主之事类。');
  // 时支与月将
  final hourIdx = r.hourIndex >= 0 && r.hourIndex < 12 ? r.hourIndex : 0;
  hints.add('月将 ${r.yueJiangZhi} 加临 ${daliurenZhi[hourIdx]} 时：'
      '时支 ${daliurenZhi[hourIdx]} 为事之应期支，'
      '初传 ${r.chuChuan} 与末传 ${r.moChuan} 的生克可看事之始终。');
  return hints;
}



class DaLiuRenResultView extends StatelessWidget {
  const DaLiuRenResultView({super.key, required this.result});

  final DaLiuRenResult result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = scheme.primary;
    final t = scheme.onSurface;
    final bg = scheme.surfaceContainerHighest;
    final b = scheme.outlineVariant;
    if (!isDaLiuRenResultComplete(result)) {
      // 旧版/精简数据：避免直接索引缺失的天地盘/四课/三传字段导致 RangeError
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: b.withAlpha(80)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '盘面数据不完整',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: t,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '该卦例由旧版本保存，缺少天地盘/四课/三传等字段，无法渲染完整盘面。'
              '仍可在详情中查看卦例基本信息与断语，或重新排盘。',
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    return _buildChart(context, p, t, bg, b);
  }

  /// 盘面主体：四柱 → 三传/四课两表 → 天地盘十筕盘 → 神煞 → 事态推演 → 断课提示
  Widget _buildChart(BuildContext context, Color p, Color t, Color bg, Color b) {
    final r = result;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── 四柱 ──
      _infoCard(bg, b, children: [
        Row(
          children: [
            for (final e in [
              ('年柱', r.siZhu.isNotEmpty ? r.siZhu[0] : '—'),
              ('月柱', r.siZhu.length > 1 ? r.siZhu[1] : '—'),
              ('日柱', r.siZhu.length > 2 ? r.siZhu[2] : '—'),
              ('时柱', r.siZhu.length > 3 ? r.siZhu[3] : '—'),
            ])
              Expanded(
                child: Column(children: [
                  Text(e.$1,
                      style: TextStyle(fontSize: 11.5, color: t.withAlpha(120))),
                  const SizedBox(height: 1),
                  Text(e.$2,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: t.withAlpha(230))),
                ]),
              ),
          ],
        ),
      ]),
      const SizedBox(height: 10),

      // ── 三传表 + 四课表（并排） ──
      LayoutBuilder(builder: (ctx, c) {
        final wide = c.maxWidth >= 420;
        final chuanTable = _chuanTable(r, p, t, b);
        final keTable = _keTable(r, p, t, b);
        if (wide) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: chuanTable),
            const SizedBox(width: 8),
            Expanded(child: keTable),
          ]);
        }
        return Column(children: [
          chuanTable,
          const SizedBox(height: 8),
          keTable,
        ]);
      }),
      if (r.quChuanNote.isNotEmpty) ...[
        const SizedBox(height: 6),
        Center(
          child: Text(r.quChuanNote,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                  color: t.withAlpha(150))),
        ),
      ],
      const SizedBox(height: 10),

      // ── 天地盘 ──
      Center(
        child: Text('天 地 盘',
            style: TextStyle(
                fontSize: 12.5,
                letterSpacing: 4,
                fontWeight: FontWeight.bold,
                color: t.withAlpha(160))),
      ),
      const SizedBox(height: 4),
      Center(child: _shiPan(r, p, t, b)),
      const SizedBox(height: 10),

      // ── 神煞 / 三传关系 ──
      _infoCard(bg, b, children: [
        if (r.shenSha.isNotEmpty)
          _infoLine('神煞', r.shenSha.join('　'), t),
        if (r.chuanRelation.length >= 2)
          _infoLine('传间关系',
              '初→中：${r.chuanRelation[0]}　中→末：${r.chuanRelation[1]}', t),
        _infoLine('贵人布将',
            '贵人临地盘${r.guiRenGong}位（${_isYangGong(r.guiRenGong) ? '阳位→顺布' : '阴位→逆布'}）', t),
      ]),
      const SizedBox(height: 10),

      // ── 事态推演 ──
      _sectionTitle('事态推演', '初传=起因 · 中传=发展 · 末传=归宿', p, t),
      Row(children: [
        for (var i = 0; i < 3; i++) ...[
          Expanded(
            child: _chuanStage(
              context,
              r,
              ['初传', '中传', '末传'][i],
              ['起因·现状', '发展·过程', '结果·归宿'][i],
              i,
              p, t, bg, b,
            ),
          ),
          if (i < 2) const SizedBox(width: 6),
        ],
      ]),
      const SizedBox(height: 10),

      // ── 断课提示 ──
      _sectionTitle('断课提示', '规则化要点，仅供参考', p, t),
      _infoCard(bg, b, children: [
        for (final hint in daliurenDuanKeHints(r))
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('· ', style: TextStyle(fontSize: 13, color: p)),
              Expanded(
                child: Text(hint,
                    style: TextStyle(
                        fontSize: 12.5, height: 1.6, color: t.withAlpha(190))),
              ),
            ]),
          ),
      ]),
    ]);
  }

  /// 三传表：六亲 / 三传（含遁干）/ 天将
  Widget _chuanTable(DaLiuRenResult r, Color p, Color t, Color b) {
    Widget cell(String text,
        {bool bold = false, Color? color, double size = 12}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Center(
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: size,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: color ?? t.withAlpha(220),
              )),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.withAlpha(90)),
      ),
      child: Table(
        border: TableBorder.all(color: b.withAlpha(60), width: 0.5),
        columnWidths: const {
          0: FixedColumnWidth(26),
          1: FlexColumnWidth(1.1),
          2: FlexColumnWidth(1),
          3: FlexColumnWidth(0.9),
        },
        children: [
          TableRow(
            decoration: BoxDecoration(color: b.withAlpha(30)),
            children: [
              cell('', size: 10),
              cell('六亲', size: 10, color: t.withAlpha(140)),
              cell('三传', size: 10, color: t.withAlpha(140)),
              cell('天将', size: 10, color: t.withAlpha(140)),
            ],
          ),
          for (var i = 0; i < 3; i++)
            TableRow(children: [
              cell(['初', '中', '末'][i], bold: true, size: 11, color: p),
              cell(_safeAt(r.chuanLiuQin, i), size: 11),
              cell(
                  '${r.shiYong[i]}'
                  '${_safeAt(r.chuanDunGan, i) != '空' && _safeAt(r.chuanDunGan, i).isNotEmpty ? '(${_safeAt(r.chuanDunGan, i)})' : ''}',
                  bold: true, size: 14, color: t.withAlpha(230)),
              cell(_jiangOf(r, r.shiYong[i]), size: 11, color: p),
            ]),
        ],
      ),
    );
  }

  /// 四课表：四课→一课自左向右（传统右起），行=天将/上神/下神/克
  Widget _keTable(DaLiuRenResult r, Color p, Color t, Color b) {
    Widget cell(String text,
        {bool bold = false, Color? color, double size = 12}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Center(
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: size,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: color ?? t.withAlpha(220),
              )),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.withAlpha(90)),
      ),
      child: Table(
        border: TableBorder.all(color: b.withAlpha(60), width: 0.5),
        columnWidths: const {
          0: FixedColumnWidth(26),
          1: FlexColumnWidth(1),
          2: FlexColumnWidth(1),
          3: FlexColumnWidth(1),
          4: FlexColumnWidth(1),
        },
        children: [
          TableRow(
            decoration: BoxDecoration(color: b.withAlpha(30)),
            children: [
              cell('', size: 10),
              cell('四课', size: 10, color: t.withAlpha(140)),
              cell('三课', size: 10, color: t.withAlpha(140)),
              cell('二课', size: 10, color: t.withAlpha(140)),
              cell('一课', size: 10, color: t.withAlpha(140)),
            ],
          ),
          TableRow(children: [
            cell('天将', size: 10, color: t.withAlpha(140)),
            for (final i in [3, 2, 1, 0])
              cell(_jiangOf(r, r.siKeShang[i]), size: 11, color: p),
          ]),
          TableRow(children: [
            cell('上神', size: 10, color: t.withAlpha(140)),
            for (final i in [3, 2, 1, 0])
              cell(r.siKeShang[i], bold: true, size: 14, color: t.withAlpha(230)),
          ]),
          TableRow(children: [
            cell('下神', size: 10, color: t.withAlpha(140)),
            for (final i in [3, 2, 1, 0])
              cell(r.siKeXia[i], bold: true, size: 12),
          ]),
          TableRow(children: [
            cell('克', size: 10, color: t.withAlpha(140)),
            for (final i in [3, 2, 1, 0])
              cell(
                _safeAt(r.keRelation, i) == '贼'
                    ? '↑贼'
                    : (_safeAt(r.keRelation, i) == '克' ? '↓克' : '-'),
                size: 10,
                color: _safeAt(r.keRelation, i) == '贼'
                    ? const Color(0xFF1565C0)
                    : (_safeAt(r.keRelation, i) == '克'
                        ? const Color(0xFFC62828)
                        : t.withAlpha(90)),
              ),
          ]),
          TableRow(children: [
            cell('六亲', size: 9.5, color: t.withAlpha(140)),
            for (final i in [3, 2, 1, 0])
              cell(_safeAt(r.keLiuQin, i), size: 10, color: t.withAlpha(180)),
          ]),
        ],
      ),
    );
  }

  /// 天地盘十筕盘：外圈十二宫（天将/天盘/地盘），中央两格显示日干支与时支
  Widget _shiPan(DaLiuRenResult r, Color p, Color t, Color b) {
    Widget cell(String di) {
      final tian = r.tianPan[daliurenZhi.indexOf(di)];
      final jiang = _jiangShort[r.tianJiang[daliurenZhi.indexOf(di)]] ?? '';
      final isHour = daliurenZhi.indexOf(di) == r.hourIndex;
      return Container(
        width: 62,
        padding: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: isHour ? p.withAlpha(20) : Colors.transparent,
          border: Border.all(color: b.withAlpha(50), width: 0.5),
        ),
        child: Column(children: [
          Text(jiang,
              style: TextStyle(
                  fontSize: 10.5,
                  color: p.withAlpha(180),
                  fontWeight: FontWeight.w600)),
          Text(tian,
              style: TextStyle(
                  fontSize: 20,
                  height: 1.05,
                  fontWeight: FontWeight.bold,
                  color: t.withAlpha(235))),
          Text(di, style: TextStyle(fontSize: 10.5, color: t.withAlpha(120))),
        ]),
      );
    }

    Widget center(String label, String value, {bool highlight = false}) {
      return Container(
        width: 124,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: b.withAlpha(28),
          border: Border.all(color: b.withAlpha(50), width: 0.5),
        ),
        child: Column(children: [
          Text(label, style: TextStyle(fontSize: 10.5, color: t.withAlpha(120))),
          Text(value,
              style: TextStyle(
                  fontSize: 21,
                  height: 1.05,
                  fontWeight: FontWeight.bold,
                  color: highlight ? p : t.withAlpha(235))),
        ]),
      );
    }

    // 传统方位：上南下北、左东右西（巳午未申 / 辰…酉 / 卯…戌 / 寅丑子亥）
    const rowTop = ['巳', '午', '未', '申'];
    const rowBottom = ['寅', '丑', '子', '亥'];

    Widget rowWidget(List<Widget> children) => Row(
          mainAxisSize: MainAxisSize.min,
          children: children,
        );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: b.withAlpha(90)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        rowWidget([for (final z in rowTop) cell(z)]),
        rowWidget([
          cell('辰'),
          center('日干支', r.siZhu.length > 2 ? r.siZhu[2] : ''),
          cell('酉'),
        ]),
        rowWidget([
          cell('卯'),
          center('时支', daliurenZhi[r.hourIndex], highlight: true),
          cell('戌'),
        ]),
        rowWidget([for (final z in rowBottom) cell(z)]),
      ]),
    );
  }

  /// 事态推演中的单传卡片
  Widget _chuanStage(BuildContext context, DaLiuRenResult r, String label,
      String sub, int i, Color p, Color t, Color bg, Color b) {
    final zhi = r.shiYong[i];
    final wx = _zhiWxMap[zhi] ?? '';
    final jiang = _jiangOf(r, zhi);
    final dun = _safeAt(r.chuanDunGan, i);
    return GestureDetector(
      onTap: () => _showZhiDetail(context, label, zhi,
          info: sub,
          general: DaLiuRenEngine.tianJiangOf(r, zhi),
          liuQin: _safeAt(r.chuanLiuQin, i)),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: b.withAlpha(80)),
        ),
        child: Column(children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.bold, color: p)),
          Text(sub, style: TextStyle(fontSize: 10.5, color: t.withAlpha(120))),
          const SizedBox(height: 3),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(zhi,
                style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: t.withAlpha(235))),
            const SizedBox(width: 2),
            Text(wx, style: TextStyle(fontSize: 11.5, color: t.withAlpha(150))),
            if (dun.isNotEmpty && dun != '空') ...[
              const SizedBox(width: 2),
              Text('遁$dun',
                  style: TextStyle(fontSize: 10.5, color: t.withAlpha(120))),
            ],
          ]),
          const SizedBox(height: 3),
          Wrap(spacing: 4, runSpacing: 2, alignment: WrapAlignment.center, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
              decoration: BoxDecoration(
                color: p.withAlpha(22),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(jiang, style: TextStyle(fontSize: 10.5, color: p)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
              decoration: BoxDecoration(
                color: t.withAlpha(16),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(_safeAt(r.chuanLiuQin, i),
                  style: TextStyle(fontSize: 10.5, color: t.withAlpha(180))),
            ),
          ]),
          Icon(Icons.touch_app, size: 10, color: p.withAlpha(100)),
        ]),
      ),
    );
  }

  // ══════════ 盘面布局辅助 ══════════

  /// 小节标题（带序号）：主标题 + 灰字说明
  Widget _sectionTitle(String title, String desc, Color p, Color t,
      {bool tight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(width: 3, height: 13, color: p),
          const SizedBox(width: 6),
          Text(title,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: t)),
        ]),
        if (!tight) ...[
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Text(desc,
                style: TextStyle(fontSize: 11.5, height: 1.4, color: t.withAlpha(120))),
          ),
        ],
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _infoCard(Color bg, Color b, {required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: b.withAlpha(80)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _infoLine(String label, String value, Color t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 62,
          child: Text(label,
              style: TextStyle(fontSize: 12.5, color: t.withAlpha(130))),
        ),
        Expanded(
          child: Text(value,
              style: TextStyle(fontSize: 13, height: 1.5, color: t.withAlpha(210))),
        ),
      ]),
    );
  }

  /// 地支详解弹窗（点击三传/四课触发）
  void _showZhiDetail(BuildContext context, String label, String zhi,
      {String? info, String? general, String? liuQin}) {
    final d = daliurenZhiDetail[zhi];
    final r = result;

    // ── 本次课中的信息 ──
    final ctxRows = <Widget>[];
    {
      final dayGanZhi = r.siZhu.length > 2 ? r.siZhu[2] : '';
      final dayGan = dayGanZhi.isNotEmpty ? dayGanZhi[0] : '甲';
      final dayGanWx = const {
        '甲': '木', '乙': '木', '丙': '火', '丁': '火', '戊': '土',
        '己': '土', '庚': '金', '辛': '金', '壬': '水', '癸': '水',
      }[dayGan] ?? '木';
      final zhiWx = const {
        '子': '水', '丑': '土', '寅': '木', '卯': '木', '辰': '土', '巳': '火',
        '午': '火', '未': '土', '申': '金', '酉': '金', '戌': '土', '亥': '水',
      }[zhi] ?? '土';
      final qin = liuQin ?? DaLiuRenEngine.liuQinOf(dayGan, zhi);
      final jiang = (general != null && general.isNotEmpty)
          ? general
          : DaLiuRenEngine.tianJiangOf(r, zhi);
      final diPos = daliurenZhi.indexOf(zhi);
      final tianPos = r.tianPan.indexOf(zhi);

      // 与日干的生克
      const sheng = {'木': '火', '火': '土', '土': '金', '金': '水', '水': '木'};
      const ke = {'木': '土', '土': '水', '水': '火', '火': '金', '金': '木'};
      String rela;
      if (dayGanWx == zhiWx) {
        rela = '比和（同$zhiWx）';
      } else if (sheng[dayGanWx] == zhiWx) {
        rela = '日干$dayGanWx生$zhiWx（我生，泄气）';
      } else if (sheng[zhiWx] == dayGanWx) {
        rela = '$zhiWx生日干$dayGanWx（生我，受益）';
      } else if (ke[dayGanWx] == zhiWx) {
        rela = '日干$dayGanWx克$zhiWx（我克，所掌之事）';
      } else {
        rela = '$zhiWx克日干$dayGanWx（克我，受制）';
      }

      // 在本课中的角色
      final roles = <String>[];
      for (var i = 0; i < 4; i++) {
        if (r.siKeShang[i] == zhi) roles.add('${i + 1}课上神');
        if (r.siKeXia[i] == zhi) roles.add('${i + 1}课下神');
      }
      for (var i = 0; i < 3; i++) {
        if (r.shiYong[i] == zhi) roles.add(['初传', '中传', '末传'][i]);
      }
      if (r.guiRen == zhi) roles.add('贵人');

      // 与其他三传支的刑冲合
      const chong = {
        '子': '午', '午': '子', '丑': '未', '未': '丑', '寅': '申', '申': '寅',
        '卯': '酉', '酉': '卯', '辰': '戌', '戌': '辰', '巳': '亥', '亥': '巳',
      };
      const he = {
        '子': '丑', '丑': '子', '寅': '亥', '亥': '寅', '卯': '戌', '戌': '卯',
        '辰': '酉', '酉': '辰', '巳': '申', '申': '巳', '午': '未', '未': '午',
      };
      final relations = <String>[];
      for (final other in r.shiYong) {
        if (other == zhi) continue;
        if (chong[zhi] == other) relations.add('与$other相冲');
        if (he[zhi] == other) relations.add('与$other六合');
      }

      ctxRows.addAll([
        _kv('六亲', '$qin（以日干$dayGan${dayGanWx}为我）'),
        if (jiang.isNotEmpty) _kv('所临天将', jiang),
        _kv('与日干', rela),
        if (roles.isNotEmpty) _kv('本课角色', roles.join('、')),
        _kv('天地盘',
            '地盘${daliurenZhi[diPos]}位${tianPos >= 0 ? ' · 天盘临地盘${daliurenZhi[tianPos]}宫' : ''}'),
        if (relations.isNotEmpty) _kv('与他支', relations.join('、')),
      ]);
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$label · $zhi'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            if (info != null) ...[
              Text(info,
                  style: const TextStyle(
                      fontSize: 14.5, height: 1.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 8),
            ],
            // 本次课中的具体信息
            if (ctxRows.isNotEmpty) ...[
              const Text('📌 本次课中',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              ...ctxRows,
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 8),
            ],
            // 地支固有属性
            if (d == null)
              const Text('暂无详解')
            else ...[
              Text('五行：${d.$1} · 方位：${d.$2}',
                  style: const TextStyle(fontSize: 14.5)),
              const SizedBox(height: 8),
              const Text('🪧 类象',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(d.$3, style: const TextStyle(fontSize: 14.5, height: 1.6)),
              const SizedBox(height: 8),
              const Text('👥 人事',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(d.$4, style: const TextStyle(fontSize: 14.5, height: 1.6)),
              const SizedBox(height: 8),
              const Text('⚖️ 吉凶',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(d.$5, style: const TextStyle(fontSize: 14.5)),
            ],
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
        ],
      ),
    );
  }

  /// 详解弹窗内的一行「标签：值」
  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 62,
          child: Text(label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        ),
        Expanded(
          child: Text(value,
              style: const TextStyle(fontSize: 14, height: 1.5)),
        ),
      ]),
    );
  }


}
