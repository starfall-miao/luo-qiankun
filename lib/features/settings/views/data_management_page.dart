// 落·乾坤 - 数据管理页（卦例管理 / 设置恢复）

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/ui/app_ui.dart';
import '../../cases/providers/case_provider.dart';
import '../settings_provider.dart';

/// 数据管理：卦例统计/清理、设置恢复初始
class DataManagementPage extends StatefulWidget {
  const DataManagementPage({super.key});
  @override
  State<DataManagementPage> createState() => _DataManagementPageState();
}

class _DataManagementPageState extends State<DataManagementPage> {
  @override
  Widget build(BuildContext context) {
    final cp = context.watch<CaseProvider>();
    final sp = context.watch<SettingsProvider>();
    final scheme = Theme.of(context).colorScheme;
    final cases = cp.allCases;

    // 按天统计
    final byDay = <String, int>{};
    for (final c in cases) {
      final k = '${c.createdAt.year}-${c.createdAt.month.toString().padLeft(2, '0')}-${c.createdAt.day.toString().padLeft(2, '0')}';
      byDay[k] = (byDay[k] ?? 0) + 1;
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(title: const Text('数据管理')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          SectionCard(
            radius: AppRadii.md,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titleRow(scheme, '📊 卦例数据',
                    '共 ${cases.length} 条 · ${days.length} 天'),
                const SizedBox(height: 10),
                // 按天统计
                ...days.take(14).map((d) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              d,
                              style: TextStyle(
                                fontSize: 15,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Text(
                            '${byDay[d]} 条',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            radius: AppRadii.md,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titleRow(scheme, '🗑️ 清空卦例', '删除全部卦例数据（本地）'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: cases.isEmpty ? null : () => _confirmClearAll(cp),
                    icon: const Icon(Icons.delete_forever, size: 20),
                    label: const Text('清空全部卦例'),
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.errorContainer,
                      foregroundColor: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            radius: AppRadii.md,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titleRow(
                    scheme, '⚙️ 设置管理', '恢复默认设置（不影响卦例与用户画像）'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _confirmResetSettings(sp),
                    icon: const Icon(Icons.restart_alt, size: 20),
                    label: const Text('恢复默认设置'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleRow(ColorScheme scheme, String title, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          style: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClearAll(CaseProvider cp) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空全部卦例？'),
        content: Text('将删除全部 ${cp.allCases.length} 条卦例，此操作不可恢复。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      for (final c in List.of(cp.allCases)) {
        await cp.deleteCase(c.id!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已清空全部卦例')));
      }
    }
  }

  Future<void> _confirmResetSettings(SettingsProvider sp) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('恢复默认设置？'),
        content: const Text('将重置主题、字体、排盘规则、AI 配置等为默认值。不影响卦例数据和用户画像。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('恢复'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await sp.resetToDefault();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已恢复默认设置')));
      }
    }
  }
}
