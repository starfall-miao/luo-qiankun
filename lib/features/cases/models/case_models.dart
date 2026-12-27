import 'dart:convert';
import '../../paipan/models/paipan_result.dart';
import '../../paipan/models/gua_model.dart';

// 卦名中文映射已上移到 paipan/models/gua_model.dart（单一来源），
// 此处再导出，既有 import 方无需改动。
export '../../paipan/models/gua_model.dart' show guaNameCN, guaNameToCN;
import '../../paipan/models/bazi_models.dart';
import '../../paipan/engines/xiaoliuren_engine.dart';
import '../../paipan/engines/daliuren_engine.dart';

/// 起卦方式中文映射
const methodCN = <String, String>{
  'manual': '机器摇卦',
  '手工摇卦': '手工摇卦',
  'time': '时间起卦',
  'number': '数字起卦',
  '数字起卦': '数字起卦',
  '机器摇卦': '机器摇卦',
  '时间起卦': '时间起卦',
};


/// 卦宫中文映射
const guaGongCN = <GuaGong, String>{
  GuaGong.qian: '乾', GuaGong.dui: '兑', GuaGong.li: '离',
  GuaGong.zhen: '震', GuaGong.xun: '巽', GuaGong.kan: '坎',
  GuaGong.gen: '艮', GuaGong.kun: '坤',
};

/// 八卦中文名映射
const trigramCN = <int, String>{
  0: '乾', 1: '兑', 2: '离', 3: '震',
  4: '巽', 5: '坎', 6: '艮', 7: '坤',
};

/// 获取中文起卦方式
String methodToCN(String method) => methodCN[method] ?? method;

/// 获取中文卦名
String guaNameToCN(GuaName name) => guaNameCN[name] ?? name.name;

/// AI 对话消息
class AiMessage {
  final String role;     // 'user' | 'assistant' | 'system'
  final String content;  // 消息内容
  final DateTime timestamp;
  /// 是否按纯文本展示（不做 Markdown 渲染）。
  /// 用于"仅推理内容"兜底消息：DeepSeek 推理模型的思考过程包含大量
  /// `#`/`*`/`|` 等 Markdown 语法符号，按 Markdown 渲染会被吃掉部分内容
  /// 导致"显示不全"；纯文本展示可完整保留原文。
  final bool isPlainText;
  /// 思考过程（推理内容）。用户要求"结果出来后思考应该折叠而不是完全删掉"：
  /// 流式完成后把思考过程存入消息，UI 用可展开的折叠区展示完整内容；
  /// 旧数据为 null，不影响渲染。
  final String? thinking;

  AiMessage({
    required this.role,
    required this.content,
    DateTime? timestamp,
    this.isPlainText = false,
    this.thinking,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'role': role,
    'content': content,
    'timestamp': timestamp.toIso8601String(),
    'isPlainText': isPlainText,
    if (thinking != null) 'thinking': thinking,
  };

  /// 字段缺省容错：旧数据可能缺 timestamp/role/content，不能让单条坏消息
  /// 抛异常（上层按整批解析失败处理会静默清空整段对话历史）。
  factory AiMessage.fromJson(Map<String, dynamic> json) {
    final ts = json['timestamp'];
    DateTime? parsedTs;
    if (ts is String) {
      parsedTs = DateTime.tryParse(ts);
    } else if (ts is num) {
      parsedTs = DateTime.fromMillisecondsSinceEpoch(ts.toInt());
    }
    return AiMessage(
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
      timestamp: parsedTs ?? DateTime.now(),
      isPlainText: json['isPlainText'] as bool? ?? false,
      thinking: json['thinking'] as String?,
    );
  }
}

/// 卦例类型
///
/// 六爻 / 梅花 / 八字走 PaipanResult / BaziResult 结构；
/// 小六壬 / 大六壬 为自定义 JSON（paipanData 内为 {"xiaoLiuRen":…} /
/// {"daLiuRen":…}），用于列表归类、详情与导出时区分术数。
enum CaseType { liuyao, meihua, bazi, xiaoliuren, daliuren }

/// 卦例数据模型
class CaseModel {
  final int? id;
  final String title;
  final String guaName;        // 卦名（中文）
  final String guaGong;        // 卦宫
  final String method;         // 起卦方式
  final String paipanData;     // 排盘JSON数据
  final String? notes;         // 用户备注
  final String? duanYu;        // 人工断语
  final String? askObject;     // 占问对象（如：朋友/房贷/健康）
  final String? askEvent;      // 占问事件（如：是否应该换工作）
  final List<String> tags;     // 标签
  final List<AiMessage> aiMessages; // AI 对话历史
  final CaseType caseType;     // 卦例类型
  final DateTime createdAt;    // 创建时间
  final DateTime updatedAt;    // 更新时间

  CaseModel({
    this.id,
    required this.title,
    required this.guaName,
    required this.guaGong,
    required this.method,
    required this.paipanData,
    this.notes,
    this.duanYu,
    this.askObject,
    this.askEvent,
    this.tags = const [],
    this.aiMessages = const [],
    this.caseType = CaseType.liuyao,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  CaseModel copyWith({
    int? id,
    String? title,
    String? guaName,
    String? guaGong,
    String? method,
    String? paipanData,
    String? notes,
    String? duanYu,
    String? askObject,
    String? askEvent,
    List<String>? tags,
    List<AiMessage>? aiMessages,
    CaseType? caseType,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CaseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      guaName: guaName ?? this.guaName,
      guaGong: guaGong ?? this.guaGong,
      method: method ?? this.method,
      paipanData: paipanData ?? this.paipanData,
      notes: notes ?? this.notes,
      duanYu: duanYu ?? this.duanYu,
      askObject: askObject ?? this.askObject,
      askEvent: askEvent ?? this.askEvent,
      tags: tags ?? this.tags,
      aiMessages: aiMessages ?? this.aiMessages,
      caseType: caseType ?? this.caseType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'guaName': guaName,
    'guaGong': guaGong,
    'method': method,
    'paipanData': paipanData,
    'notes': notes,
    'duanYu': duanYu,
    'askObject': askObject,
    'askEvent': askEvent,
    'tags': jsonEncode(tags),
    'aiMessages': jsonEncode(aiMessages.map((m) => m.toJson()).toList()),
    'caseType': caseType.name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory CaseModel.fromMap(Map<String, dynamic> map) => CaseModel(
    id: map['id'] as int?,
    title: map['title'] as String,
    guaName: map['guaName'] as String,
    guaGong: map['guaGong'] as String,
    method: map['method'] as String,
    paipanData: map['paipanData'] as String,
    notes: map['notes'] as String?,
    duanYu: map['duanYu'] as String?,
    askObject: map['askObject'] as String?,
    askEvent: map['askEvent'] as String?,
    tags: (map['tags'] != null) ? (jsonDecode(map['tags'] as String) as List).cast<String>() : [],
    aiMessages: (map['aiMessages'] != null)
        ? (jsonDecode(map['aiMessages'] as String) as List).map((e) => AiMessage.fromJson(e as Map<String, dynamic>)).toList()
        : [],
    caseType: map['caseType'] != null ? CaseType.values.firstWhere((e) => e.name == map['caseType'], orElse: () => CaseType.liuyao) : CaseType.liuyao,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
  );

  /// 从排盘结果创建卦例
  factory CaseModel.fromPaipanResult({
    required PaipanResult result,
    required String title,
    String? notes,
    String? duanYu,
    String? askObject,
    String? askEvent,
    List<String>? tags,
    CaseType? caseType,  // 传 'meihua' 覆盖默认值（引擎method无法区分）
  }) {
    final now = DateTime.now();
    final methodMap = <String, String>{'manual': '机器摇卦', 'time': '时间起卦', 'number': '数字起卦'};
    return CaseModel(
      id: now.millisecondsSinceEpoch,
      title: title,
      guaName: guaNameToCN(result.benGua.name),
      guaGong: guaGongCN[result.benGua.gong] ?? '',
      method: methodMap[result.method] ?? result.method,
      paipanData: jsonEncode(result.toJson()),
      notes: notes,
      duanYu: duanYu,
      askObject: askObject,
      askEvent: askEvent,
      tags: tags ?? [],
      caseType: caseType ?? CaseType.liuyao,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// 从八字结果创建卦例
  factory CaseModel.fromBaziResult({
    required BaziResult result,
    required String title,
    String? notes,
    String? duanYu,
    String? askObject,
    String? askEvent,
    List<String>? tags,
  }) {
    final now = DateTime.now();
    return CaseModel(
      id: now.millisecondsSinceEpoch,
      title: title,
      guaName: '${result.yearZhu.ganZhi}年',
      guaGong: result.dayZhu.ganZhi,
      method: '八字排盘',
      paipanData: jsonEncode(result.toJson()),
      notes: notes,
      duanYu: duanYu,
      askObject: askObject,
      askEvent: askEvent,
      tags: tags ?? ['八字'],
      caseType: CaseType.bazi,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// 从小六壬结果创建卦例（与六爻保存字段对齐）
  factory CaseModel.fromXiaoLiuRenResult({
    required XiaoLiuRenResult result,
    required String title,
    String? notes,
    String? duanYu,
    String? askObject,
    String? askEvent,
    List<String>? tags,
  }) {
    final now = DateTime.now();
    return CaseModel(
      id: now.millisecondsSinceEpoch,
      title: title,
      guaName: result.resultPalm.name,
      guaGong: result.resultPalm.element,
      method: '小六壬（${result.method}）',
      paipanData: jsonEncode({'xiaoLiuRen': result.toJson()}),
      notes: notes,
      duanYu: duanYu,
      askObject: askObject,
      askEvent: askEvent,
      tags: tags ?? const [],
      caseType: CaseType.xiaoliuren,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// 从大六壬结果创建卦例（与六爻保存字段对齐）
  factory CaseModel.fromDaLiuRenResult({
    required DaLiuRenResult result,
    required String title,
    String? notes,
    String? duanYu,
    String? askObject,
    String? askEvent,
    List<String>? tags,
  }) {
    final now = DateTime.now();
    return CaseModel(
      id: now.millisecondsSinceEpoch,
      title: title,
      guaName: '大六壬',
      guaGong: result.chuChuan,
      method: '大六壬（${result.method}）',
      paipanData: jsonEncode({'daLiuRen': result.toJson()}),
      notes: notes,
      duanYu: duanYu,
      askObject: askObject,
      askEvent: askEvent,
      tags: tags ?? const [],
      caseType: CaseType.daliuren,
      createdAt: now,
      updatedAt: now,
    );
  }
}
