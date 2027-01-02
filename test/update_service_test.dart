/// 应用内更新纯逻辑单元测试（不联网、不写真实文件系统）
///
/// 覆盖：构建号解析、版本比较、资产选择（各平台 / 架构 / 回退）、镜像 URL
/// 拼接与选择顺序、Release JSON 解析（内嵌样例）。
library;

import 'dart:convert';
import 'dart:ffi' show Abi;

import 'package:test/test.dart';

import 'package:qiankunyi_app/features/update/update_mirrors.dart';
import 'package:qiankunyi_app/features/update/update_models.dart';

/// 与 CI 产出一致的样例资产列表（beta.418 版本）
List<ReleaseAsset> _sampleAssets() => const <ReleaseAsset>[
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk',
        size: 30000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-android-armeabi-v7a.apk',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-armeabi-v7a.apk',
        size: 28000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-android-x86_64.apk',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-x86_64.apk',
        size: 29000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-android-universal.apk',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-universal.apk',
        size: 45000000,
      ),
      ReleaseAsset(
        name: 'app-release.apk',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/app-release.apk',
        size: 45000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-android-debug.apk',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-debug.apk',
        size: 60000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-ios.ipa',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-ios.ipa',
        size: 50000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-windows-x64.zip',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-windows-x64.zip',
        size: 35000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-linux-x64.zip',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-linux-x64.zip',
        size: 33000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-macos-arm64.zip',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-macos-arm64.zip',
        size: 36000000,
      ),
      ReleaseAsset(
        name: 'luo-qiankun-v1.3.0-beta.418-macos-x64.zip',
        downloadUrl:
            'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-macos-x64.zip',
        size: 37000000,
      ),
    ];

/// 内嵌 Releases API 样例：两条正式（含一条 prerelease 旧版） + 一条更新的 draft
const String _sampleReleasesJson = r'''
[
  {
    "tag_name": "beta-v417",
    "name": "Beta v417",
    "body": "旧版本更新说明",
    "published_at": "2026-01-01T10:00:00Z",
    "html_url": "https://github.com/starfall-miao/luo-qiankun/releases/tag/beta-v417",
    "prerelease": true,
    "draft": false,
    "assets": [
      {
        "name": "luo-qiankun-v1.3.0-beta.417-android-universal.apk",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v417/luo-qiankun-v1.3.0-beta.417-android-universal.apk",
        "size": 100
      }
    ]
  },
  {
    "tag_name": "beta-v418",
    "name": "Beta v418",
    "body": "## 本次更新\n- 检查更新 / 一键更新\n- 镜像站自动回退",
    "published_at": "2026-01-02T08:30:00Z",
    "html_url": "https://github.com/starfall-miao/luo-qiankun/releases/tag/beta-v418",
    "prerelease": true,
    "draft": false,
    "assets": [
      {
        "name": "luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk",
        "size": 30000000
      },
      {
        "name": "luo-qiankun-v1.3.0-beta.418-android-universal.apk",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-universal.apk",
        "size": 45000000
      },
      {
        "name": "luo-qiankun-v1.3.0-beta.418-windows-x64.zip",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-windows-x64.zip",
        "size": 35000000
      },
      {
        "name": "luo-qiankun-v1.3.0-beta.418-linux-x64.zip",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-linux-x64.zip",
        "size": 33000000
      },
      {
        "name": "luo-qiankun-v1.3.0-beta.418-macos-arm64.zip",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-macos-arm64.zip",
        "size": 36000000
      },
      {
        "name": "luo-qiankun-v1.3.0-beta.418-macos-x64.zip",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-macos-x64.zip",
        "size": 37000000
      },
      {
        "name": "luo-qiankun-v1.3.0-beta.418-ios.ipa",
        "browser_download_url": "https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-ios.ipa",
        "size": 50000000
      }
    ]
  },
  {
    "tag_name": "beta-v999",
    "name": "Beta v999 (draft)",
    "body": "草稿，不应被选中",
    "published_at": "2026-02-01T00:00:00Z",
    "html_url": "https://github.com/starfall-miao/luo-qiankun/releases/tag/beta-v999",
    "prerelease": true,
    "draft": true,
    "assets": []
  }
]
''';

void main() {
  group('构建号解析 parseBuildNumber', () {
    test('beta-v418 → 418', () {
      expect(parseBuildNumber('beta-v418'), 418);
    });

    test('兼容大小写与分隔符', () {
      expect(parseBuildNumber('Beta v420'), 420);
      expect(parseBuildNumber('beta.421'), 421);
      expect(parseBuildNumber('beta418'), 418);
      expect(parseBuildNumber('beta-v418-extra'), 418);
    });

    test('纯数字 tag（v418）也能解析', () {
      expect(parseBuildNumber('v418'), 418);
      expect(parseBuildNumber('418'), 418);
    });

    test('语义版本 tag 不当作构建号', () {
      expect(parseBuildNumber('v1.3.0'), 0);
      expect(parseBuildNumber('v1.4.0'), 0);
      expect(parseBuildNumber('beta-v1.3.0'), 0);
      expect(parseBuildNumber('beta-v1.3.0-beta.2'), 0);
    });

    test('空值 / 无法识别 → 0', () {
      expect(parseBuildNumber(null), 0);
      expect(parseBuildNumber(''), 0);
      expect(parseBuildNumber('   '), 0);
      expect(parseBuildNumber('nightly'), 0);
      expect(parseBuildNumber('beta-v0'), 0);
    });
  });

  group('版本比较', () {
    test('双方构建号已知时按构建号比较', () {
      expect(
        isNewer(
          latestBuild: 419,
          currentBuild: 418,
          latestVersion: '1.3.0',
          currentVersion: '1.3.0',
        ),
        isTrue,
      );
      expect(
        isNewer(
          latestBuild: 418,
          currentBuild: 418,
          latestVersion: '1.3.0',
          currentVersion: '1.3.0',
        ),
        isFalse,
      );
      expect(
        isNewer(
          latestBuild: 417,
          currentBuild: 418,
          latestVersion: '1.9.9',
          currentVersion: '1.3.0',
        ),
        isFalse,
      );
    });

    test('构建号缺失时回退语义版本', () {
      expect(
        isNewer(
          latestBuild: 0,
          currentBuild: 418,
          latestVersion: '1.4.0',
          currentVersion: '1.3.0',
        ),
        isTrue,
      );
      expect(
        isNewer(
          latestBuild: 0,
          currentBuild: 418,
          latestVersion: '1.3.0',
          currentVersion: '1.3.0',
        ),
        isFalse,
      );
      expect(
        isNewer(
          latestBuild: 0,
          currentBuild: 418,
          latestVersion: '1.2.9',
          currentVersion: '1.3.0',
        ),
        isFalse,
      );
    });

    test('当前构建号未知（0）时也回退语义版本', () {
      expect(
        isNewer(
          latestBuild: 999,
          currentBuild: 0,
          latestVersion: '1.3.0',
          currentVersion: '1.3.0',
        ),
        isFalse,
      );
      expect(
        isNewer(
          latestBuild: 999,
          currentBuild: 0,
          latestVersion: '1.4.0',
          currentVersion: '1.3.0',
        ),
        isTrue,
      );
    });

    test('compareSemver 数值比较而非字符串比较', () {
      expect(compareSemver('1.10.0', '1.9.9'), 1);
      expect(compareSemver('1.3.0', '1.3.1'), -1);
      expect(compareSemver('1.3.0', '1.3'), 0);
      expect(compareSemver('', '1.0.0'), -1);
      expect(compareSemver('v1.4.0', '1.4.0'), 0);
    });

    test('extractVersion 只提取 X.Y.Z', () {
      expect(extractVersion('Beta v1.4.0'), '1.4.0');
      expect(extractVersion('beta-v418'), '');
      expect(
        extractVersion('luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk'),
        '1.3.0',
      );
      expect(extractVersion('v2.0.1 (build 3)'), '2.0.1');
    });

    test('releaseVersion 依次尝试 tag / name / 资产名', () {
      final fromTag = ReleaseInfo.fromJson(<String, dynamic>{
        'tag_name': 'v1.5.0',
        'name': 'Beta v9.9.9',
        'assets': <dynamic>[],
      });
      expect(releaseVersion(fromTag), '1.5.0');

      final fromName = ReleaseInfo.fromJson(<String, dynamic>{
        'tag_name': 'beta-v418',
        'name': 'Release v1.6.0',
        'assets': <dynamic>[],
      });
      expect(releaseVersion(fromName), '1.6.0');

      final fromAsset = ReleaseInfo.fromJson(<String, dynamic>{
        'tag_name': 'beta-v418',
        'name': 'Beta v418',
        'assets': <dynamic>[
          <String, dynamic>{
            'name': 'luo-qiankun-v1.3.0-beta.418-android-universal.apk',
            'browser_download_url': 'https://example.com/a.apk',
            'size': 1,
          },
        ],
      });
      expect(releaseVersion(fromAsset), '1.3.0');

      final none = ReleaseInfo.fromJson(<String, dynamic>{
        'tag_name': 'beta-v418',
        'name': 'Beta v418',
      });
      expect(releaseVersion(none), '');
    });
  });

  group('架构映射', () {
    test('Android Abi → 资产架构标签', () {
      expect(androidAssetArchForAbi(Abi.androidArm64), 'arm64-v8a');
      expect(androidAssetArchForAbi(Abi.androidArm), 'armeabi-v7a');
      expect(androidAssetArchForAbi(Abi.androidX64), 'x86_64');
      expect(androidAssetArchForAbi(Abi.androidIA32), 'universal');
    });

    test('macOS Abi → 资产架构标签', () {
      expect(macosAssetArchForAbi(Abi.macosArm64), 'arm64');
      expect(macosAssetArchForAbi(Abi.macosX64), 'x64');
    });
  });

  group('发布资产选择 selectAssetFor', () {
    final assets = _sampleAssets();

    test('Android 按 ABI 选择拆分 APK', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'arm64-v8a',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk',
      );
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'armeabi-v7a',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-android-armeabi-v7a.apk',
      );
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'x86_64',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-android-x86_64.apk',
      );
    });

    test('Android universal / 未知 ABI 选通用包', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'universal',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-android-universal.apk',
      );
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'riscv64',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-android-universal.apk',
      );
    });

    test('Android 缺少拆分架构包时回退 universal', () {
      final noSplit = assets
          .where((a) => !a.name.contains('arm64-v8a'))
          .toList(growable: false);
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'arm64-v8a',
          assets: noSplit,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-android-universal.apk',
      );
    });

    test('Android 再回退 app-release.apk（旧产物命名）', () {
      final legacy = assets
          .where((a) => a.name == 'app-release.apk')
          .toList(growable: false);
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'arm64-v8a',
          assets: legacy,
        )?.name,
        'app-release.apk',
      );
    });

    test('Android 只有 debug 包时不会误选', () {
      final debugOnly = assets
          .where((a) => a.name.endsWith('-android-debug.apk'))
          .toList(growable: false);
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'arm64-v8a',
          assets: debugOnly,
        ),
        isNull,
      );
    });

    test('Windows → windows-x64.zip', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.windows,
          abi: 'x64',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-windows-x64.zip',
      );
    });

    test('Linux → linux-x64.zip', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.linux,
          abi: 'x64',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-linux-x64.zip',
      );
    });

    test('macOS 按架构选择 zip', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.macos,
          abi: 'arm64',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-macos-arm64.zip',
      );
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.macos,
          abi: 'x64',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-macos-x64.zip',
      );
    });

    test('iOS → ios.ipa', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.ios,
          abi: 'universal',
          assets: assets,
        )?.name,
        'luo-qiankun-v1.3.0-beta.418-ios.ipa',
      );
    });

    test('无匹配资产返回 null', () {
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.windows,
          abi: 'x64',
          assets: assets
              .where((a) => a.name.endsWith('.apk'))
              .toList(growable: false),
        ),
        isNull,
      );
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.android,
          abi: 'arm64-v8a',
          assets: const <ReleaseAsset>[],
        ),
        isNull,
      );
      expect(
        selectAssetFor(
          platform: UpdatePlatforms.unknown,
          abi: 'universal',
          assets: assets,
        ),
        isNull,
      );
    });

    test('UpdateTarget.label 含平台与架构', () {
      const target = UpdateTarget(
        platform: UpdatePlatforms.android,
        arch: 'arm64-v8a',
      );
      expect(target.label, 'Android · arm64-v8a');
      expect(target.isAndroid, isTrue);
      expect(target.isDesktop, isFalse);
      const mac = UpdateTarget(platform: UpdatePlatforms.macos, arch: 'arm64');
      expect(mac.isDesktop, isTrue);
      expect(mac.label, 'macOS · arm64');
    });
  });

  group('镜像源', () {
    test('内置镜像包含要求的全部代理，直连在首位', () {
      final prefixes = kBuiltInMirrors.map((m) => m.prefix).toList();
      expect(prefixes.first, '');
      expect(kBuiltInMirrors.first.isDirect, isTrue);
      expect(kBuiltInMirrors[1].id, 'gh-proxy.com');
      expect(
        prefixes,
        containsAll(<String>[
          'https://gh-proxy.com/',
          'https://ghfast.top/',
          'https://ghproxy.net/',
          'https://gh.llkk.cc/',
          'https://github.moeyy.xyz/',
          'https://ghproxy.cc/',
        ]),
      );
    });

    test('joinMirrorUrl：直连原样返回，代理直接拼在前缀后', () {
      const original =
          'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/a.apk';
      expect(joinMirrorUrl('', original), original);
      expect(
        joinMirrorUrl('https://gh-proxy.com/', original),
        'https://gh-proxy.com/$original',
      );
      expect(
        joinMirrorUrl('https://gh-proxy.com', original),
        'https://gh-proxy.com/$original',
      );
      expect(
        joinMirrorUrl('https://ghproxy.net/', original),
        'https://ghproxy.net/$original',
      );
    });

    test('normalizeMirrorPrefix 规范化', () {
      expect(normalizeMirrorPrefix(''), '');
      expect(normalizeMirrorPrefix('   '), '');
      expect(normalizeMirrorPrefix('gh-proxy.com'), 'https://gh-proxy.com/');
      expect(
        normalizeMirrorPrefix(' https://gh-proxy.com// '),
        'https://gh-proxy.com/',
      );
      expect(
        normalizeMirrorPrefix('https://example.com/gh'),
        'https://example.com/gh/',
      );
      expect(normalizeMirrorPrefix('http://example.com'), 'http://example.com/');
      expect(normalizeMirrorPrefix('https://'), 'https:/');
    });

    test('isValidMirrorPrefix 校验协议与主机名', () {
      expect(isValidMirrorPrefix('https://gh-proxy.com/'), isTrue);
      expect(isValidMirrorPrefix('http://example.com/'), isTrue);
      expect(isValidMirrorPrefix('https://example.com/gh/'), isTrue);
      expect(isValidMirrorPrefix(''), isFalse);
      expect(isValidMirrorPrefix('ftp://example.com/'), isFalse);
      expect(isValidMirrorPrefix('not a url'), isFalse);
      expect(isValidMirrorPrefix(normalizeMirrorPrefix('https://')), isFalse);
    });

    test('resolveMirrors：自动模式按内置顺序并在末尾追加自定义', () {
      final auto = resolveMirrors(selectedId: kMirrorAutoId);
      expect(auto.length, kBuiltInMirrors.length);
      expect(auto.first.isDirect, isTrue);
      expect(auto[1].id, 'gh-proxy.com');

      final withCustom = resolveMirrors(
        selectedId: kMirrorAutoId,
        customPrefix: 'my.mirror.example',
      );
      expect(withCustom.length, kBuiltInMirrors.length + 1);
      expect(withCustom.last.prefix, 'https://my.mirror.example/');
      expect(withCustom.last.isCustom, isTrue);
    });

    test('resolveMirrors：指定镜像只返回该镜像', () {
      final only = resolveMirrors(selectedId: 'ghfast.top');
      expect(only.length, 1);
      expect(only.single.prefix, 'https://ghfast.top/');

      final direct = resolveMirrors(selectedId: kMirrorDirectId);
      expect(direct.length, 1);
      expect(direct.single.isDirect, isTrue);

      final custom = resolveMirrors(
        selectedId: kMirrorCustomId,
        customPrefix: 'https://my.mirror.example/gh/',
      );
      expect(custom.length, 1);
      expect(custom.single.prefix, 'https://my.mirror.example/gh/');
      expect(custom.single.isCustom, isTrue);
    });

    test('resolveMirrors：自定义为空 / 未知 id 回退自动模式', () {
      expect(
        resolveMirrors(selectedId: kMirrorCustomId).length,
        kBuiltInMirrors.length,
      );
      expect(
        resolveMirrors(
          selectedId: 'not-exist',
          customPrefix: 'https://my.mirror.example/',
        ).length,
        kBuiltInMirrors.length + 1,
      );
    });

    test('apiCheckUrls：直连 → gh-proxy.com → 其它内置 → 自定义', () {
      final plain = apiCheckUrls();
      expect(plain.length, kBuiltInMirrors.length);
      expect(plain.first, kReleasesApiUrl);
      expect(plain[1], 'https://gh-proxy.com/$kReleasesApiUrl');
      expect(plain, contains('https://ghproxy.net/$kReleasesApiUrl'));

      final withCustom = apiCheckUrls(customPrefix: 'https://my.mirror.example/');
      expect(withCustom.length, kBuiltInMirrors.length + 1);
      expect(withCustom.first, kReleasesApiUrl);
      expect(
        withCustom.last,
        'https://my.mirror.example/$kReleasesApiUrl',
      );
    });

    test('UI 可选项包含自动 + 内置 + 自定义', () {
      expect(kMirrorChoices.length, kBuiltInMirrors.length + 2);
      expect(kMirrorChoices.first.isAuto, isTrue);
      expect(kMirrorChoices[1].isDirect, isTrue);
      expect(kMirrorChoices.last.isCustom, isTrue);
    });
  });

  group('Release JSON 解析', () {
    test('parseLatestRelease 过滤 draft 并取 published_at 最新', () {
      final decoded = jsonDecode(_sampleReleasesJson);
      final release = parseLatestRelease(decoded);
      expect(release, isNotNull);
      expect(release!.tagName, 'beta-v418');
      expect(release.name, 'Beta v418');
      expect(release.prerelease, isTrue);
      expect(release.htmlUrl,
          'https://github.com/starfall-miao/luo-qiankun/releases/tag/beta-v418');
      expect(release.publishedAt.toUtc(),
          DateTime.utc(2026, 1, 2, 8, 30));
      expect(release.body, contains('检查更新 / 一键更新'));
      expect(release.assets.length, 7);
      expect(
        release.assets.first.name,
        'luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk',
      );
      expect(
        release.assets.first.downloadUrl,
        'https://github.com/starfall-miao/luo-qiankun/releases/download/beta-v418/luo-qiankun-v1.3.0-beta.418-android-arm64-v8a.apk',
      );
      expect(release.assets.first.size, 30000000);
    });

    test('parseReleases 过滤 draft；列表顺序不影响结果', () {
      final decoded = jsonDecode(_sampleReleasesJson) as List<dynamic>;
      final releases = parseReleases(decoded);
      expect(releases.length, 2);
      expect(
        releases.map((r) => r.tagName).toList(),
        <String>['beta-v417', 'beta-v418'],
      );
      expect(parseBuildNumber(releases.last.tagName), 418);
    });

    test('发布资产的 tag/name 无版本号时，可从资产名提取语义版本', () {
      final release = parseLatestRelease(jsonDecode(_sampleReleasesJson));
      expect(releaseVersion(release!), '1.3.0');
    });

    test('全部是 draft / 空数据 / 非列表 → null', () {
      expect(
        parseLatestRelease(<dynamic>[
          <String, dynamic>{'tag_name': 'beta-v1', 'draft': true},
        ]),
        isNull,
      );
      expect(parseLatestRelease(<dynamic>[]), isNull);
      expect(parseLatestRelease(null), isNull);
      expect(parseLatestRelease(<String, dynamic>{'message': 'Not Found'}), isNull);
      expect(parseReleases('oops'), isEmpty);
    });

    test('缺少 assets 时安全降级为空列表', () {
      final release = parseLatestRelease(<dynamic>[
        <String, dynamic>{
          'tag_name': 'beta-v5',
          'name': 'Beta v5',
          'body': null,
          'published_at': '2026-03-01T00:00:00Z',
          'html_url': 'https://example.com',
          'assets': null,
        },
      ]);
      expect(release, isNotNull);
      expect(release!.assets, isEmpty);
      expect(release.body, '');
      expect(release.prerelease, isFalse);
    });

    test('ReleaseInfo.toJson / fromJson 往返', () {
      final release = parseLatestRelease(jsonDecode(_sampleReleasesJson))!;
      final roundTrip = ReleaseInfo.fromJson(release.toJson());
      expect(roundTrip.tagName, release.tagName);
      expect(roundTrip.name, release.name);
      expect(roundTrip.body, release.body);
      expect(roundTrip.htmlUrl, release.htmlUrl);
      expect(roundTrip.prerelease, release.prerelease);
      expect(roundTrip.publishedAt.toUtc(), release.publishedAt.toUtc());
      expect(roundTrip.assets.length, release.assets.length);
      expect(roundTrip.assets.first.name, release.assets.first.name);
      expect(roundTrip.assets.first.downloadUrl,
          release.assets.first.downloadUrl);
      expect(roundTrip.assets.first.size, release.assets.first.size);
    });
  });

  group('展示辅助函数', () {
    test('updateActionLabelFor 按平台返回动作文案', () {
      expect(updateActionLabelFor(UpdatePlatforms.android), '下载并安装');
      expect(
        updateActionLabelFor(UpdatePlatforms.windows),
        '下载并更新（自动重启）',
      );
      expect(
        updateActionLabelFor(UpdatePlatforms.linux),
        '下载并更新（自动重启）',
      );
      expect(updateActionLabelFor(UpdatePlatforms.macos), contains('手动'));
      expect(updateActionLabelFor(UpdatePlatforms.ios), contains('ipa'));
      expect(updateActionLabelFor(UpdatePlatforms.unknown), '下载更新包');
    });

    test('platformDisplayName', () {
      expect(platformDisplayName(UpdatePlatforms.android), 'Android');
      expect(platformDisplayName(UpdatePlatforms.ios), 'iOS');
      expect(platformDisplayName(UpdatePlatforms.windows), 'Windows');
      expect(platformDisplayName(UpdatePlatforms.linux), 'Linux');
      expect(platformDisplayName(UpdatePlatforms.macos), 'macOS');
      expect(platformDisplayName('plan9'), '未知平台');
    });

    test('formatBytes', () {
      expect(formatBytes(0), '0 B');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(1536), '1.5 KB');
      expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
      expect(formatBytes(3 * 1024 * 1024 * 1024), '3.00 GB');
    });

    test('shortErrorText 压成一行并截断', () {
      expect(shortErrorText(Exception('boom')), 'boom');
      expect(shortErrorText('a\nb'), 'a b');
      expect(shortErrorText('x' * 200, maxLength: 10), '${'x' * 10}…');
    });
  });
}
