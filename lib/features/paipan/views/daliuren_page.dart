// 落·乾坤 - 大六壬排盘页（基础版）
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../settings/settings_provider.dart';
import '../../cases/models/case_models.dart';
import '../../cases/widgets/save_case_dialog.dart';
import 'package:tyme/tyme.dart' as tyme;
import '../../../core/ui/app_ui.dart';
import '../engines/liuyao_date_helper.dart';
import '../../../shared/widgets/liuren_screenshot_templates.dart';
import '../../../shared/widgets/gua_screenshot_template.dart' show ScreenshotSource;
import '../../../shared/widgets/save_image_dialog.dart';
import '../../../shared/widgets/screenshot_utils.dart';
import '../utils/result_text.dart';
import '../widgets/daliuren_result_view.dart';
import '../widgets/paipan_inputs.dart';
import '../widgets/result_common.dart';

import "../engines/daliuren_engine.dart";

// 兼容旧引用：引擎与常量已拆分到 engines/daliuren_engine.dart
export "../engines/daliuren_engine.dart"
    show daliurenZhi, daliurenYueJiang, daliurenGenerals,
        DaLiuRenEngine, DaLiuRenResult;

class DaLiuRenPage extends StatefulWidget {
  const DaLiuRenPage({super.key});
  @override
  State<DaLiuRenPage> createState() => _DaLiuRenPageState();
}

class _DaLiuRenPageState extends State<DaLiuRenPage> {
  int _year = DateTime.now().year;
  int _month = DateTime.now().month;
  int _day = DateTime.now().day;
  int _hour = 0;
  int _dayGan = 0; // 甲
  int _dayZhi = 0; // 子
  /// 用户是否手动改过日干支（改过则以手动值为准，不再被日期覆盖）
  bool _dayManual = false;
  /// 子时归属：true=晚子（23-24，日柱用次日），false=早子（0-1，当日）
  bool _lateZi = true;
  static const _ganCN = ['甲','乙','丙','丁','戊','己','庚','辛','壬','癸'];
  DaLiuRenResult? _result;
  /// 保存图片专用模板的截图 key（仅在保存图片时按需构建）
  final _templateKey = GlobalKey();
  bool _showTemplate = false;
  bool _savingImage = false;

  /// 按干支字符串设置日干/日支下标（越界回退甲/子）
  void _setDayGanZhi(String gz) {
    final g = gz.isNotEmpty ? gz[0] : '甲';
    final zhi = gz.length > 1 ? gz[1] : '子';
    _dayGan = _ganCN.indexOf(g);
    if (_dayGan < 0) _dayGan = 0;
    _dayZhi = daliurenZhi.indexOf(zhi);
    if (_dayZhi < 0) _dayZhi = 0;
  }

  /// 应用日期选择器返回的日期：同步年月日并按日期重算日干支（恢复自动模式）
  void _applyPickedDate(DateTime picked) {
    final solar = tyme.SolarDay.fromYmd(picked.year, picked.month, picked.day);
    final gz = dayGanZhiFromTyme(solar);
    setState(() {
      _year = picked.year;
      _month = picked.month;
      _day = picked.day;
      _setDayGanZhi(gz);
      _dayManual = false;
    });
  }

  /// 用当前时间起课：自动定月份、时辰与日干支
  void _useNow() {
    final now = DateTime.now();
    final hourIdx = (now.hour == 23 || now.hour == 0)
        ? 0
        : ((now.hour + 1) ~/ 2) % 12;
    // 晚子时换日：23:00 后日柱取次日（受设置开关控制）
    final lateZi = now.hour >= 23;
    final wanZiShi = context.read<SettingsProvider>().wanZiShi;
    var solar = tyme.SolarDay.fromYmd(now.year, now.month, now.day);
    if (hourIdx == 0 && lateZi && wanZiShi) solar = solar.next(1);
    final gz = dayGanZhiFromTyme(solar);
    setState(() {
      _year = now.year;
      _month = now.month;
      _day = now.day;
      _hour = hourIdx;
      _lateZi = lateZi;
      _setDayGanZhi(gz);
      _dayManual = false;
    });
  }

  /// 大六壬说明弹窗（长说明收进弹窗，页面保持紧凑）
  void _showIntro() {
    final scheme = Theme.of(context).colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [
          Icon(Icons.info_outline, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          const Text('大六壬说明', style: TextStyle(fontSize: 17)),
        ]),
        content: SingleChildScrollView(
          child: Text(
            '大六壬为三式之一，以月将加时、天地盘、四课三传断吉凶。'
            '月将按节气中气换将、月将加时排天地盘、十干寄宫起四课、'
            '九宗门（贼克/比用/涉害/遥克/昴星/别责/八专/伏吟/返吟）起三传，'
            '十二天将按贵人临地盘卯至申顺布、酉至寅逆布，并配遁干/旬空/神煞。\n'
            '结果页会标注本次所用取传法（课体），仅供学习参考。',
            style: TextStyle(
              fontSize: 13,
              height: 1.7,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  void _calc() {
    // 晚子时换日（设置项）：子时且选「晚子」时，日柱与月将按次日取
    final wanZiShi = context.read<SettingsProvider>().wanZiShi;
    final baseDate = DateTime(_year, _month, _day);
    final useNextDay = _hour == 0 && _lateZi && wanZiShi;
    final date = useNextDay ? baseDate.add(const Duration(days: 1)) : baseDate;
    // 月将按**中气**换将（雨水后登明…大寒后神后），取起课日最近一个中气
    final yueJiangIdx = DaLiuRenEngine.yueJiangOf(date);
    final solar = tyme.SolarDay.fromYmd(date.year, date.month, date.day);
    final monthGz = monthGanZhiFromTyme(solar);
    final monthZhi = monthGz.length > 1 ? monthGz[1] : '';
    final monthZhiIdx = daliurenZhi.indexOf(monthZhi);
    // 日干支：默认随所选日期自动计算；用户手动改过日干/日支时以手动值为准
    var dayGanIdx = _dayGan;
    var dayZhiIdx = _dayZhi;
    if (!_dayManual) {
      final daySolar =
          useNextDay ? tyme.SolarDay.fromYmd(_year, _month, _day).next(1)
                     : tyme.SolarDay.fromYmd(_year, _month, _day);
      final gz = dayGanZhiFromTyme(daySolar);
      final g = _ganCN.indexOf(gz.isNotEmpty ? gz[0] : '甲');
      final zh = daliurenZhi.indexOf(gz.length > 1 ? gz[1] : '子');
      dayGanIdx = g >= 0 ? g : 0;
      dayZhiIdx = zh >= 0 ? zh : 0;
    }
    setState(() {
      _dayGan = dayGanIdx;
      _dayZhi = dayZhiIdx;
      // 四柱：年/月柱取起课日的节气干支，时柱按五鼠遁
      final scd = solar.getSixtyCycleDay();
      _result = DaLiuRenEngine.byHour(
        _hour, date.month,
        dayGan: _ganCN[dayGanIdx],
        dayZhi: daliurenZhi[dayZhiIdx],
        monthZhiIdx: monthZhiIdx >= 0 ? monthZhiIdx : null,
        yueJiangIdx: yueJiangIdx,
        yearGanZhi: scd.getYear().getName(),
        monthGanZhi: scd.getMonth().getName(),
        hourGanZhi: DaLiuRenEngine.hourGanZhiOf(
            '${_ganCN[dayGanIdx]}${daliurenZhi[dayZhiIdx]}', _hour),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).colorScheme.onSurface;

    return SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 输入区 Card（与六爻/梅花/八字一致）
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 日干支来源：自动 / 手动（手动时才展开日干、日支选项）
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SegmentedPill<bool>(
                            value: _dayManual,
                            onChanged: (manual) => setState(() {
                              _dayManual = manual;
                              if (!manual) {
                                // 恢复自动日干支：按当前所选日期重算
                                final solar =
                                    tyme.SolarDay.fromYmd(_year, _month, _day);
                                _setDayGanZhi(dayGanZhiFromTyme(solar));
                              }
                            }),
                            segments: const [
                              AppSegment(value: false, label: '自动日干支'),
                              AppSegment(value: true, label: '手动日干支'),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '大六壬说明',
                        icon: const Icon(Icons.info_outline, size: 20),
                        onPressed: _showIntro,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  PaipanDateField(
                    date: DateTime(_year, _month, _day),
                    onChanged: _applyPickedDate,
                    onNow: _useNow,
                  ),
                  // 仅手动日干支时展开日干 / 日支选择（自动时按日期推算，页面更紧凑）
                  if (_dayManual) ...[
                    const SizedBox(height: 10),
                    PaipanOptionChips(
                      label: '日干（定四课）',
                      options: _ganCN,
                      selectedIndex: _dayGan,
                      onChanged: (i) => setState(() {
                        _dayGan = i;
                        _dayManual = true;
                      }),
                    ),
                    const SizedBox(height: 8),
                    PaipanOptionChips(
                      label: '日支',
                      options: daliurenZhi,
                      selectedIndex: _dayZhi,
                      onChanged: (i) => setState(() {
                        _dayZhi = i;
                        _dayManual = true;
                      }),
                    ),
                  ],
                  const SizedBox(height: 10),
                  PaipanHourChips(
                    hourIndex: _hour,
                    onChanged: (i) => setState(() => _hour = i),
                  ),
                  // 子时归属（仅子时显示）：晚子（23-24，日柱用次日）/ 早子（0-1，当日）
                  if (_hour == 0) ...[
                    const SizedBox(height: 10),
                    Text('子时归属',
                        style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedPill<bool>(
                        value: _lateZi,
                        onChanged: (late) => setState(() => _lateZi = late),
                        segments: const [
                          AppSegment(value: true, label: '晚子 23-24（日柱用次日）'),
                          AppSegment(value: false, label: '早子 0-1（用当日日柱）'),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  PaipanSubmitButton(onPressed: _calc),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 结果（淡入动画）
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOut,
            child: _result != null
                ? KeyedSubtree(
                    key: ValueKey(_result),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RepaintBoundary(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ResultHeader(
                                title: '大六壬 · 排盘结果',
                                icon: Icons.hub_outlined,
                                trailing: Text('课体 ${_result!.keTi}',
                                    style: TextStyle(
                                        fontSize: 13, color: t.withAlpha(160))),
                              ),
                              ResultInfoWrap(children: [
                                ResultTag(label: '方式', value: _result!.method),
                                ResultTag(
                                    label: '月将',
                                    value:
                                        '${daliurenYueJiang[_result!.yueJiang]}临${_result!.yueJiangZhi}'),
                                ResultTag(
                                    label: '贵人',
                                    value:
                                        '${_result!.guiRen}·${_result!.hourIndex >= 3 && _result!.hourIndex <= 8 ? '昼' : '夜'}'),
                                ResultTag(
                                    label: '旬空',
                                    value: _result!.xunKong.join(' ')),
                              ]),
                              // 结果视图已平铺化（无外层 Card），直接排在结果信息下方
                              DaLiuRenResultView(result: _result!),
                              const SizedBox(height: 10),
                              ResultActionGrid(
                                onClear: () => setState(() => _result = null),
                                onCopy: () => _copy(),
                                onSaveCase: _saveCase,
                                onSaveImage: () => _saveImage(),
                                savingImage: _savingImage,
                              ),
                              const ResultHint(),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                        if (_showTemplate)
                          ScreenshotSource(
                            boundaryKey: _templateKey,
                            child: DaLiuRenScreenshotTemplate(
                              timeText:
                                  '${_year}-${_month.toString().padLeft(2, '0')}-'
                                  '${_day.toString().padLeft(2, '0')} ${PaipanHourChips.hourNames[_result!.hourIndex]}时',
                              lunarText: _lunarText(),
                              result: _result!,
                              hints: daliurenDuanKeHints(_result!),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  void _saveCase() {
    final r = _result;
    if (r == null) return;
    showSaveCaseDialog(
      context: context,
      defaultTitle: '大六壬 · ${r.chuChuan}传',
      createCase: (input) => CaseModel.fromDaLiuRenResult(
        result: r,
        title: input.title,
        notes: input.notes,
        askObject: input.askObject,
        askEvent: input.askEvent,
      ),
    );
  }

  /// 复制结果到剪贴板（与六爻一致）
  Future<void> _copy() async {
    final r = _result;
    if (r == null) return;
    await Clipboard.setData(ClipboardData(text: buildDaLiuRenResultText(r)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('排盘结果已复制到剪贴板'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// 农历文本（截图用）：农历 X月X日
  String _lunarText() {
    try {
      final solar = tyme.SolarDay.fromYmd(_year, _month, _day);
      final lunar = solar.getLunarDay();
      const months = ['正', '二', '三', '四', '五', '六', '七', '八', '九', '十', '冬', '腊'];
      const tens = ['初', '十', '廿', '三'];
      final d = lunar.getDay();
      final dayText = d <= 10
          ? '${tens[0]}${['十', '一', '二', '三', '四', '五', '六', '七', '八', '九', '十'][d % 11]}'
          : '${tens[d ~/ 10]}${['', '一', '二', '三', '四', '五', '六', '七', '八', '九'][d % 10]}';
      final m = lunar.getMonth().abs();
      return '农历${lunar.getYear()}年${months[m - 1]}月$dayText';
    } catch (_) {
      return '';
    }
  }

  /// 保存结果图片（离屏模板仅在点击保存时按需构建）
  Future<void> _saveImage() async {
    if (_savingImage) return;
    setState(() {
      _savingImage = true;
      _showTemplate = true;
    });
    try {
      // 等待按需构建的离屏模板完成布局与绘制
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _templateKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('截图失败：未找到排盘结果')),
          );
        }
        return;
      }
      final pngBytes = await captureBoundaryPng(boundary);
      if (!mounted) return;
      setState(() => _showTemplate = false);
      if (pngBytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('保存图片失败：无法生成图片')),
        );
        return;
      }
      final savedPath = await saveImageWithDialog(
        context: context,
        pngBytes: pngBytes,
        defaultFileName: buildImageFileName('大六壬_三传'),
      );
      if (savedPath != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('图片已保存: $savedPath')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存图片失败: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _savingImage = false;
          _showTemplate = false;
        });
      }
    }
  }
}
