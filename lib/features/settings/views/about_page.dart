// 关于页面 — 落·乾坤
// 介绍原作者及项目信息，鸣谢素材来源

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_ui.dart';
import '../../../core/utils/constants.dart';
import '../../update/update_page.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('关于'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          const SizedBox(height: 12),
          // ── Logo + 应用名 ──
          Center(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  child: Image.asset(
                    'assets/images/app_icon.png',
                    width: 96,
                    height: 96,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '落·乾坤',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '乾坤易 离线多端版',
                  style: TextStyle(
                    fontSize: 15,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: scheme.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    'v${AppConstants.appVersion}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // 检查更新入口（应用内更新 / 镜像下载）
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UpdatePage()),
                  ),
                  icon: const Icon(Icons.system_update, size: 18),
                  label: const Text('检查更新'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── 致谢 ──
          _sectionCard(
            theme,
            Icons.volunteer_activism,
            '致谢',
            [
              '本应用灵感来源于 Gitee 开源项目「乾坤易」六爻排盘工具。',
              '乾坤易由 @ihsang 开发维护，其 Web 版 (hexagram.qiankunyi.com.cn) 提供了出色的排盘体验。',
              '落·乾坤 在此基础上以 Flutter 重构，实现离线多端运行。',
            ],
          ),

          const SizedBox(height: 12),

          // ── 图标素材 ──
          _sectionCard(
            theme,
            Icons.brush,
            '图标素材',
            [
              '应用图标由 Pixiv 画师 CyanAutumn 创作。',
              'CyanAutumn 的作品风格独特，为落·乾坤增添了艺术气息。',
              'Pixiv: https://www.pixiv.net/users/CyanAutumn',
            ],
            links: ['Pixiv: pixiv.net/users/CyanAutumn'],
          ),

          const SizedBox(height: 12),

          // ── 技术栈 ──
          _sectionCard(
            theme,
            Icons.code,
            '技术栈',
            [
              'Flutter (Dart) — 跨平台 UI 框架',
              'HarmonyOS Sans — 鸿蒙字体',
              'Provider — 状态管理',
              'Drift (SQLite) — 本地持久化',
              'SharedPreferences — 设置存储',
            ],
          ),

          const SizedBox(height: 12),

          // ── 开源许可 ──
          _sectionCard(
            theme,
            Icons.description_outlined,
            '开源许可',
            [
              '本应用仅供学习交流使用，请尊重原作者版权。',
              '乾坤易 原始项目版权归原作者 @ihsang 所有。',
              '落·乾坤 修改版遵循 MIT 协议开源。',
            ],
          ),

          const SizedBox(height: 28),

          Center(
            child: Text(
              '© ${DateTime.now().year} 落·乾坤 Contributors\nMade with ❤️ for the I Ching community',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: scheme.onSurfaceVariant.withAlpha(170),
              ),
            ),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _sectionCard(
    ThemeData theme,
    IconData icon,
    String title,
    List<String> lines, {
    List<String>? links,
  }) {
    final scheme = theme.colorScheme;
    return SectionCard(
      radius: AppRadii.md,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadii.badge),
                ),
                child: Icon(icon, size: 18, color: scheme.onPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...lines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  line,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )),
          if (links != null) ...[
            const SizedBox(height: 2),
            ...links.map((link) => Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(scheme),
                    borderRadius: BorderRadius.circular(AppRadii.badge),
                  ),
                  child: Text(
                    link,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.primary,
                      fontFamily: 'monospace',
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
