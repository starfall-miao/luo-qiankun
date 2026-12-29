/// 桌面端引导回归：首次欢迎页只出现一次；聚光灯引导完成后不再自动重复。
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qiankunyi_app/app.dart';
import 'package:qiankunyi_app/core/theme/theme_provider.dart';
import 'package:qiankunyi_app/features/cases/providers/case_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/bazi_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/paipan_provider.dart';
import 'package:qiankunyi_app/features/settings/settings_provider.dart';
import 'package:qiankunyi_app/features/users/providers/user_provider.dart';

Widget _buildApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => PaipanProvider()),
      ChangeNotifierProvider(create: (_) => CaseProvider()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
      ChangeNotifierProvider(create: (_) => BaziProvider()),
      ChangeNotifierProvider(create: (_) => UserProvider()..init()),
    ],
    child: const QianKunYiApp(),
  );
}

void main() {
  testWidgets('桌面端：首次向导与聚光灯引导完成/跳过后不重复', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    // 首次启动先出现欢迎引导页
    expect(find.textContaining('欢迎来到'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '开始使用'));
    await tester.pumpAndSettle();

    // 桌面端：侧栏而非底部 NavigationBar；自动弹出一次聚光灯引导
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.textContaining('欢迎使用落·乾坤'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, '跳过'));
    await tester.pumpAndSettle();
    expect(find.textContaining('欢迎使用落·乾坤'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_done'), isTrue);
    expect(prefs.getBool('spotlight_done'), isTrue);

    // 模拟重启应用：新 Provider、同一份持久化数据，仍不应再次出现引导
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('欢迎来到'), findsNothing);
    expect(find.textContaining('欢迎使用落·乾坤'), findsNothing);
    expect(find.text('排盘'), findsWidgets);
  });

  testWidgets('桌面端：设置页手动重看引导只弹一次并安全消费', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_done': true,
      'spotlight_done': true,
    });
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = SettingsProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => PaipanProvider()),
          ChangeNotifierProvider(create: (_) => CaseProvider()),
          ChangeNotifierProvider.value(value: settings..init()),
          ChangeNotifierProvider(create: (_) => BaziProvider()),
          ChangeNotifierProvider(create: (_) => UserProvider()..init()),
        ],
        child: const QianKunYiApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('欢迎使用落·乾坤'), findsNothing);

    settings.requestSpotlightGuide();
    await tester.pumpAndSettle();
    expect(find.textContaining('欢迎使用落·乾坤'), findsWidgets);

    await tester.tap(find.widgetWithText(TextButton, '跳过'));
    await tester.pumpAndSettle();
    expect(find.textContaining('欢迎使用落·乾坤'), findsNothing);
    expect(settings.showSpotlightGuide, isFalse);
  });
}
