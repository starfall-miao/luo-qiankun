// 落·乾坤 - 小六壬排盘页
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../../../shared/widgets/gua_screenshot_template.dart' show ScreenshotSource;
import '../../../shared/widgets/liuren_screenshot_templates.dart';
import '../../../shared/widgets/save_image_dialog.dart';
import '../../../shared/widgets/screenshot_utils.dart';

import '../../calendar/views/calendar_picker_dialog.dart';
import '../../cases/models/case_models.dart';
import '../../cases/widgets/save_case_dialog.dart';
import '../engines/xiaoliuren_engine.dart';
import '../utils/result_text.dart';
import '../widgets/result_common.dart';
import '../widgets/xiaoliuren_result_view.dart';

/// 小六壬排盘页
class XiaoLiuRenPage extends StatefulWidget {
  const XiaoLiuRenPage({super.key});
  @override
  State<XiaoLiuRenPage> createState() => _XiaoLiuRenPageState();
}

class _XiaoLiuRenPageState extends State<XiaoLiuRenPage> {
  int _method = 0; // 0月日时 1随机 2数字
  int _year = DateTime.now().year;
  int _month = DateTime.now().month;
  int _day = DateTime.now().day;
  int _hour = 0;
  final _n1 = TextEditingController();
  final _n2 = TextEditingController();
  final _n3 = TextEditingController();
  XiaoLiuRenResult? _result;
  final _shotKey = GlobalKey();
  /// 保存图片专用模板 key（按需渲染，固定 400 宽国风浅色）
  final _templateKey = GlobalKey();
  /// 截图模板是否已构建（仅保存图片期间为 true，避免常驻离屏渲染）
  bool _showTemplate = false;
  bool _savingImage = false;

  static const _hours = ['子时', '丑时', '寅时', '卯时', '辰时', '巳时',
    '午时', '未时', '申时', '酉时', '戌时', '亥时'];

  @override
  void dispose() {
    _n1.dispose(); _n2.dispose(); _n3.dispose();
    super.dispose();
  }

  void _calc() {
    XiaoLiuRenResult r;
    switch (_method) {
      case 0:
        // 小六壬以**农历**月日起课（正月起大安、月上起日、日上起时）；
        // 引擎内部把所选公历日期换算为农历（旧实现直接用公历月日，会错位）
        r = XiaoLiuRenEngine.byDateTime(
            DateTime(_year, _month, _day), _hour);
        break;
      case 1:
        r = XiaoLiuRenEngine.random();
        break;
      default:
        // 数字起课：用户未填时提示，不默认取数
        final n1t = _n1.text.trim();
        final n2t = _n2.text.trim();
        final n3t = _n3.text.trim();
        if (n1t.isEmpty || n2t.isEmpty || n3t.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请填写三个数字后再排盘（数一/数二/数三）'),
                duration: Duration(seconds: 2)),
          );
          return;
        }
        final n1 = int.tryParse(n1t) ?? 0;
        final n2 = int.tryParse(n2t) ?? 0;
        final n3 = int.tryParse(n3t) ?? 0;
        if (n1 == 0 || n2 == 0 || n3 == 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请输入有效的正整数（不能为 0）'),
                duration: Duration(seconds: 2)),
          );
          return;
        }
        r = XiaoLiuRenEngine.byNumbers(n1, n2, n3);
    }
    setState(() => _result = r);
  }

  Future<void> _save() async {
    final r = _result;
    if (r == null) return;
    await showSaveCaseDialog(
      context: context,
      defaultTitle: '小六壬 · ${r.resultPalm.name}',
      createCase: (input) => CaseModel.fromXiaoLiuRenResult(
        result: r,
        title: input.title,
        notes: input.notes,
        askObject: input.askObject,
        askEvent: input.askEvent,
      ),
    );
  }

  /// 保存结果图片（截图模板按需构建，避免每帧渲染离屏模板）
  Future<void> _saveImage() async {
    if (_savingImage) return;
    setState(() {
      _savingImage = true;
      _showTemplate = true;
    });
    try {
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
      if (pngBytes == null || !mounted) return;
      final savedPath = await saveImageWithDialog(
        context: context,
        pngBytes: pngBytes,
        defaultFileName: buildImageFileName(
            '小六壬_${_result?.resultPalm.name ?? "结果"}'),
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

  /// 复制结果到剪贴板（与六爻「复制结果」一致）
  Future<void> _copy() async {
    final r = _result;
    if (r == null) return;
    await Clipboard.setData(ClipboardData(text: buildXiaoLiuRenResultText(r)));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('排盘结果已复制到剪贴板'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).colorScheme.onSurface;
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    final b = Theme.of(context).colorScheme.outlineVariant;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 输入区 Card（与六爻梅花一致）
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
          // 起课方式
          Wrap(
            spacing: 8,
            children: List.generate(3, (i) {
              final labels = ['月日时起课', '随机起课', '数字起课'];
              return ChoiceChip(
                label: Text(labels[i], style: TextStyle(fontSize: 12, color: _method == i ? p : t)),
                selected: _method == i,
                onSelected: (_) => setState(() => _method = i),
                selectedColor: p.withAlpha(40),
                backgroundColor: bg,
                side: BorderSide(color: _method == i ? p : b, width: 1),
              );
            }),
          ),
          const SizedBox(height: 12),

          // 日期选择 + 时辰（与六爻梅花一致的时间选择器）
          if (_method == 0) ...[
            // 使用当前时间
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() {
                  final now = DateTime.now();
                  _year = now.year;
                  _month = now.month;
                  _day = now.day;
                  _hour = (now.hour == 23 || now.hour == 0)
                      ? 0
                      : ((now.hour + 1) ~/ 2) % 12;
                }),
                icon: const Icon(Icons.schedule, size: 16),
                label: const Text('使用当前时间', style: TextStyle(fontSize: 13)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
            // 日期选择
            InkWell(
              onTap: () async {
                final picked = await showDialog<DateTime>(
                  context: context,
                  builder: (_) => const CalendarPickerDialog(),
                );
                if (picked != null && mounted) {
                  setState(() {
                    _year = picked.year;
                    _month = picked.month;
                    _day = picked.day;
                  });
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: b.withAlpha(80)),
                ),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined, size: 18, color: p),
                  const SizedBox(width: 10),
                  Text('$_year年$_month月$_day日',
                      style: TextStyle(fontSize: 15, color: t)),
                  const Spacer(),
                  Icon(Icons.arrow_drop_down, color: t.withAlpha(120)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            Text('时辰', style: TextStyle(fontSize: 12, color: t.withAlpha(150))),
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: List.generate(12, (i) {
                final sel = _hour == i;
                const ranges = ['23-01', '01-03', '03-05', '05-07', '07-09', '09-11',
                                '11-13', '13-15', '15-17', '17-19', '19-21', '21-23'];
                return ChoiceChip(
                  label: Text('${_hours[i].replaceAll('时', '')} ${ranges[i]}',
                      style: TextStyle(fontSize: 10.5, color: sel ? p : t)),
                  selected: sel,
                  onSelected: (_) => setState(() => _hour = i),
                  selectedColor: p.withAlpha(40),
                  backgroundColor: bg,
                  side: BorderSide(color: sel ? p : b, width: 1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  visualDensity: VisualDensity.compact,
                );
              }),
            ),
          ] else if (_method == 2) ...[
            Row(children: [
              Expanded(child: TextField(controller: _n1, decoration: const InputDecoration(labelText: '数一', hintText: '请输入', isDense: true), keyboardType: TextInputType.number)),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _n2, decoration: const InputDecoration(labelText: '数二', hintText: '请输入', isDense: true), keyboardType: TextInputType.number)),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _n3, decoration: const InputDecoration(labelText: '数三', hintText: '请输入', isDense: true), keyboardType: TextInputType.number)),
            ]),
          ],

          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _calc,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('排盘'),
            style: ElevatedButton.styleFrom(backgroundColor: p, foregroundColor: Colors.white),
          ),
              ],  // Card 内 Column children
            ),  // Column
          ),  // Padding
        ),  // Card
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
                          key: _shotKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ResultHeader(
                                title: '小六壬 · 排盘结果',
                                icon: Icons.back_hand_outlined,
                                trailing: Text(
                                  '$_year年$_month月$_day日',
                                  style: TextStyle(
                                      fontSize: 11, color: t.withAlpha(140)),
                                ),
                              ),
                              ResultInfoWrap(
                                children: [
                                  ResultTag(
                                      label: '方式', value: _result!.method),
                                  ResultTag(
                                      label: '五行',
                                      value: _result!.resultPalm.element),
                                  ResultTag(
                                      label: '方位',
                                      value: _result!.resultPalm.direction),
                                ],
                              ),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: XiaoLiuRenResultView(result: _result!),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        ResultActionGrid(
                          onClear: () => setState(() => _result = null),
                          onCopy: _copy,
                          onSaveCase: _save,
                          onSaveImage: _saveImage,
                          savingImage: _savingImage,
                        ),
                        const ResultHint(),
                        // 截图专用模板：仅保存图片时按需构建，平时不参与布局/绘制
                        if (_showTemplate)
                          ScreenshotSource(
                            boundaryKey: _templateKey,
                            child: XiaoLiuRenScreenshotTemplate(
                              timeText:
                                  '$_year-${_month.toString().padLeft(2, '0')}-'
                                  '${_day.toString().padLeft(2, '0')} '
                                  '${const ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'][_hour]}时',
                              lunarText:
                                  '农历${_result!.month}月${_result!.day}日',
                              result: _result!,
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
}
