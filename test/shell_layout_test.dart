/// 主框架布局回归：窄屏（竖屏）内容区高度、悬浮 Dock 毛玻璃、懒加载与桌面侧栏。
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qiankunyi_app/app.dart';
import 'package:qiankunyi_app/core/theme/app_theme.dart';
import 'package:qiankunyi_app/core/theme/theme_provider.dart';
import 'package:qiankunyi_app/core/ui/app_ui.dart';
import 'package:qiankunyi_app/features/calendar/views/calendar_page.dart';
import 'package:qiankunyi_app/features/cases/providers/case_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/bazi_provider.dart';
import 'package:qiankunyi_app/features/paipan/providers/paipan_provider.dart';
import 'package:qiankunyi_app/features/reference/views/reference_page.dart';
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

Future<void> _pumpShell(WidgetTester tester, {required Size size}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_done': true,
    'spotlight_done': true,
  });
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_buildApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('竖屏窄窗：内容区不再被底部导航挤成 0 高，Dock 收紧为自身高度', (tester) async {
    await _pumpShell(tester, size: const Size(400, 800));

    final dock = find.byKey(const ValueKey('app-mobile-dock'));
    expect(dock, findsOneWidget);
    expect(tester.getSize(dock).height, 62);

    // 回归点：此前 Center 在 bottomNavigationBar 槽里按整屏高度展开，
    // body 高度变 0，竖屏只剩导航栏。AppPage 应占满内容区高度。
    final page = find.byType(AppPage);
    expect(page, findsOneWidget);
    final pageSize = tester.getSize(page);
    expect(pageSize.height, greaterThan(400));
    expect(pageSize.width, 400);

    // 内容延伸到 Dock 下方 + 悬浮 Dock 使用真实 BackdropFilter 毛玻璃
    final scaffolds = tester.widgetList<Scaffold>(find.byType(Scaffold));
    expect(scaffolds.any((s) => s.extendBody), isTrue);
    expect(
      find.ancestor(of: dock, matching: find.byType(BackdropFilter)),
      findsWidgets,
    );
  });

  testWidgets('窄窗：Dock 可切页，未访问的主页面懒加载后在首次访问时挂载', (tester) async {
    await _pumpShell(tester, size: const Size(400, 800));

    // 参考页尚未访问，不应提前构建
    expect(find.byType(ReferencePage), findsNothing);

    await tester.tap(find.text('参考'));
    await tester.pumpAndSettle();
    expect(find.byType(ReferencePage), findsOneWidget);
    expect(find.text('六十四卦'), findsWidgets);

    // 切到日历再切回排盘，页面仍可用且状态保留
    await tester.tap(find.text('日历'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);

    await tester.tap(find.text('排盘'));
    await tester.pumpAndSettle();
    expect(find.text('六爻'), findsOneWidget);
  });

  testWidgets('宽屏桌面：侧栏毛玻璃生效，内容区高度正常', (tester) async {
    await _pumpShell(tester, size: const Size(1280, 800));

    expect(find.byKey(const ValueKey('app-mobile-dock')), findsNothing);
    expect(find.text('收起侧栏'), findsOneWidget);

    // 侧栏亚克力使用 AppGlass → BackdropFilter
    expect(find.byType(BackdropFilter), findsWidgets);

    final page = tester.getSize(find.byType(AppPage));
    expect(page.height, greaterThan(700));
  });

  test('AppTheme 主题缓存：相同参数返回同一实例', () {
    final a = AppTheme.lightTheme(ColorSchemeType.xuanZi);
    final b = AppTheme.lightTheme(ColorSchemeType.xuanZi);
    expect(identical(a, b), isTrue);

    final darkA = AppTheme.darkTheme(ColorSchemeType.xuanZi, pureBlack: true);
    final darkB = AppTheme.darkTheme(ColorSchemeType.xuanZi, pureBlack: true);
    expect(identical(darkA, darkB), isTrue);
  });
}
