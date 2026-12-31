// 落·乾坤 - 设置持久化与状态管理
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/logger.dart';

/// 内置免费提供商 API Key 简单混淆（XOR 0x5A + Base64），
/// 避免源码明文暴露；运行时解码为真实 Key。
String _decodeKey(String encoded) {
  try {
    final bytes = base64Decode(encoded);
    return String.fromCharCodes(bytes.map((b) => b ^ 0x5A));
  } catch (_) {
    return '';
  }
}

/// 排盘显示要素开关
class DisplaySettings {
  bool showTianGan;
  bool showNaYin;
  bool showShenSha;
  bool showLiuShen;
  bool showWangShuai;
  bool showShiYing;
  bool showXingChong;

  DisplaySettings({
    this.showTianGan = true,
    this.showNaYin = true,
    this.showShenSha = true,
    this.showLiuShen = true,
    this.showWangShuai = true,
    this.showShiYing = true,
    this.showXingChong = true,
  });

  Map<String, dynamic> toMap() => {
    'showTianGan': showTianGan,
    'showNaYin': showNaYin,
    'showShenSha': showShenSha,
    'showLiuShen': showLiuShen,
    'showWangShuai': showWangShuai,
    'showShiYing': showShiYing,
    'showXingChong': showXingChong,
  };

  factory DisplaySettings.fromMap(Map<String, dynamic> m) => DisplaySettings(
    showTianGan: m['showTianGan'] as bool? ?? true,
    showNaYin: m['showNaYin'] as bool? ?? true,
    showShenSha: m['showShenSha'] as bool? ?? true,
    showLiuShen: m['showLiuShen'] as bool? ?? true,
    // 与构造函数默认值保持一致（true）：旧版本存储串缺该字段时不应静默关闭旺衰
    showWangShuai: m['showWangShuai'] as bool? ?? true,
    showShiYing: m['showShiYing'] as bool? ?? true,
    showXingChong: m['showXingChong'] as bool? ?? true,
  );
}

/// 日破暗动规则
enum RiPoAnDongRule {
  wangShuai('旺衰'),
  youQing('有情'),
  jieDong('皆动');

  final String label;
  const RiPoAnDongRule(this.label);
}

/// AI 提供商（内置预设与用户自定义共用同一模型）
class AiProviderPreset {
  final String name;
  final String endpoint;
  final String apiKey;
  final String model;
  /// 该提供商推荐/可选的模型列表（模型选择弹窗展示）
  final List<String> models;
  /// 是否为"免费无需配置"预设（内置密钥已清空，仅标记免费）
  final bool free;
  /// 是否内置预设（内置不可删除）
  final bool builtin;

  const AiProviderPreset({
    required this.name,
    required this.endpoint,
    required this.apiKey,
    required this.model,
    this.models = const [],
    this.free = false,
    this.builtin = false,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'endpoint': endpoint,
    'apiKey': apiKey,
    'model': model,
    'models': models,
  };

  factory AiProviderPreset.fromJson(Map<String, dynamic> j) => AiProviderPreset(
    name: j['name'] as String? ?? '',
    endpoint: j['endpoint'] as String? ?? '',
    apiKey: j['apiKey'] as String? ?? '',
    model: j['model'] as String? ?? '',
    models: (j['models'] as List?)?.cast<String>() ?? [],
  );
}

/// 全局设置 Provider — 持久化存储
class SettingsProvider extends ChangeNotifier {
  double _fontSize = 16;
  RiPoAnDongRule _riPoRule = RiPoAnDongRule.youQing;
  bool _wanZiShi = true;
  bool _chenMuTuYao = true;
  DisplaySettings _display = DisplaySettings();
  bool _loaded = false;
  /// 使用引导是否已完成（首次启动自动弹出，完成后可在设置页重新查看）
  bool _onboardingDone = false;
  /// 是否请求重新显示聚光灯实操引导（设置页触发）
  bool _showSpotlightGuide = false;
  /// 聚光灯实操引导是否已完成（持久化，避免桌面端每次启动重复弹出）
  bool _spotlightDone = false;
  SharedPreferences? _prefs;

  // ===== AI 解卦配置 =====
  /// 内置提供商预设（内置免费 Key 源码混淆存储，运行时解码）
  static final List<AiProviderPreset> aiPresets = [
    AiProviderPreset(
      name: '商汤日日新（免费）',
      endpoint: 'https://token.sensenova.cn/v1',
      apiKey: _decodeKey('KTF3LQ44PTs5DyoOKggvEClvFxYgaQ8zNzMiaBsUIjwyGSI='),
      model: 'glm-5.2',
      models: ['glm-5.2', 'glm-5.1', 'glm-4.7-flash'],
      free: true,
      builtin: true,
    ),
    AiProviderPreset(
      name: '智谱 GLM（免费）',
      endpoint: 'https://open.bigmodel.cn/api/paas/v4',
      apiKey: _decodeKey('PzxvbWNuaGo+OT4+bmM7P2NsYjhvaW9iPj84PGtqbDt0KxAwAzsib28MCxQ3HGM5OA=='),
      model: 'glm-4.7-flash',
      models: ['glm-4.7-flash', 'glm-4.7', 'glm-5'],
      free: true,
      builtin: true,
    ),
    AiProviderPreset(
      name: 'opencode zen（免费）',
      endpoint: 'https://opencode.ai/zen/v1',
      apiKey: '',
      model: 'deepseek-v4-flash-free',
      models: ['deepseek-v4-flash-free', 'mimo-v2.5-free', 'nemotron-3-ultra-free',
               'nemotron-3.5-lightning-free', 'big-pickle'],
      free: true,
      builtin: true,
    ),
  ];

  String _aiEndpoint = aiPresets[0].endpoint;
  String _aiApiKey = aiPresets[0].apiKey;
  String _aiModel = aiPresets[0].model;
  String _aiCustomModel = '';
  /// 自定义 AI 系统提示词（留空使用内置模板）
  String _aiSystemPrompt = '';
  /// 429 限流自动重试开关（默认开启）
  bool _aiRetryOn429 = true;
  bool _aiEnabled = false;
  int _aiPresetIndex = 0; // 当前选中的提供商在 aiProviders 中的索引，-1 表示自定义

  // Getters
  double get fontSize => _fontSize;
  RiPoAnDongRule get riPoRule => _riPoRule;
  bool get wanZiShi => _wanZiShi;
  bool get chenMuTuYao => _chenMuTuYao;
  DisplaySettings get display => _display;
  bool get loaded => _loaded;
  bool get onboardingDone => _onboardingDone;
  bool get showSpotlightGuide => _showSpotlightGuide;
  bool get spotlightDone => _spotlightDone;
  // AI Getters
  String get aiEndpoint => _aiEndpoint;
  String get aiApiKey => _aiApiKey;
  String get aiModel => _aiModel;
  bool get aiEnabled => _aiEnabled;
  String get aiCustomModel => _aiCustomModel;
  String get aiSystemPrompt => _aiSystemPrompt;
  bool get aiRetryOn429 => _aiRetryOn429;
  int get aiPresetIndex => _aiPresetIndex;

  /// 自定义提供商列表（持久化，用户可增删）
  final List<AiProviderPreset> _customProviders = [];
  List<AiProviderPreset> get customProviders =>
      List.unmodifiable(_customProviders);

  /// 内置提供商的模型列表覆盖（key=provider 名称 → 用户自定义模型列表）。
  /// 内置预设为 const 不可改，用户增删模型后记录在此覆盖列表，运行时生效。
  final Map<String, List<String>> _modelOverrides = {};

  /// 全部可选提供商 = 内置预设（应用模型覆盖） + 自定义
  List<AiProviderPreset> get aiProviders => [
        for (final p in aiPresets)
          if (_modelOverrides.containsKey(p.name))
            AiProviderPreset(
              name: p.name,
              endpoint: p.endpoint,
              apiKey: p.apiKey,
              model: _modelOverrides[p.name]!.isNotEmpty
                  ? _modelOverrides[p.name]!.first
                  : p.model,
              models: _modelOverrides[p.name]!,
              free: p.free,
              builtin: p.builtin,
            )
          else
            p,
        ..._customProviders,
      ];

  /// 覆盖某内置提供商的模型列表（空列表则移除覆盖，恢复默认）
  void setProviderModels(String name, List<String> models) {
    if (models.isEmpty || models.every((m) => m.trim().isEmpty)) {
      _modelOverrides.remove(name);
    } else {
      _modelOverrides[name] = models.where((m) => m.trim().isNotEmpty).toList();
    }
    _prefs?.setString('ai_model_overrides',
        jsonEncode(_modelOverrides.map((k, v) => MapEntry(k, v))));
    notifyListeners();
  }

  /// 当前使用的提供商名称
  String get aiProviderName {
    final p = currentProvider;
    return p != null ? p.name : '自定义';
  }

  /// 当前选中的提供商（无则 null → 自定义直接改字段）
  AiProviderPreset? get currentProvider {
    final list = aiProviders;
    if (_aiPresetIndex >= 0 && _aiPresetIndex < list.length) {
      return list[_aiPresetIndex];
    }
    return null;
  }

  /// 是否选中免费标记提供商（仅用于 UI 展示"免费"标签，不再锁编辑）
  bool get isFreeProvider => currentProvider?.free ?? false;

  /// 实际使用的模型名：自定义优先
  String get effectiveAiModel => _aiCustomModel.isNotEmpty ? _aiCustomModel : _aiModel;

  /// 初始化 — 从 SharedPreferences 加载（任何损坏偏好都不能让 App 卡在启动页）
  Future<void> init() async {
    if (_loaded) return;
    try {
      _prefs = await SharedPreferences.getInstance();
      _fontSize = _prefs!.getDouble('paipan_fontSize') ?? 16;
      final ruleIndex = _prefs!.getInt('paipan_riPoRule') ?? 1;
      _riPoRule = (ruleIndex >= 0 && ruleIndex < RiPoAnDongRule.values.length)
          ? RiPoAnDongRule.values[ruleIndex]
          : RiPoAnDongRule.youQing;
      _wanZiShi = _prefs!.getBool('paipan_wanZiShi') ?? true;
      _chenMuTuYao = _prefs!.getBool('paipan_chenMuTuYao') ?? true;
      // 加载自定义提供商
      final rawProviders = _prefs!.getString('ai_custom_providers');
      if (rawProviders != null && rawProviders.isNotEmpty) {
        try {
          final list = (jsonDecode(rawProviders) as List)
              .map((e) => AiProviderPreset.fromJson(e as Map<String, dynamic>))
              .toList();
          _customProviders
            ..clear()
            ..addAll(list);
        } catch (_) {
          // 损坏的 JSON 忽略，不阻塞启动
        }
      }
      // 加载内置提供商的模型覆盖
      final rawOverrides = _prefs!.getString('ai_model_overrides');
      if (rawOverrides != null && rawOverrides.isNotEmpty) {
        try {
          final map = jsonDecode(rawOverrides) as Map<String, dynamic>;
          _modelOverrides.clear();
          map.forEach((k, v) {
            if (v is List) {
              _modelOverrides[k] = v.map((e) => e.toString()).toList();
            }
          });
        } catch (_) {}
      }
      _aiEndpoint = _prefs!.getString('ai_endpoint') ?? aiProviders.first.endpoint;
      _aiApiKey = _prefs!.getString('ai_apiKey') ?? aiProviders.first.apiKey;
      _aiModel = _prefs!.getString('ai_model') ?? aiProviders.first.model;
      _aiCustomModel = _prefs!.getString('ai_custom_model') ?? '';
      _aiSystemPrompt = _prefs!.getString('ai_system_prompt') ?? '';
      _aiRetryOn429 = _prefs!.getBool('ai_retry_on_429') ?? true;
      _aiPresetIndex = _prefs!.getInt('ai_preset_index') ?? 0;
      if (_aiPresetIndex >= aiProviders.length) {
        _aiPresetIndex = 0;
      }
      // 迁移：旧的 opencode 预设名 → 新 zen（deepseek-v4-flash-free 已失效）
      if (_aiModel == 'deepseek-v4-flash-free') {
        _aiPresetIndex = 0;
        _aiEndpoint = aiPresets[0].endpoint;
        _aiApiKey = aiPresets[0].apiKey;
        _aiModel = aiPresets[0].model;
        _aiCustomModel = '';
        _prefs!.setInt('ai_preset_index', 0);
        _prefs!.setString('ai_endpoint', _aiEndpoint);
        _prefs!.setString('ai_apiKey', _aiApiKey);
        _prefs!.setString('ai_model', _aiModel);
        _prefs!.setString('ai_custom_model', '');
      }
      _aiEnabled = _prefs!.getBool('ai_enabled') ?? false;
      final ds = _prefs!.getString('paipan_display');
      if (ds != null && ds.isNotEmpty) {
        try {
          final map = <String, dynamic>{};
          for (final pair in ds.split('&')) {
            final idx = pair.indexOf('=');
            if (idx <= 0) continue;
            map[pair.substring(0, idx)] = pair.substring(idx + 1) == 'true';
          }
          if (map.isNotEmpty) {
            _display = DisplaySettings.fromMap(map);
          }
        } catch (_) {
          // 显示设置格式损坏时回退默认
        }
      }
      _onboardingDone = _prefs!.getBool('onboarding_done') ?? false;
      // 兼容旧版本：旧数据没有 spotlight_done 时，已完成首次引导的用户
      // 视为已看过实操引导，避免升级后桌面端再次弹出。
      _spotlightDone =
          _prefs!.getBool('spotlight_done') ?? _onboardingDone;
    } catch (e, st) {
      // 损坏偏好/平台异常时也要结束加载，使用默认值进入 App
      debugPrint('SettingsProvider init 失败: $e\n$st');
      try {
        Logger.instance.error('SettingsProvider', '初始化偏好失败: $e');
      } catch (_) {}
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> _save() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setDouble('paipan_fontSize', _fontSize);
    await _prefs!.setInt('paipan_riPoRule', _riPoRule.index);
    await _prefs!.setBool('paipan_wanZiShi', _wanZiShi);
    await _prefs!.setBool('paipan_chenMuTuYao', _chenMuTuYao);
    await _prefs!.setString('paipan_display',
        _display.toMap().entries.map((e) => '${e.key}=${e.value}').join('&'));
  }

  // Setters with persistence
  set fontSize(double v) {
    _fontSize = v;
    _save();
    notifyListeners();
    Logger.instance.info('字体大小: ${v.toInt()}px');
  }
  set riPoRule(RiPoAnDongRule v) {
    _riPoRule = v;
    _save();
    notifyListeners();
    Logger.instance.info('日破暗动规则: ${v.label}');
  }
  set wanZiShi(bool v) {
    _wanZiShi = v;
    _save();
    notifyListeners();
    Logger.instance.info('晚子时: ${v ? "开启" : "关闭"}');
  }
  set chenMuTuYao(bool v) {
    _chenMuTuYao = v;
    _save();
    notifyListeners();
    Logger.instance.info('辰沐土爻: ${v ? "开启" : "关闭"}');
  }
  set display(DisplaySettings v) {
    _display = v;
    _save();
    notifyListeners();
    Logger.instance.info('显示要素已更新');
  }

  void toggleDisplay(String key) {
    final m = _display.toMap()..update(key, (v) => !(v as bool));
    _display = DisplaySettings.fromMap(m);
    _save();
    notifyListeners();
    Logger.instance.info('切换显示要素: $key = ${_display.toMap()[key]}');
  }

  // ===== AI 解卦设置 =====
  /// 切换提供商（内置 + 自定义统一索引）
  void selectAiPreset(int index) {
    final list = aiProviders;
    if (index < 0 || index >= list.length) return;
    _aiPresetIndex = index;
    _aiEndpoint = list[index].endpoint;
    _aiApiKey = list[index].apiKey;
    _aiModel = list[index].model;
    _aiCustomModel = '';
    _prefs?.setInt('ai_preset_index', index);
    _prefs?.setString('ai_endpoint', _aiEndpoint);
    _prefs?.setString('ai_apiKey', _aiApiKey);
    _prefs?.setString('ai_model', _aiModel);
    _prefs?.setString('ai_custom_model', '');
    notifyListeners();
    Logger.instance.info('AI提供商', list[index].name);
  }

  /// 添加自定义提供商（可含模型列表）
  void addCustomProvider(AiProviderPreset provider) {
    _customProviders.add(provider);
    _persistCustomProviders();
    selectAiPreset(aiPresets.length + _customProviders.length - 1);
    Logger.instance.info('AI提供商已添加', provider.name);
  }

  /// 更新自定义提供商（下标为 aiProviders 中的索引）
  void updateCustomProvider(int index, AiProviderPreset updated) {
    final customIndex = index - aiPresets.length;
    if (customIndex < 0 || customIndex >= _customProviders.length) return;
    _customProviders[customIndex] = updated;
    _persistCustomProviders();
    // 若是当前选中的提供商，同步当前字段并持久化
    // （否则重启后 init() 从 ai_endpoint/ai_apiKey/ai_model 读回旧值，
    //  与更新后的自定义提供商不一致）
    if (_aiPresetIndex == index) {
      _aiEndpoint = updated.endpoint;
      _aiApiKey = updated.apiKey;
      _aiModel = updated.model;
      _prefs?.setString('ai_endpoint', _aiEndpoint);
      _prefs?.setString('ai_apiKey', _aiApiKey);
      _prefs?.setString('ai_model', _aiModel);
    }
    notifyListeners();
    Logger.instance.info('AI提供商已更新', updated.name);
  }

  /// 删除自定义提供商（内置不可删）
  void removeCustomProvider(int index) {
    final customIndex = index - aiPresets.length;
    if (customIndex < 0 || customIndex >= _customProviders.length) return;
    _customProviders.removeAt(customIndex);
    _persistCustomProviders();
    if (_aiPresetIndex == index) {
      // 删除的是当前项 → 切回内置第一个
      selectAiPreset(0);
    } else if (_aiPresetIndex > index) {
      _aiPresetIndex--;
      _prefs?.setInt('ai_preset_index', _aiPresetIndex);
    }
    notifyListeners();
    Logger.instance.info('AI提供商已删除');
  }

  void _persistCustomProviders() {
    try {
      _prefs?.setString('ai_custom_providers',
          jsonEncode(_customProviders.map((p) => p.toJson()).toList()));
    } catch (_) {}
  }
  set aiEndpoint(String v) {
    _aiEndpoint = v;
    _aiPresetIndex = -1;
    _prefs?.setString('ai_endpoint', v);
    _prefs?.setInt('ai_preset_index', -1);
    notifyListeners();
    Logger.instance.info('AI服务地址已更新');
  }
  set aiApiKey(String v) {
    _aiApiKey = v;
    _prefs?.setString('ai_apiKey', v);
    notifyListeners();
    Logger.instance.info('AI API Key 已更新');
  }
  set aiModel(String v) {
    _aiModel = v;
    _prefs?.setString('ai_model', v);
    notifyListeners();
    Logger.instance.info('AI模型已更新', v);
  }
  set aiCustomModel(String v) {
    _aiCustomModel = v;
    _prefs?.setString('ai_custom_model', v);
    notifyListeners();
    Logger.instance.info('AI自定义模型已更新', v);
  }
  set aiSystemPrompt(String v) {
    _aiSystemPrompt = v;
    _prefs?.setString('ai_system_prompt', v);
    notifyListeners();
  }
  set aiRetryOn429(bool v) {
    _aiRetryOn429 = v;
    _prefs?.setBool('ai_retry_on_429', v);
    notifyListeners();
    Logger.instance.info('429限流自动重试: ${v ? "开启" : "关闭"}');
  }
  set aiEnabled(bool v) {
    _aiEnabled = v;
    _prefs?.setBool('ai_enabled', v);
    notifyListeners();
    Logger.instance.info('AI 解卦: ${v ? "开启" : "关闭"}');
  }
  set onboardingDone(bool v) {
    _onboardingDone = v;
    _prefs?.setBool('onboarding_done', v);
    notifyListeners();
  }

  /// 完成首次引导并等待落盘，避免桌面端关闭太快导致下次启动又显示引导页。
  Future<void> completeOnboarding() async {
    if (_onboardingDone) return;
    _onboardingDone = true;
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool('onboarding_done', true);
      // 新用户显式写入 false：实操引导完成前若重启系统仍会补上引导；
      // 老用户没有此 key，在 init 中会按 onboardingDone 推断为已看过。
      if (!_spotlightDone) {
        await _prefs!.setBool('spotlight_done', false);
      }
    } finally {
      notifyListeners();
    }
  }

  /// 完成（或跳过）聚光灯引导：清除手动请求并持久化“已看过”。
  Future<void> completeSpotlight() async {
    _showSpotlightGuide = false;
    final wasDone = _spotlightDone;
    _spotlightDone = true;
    notifyListeners();
    if (wasDone) return;
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setBool('spotlight_done', true);
    } catch (_) {
      // 持久化失败不影响本次使用；下次启动最多再提示一次
    }
  }

  /// 请求显示聚光灯引导（一次性，MainShell 消费后重置）
  void requestSpotlightGuide() {
    _showSpotlightGuide = true;
    notifyListeners();
  }

  void consumeSpotlightGuide() {
    if (!_showSpotlightGuide) return;
    _showSpotlightGuide = false;
    notifyListeners();
  }

  /// 恢复默认设置（清空持久化，重置内存字段；不影响卦例/用户画像）
  Future<void> resetToDefault() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    // 清空所有已持久化的设置 key。
    // 注意：显示设置实际存储 key 为 'paipan_display'（见 _save），
    // 历史 key 'display_settings' 一并清理，避免恢复默认后重启又被旧值覆盖。
    const keys = [
      'paipan_fontSize', 'paipan_riPoRule', 'paipan_wanZiShi', 'paipan_chenMuTuYao',
      'paipan_display', 'display_settings', 'ai_endpoint', 'ai_apiKey', 'ai_model', 'ai_custom_model',
      'ai_system_prompt', 'ai_retry_on_429', 'ai_preset_index', 'ai_enabled',
      'ai_custom_providers', 'ai_model_overrides',
    ];
    for (final k in keys) {
      await prefs.remove(k);
    }
    // 重置内存字段
    _fontSize = 16;
    _riPoRule = RiPoAnDongRule.youQing;
    _wanZiShi = true;
    _chenMuTuYao = true;
    _display = DisplaySettings();
    _aiEndpoint = aiPresets[0].endpoint;
    _aiApiKey = aiPresets[0].apiKey;
    _aiModel = aiPresets[0].model;
    _aiCustomModel = '';
    _aiSystemPrompt = '';
    _aiRetryOn429 = true;
    _aiEnabled = false;
    _aiPresetIndex = 0;
    _modelOverrides.clear();
    _customProviders.clear();
    notifyListeners();
    Logger.instance.info('SettingsProvider', '已恢复默认设置');
  }
}
