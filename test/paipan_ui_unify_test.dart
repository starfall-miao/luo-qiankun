/// 排盘页 UI 统一回归：输入选项统一（分段控件 + 共享日期/时辰控件）、
/// 小六壬/大六壬/八字排盘结果平铺（不再包在大 Card 里）。
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qiankunyi_app/core/theme/theme_provider.dart';
import 'package:qiankunyi_app/features/cases/providers/case_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/bazi_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/paipan_provider.dart';
import 'package:qiankunyi_app/features/paipan/views/daliuren_page.dart';
import 'package:qiankunyi_app/features/paipan/views/paipan_page.dart';
import 'package:qiankunyi_app/features/paipan/views/xiaoliuren_page.dart';
import 'package:qiankunyi_app/features/paipan/widgets/daliuren_result_view.dart';
import 'package:qiankunyi_app/features/paipan/widgets/paipan_inputs.dart';
import 'package:qiankunyi_app/features/paipan/widgets/result_common.dart';
import 'package:qiankunyi_app/features/paipan/widgets/xiaoliuren_result_view.dart';
import 'package:qiankunyi_app/features/settings/settings_provider.dart';

void main() {
  void useTallViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('小六壬：共享日期/时辰控件，结果平铺（视图外无 Card）', (tester) async {
    SharedPreferences.setMockInitialValues({});
    useTallViewport(tester);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => CaseProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: XiaoLiuRenPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('月日时起课'), findsOneWidget);
    expect(find.byType(PaipanDateField), findsOneWidget);
    expect(find.byType(PaipanHourChips), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, '排盘'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, '排盘'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.byType(XiaoLiuRenResultView), findsOneWidget);
    expect(
      find.ancestor(
          of: find.byType(XiaoLiuRenResultView), matching: find.byType(Card)),
      findsNothing,
      reason: '排盘结果不应再被 Card 包裹',
    );
    expect(
      find.descendant(
          of: find.byType(XiaoLiuRenResultView), matching: find.byType(Card)),
      findsNothing,
      reason: '结果视图内部也不应出现 Card',
    );
    expect(find.text('象义'), findsOneWidget);
    expect(find.text('断语'), findsOneWidget);
    expect(find.text('六掌诀位置'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('八字：按时辰/精确时刻分段统一，结果平铺无卡片', (tester) async {
    SharedPreferences.setMockInitialValues({});
    useTallViewport(tester);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => BaziProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
          ChangeNotifierProvider(create: (_) => CaseProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: BaziPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('按时辰'), findsOneWidget);
    expect(find.text('精确时刻'), findsOneWidget);
    expect(find.byType(PaipanDateField), findsOneWidget);
    expect(find.byType(PaipanHourChips), findsOneWidget);

    // 点“现在”填入日期/时辰后提交
    await tester.tap(find.byIcon(Icons.my_location_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, '排盘'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('八字命盘 · 排盘结果'), findsOneWidget);
    expect(find.byType(ResultSection), findsWidgets);
    for (final title in ['四柱', '五行', '藏干', '大运']) {
      expect(
        find.ancestor(of: find.text(title), matching: find.byType(Card)),
        findsNothing,
        reason: '结果小节「$title」不应包在 Card 里',
      );
    }
    expect(
      find.descendant(
          of: find.byType(ResultSection), matching: find.byType(Card)),
      findsNothing,
    );
    expect(find.byType(Divider), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('大六壬：自动/手动日干支分段统一，结果平铺无卡片', (tester) async {
    SharedPreferences.setMockInitialValues({});
    useTallViewport(tester);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
          ChangeNotifierProvider(create: (_) => CaseProvider()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: DaLiuRenPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('自动日干支'), findsOneWidget);
    expect(find.text('手动日干支'), findsOneWidget);
    expect(find.byType(PaipanDateField), findsOneWidget);
    expect(find.byType(PaipanHourChips), findsOneWidget);
    // 长说明收进弹窗，不再直接铺满页面
    expect(find.textContaining('大六壬为三式之一'), findsNothing);

    // 切到手动日干支后才显示日干/日支选项，页面保持紧凑
    await tester.tap(find.text('手动日干支'));
    await tester.pumpAndSettle();
    expect(find.text('日干（定四课）'), findsOneWidget);
    expect(find.text('日支'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, '排盘'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.byType(DaLiuRenResultView), findsOneWidget);
    expect(
      find.ancestor(
          of: find.byType(DaLiuRenResultView), matching: find.byType(Card)),
      findsNothing,
      reason: '大六壬结果不应再被 Card 包裹',
    );
    expect(
      find.descendant(
          of: find.byType(DaLiuRenResultView), matching: find.byType(Card)),
      findsNothing,
    );
    expect(find.text('断课提示'), findsOneWidget);
    expect(find.byType(Divider), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('六爻时间起卦：共享日期/时辰控件，输入区不再嵌套 Card', (tester) async {
    SharedPreferences.setMockInitialValues({});
    useTallViewport(tester);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => PaipanProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
        ],
        child: const MaterialApp(home: PaipanPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('时间起卦'));
    await tester.pumpAndSettle();
    expect(find.byType(PaipanDateField), findsOneWidget);
    expect(find.byType(PaipanHourChips), findsOneWidget);
    // 输入区本身就是一个 Card；旧实现还在时间选择器里再嵌 Card
    expect(
      find.ancestor(
          of: find.byType(PaipanDateField), matching: find.byType(Card)),
      findsOneWidget,
    );
  });
}
