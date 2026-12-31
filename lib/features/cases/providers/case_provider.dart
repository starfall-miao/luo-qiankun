import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/logger.dart';
import '../models/case_models.dart';

/// 卦例管理 Provider — 基于 Drift(SQLite) 持久化（raw SQL），
/// 并支持旧版 SharedPreferences 数据自动迁移。
class CaseProvider extends ChangeNotifier {
  List<CaseModel> _cases = [];
  bool _isLoading = false;
  bool _loadingCases = false;
  /// 加载期间被新增/修改/删除的 id，加载完成后合并时优先保留这些内存变更
  final Set<int> _mutatedWhileLoading = <int>{};
  String _searchQuery = '';
  AppDatabase? _db;

  List<CaseModel> get cases {
    if (_searchQuery.isEmpty) return List.unmodifiable(_cases);
    final q = _searchQuery;
    return _cases.where((c) =>
      c.title.contains(q) ||
      c.guaName.contains(q) ||
      c.guaGong.contains(q) ||
      c.method.contains(q) ||
      methodToCN(c.method).contains(q) ||
      (c.notes?.contains(q) ?? false) ||
      (c.askObject?.contains(q) ?? false) ||
      (c.askEvent?.contains(q) ?? false) ||
      c.tags.any((t) => t.contains(q))
    ).toList();
  }

  List<CaseModel> get allCases => List.unmodifiable(_cases);
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  int get count => _cases.length;

  /// 旧版 SharedPreferences 存储 key（迁移用）
  static const _legacyKey = 'qiankunyi_cases';
  static const _migratedKey = 'qiankunyi_cases_migrated_v2';

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  /// 初始化数据库连接（可注入 AppDatabase 便于测试）
  void attachDatabase(AppDatabase db) => _db = db;

  /// 从 SQLite 加载；首次启动若检测到旧 SharedPreferences 数据则迁移
  Future<void> loadCases() async {
    _isLoading = true;
    _loadingCases = true;
    _mutatedWhileLoading.clear();
    notifyListeners();
    List<CaseModel>? loadedCases;
    try {
      _db ??= AppDatabase();
      final prefs = await SharedPreferences.getInstance();

      // 1) 尝试从 SQLite 读取
      final rows =
          await _db!.customSelect('SELECT * FROM case_table ORDER BY created_at DESC').get();
      if (rows.isNotEmpty) {
        loadedCases = rows.map((r) => _fromRow(r.data)).toList();
      } else {
        // 2) 迁移旧数据（仅一次）
        final legacy = prefs.getString(_legacyKey);
        if (legacy != null && legacy.isNotEmpty) {
          List<dynamic> raw;
          try {
            final parsed = jsonDecode(legacy);
            raw = parsed is List ? parsed : [parsed];
          } catch (e) {
            Logger.instance.error('CaseProvider', '旧版数据 JSON 解析失败，跳过迁移: $e');
            raw = const [];
          }
          final migrated = <CaseModel>[];
          var skipped = 0;
          // 逐条解析（任一坏条目只跳过自身），但入库包在单个事务里：
          // 迁移途中进程被杀会整体回滚，下次启动重试，不会出现
          // "库里已有部分行 → 跳过迁移 → 剩余旧数据永久滞留"。
          var nextId = DateTime.now().millisecondsSinceEpoch;
          for (final e in raw) {
            try {
              if (e is! Map<String, dynamic>) {
                skipped++;
                continue;
              }
              final c = CaseModel.fromMap(e);
              // 补主键：保证迁移后内存与数据库主键一致，更新/删除可用
              migrated.add(c.id == null ? c.copyWith(id: nextId++) : c);
            } catch (_) {
              skipped++;
            }
          }
          await _db!.transaction(() async {
            for (final c in migrated) {
              await _insertRow(c);
            }
          });
          loadedCases = migrated;
          await prefs.remove(_legacyKey);
          await prefs.setBool(_migratedKey, true);
          Logger.instance.info('CaseProvider',
              '已从旧版迁移 ${migrated.length} 条卦例到 SQLite（跳过 $skipped 条异常数据）');
        } else {
          loadedCases = const [];
        }
      }
    } catch (e, st) {
      debugPrint('加载卦例失败: $e\n$st');
      Logger.instance.error('CaseProvider', '加载失败: $e');
    } finally {
      if (loadedCases != null) {
        _applyLoadedCases(loadedCases);
      }
      _loadingCases = false;
      _mutatedWhileLoading.clear();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 把数据库加载结果与加载期间发生的内存变更合并：
  /// · 期间新增的卦例保留；
  /// · 期间修改的卦例用内存中的较新版本；
  /// · 期间删除的 id 不再被加载结果带回来。
  void _applyLoadedCases(List<CaseModel> loaded) {
    if (_mutatedWhileLoading.isEmpty) {
      _cases = loaded;
      return;
    }
    final merged = <int, CaseModel>{};
    for (final c in loaded) {
      if (c.id != null) merged[c.id!] = c;
    }
    final currentById = <int, CaseModel>{
      for (final c in _cases)
        if (c.id != null) c.id!: c,
    };
    for (final id in _mutatedWhileLoading) {
      final current = currentById[id];
      if (current == null) {
        merged.remove(id);
      } else {
        merged[id] = current;
      }
    }
    // 兜底：加载期间新增、数据库查询时尚未出现的条目
    for (final c in _cases) {
      final id = c.id;
      if (id != null && !merged.containsKey(id)) {
        merged[id] = c;
      }
    }
    final list = merged.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _cases = list;
  }

  Future<void> _insertRow(CaseModel c) async {
    await _db!.customStatement(
      'INSERT INTO case_table (id, title, gua_name, gua_gong, method, paipan_data, '
      'notes, duan_yu, ask_object, ask_event, tags, ai_messages, case_type, created_at, updated_at) '
      'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [
        c.id ?? DateTime.now().millisecondsSinceEpoch,
        c.title,
        c.guaName,
        c.guaGong,
        c.method,
        c.paipanData,
        c.notes,
        c.duanYu,
        c.askObject,
        c.askEvent,
        jsonEncode(c.tags),
        jsonEncode(c.aiMessages.map((m) => m.toJson()).toList()),
        c.caseType.name,
        c.createdAt.toIso8601String(),
        c.updatedAt.toIso8601String(),
      ],
    );
  }

  /// SQLite 行数据 → CaseModel
  CaseModel _fromRow(Map<String, Object?> d) {
    List<String> parseTags(Object? s) {
      try {
        return (jsonDecode(s as String) as List).cast<String>();
      } catch (_) {
        return [];
      }
    }

    // 逐条解析：单条坏消息只跳过该条，不把整段对话历史清空
    // （整批 catch 会让一条旧格式数据静默抹掉全部 AI 对话）
    List<AiMessage> parseMessages(Object? s) {
      try {
        final list = jsonDecode(s as String) as List;
        final out = <AiMessage>[];
        for (final e in list) {
          try {
            out.add(AiMessage.fromJson(e as Map<String, dynamic>));
          } catch (_) {
            // 跳过无法解析的单条消息
          }
        }
        return out;
      } catch (_) {
        return [];
      }
    }

    DateTime? parseDate(Object? s) {
      if (s == null) return null;
      try {
        return DateTime.parse(s.toString());
      } catch (_) {
        return null;
      }
    }

    return CaseModel(
      id: d['id'] as int?,
      title: d['title']?.toString() ?? '',
      // 兼容旧库（驼峰列）与新库（下划线列）
      guaName: (d['gua_name'] ?? d['guaName'])?.toString() ?? '',
      guaGong: (d['gua_gong'] ?? d['guaGong'])?.toString() ?? '',
      method: d['method']?.toString() ?? '',
      paipanData: (d['paipan_data'] ?? d['paipanData'])?.toString() ?? '',
      notes: d['notes']?.toString(),
      duanYu: (d['duan_yu'] ?? d['duanYu'])?.toString(),
      askObject: (d['ask_object'] ?? d['askObject'])?.toString(),
      askEvent: (d['ask_event'] ?? d['askEvent'])?.toString(),
      tags: parseTags(d['tags']),
      aiMessages: parseMessages(d['ai_messages'] ?? d['aiMessages']),
      caseType: CaseType.values.firstWhere(
          (e) => e.name == (d['case_type'] ?? d['caseType'])?.toString(),
          orElse: () => CaseType.liuyao),
      createdAt:
          parseDate(d['created_at'] ?? d['createdAt']) ?? DateTime.now(),
      updatedAt:
          parseDate(d['updated_at'] ?? d['updatedAt']) ?? DateTime.now(),
    );
  }

  /// 生成不与现有条目冲突的本地主键。
  /// 毫秒时间戳在批量导入/连续保存时会撞车（同一毫秒内多次调用），
  /// 撞主键会导致 INSERT 失败或两条记录共用 id（更新/删除互相波及）。
  int _generateId() {
    var id = DateTime.now().millisecondsSinceEpoch;
    final existing = {for (final c in _cases) if (c.id != null) c.id!};
    while (existing.contains(id)) {
      id++;
    }
    return id;
  }

  /// 添加卦例；返回是否成功写入数据库（内存列表始终同步更新）
  Future<bool> addCase(CaseModel caseModel) async {
    // 归一化主键：导入的旧数据可能缺 id（fromMap 允许 null），若直接入库，
    // 数据库用插入时间戳作主键、而内存中仍是 null，导致此后按 id 的
    // 更新/删除全部静默失效。这里在入库前补一个稳定 id，保证内存与
    // 数据库主键一致。
    final normalized = caseModel.id == null
        ? caseModel.copyWith(id: _generateId())
        : caseModel;
    _cases.insert(0, normalized);
    if (_loadingCases && normalized.id != null) {
      _mutatedWhileLoading.add(normalized.id!);
    }
    var persisted = true;
    try {
      _db ??= AppDatabase();
      await _insertRow(normalized);
    } catch (e, st) {
      persisted = false;
      debugPrint('添加卦例失败: $e\n$st');
      Logger.instance.error('CaseProvider', '写入卦例失败: $e');
    }
    notifyListeners();
    return persisted;
  }

  /// 删除卦例
  Future<void> deleteCase(int id) async {
    _cases.removeWhere((c) => c.id == id);
    if (_loadingCases) _mutatedWhileLoading.add(id);
    try {
      _db ??= AppDatabase();
      await _db!.customStatement('DELETE FROM case_table WHERE id = ?', [id]);
    } catch (e) {
      debugPrint('删除卦例失败: $e');
    }
    notifyListeners();
  }

  /// 删除无 id 的卦例（仅内存/界面移除）。
  /// 导入的历史 JSON 可能缺 id（fromMap 允许 null），这类条目在数据库中
  /// 以插入时的时间戳作为主键，无法按 c.id 删除；此方法按对象引用移除，
  /// 避免 UI 层 `c.id!` 空断言崩溃。
  void removeCaseWithoutId(CaseModel caseModel) {
    _cases.removeWhere((c) => identical(c, caseModel));
    notifyListeners();
  }

  /// 更新卦例（保留最新 AI 对话历史，防止旧快照覆盖）
  Future<void> updateCase(CaseModel updated) async {
    final index = _cases.indexWhere((c) => c.id == updated.id);
    if (index >= 0) {
      final latest = _cases[index];
      final merged = latest.copyWith(
        title: updated.title,
        guaName: updated.guaName,
        guaGong: updated.guaGong,
        method: updated.method,
        paipanData: updated.paipanData,
        notes: updated.notes,
        duanYu: updated.duanYu,
        askObject: updated.askObject,
        askEvent: updated.askEvent,
        tags: updated.tags,
        caseType: updated.caseType,
        // AI 对话历史一律取 provider 当前实例（latest），忽略调用方快照里的
        // updated.aiMessages：所有调用方（断语/编辑保存）传的都是"打开弹窗那一刻"
        // 的过期快照，若按非空判断合并，本次会话内新生成的 AI 消息会被旧快照
        // 静默回滚（数据丢失）。AI 对话只允许经 updateAiMessages 修改。
        aiMessages: latest.aiMessages,
        updatedAt: DateTime.now(),
      );
      _cases[index] = merged;
      try {
        _db ??= AppDatabase();
        await _db!.customStatement(
          'UPDATE case_table SET title=?, gua_name=?, gua_gong=?, method=?, '
          'paipan_data=?, notes=?, duan_yu=?, ask_object=?, ask_event=?, tags=?, '
          'ai_messages=?, case_type=?, updated_at=? WHERE id=?',
          [
            merged.title,
            merged.guaName,
            merged.guaGong,
            merged.method,
            merged.paipanData,
            merged.notes,
            merged.duanYu,
            merged.askObject,
            merged.askEvent,
            jsonEncode(merged.tags),
            jsonEncode(merged.aiMessages.map((m) => m.toJson()).toList()),
            merged.caseType.name,
            merged.updatedAt.toIso8601String(),
            merged.id,
          ],
        );
      } catch (e) {
        debugPrint('更新卦例失败: $e');
      }
      notifyListeners();
    } else {
      Logger.instance.error('CaseProvider', 'updateCase 未找到卦例 id: ${updated.id}');
    }
  }

  /// 更新卦例的 AI 对话历史
  Future<void> updateAiMessages(int id, List<AiMessage> aiMessages) async {
    final index = _cases.indexWhere((c) => c.id == id);
    if (index >= 0) {
      _cases[index] = _cases[index].copyWith(
        aiMessages: aiMessages,
        updatedAt: DateTime.now(),
      );
      await updateCase(_cases[index]);
      notifyListeners();
    } else {
      Logger.instance.error('CaseProvider', 'updateAiMessages 未找到卦例 id: $id');
    }
  }

  /// 释放底层 SQLite 连接（LazyDatabase+NativeDatabase 打开的句柄与 -wal/-shm
  /// 文件不会随 GC 立即回收，Provider 重建/测试收尾时需显式关闭，避免连接泄漏）。
  @override
  void dispose() {
    _db?.close();
    _db = null;
    super.dispose();
  }
}
