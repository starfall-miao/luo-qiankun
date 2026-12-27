/// 落·乾坤 - 应用常量定义
class AppConstants {
  AppConstants._();

  /// 应用名称
  static const String appName = '落·乾坤';

  /// 应用描述
  static const String appDescription = '乾坤易 · 离线多端版';

  /// 版本号（与 pubspec.yaml 的 version 保持一致，发版时同步更新）
  static const String appVersion = '1.2.0';

  /// 数据库名称
  static const String databaseName = 'qiankunyi.db';

  /// 数据库版本
  static const int databaseVersion = 1;

  /// 主题存储 key
  static const String themeModeKey = 'theme_mode';

  /// 是否首次启动
  static const String isFirstLaunchKey = 'is_first_launch';

  // ─── 排盘相关常量 ───

  /// 天干列表
  static const List<String> heavenlyStems = [
    '甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸',
  ];

  /// 地支列表
  static const List<String> earthlyBranches = [
    '子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥',
  ];

  /// 五行列表
  static const List<String> fiveElements = [
    '金', '木', '水', '火', '土',
  ];
}
