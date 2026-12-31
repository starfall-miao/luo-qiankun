// 统一保存卦例弹窗
//
// 六爻 / 梅花 / 八字 / 小六壬 / 大六壬 共用同一套保存交互：
//   · 标题（必填）+ 占问对象 + 占问事件 + 备注
//   · 内容可滚动，软键盘弹出时不溢出
//   · 创建并写入 CaseProvider 失败时给出提示
//   · 关闭动画结束后统一释放 TextEditingController

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/dialog_utils.dart';
import '../../../core/utils/logger.dart';
import '../models/case_models.dart';
import '../providers/case_provider.dart';

/// 保存弹窗返回的表单内容。
class CaseSaveInput {
  const CaseSaveInput({
    required this.title,
    this.askObject,
    this.askEvent,
    this.notes,
  });

  final String title;
  final String? askObject;
  final String? askEvent;
  final String? notes;
}

/// 安全提示：宿主页面可能已销毁或测试环境没有 Scaffold，忽略提示失败。
void _showSnack(BuildContext context, String message, {int seconds = 2}) {
  if (!context.mounted) return;
  try {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: seconds),
      ),
    );
  } catch (_) {
    // 无可用 ScaffoldMessenger / Scaffold 时不影响已完成的保存操作
  }
}

/// 打开保存卦例弹窗。
///
/// [createCase] 负责把表单内容转成 [CaseModel]（各术数用各自的工厂方法）。
/// 弹窗内完成写入与提示；调用方无需再处理。
Future<void> showSaveCaseDialog({
  required BuildContext context,
  required String defaultTitle,
  required CaseModel Function(CaseSaveInput input) createCase,
  String dialogTitle = '保存卦例',
}) async {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController(text: defaultTitle);
  final askObjectCtrl = TextEditingController();
  final askEventCtrl = TextEditingController();
  final notesCtrl = TextEditingController();

  String? trimmed(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(dialogTitle),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleCtrl,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '标题',
                  hintText: '为卦例取个名字',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? '请输入标题' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: askObjectCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '占问对象（可选）',
                  hintText: '如：朋友 / 家人 / 工作 / 房贷',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: askEventCtrl,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  labelText: '占问事件（可选）',
                  hintText: '如：是否应该换工作',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: notesCtrl,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  labelText: '备注（可选）',
                  hintText: '补充说明',
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            final input = CaseSaveInput(
              title: titleCtrl.text.trim(),
              askObject: trimmed(askObjectCtrl),
              askEvent: trimmed(askEventCtrl),
              notes: trimmed(notesCtrl),
            );
            try {
              final provider = context.read<CaseProvider>();
              final model = createCase(input);
              // addCase 先同步写入内存列表，再异步落库；不阻塞弹窗，
              // 但成功提示延迟到写库结果返回，失败时明确告知用户。
              final saveFuture = provider.addCase(model);
              Logger.instance.info('保存卦例: ${model.title}');
              if (ctx.mounted) Navigator.pop(ctx);
              saveFuture.then((persisted) {
                if (!context.mounted) return;
                _showSnack(
                  context,
                  persisted
                      ? '已保存到卦例库，可到卦例页查看详情和 AI 解卦'
                      : '写入本地数据库失败：本次会话仍可在卦例页看到，重启后可能丢失',
                  seconds: persisted ? 3 : 5,
                );
              });
            } catch (e, st) {
              Logger.instance.error('保存卦例失败', '$e\n$st');
              _showSnack(context, '保存卦例失败: $e');
            }
          },
          child: const Text('保存'),
        ),
      ],
    ),
  );

  disposeDialogControllersLater(
      [titleCtrl, askObjectCtrl, askEventCtrl, notesCtrl]);
}
