/// 小六壬/大六壬自定义排盘 JSON 解析（兼容历史坏数据）。
///
/// 早期版本保存时手拼 JSON 少了内层大括号：
/// `{"xiaoLiuRen":"month":5,"day":4,...}`（非法 JSON），
/// 详情页/AI 上下文直接 jsonDecode 会失败，落入「排盘数据较早」兜底。
/// 这里统一读取时修复为 `{"xiaoLiuRen":{"month":5,"day":4,...}}`。
library;

import 'dart:convert';

const _customPaipanKeys = <String>['xiaoLiuRen', 'daLiuRen'];

/// 解析自定义排盘 JSON；无法识别或无法修复时返回 null。
Map<String, dynamic>? decodeCustomPaipanJson(String? paipanData) {
  if (paipanData == null) return null;
  final text = paipanData.trim();
  if (text.isEmpty) return null;

  for (final candidate in [text, _repairLegacyCustomJson(text)]) {
    if (candidate == null) continue;
    try {
      final decoded = jsonDecode(candidate);
      if (decoded is Map) {
        final map = decoded.cast<String, dynamic>();
        if (_customPaipanKeys.any(map.containsKey)) return map;
      }
    } catch (_) {
      // 尝试下一个候选（旧格式修复结果）
    }
  }
  return null;
}

/// 修复旧格式：`{"xiaoLiuRen":"month":5,...}` → `{"xiaoLiuRen":{"month":5,...}}`
String? _repairLegacyCustomJson(String text) {
  for (final key in _customPaipanKeys) {
    final prefix = '{"$key":';
    if (!text.startsWith(prefix) || !text.endsWith('}')) continue;
    final inner = text.substring(prefix.length, text.length - 1).trim();
    if (inner.isEmpty || inner.startsWith('{')) continue;
    return '{"$key":{$inner}}';
  }
  return null;
}
