// 落·乾坤 - 主题设计
//
// 参考 FlClash（prism_ui）的设计语言：
//   · 种子色 → Material 3 完整色板，浅/深色同源
//   · 页面底色与分组卡片分层（surface → surfaceContainerLow → High）
//   · 大圆角、无重边框、无投影的卡片
//   · 胶囊按钮 / 分段控件 / 浮动导航
//   · 纯黑模式（OLED）与动态取色一致

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 配色方案枚举（不使用增强枚举字段，确保 CI 兼容）
enum ColorSchemeType {
  xuanZi,     // 玄紫（默认）
  cangQing,   // 藏青
  chiHong,    // 赤红
  moLu,       // 墨绿
  qiuHuang,   // 秋黄
  yanZhi,     // 胭脂
  qingLan,    // 青蓝
  songYan;    // 松烟灰

  String get label {
    return _ColorSchemeMeta.labels[this]!;
  }

  Color get primary {
    return _ColorSchemeMeta.primaryColors[this]!;
  }

  Color get primaryDark {
    return _ColorSchemeMeta.primaryDarkColors[this]!;
  }
}

/// 配色方案元数据（Map 映射，避免增强 enum 的 CI 兼容问题）
class _ColorSchemeMeta {
  static const labels = {
    ColorSchemeType.xuanZi: '玄紫',
    ColorSchemeType.cangQing: '藏青',
    ColorSchemeType.chiHong: '赤红',
    ColorSchemeType.moLu: '墨绿',
    ColorSchemeType.qiuHuang: '秋黄',
    ColorSchemeType.yanZhi: '胭脂',
    ColorSchemeType.qingLan: '青蓝',
    ColorSchemeType.songYan: '松烟',
  };

  /// 种子色：由它生成整套 Material 3 色板。
  static const primaryColors = {
    ColorSchemeType.xuanZi: Color(0xFF6C3FAA),
    ColorSchemeType.cangQing: Color(0xFF1A5276),
    ColorSchemeType.chiHong: Color(0xFFB03A2E),
    ColorSchemeType.moLu: Color(0xFF1E8449),
    ColorSchemeType.qiuHuang: Color(0xFFB7950B),
    ColorSchemeType.yanZhi: Color(0xFFC0392B),
    ColorSchemeType.qingLan: Color(0xFF2E86C1),
    ColorSchemeType.songYan: Color(0xFF4A4A4A),
  };

  static const primaryDarkColors = {
    ColorSchemeType.xuanZi: Color(0xFF3F1C6B),
    ColorSchemeType.cangQing: Color(0xFF0E2F44),
    ColorSchemeType.chiHong: Color(0xFF7B241C),
    ColorSchemeType.moLu: Color(0xFF0E4D2A),
    ColorSchemeType.qiuHuang: Color(0xFF7D6608),
    ColorSchemeType.yanZhi: Color(0xFF78281F),
    ColorSchemeType.qingLan: Color(0xFF1B4F72),
    ColorSchemeType.songYan: Color(0xFF2C2C2C),
  };
}

/// 全局圆角 / 尺寸常量（与 FlClash 的 AppCorner 对应）
class AppRadii {
  AppRadii._();

  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double group = 26;
  static const double dialog = 28;
  static const double pill = 999;
}

/// 主题配置
class AppTheme {
  AppTheme._();

  /// 获取对应配色方案的亮色主题
  static ThemeData lightTheme(
    ColorSchemeType type, {
    bool useAcrylic = false,
    double acrylicOpacity = 0.75,
    bool pureBlack = false,
  }) {
    return _build(type, Brightness.light, pureBlack: false);
  }

  /// 获取对应配色方案的暗色主题
  static ThemeData darkTheme(
    ColorSchemeType type, {
    bool useAcrylic = false,
    double acrylicOpacity = 0.75,
    bool pureBlack = false,
  }) {
    return _build(type, Brightness.dark, pureBlack: pureBlack);
  }

  static ThemeData _build(
    ColorSchemeType type,
    Brightness brightness, {
    required bool pureBlack,
  }) {
    var scheme = ColorScheme.fromSeed(
      seedColor: type.primary,
      brightness: brightness,
    );

    // 纯黑模式：OLED 深色，压低所有容器层级，避免泛灰。
    if (pureBlack && brightness == Brightness.dark) {
      scheme = scheme.copyWith(
        surface: const Color(0xFF000000),
        surfaceContainerLowest: const Color(0xFF000000),
        surfaceContainerLow: const Color(0xFF0B0B0C),
        surfaceContainer: const Color(0xFF121214),
        surfaceContainerHigh: const Color(0xFF1A1A1C),
        surfaceContainerHighest: const Color(0xFF232326),
        onSurface: const Color(0xFFF2F0EE),
        onSurfaceVariant: const Color(0xFFB8B4AE),
        outline: const Color(0xFF6E6A64),
        outlineVariant: const Color(0xFF35332F),
      );
    }

    final isDark = brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'HarmonyOS_Sans_SC',
      scaffoldBackgroundColor: scheme.surface,
    );

    // 字体层级：标题更紧凑，正文行距更舒展（对齐 FlClash 的 app 文本层级）。
    final textTheme = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.15,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(
        fontSize: 15,
        height: 1.5,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        fontSize: 14,
        height: 1.5,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        fontSize: 12.5,
        height: 1.4,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: base.textTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: base.textTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );

    final pill = const StadiumBorder();
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.lg),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.md),
      borderSide: BorderSide.none,
    );

    return base.copyWith(
      textTheme: textTheme,
      canvasColor: scheme.surface,
      cardColor: scheme.surfaceContainerLow,
      dividerColor: scheme.outlineVariant,
      splashColor: scheme.primary.withAlpha(isDark ? 28 : 16),
      highlightColor: scheme.primary.withAlpha(isDark ? 18 : 10),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SoftPageTransitionsBuilder(),
          TargetPlatform.iOS: _SoftPageTransitionsBuilder(),
          TargetPlatform.macOS: _SoftPageTransitionsBuilder(),
          TargetPlatform.windows: _SoftPageTransitionsBuilder(),
          TargetPlatform.linux: _SoftPageTransitionsBuilder(),
          TargetPlatform.fuchsia: _SoftPageTransitionsBuilder(),
        },
      ),

      // ── 顶栏：透明、无阴影，子页标题居中 ──
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 18,
          color: scheme.onSurface,
        ),
      ),

      // ── 卡片：无阴影、大圆角、分层底色 ──
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: cardShape,
      ),

      // ── 按钮：胶囊形 ──
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.onSurface.withAlpha(26),
          disabledForegroundColor: scheme.onSurface.withAlpha(110),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: pill,
          textStyle: textTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.onSurface.withAlpha(26),
          disabledForegroundColor: scheme.onSurface.withAlpha(110),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: pill,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outline.withAlpha(110)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: pill,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: pill,
          textStyle: textTheme.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurfaceVariant,
        ),
      ),

      // ── 输入框：填充式、无边框、聚焦描边 ──
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        labelStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
      ),

      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 1,
        color: scheme.outlineVariant.withAlpha(isDark ? 100 : 140),
      ),

      // ── 导航：悬浮胶囊与底部停靠共用 ──
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 64,
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: pill,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontSize: 11.5,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
          );
        }),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLow,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
      ),

      // ── 弹层 ──
      dialogTheme: DialogThemeData(
        elevation: 2,
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.dialog),
        ),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 18,
          color: scheme.onSurface,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.onSurfaceVariant.withAlpha(120),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.dialog),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 2,
        color: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        textStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: TextStyle(
          fontSize: 12,
          color: scheme.onInverseSurface,
        ),
      ),

      // ── 选择控件与列表 ──
      chipTheme: ChipThemeData(
        elevation: 0,
        pressElevation: 0,
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.secondaryContainer,
        side: BorderSide.none,
        shape: pill,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSecondaryContainer,
        ),
        showCheckmark: false,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withAlpha(60),
        selectionHandleColor: scheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        circularTrackColor: scheme.surfaceContainerHighest,
      ),

      // ── 滚动条：桌面端常显、细胶囊 ──
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(true),
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(8),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => scheme.primary
              .withAlpha(states.contains(WidgetState.hovered) ? 180 : 110),
        ),
        interactive: true,
      ),
    );
  }
}

/// 子页面转场：淡入 + 轻微上移（FlClash 的克制动效风格）
class _SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SoftPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
