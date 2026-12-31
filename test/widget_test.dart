import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qiankunyi_app/app.dart';
import 'package:qiankunyi_app/core/theme/theme_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/paipan_provider.dart';
import 'package:qiankunyi_app/features/cases/providers/case_provider.dart';
import 'package:qiankunyi_app/features/settings/settings_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/bazi_provider.dart';
import 'package:qiankunyi_app/features/users/providers/user_provider.dart';

void main() {
  testWidgets('App launches with main navigation',
      (WidgetTester tester) async {
    // Mock SharedPreferences for SettingsProvider init：已完成引导，避免进入欢迎页
    SharedPreferences.setMockInitialValues({
      'onboarding_done': true,
      'spotlight_done': true,
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => PaipanProvider()),
          ChangeNotifierProvider(create: (_) => CaseProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
          ChangeNotifierProvider(create: (_) => BaziProvider()),
          ChangeNotifierProvider(create: (_) => UserProvider()..init()),
        ],
        child: const QianKunYiApp(),
      ),
    );

    // 等设置加载完成（先显示启动占位，再进入主界面）
    await tester.pumpAndSettle();

    // 导航 destinations should be visible
    // 注意：'排盘' 可能出现2处（底部导航 + 排盘页按钮），用 findsWidgets 断言至少存在
    expect(find.text('排盘'), findsWidgets);
    expect(find.text('卦例'), findsWidgets);
    expect(find.text('日历'), findsWidgets);
    expect(find.text('参考'), findsWidgets);
    expect(find.text('百宝箱'), findsWidgets);
    // 底部悬浮 Dock 存在
    expect(find.byKey(const ValueKey('app-mobile-dock')), findsOneWidget);
  });
}