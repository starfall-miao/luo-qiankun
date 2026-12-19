import 'package:flutter/material.dart';

/// 弹窗关闭后释放其 TextEditingController。
///
/// 不能直接用 `showDialog(...).whenComplete(ctrl.dispose)`：showDialog 的
/// Future 在 pop 时立即完成，而弹窗的退场动画（约 150ms）期间组件树仍在，
/// EditableText 在 unmount 时会调用 `controller.removeListener`，对已
/// dispose 的 ChangeNotifier 会触发断言。延迟到动画结束后再释放。
void disposeDialogControllersLater(List<TextEditingController> controllers) {
  Future<void>.delayed(const Duration(milliseconds: 300), () {
    for (final c in controllers) {
      c.dispose();
    }
  });
}
