// 落·乾坤 - 应用内更新：镜像源定义与持久化键
//
// 镜像前缀直接拼在原始 GitHub URL 前，例如：
//   https://gh-proxy.com/https://github.com/starfall-miao/luo-qiankun/releases/download/...
// 内置镜像在“自动”模式下按列表顺序依次尝试：直连 → gh-proxy.com → 其它代理。

/// 检查更新 API（GitHub Releases，含 prerelease）
const String kReleasesApiUrl =
    'https://api.github.com/repos/starfall-miao/luo-qiankun/releases?per_page=10';

/// 发布页（所有资产的手动下载入口）
const String kReleasesPageUrl =
    'https://github.com/starfall-miao/luo-qiankun/releases';

/// SharedPreferences 键
const String kUpdateMirrorKey = 'update_mirror';
const String kUpdateCustomMirrorKey = 'update_custom_mirror';
const String kUpdateCacheKey = 'update_cache_json';

/// 镜像选择：自动（直连优先，失败自动切换镜像）
const String kMirrorAutoId = 'auto';

/// 镜像选择：GitHub 直连
const String kMirrorDirectId = 'direct';

/// 镜像选择：自定义前缀
const String kMirrorCustomId = 'custom';

/// 一个下载源（镜像）
class UpdateMirror {
  const UpdateMirror({
    required this.id,
    required this.name,
    required this.prefix,
    required this.description,
    this.isAuto = false,
    this.isDirect = false,
    this.isCustom = false,
  });

  /// 持久化与选择用的唯一标识
  final String id;

  /// 展示名
  final String name;

  /// 拼在原始 GitHub URL 前的镜像前缀（直连为空字符串，代理以 / 结尾）
  final String prefix;

  /// 说明文字（直连 / 代理）
  final String description;

  final bool isAuto;
  final bool isDirect;
  final bool isCustom;

  bool get isProxy => prefix.isNotEmpty && !isAuto && !isDirect && !isCustom;
}

/// 内置镜像（顺序即自动模式的尝试顺序：直连 → gh-proxy.com → 其它代理）
const List<UpdateMirror> kBuiltInMirrors = <UpdateMirror>[
  UpdateMirror(
    id: kMirrorDirectId,
    name: 'GitHub 直连',
    prefix: '',
    description: '官方源直连，海外网络或可直连 GitHub 时最快',
    isDirect: true,
  ),
  UpdateMirror(
    id: 'gh-proxy.com',
    name: 'gh-proxy.com',
    prefix: 'https://gh-proxy.com/',
    description: 'GitHub 加速代理（CDN）',
  ),
  UpdateMirror(
    id: 'ghfast.top',
    name: 'ghfast.top',
    prefix: 'https://ghfast.top/',
    description: 'GitHub 加速代理',
  ),
  UpdateMirror(
    id: 'ghproxy.net',
    name: 'ghproxy.net',
    prefix: 'https://ghproxy.net/',
    description: 'GitHub 加速代理',
  ),
  UpdateMirror(
    id: 'gh.llkk.cc',
    name: 'gh.llkk.cc',
    prefix: 'https://gh.llkk.cc/',
    description: 'GitHub 加速代理',
  ),
  UpdateMirror(
    id: 'github.moeyy.xyz',
    name: 'github.moeyy.xyz',
    prefix: 'https://github.moeyy.xyz/',
    description: 'GitHub 加速代理',
  ),
  UpdateMirror(
    id: 'ghproxy.cc',
    name: 'ghproxy.cc',
    prefix: 'https://ghproxy.cc/',
    description: 'GitHub 加速代理',
  ),
];

/// “自动”选项（UI 展示用；实际下载时解析为 [kBuiltInMirrors] 顺序）
const UpdateMirror kAutoMirror = UpdateMirror(
  id: kMirrorAutoId,
  name: '自动（直连优先，失败自动切换镜像）',
  prefix: '',
  description: '按「直连 → gh-proxy.com → 其它内置镜像 → 自定义」依次尝试',
  isAuto: true,
);

/// “自定义”选项（UI 展示用）
const UpdateMirror kCustomMirror = UpdateMirror(
  id: kMirrorCustomId,
  name: '自定义镜像前缀',
  prefix: '',
  description: '手动填写 GitHub 加速前缀，如 https://your-mirror.com/',
  isCustom: true,
);

/// 更新页里的全部可选项（自动 + 内置 + 自定义）
const List<UpdateMirror> kMirrorChoices = <UpdateMirror>[
  kAutoMirror,
  ...kBuiltInMirrors,
  kCustomMirror,
];

/// 规范化镜像前缀：去空白；缺协议时补 https://；确保以 / 结尾。
/// 空字符串（直连）原样返回。
String normalizeMirrorPrefix(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return '';
  if (!value.contains('://')) {
    value = 'https://$value';
  }
  value = value.replaceAll(RegExp(r'/+$'), '');
  return '$value/';
}

/// 自定义前缀是否有效（必须是 http/https 且带主机名）
bool isValidMirrorPrefix(String prefix) {
  if (prefix.isEmpty) return false;
  final uri = Uri.tryParse(prefix);
  if (uri == null) return false;
  return (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
}

/// 把镜像前缀与原始 URL 拼起来（直连前缀为空则返回原始 URL）
String joinMirrorUrl(String prefix, String originalUrl) {
  final normalized = normalizeMirrorPrefix(prefix);
  if (normalized.isEmpty) return originalUrl;
  return '$normalized$originalUrl';
}

/// 解析实际要尝试的镜像顺序。
///
/// · [kMirrorAutoId]：全部内置镜像，末尾追加有效自定义前缀；
/// · [kMirrorCustomId]：仅自定义前缀（无效时回退自动顺序）；
/// · 内置镜像 id：仅该镜像；
/// · 未知 id：回退自动顺序。
List<UpdateMirror> resolveMirrors({
  required String selectedId,
  String customPrefix = '',
}) {
  final normalized = normalizeMirrorPrefix(customPrefix);
  final custom = UpdateMirror(
    id: kMirrorCustomId,
    name: '自定义镜像',
    prefix: normalized,
    description: '自定义镜像前缀',
    isCustom: true,
  );
  final hasCustom = isValidMirrorPrefix(normalized);

  List<UpdateMirror> allWithCustom() => <UpdateMirror>[
        ...kBuiltInMirrors,
        if (hasCustom) custom,
      ];

  if (selectedId == kMirrorAutoId) {
    return allWithCustom();
  }
  if (selectedId == kMirrorCustomId) {
    return hasCustom ? <UpdateMirror>[custom] : allWithCustom();
  }
  for (final mirror in kBuiltInMirrors) {
    if (mirror.id == selectedId) {
      return <UpdateMirror>[mirror];
    }
  }
  // 未知选择（如历史脏数据）回退自动模式
  return allWithCustom();
}

/// 检查更新 API 的候选 URL：直连 → gh-proxy.com → 其它内置镜像 → 自定义
List<String> apiCheckUrls({String customPrefix = ''}) {
  return resolveMirrors(
    selectedId: kMirrorAutoId,
    customPrefix: customPrefix,
  ).map((mirror) => joinMirrorUrl(mirror.prefix, kReleasesApiUrl)).toList(growable: false);
}
