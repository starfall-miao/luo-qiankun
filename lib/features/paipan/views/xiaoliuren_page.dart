// 落·乾坤 - 小六壬排盘页
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../../../shared/widgets/liuren_screenshot_templates.dart';
import '../../../shared/widgets/gua_screenshot_template.dart' show ScreenshotSource;
import '../../../shared/widgets/save_image_dialog.dart';

import '../../calendar/views/calendar_picker_dialog.dart';
import '../../cases/providers/case_provider.dart';
import '../../cases/models/case_models.dart';
import '../engines/xiaoliuren_engine.dart';
import '../../../core/utils/dialog_utils.dart';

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
  /// 保存图片专用模板 key（屏幕外渲染，固定 400 宽国风浅色）
  final _templateKey = GlobalKey();

  static const _hours = ['子时', '丑时', '寅时', '卯时', '辰时', '巳时',
    '午时', '未时', '申时', '酉时', '戌时', '亥时'];

  @override
  void dispose() {
    _n1.dispose(); _n2.dispose(); _n3.dispose();
    super.dispose();
  }

  Color _palmColor(String gb) {
    if (gb == '吉') return const Color(0xFF2E7D32);
    if (gb == '凶') return const Color(0xFFC62828);
    return const Color(0xFFEF6C00);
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

  void _save() {
    final r = _result;
    if (r == null) return;
    // 与六爻一致的保存弹窗：可填标题/占问对象/事件/备注
    final titleCtrl =
        TextEditingController(text: '小六壬 · ${r.resultPalm.name}');
    final notesCtrl = TextEditingController();
    final askObjectCtrl = TextEditingController();
    final askEventCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('保存卦例'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: '标题', hintText: '为卦例取个名字'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: askObjectCtrl,
                decoration: const InputDecoration(labelText: '占问对象（可选）', hintText: '如：朋友 / 家人 / 工作 / 房贷'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: askEventCtrl,
                decoration: const InputDecoration(labelText: '占问事件（可选）', hintText: '如：是否应该换工作'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: '备注（可选）', hintText: '补充说明'),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final cm = CaseModel(
                id: DateTime.now().millisecondsSinceEpoch,
                title: titleCtrl.text.trim().isEmpty
                    ? '小六壬 · ${r.resultPalm.name}'
                    : titleCtrl.text.trim(),
                guaName: r.resultPalm.name,
                guaGong: r.resultPalm.element,
                method: '小六壬（${r.method}）',
                // 注意：必须用 jsonEncode 生成完整对象（旧实现手拼 "key":value 少了
                // 外层 {}，导致 {"xiaoLiuRen":"month":5,…} 非法 JSON，详情页解析失败）
                paipanData: jsonEncode({'xiaoLiuRen': r.toJson()}),
                askObject: askObjectCtrl.text.trim().isEmpty ? null : askObjectCtrl.text.trim(),
                askEvent: askEventCtrl.text.trim().isEmpty ? null : askEventCtrl.text.trim(),
                notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                caseType: CaseType.xiaoliuren,
              );
              context.read<CaseProvider>().addCase(cm);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('已保存到卦例库')),
              );
            },
            child: const Text('保存'),
          ),
        ],
      ),
    ).whenComplete(() => disposeDialogControllersLater(
        [titleCtrl, notesCtrl, askObjectCtrl, askEventCtrl]));
  }

  /// 保存结果图片
  Future<void> _saveImage() async {
    try {
      final boundary =
          _templateKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();
      if (!mounted) return;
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
    }
  }

  /// 分享结果到剪贴板
  Future<void> _share() async {
    final r = _result;
    if (r == null) return;
    final palm = r.resultPalm;
    final buf = StringBuffer()
      ..writeln('【落·乾坤】小六壬排盘结果')
      ..writeln('━━━━━━━━━━━━━━')
      ..writeln('最终落位：${palm.name}（${palm.goodBad}）')
      ..writeln('五行：${palm.element} · 方位：${palm.direction}')
      ..writeln('起课：农历${r.month}月${r.day}日 ${['子','丑','寅','卯','辰','巳','午','未','申','酉','戌','亥'][r.hour]}时 · ${r.method}')
      ..writeln('━━━━━━━━━━━━━━')
      ..writeln('象义：${palm.meaning}')
      ..writeln('断语：${palm.advice}')
      ..writeln('━━━━━━━━━━━━━━')
      ..writeln('—— 来自「落·乾坤」');
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('排盘结果已复制到剪贴板'), duration: Duration(seconds: 2)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).colorScheme.onSurface;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF2C2C2C) : const Color(0xFFF9F6F2);
    final b = isDark ? const Color(0xFF444444) : const Color(0xFFE0D5C8);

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
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                RepaintBoundary(
                  key: _shotKey,
                  child: _resultCard(_result!, p, t, b, isDark),
                ),
                // 保存图片专用模板（屏幕外，信息更全、版式更紧凑）
                ScreenshotSource(
                  boundaryKey: _templateKey,
                  child: XiaoLiuRenScreenshotTemplate(
                    timeText: '$_year-${_month.toString().padLeft(2, '0')}-'
                        '${_day.toString().padLeft(2, '0')} '
                        '${const ['子','丑','寅','卯','辰','巳','午','未','申','酉','戌','亥'][_hour]}时',
                    lunarText: '农历${_result!.month}月${_result!.day}日',
                    result: _result!,
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                child: TextButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                  label: const Text('保存卦例'),
                style: TextButton.styleFrom(foregroundColor: t.withAlpha(200)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton.icon(
                  onPressed: _saveImage,
                  icon: const Icon(Icons.image_outlined, size: 16),
                  label: const Text('保存图片'),
                  style: TextButton.styleFrom(foregroundColor: t.withAlpha(200)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.share_outlined, size: 16),
                  label: const Text('分享'),
                  style: TextButton.styleFrom(foregroundColor: t.withAlpha(200)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => setState(() => _result = null),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('清空'),
                  style: TextButton.styleFrom(foregroundColor: t.withAlpha(200)),
                ),
              ),
            ]),
              ]),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _resultCard(XiaoLiuRenResult r, Color p, Color t, Color b, bool dark) {
    final palm = r.resultPalm;
    final color = _palmColor(palm.goodBad);
    final bg = dark ? const Color(0xFF2C2C2C) : const Color(0xFFF9F6F2);
    return Card(
      child: InkWell(
        onTap: () => _showPalmDetail(r),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // 大标题（保存图片/分享更醒目）
          Row(children: [
            Icon(Icons.back_hand_outlined, size: 16, color: p),
            const SizedBox(width: 6),
            Text('小六壬排盘',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: p)),
            const Spacer(),
            Text('$_year年$_month月$_day日',
                style: TextStyle(fontSize: 11, color: t.withAlpha(140))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Text('最终落位：', style: TextStyle(fontSize: 14, color: t.withAlpha(150))),
            Text('${palm.name}（${palm.goodBad}）',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ]),
          const SizedBox(height: 6),
          Text('五行：${palm.element} · 起课方式：${r.method}',
              style: TextStyle(fontSize: 12, color: t.withAlpha(150))),
          const SizedBox(height: 8),
          // 三盘掌诀
          Row(children: [
            _miniPalm('月', r.monthPalm, p, t, bg, b),
            const SizedBox(width: 6),
            _miniPalm('日', r.dayPalm, p, t, bg, b),
            const SizedBox(width: 6),
            _miniPalm('时', palm, p, t, bg, b),
          ]),
          const SizedBox(height: 10),
          // 象义
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withAlpha(50)),
            ),
            child: Text(palm.meaning,
                style: TextStyle(fontSize: 13, height: 1.6, color: t.withAlpha(200))),
          ),
          if (palm.direction.isNotEmpty || palm.advice.isNotEmpty) ...[
            const SizedBox(height: 10),
            // 方位
            Row(children: [
              Icon(Icons.explore_outlined, size: 14, color: color),
              const SizedBox(width: 6),
              Text('方位：${palm.direction} · 五行：${palm.element}',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: t.withAlpha(190))),
            ]),
            const SizedBox(height: 6),
            // 断语
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.withAlpha(8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: b.withAlpha(60)),
              ),
              child: Text('断语：${palm.advice}',
                  style: TextStyle(fontSize: 12.5, height: 1.6, color: t.withAlpha(190))),
            ),
            const SizedBox(height: 10),
            // 六掌诀环形图
            _palmRing(r, p, t, bg, b),
          ],
        ]),
        ),
      ),
    );
  }

  /// 六掌诀环形图（当前落位高亮，标注月/日/时落点）
  Widget _palmRing(XiaoLiuRenResult r, Color p, Color t, Color bg, Color b) {
    final resultIdx = r.resultPos;
    // 用 List 收集：月/日/时同落一宫时不能互相覆盖（Map 同键后者覆盖前者，
    // 逢六的日子「月」标签会被「日」吃掉）
    final marks = <int, List<String>>{};
    marks.putIfAbsent(r.monthPos, () => []).add('月');
    marks.putIfAbsent(r.dayPos, () => []).add('日');
    marks.putIfAbsent(r.resultPos, () => []).add('终');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('六掌诀位置', style: TextStyle(fontSize: 11, color: t.withAlpha(130))),
      const SizedBox(height: 6),
      Row(
        children: List.generate(6, (i) {
          final palm = xiaoliurenPalms[i];
          final isResult = i == resultIdx;
          final color = _palmColor(palm.goodBad);
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: isResult ? color.withAlpha(35) : bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: isResult ? color : b.withAlpha(60),
                    width: isResult ? 2 : 1),
              ),
              child: Column(children: [
                Text(palm.name,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: isResult ? FontWeight.bold : FontWeight.normal,
                        color: isResult ? color : t.withAlpha(170))),
                if (marks.containsKey(i))
                  Text(marks[i]!.join('/'),
                      style: TextStyle(
                          fontSize: 9, fontWeight: FontWeight.bold, color: p)),
              ]),
            ),
          );
        }),
      ),
      const SizedBox(height: 4),
      Text('顺时针起课：月→日→时，最终落"终"',
          style: TextStyle(fontSize: 10, color: t.withAlpha(120))),
    ]);
  }

  /// 掌诀详情弹窗
  void _showPalmDetail(XiaoLiuRenResult r) {
    final palm = r.resultPalm;
    final color = _palmColor(palm.goodBad);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${palm.name}（${palm.goodBad}）',
            style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('五行：${palm.element} · 方位：${palm.direction}',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            Text('象义', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(palm.meaning, style: const TextStyle(fontSize: 13, height: 1.6)),
            const SizedBox(height: 10),
            Text('断语', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(palm.advice, style: const TextStyle(fontSize: 13, height: 1.6)),
            const SizedBox(height: 10),
            Text('起课：农历${r.month}月${r.day}日 ${['子','丑','寅','卯','辰','巳','午','未','申','酉','戌','亥'][r.hour]}时 · ${r.method}',
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
        ],
      ),
    );
  }

  Widget _miniPalm(String label, XiaoLiuRenName n, Color p, Color t, Color bg, Color b) {
    final color = _palmColor(n.goodBad);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: b.withAlpha(80))),
        child: Column(children: [
          Text(label, style: TextStyle(fontSize: 11, color: t.withAlpha(130))),
          const SizedBox(height: 2),
          Text(n.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }
}
