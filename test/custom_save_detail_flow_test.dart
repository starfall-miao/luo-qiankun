/// 端到端回归：小六壬页保存卦例 → 从卦例库重新加载 → 详情正常展示排盘摘要
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/native.dart';

import 'package:qiankunyi_app/core/database/app_database.dart';
import 'package:qiankunyi_app/core/theme/theme_provider.dart';
import 'package:qiankunyi_app/features/cases/providers/case_provider.dart';
import 'package:qiankunyi_app/features/cases/views/case_page.dart';
import 'package:qiankunyi_app/features/paipan/views/xiaoliuren_page.dart';
import 'package:qiankunyi_app/features/settings/settings_provider.dart';
import 'package:qiankunyi_app/features/users/providers/user_provider.dart';

void main() {
  testWidgets('小六壬保存卦例后（含重新加载），详情不再走兜底文案', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final cases = CaseProvider()..attachDatabase(db);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider.value(value: cases),
        ],
        child: const MaterialApp(home: XiaoLiuRenPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, '排盘'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('保存卦例').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();
    tester.takeException();
    expect(cases.allCases, hasLength(1));
    expect(cases.allCases.first.paipanData, contains('"xiaoLiuRen"'));

    // 模拟重新进入应用：新建 provider 从同一个数据库重载
    final reloaded = CaseProvider()..attachDatabase(db);
    await reloaded.loadCases();
    expect(reloaded.allCases, hasLength(1));
    expect(reloaded.allCases.first.paipanData, contains('"xiaoLiuRen"'));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider.value(value: reloaded),
          ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
          ChangeNotifierProvider(create: (_) => UserProvider()..init()),
        ],
        child: const MaterialApp(home: CasePage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('小六壬 ·').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('排盘数据较早'), findsNothing);
    expect(find.textContaining('小六壬排盘'), findsWidgets);
  });
}
