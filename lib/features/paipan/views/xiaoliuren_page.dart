// 落·乾坤 - 小六壬排盘页
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../../../core/ui/app_ui.dart';
import '../../../shared/widgets/gua_screenshot_template.dart' show ScreenshotSource;
import '../../../shared/widgets/liuren_screenshot_templates.dart';
import '../../../shared/widgets/save_image_dialog.dart';
import '../../../shared/widgets/screenshot_utils.dart';

import '../../cases/models/case_models.dart';
import '../../cases/widgets/save_case_dialog.dart';
import '../engines/xiaoliuren_engine.dart';
import '../utils/result_text.dart';
import '../widgets/paipan_inputs.dart';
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

  @override
  void dispose() {
    _n1.dispose(); _n2.dispose(); _n3.dispose();
    super.dispose();
  }

  /// 用当前时间填入日期与时辰（只填数据，不自动起课）
  void _useNow() {
    final now = DateTime.now();
    setState(() {
      _year = now.year;
      _month = now.month;
      _day = now.day;
      _hour = (now.hour == 23 || now.hour == 0)
          ? 0
          : ((now.hour + 1) ~/ 2) % 12;
    });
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
    final t = Theme.of(context).colorScheme.onSurface;

    return SingleChildScrollView(
      padding: EdgeInsets.zero,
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
          // 起课方式（FlClash 分段控件）
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedPill<int>(
              value: _method,
              onChanged: (i) => setState(() => _method = i),
              segments: const [
                AppSegment(value: 0, label: '月日时起课'),
                AppSegment(value: 1, label: '随机起课'),
                AppSegment(value: 2, label: '数字起课'),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 日期选择 + 时辰（与六爻梅花共用同一套控件）
          if (_method == 0) ...[
            PaipanDateField(
              date: DateTime(_year, _month, _day),
              onChanged: (d) => setState(() {
                _year = d.year;
                _month = d.month;
                _day = d.day;
              }),
              onNow: _useNow,
            ),
            const SizedBox(height: 10),
            PaipanHourChips(
              hourIndex: _hour,
              onChanged: (i) => setState(() => _hour = i),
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
          PaipanSubmitButton(onPressed: _calc),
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
                                      fontSize: 13, color: t.withAlpha(150)),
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
                              // 结果视图已平铺化（无外层 Card），直接排在结果信息下方
                              XiaoLiuRenResultView(result: _result!),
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
                                  '${PaipanHourChips.hourNames[_hour]}时',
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
