// 截图/保存图片时的通用工具：
//   · 根据内容尺寸自动收敛 pixelRatio，避免长图以 3x 渲染导致内存峰值与掉帧
//   · 统一释放 ui.Image

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// 根据边界尺寸计算安全的像素倍率。
///
/// 桌面/高分屏下长图（如八字、大六壬结果）以固定 3x 渲染会产生数千万像素，
/// 既拖慢 PNG 编码也容易造成掉帧；这里按最大像素数上限反推倍率。
double screenshotPixelRatio(
  RenderRepaintBoundary boundary, {
  double preferred = 2.5,
  double maxPixels = 5000000,
}) {
  final size = boundary.size;
  final pixels = size.width * size.height;
  if (!pixels.isFinite || pixels <= 0) return preferred;
  final ratio = math.sqrt(maxPixels / pixels);
  if (!ratio.isFinite || ratio <= 0) return preferred;
  return math.min(preferred, math.max(1.0, ratio));
}

/// 把 RepaintBoundary 截成 PNG 字节；失败返回 null。
Future<Uint8List?> captureBoundaryPng(
  RenderRepaintBoundary boundary, {
  double preferredPixelRatio = 2.5,
}) async {
  final ratio = screenshotPixelRatio(boundary, preferred: preferredPixelRatio);
  final image = await boundary.toImage(pixelRatio: ratio);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
