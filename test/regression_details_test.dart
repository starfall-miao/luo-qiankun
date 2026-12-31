/// 细节与兼容性回归：
///   · 损坏的偏好不能让 App 卡在启动占位
///   · 旧版精简大六壬数据不能崩溃盘面 / 文本
///   · 挂起的 loadCases 与新增卦例并发时不丢数据
///   · 跟随系统深色时主题切换一次即到浅色
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/native.dart';

import 'package:qiankunyi_app/core/database/app_database.dart';
import 'package:qiankunyi_app/core/theme/theme_provider.dart';
import 'package:qiankunyi_app/features/cases/models/case_models.dart';
import 'package:qiankunyi_app/features/cases/providers/case_provider.dart';
import 'package:qiankunyi_app/features/paipan/engines/daliuren_engine.dart';
import 'package:qiankunyi_app/features/paipan/utils/result_text.dart';
import 'package:qiankunyi_app/features/paipan/widgets/daliuren_result_view.dart';
import 'package:qiankunyi_app/features/settings/settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('损坏/越界的 SharedPreferences 不会阻塞 SettingsProvider 初始化', () async {
    SharedPreferences.setMockInitialValues({
      'paipan_riPoRule': 99,
      'paipan_display': 'broken&paipan_show=notbool',
      'onboarding_done': true,
      'spotlight_done': true,
    });
    final sp = SettingsProvider();
    await sp.init();
    expect(sp.loaded, isTrue);
    expect(sp.onboardingDone, isTrue);
    expect(sp.riPoRule, isNotNull);
  });

  test('旧版精简大六壬数据：文本与完整度判断不抛异常', () {
    final legacy = DaLiuRenResult.fromJson({
      'hourIndex': 3,
      'yueJiang': 0,
      'yueJiangZhi': '亥',
      'tianPan': ['子', '丑'],
      'siKe': ['午', '亥', '子', '丑'],
      'shiYong': ['午', '亥', '子'],
      'chuChuan': '午',
      'zhongChuan': '亥',
      'moChuan': '子',
      'chuanFa': '贼克法（三课贼）',
      'guiRen': '丑',
      'tianJiang': ['贵人'],
      'method': '月将加时',
    });
    expect(isDaLiuRenResultComplete(legacy), isFalse);
    expect(buildDaLiuRenInfoText(legacy), contains('大六壬'));
    expect(() => buildDaLiuRenResultText(legacy), returnsNormally);
  });

  testWidgets('旧版精简大六壬盘面显示占位而不是崩溃', (tester) async {
    final legacy = DaLiuRenResult.fromJson({
      'hourIndex': 3,
      'yueJiang': 0,
      'yueJiangZhi': '亥',
      'tianPan': ['子', '丑'],
      'siKe': ['午', '亥', '子', '丑'],
      'shiYong': ['午', '亥', '子'],
      'chuChuan': '午',
      'zhongChuan': '亥',
      'moChuan': '子',
      'chuanFa': '贼克法',
      'guiRen': '丑',
      'tianJiang': ['贵人'],
      'method': '月将加时',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DaLiuRenResultView(result: legacy),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('盘面数据不完整'), findsOneWidget);
  });

  test('loadCases 挂起期间新增的卦例不会被加载结果覆盖', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final provider = CaseProvider()..attachDatabase(db);
    CaseModel model(int id, String title) => CaseModel(
          id: id,
          title: title,
          guaName: '乾为天',
          guaGong: '乾',
          method: '手工摇卦',
          paipanData: '{}',
        );
    await provider.addCase(model(1, '旧卦例'));

    // 不等待加载完成，立刻保存一条新卦例
    final loadFuture = provider.loadCases();
    final addFuture = provider.addCase(model(2, '加载期间新增'));
    await loadFuture;
    await addFuture;

    final ids = provider.allCases.map((c) => c.id).toList();
    expect(ids, contains(1));
    expect(ids, contains(2));
    provider.dispose();
  });

  testWidgets('跟随系统且系统深色时，切换一次即变为浅色', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'system'});
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue);

    final tp = ThemeProvider();
    await tester.pump();
    await tp.setThemeMode(ThemeMode.system);
    expect(tp.isDarkMode, isTrue);
    await tp.toggleTheme();
    expect(tp.themeMode, ThemeMode.light);
    expect(tp.isDarkMode, isFalse);
  });
}
