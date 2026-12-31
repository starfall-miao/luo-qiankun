// 六爻卦象渲染组件 — 国风紧凑版
// 配色参考 hexagram.qiankunyi.com.cn
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/constants/yao_plain_desc.dart';
import '../../settings/settings_provider.dart';
import '../models/yao_model.dart';
import '../models/gua_model.dart';
import '../../cases/models/case_models.dart';

// 卦名中文映射统一使用 case_models.dart 中的 guaNameCN

const _guaGongCN = <GuaGong, String>{
  GuaGong.qian: '乾', GuaGong.dui: '兑', GuaGong.li: '离',
  GuaGong.zhen: '震', GuaGong.xun: '巽', GuaGong.kan: '坎',
  GuaGong.gen: '艮', GuaGong.kun: '坤',
};

const _wuXingCN = <WuXing, String>{
  WuXing.jin: '金', WuXing.mu: '木', WuXing.shui: '水',
  WuXing.huo: '火', WuXing.tu: '土',
};

const _tianGanCN = <TianGan, String>{
  TianGan.jia: '甲', TianGan.yi: '乙', TianGan.bing: '丙',
  TianGan.ding: '丁', TianGan.wu: '戊', TianGan.ji: '己',
  TianGan.geng: '庚', TianGan.xin: '辛', TianGan.ren: '壬', TianGan.gui: '癸',
};

const _diZhiCN = <DiZhi, String>{
  DiZhi.zi: '子', DiZhi.chou: '丑', DiZhi.yin: '寅', DiZhi.mao: '卯',
  DiZhi.chen: '辰', DiZhi.si: '巳', DiZhi.wu: '午', DiZhi.wei: '未',
  DiZhi.shen: '申', DiZhi.you: '酉', DiZhi.xu: '戌', DiZhi.hai: '亥',
};

const _liuQinCN = <LiuQin, String>{
  LiuQin.parent: '父母', LiuQin.brother: '兄弟', LiuQin.officer: '官鬼',
  LiuQin.wife: '妻财', LiuQin.child: '子孙', LiuQin.none: '',
};

const _liuShenCN = <LiuShen, String>{
  LiuShen.qingLong: '青龙', LiuShen.zhuQue: '朱雀',
  LiuShen.gouChen: '勾陈', LiuShen.tengShe: '螣蛇',
  LiuShen.baiHu: '白虎', LiuShen.xuanWu: '玄武',
};

const _wangShuaiCN = <WangShuaiLevel, String>{
  WangShuaiLevel.wang: '旺', WangShuaiLevel.xiang: '相',
  WangShuaiLevel.xiu: '休', WangShuaiLevel.qiu: '囚',
  WangShuaiLevel.si: '死',
};

const _yaoPosCN = <YaoPosition, String>{
  YaoPosition.chu: '初', YaoPosition.er: '二', YaoPosition.san: '三',
  YaoPosition.si: '四', YaoPosition.wu: '五', YaoPosition.shang: '上',
};

// 六神背景色 — 传统国风配色
const _liuShenColors = <LiuShen, Color>{
  LiuShen.qingLong: Color(0xFF2E7D32), // 青绿
  LiuShen.zhuQue: Color(0xFFC62828),   // 朱红
  LiuShen.gouChen: Color(0xFFEF6C00),  // 橙黄
  LiuShen.tengShe: Color(0xFF7B1FA2),  // 紫
  LiuShen.baiHu: Color(0xFF78909C),    // 白灰
  LiuShen.xuanWu: Color(0xFF37474F),   // 灰黑
};

const _wangShuaiColors = <WangShuaiLevel, Color>{
  WangShuaiLevel.wang: Color(0xFF1B5E20), // 旺-深绿
  WangShuaiLevel.xiang: Color(0xFF2E7D32), // 相-绿
  WangShuaiLevel.xiu: Color(0xFF9E9D24),  // 休-黄绿
  WangShuaiLevel.qiu: Color(0xFFE65100),  // 囚-橙
  WangShuaiLevel.si: Color(0xFFB71C1C),   // 死-红
};

/// 六爻卦象展示组件 — 传统国风紧凑版
class GuaWidget extends StatelessWidget {
  final GuaModel gua;
  final bool showFooter;

  const GuaWidget({super.key, required this.gua, this.showFooter = true});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ds = context.watch<SettingsProvider>().display;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.block(theme.colorScheme),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(theme),
          const Divider(height: 1, thickness: 1),
          ...List.generate(6, (i) => _buildYaoRow(context, i, theme, ds)),
          if (showFooter) ...[
            const Divider(height: 1, thickness: 1),
            _buildFooter(theme, ds),
          ],
        ],
      ),
    );
  }

  /// 头部：卦名 + 宫五行 + 六冲六合标记
  Widget _buildHeader(ThemeData theme) {
    final textColor = theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Text(
            guaNameCN[gua.name] ?? '未知卦',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(width: 10),
          _wuXingBadge(theme),
          const Spacer(),
          // 六冲/六合简短标记
          Text(
            '${_guaGongCN[gua.gong] ?? ''}宫',
            style: TextStyle(fontSize: 13.5, color: textColor.withAlpha(220), fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  /// 五行标签
  Widget _wuXingBadge(ThemeData theme) {
    final wx = gua.wuXing;
    final color = _wuXingColor(wx);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withAlpha(40),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withAlpha(100)),
      ),
      child: Text(
        _wuXingCN[wx] ?? '',
        style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  /// 单行爻渲染（上→五→四→三→二→初）
  Widget _buildYaoRow(BuildContext context, int displayIndex, ThemeData theme, DisplaySettings ds) {
    final yaoIdx = 5 - displayIndex;
    final yao = gua.yaos[yaoIdx];
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.colorScheme.onSurface;
    final rowBg = displayIndex.isEven
        ? (isDark ? Colors.white.withAlpha(8) : Colors.white.withAlpha(120))
        : Colors.transparent;

    return InkWell(
      onTap: () => _showYaoRef(context, yao, theme),
      child: Container(
        decoration: BoxDecoration(color: rowBg),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            // 六神（窄竖条）
            if (ds.showLiuShen) _buildLiuShenTag(yao, theme),
            if (ds.showLiuShen) const SizedBox(width: 4),
            // 爻画
            SizedBox(width: 40, child: _buildYaoLine(yao, theme)),
            const SizedBox(width: 6),
            // 天干
            if (ds.showTianGan) Text(
              _tianGanCN[yao.tianGan] ?? '',
              style: TextStyle(fontSize: 15, color: textColor.withAlpha(220)),
            ),
            if (ds.showTianGan) const SizedBox(width: 2),
            // 地支
            Text(
              _diZhiCN[yao.diZhi] ?? '',
              style: TextStyle(fontSize: 15, color: textColor),
            ),
            const SizedBox(width: 2),
            // 五行小标记
            if (yao.diZhi != null)
              _diZhiWuXingBadge(yao.diZhi!, theme),
            const SizedBox(width: 4),
            // 六亲
            if (yao.liuQin != LiuQin.none)
              _liuQinBadge(yao, theme),
            // 旺衰
            if (ds.showWangShuai && yao.wangShuai != null) ...[
              const SizedBox(width: 4),
              _wangShuaiBadge(yao.wangShuai!, theme),
            ],
            // 世应标记（放在旺衰后面）
            if (ds.showShiYing) _buildShiYingMark(yao, theme),
            // 日破/暗动标记
            _buildRiPoAnDongMark(yao, theme),
            // 化进神/化退神标记（仅动爻）
            _buildHuaJinTuiMark(yao),
            // 纳音（每爻干支）
            if (ds.showNaYin && yao.naYin != null) _buildNaYinMark(yao),
            // 神煞（按日干/日支）
            if (ds.showShenSha) _buildShenShaMarks(yao),
            const Spacer(),
            // 刑冲合害标记
            if (ds.showXingChong) _buildSpecialMarks(yao, theme),
            // 动爻标记
            if (yao.isMoving)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(Icons.bolt, size: 14, color: Colors.orange.shade700),
              ),
          ],
        ),
      ),
    );
  }

  /// 六神标签 — 窄色条
  Widget _buildLiuShenTag(YaoModel yao, ThemeData theme) {
    if (yao.liuShen == null) return const SizedBox(width: 28);
    final color = _liuShenColors[yao.liuShen]!;
    return Container(
      width: 28,
      padding: const EdgeInsets.symmetric(vertical: 1),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(3),
        border: Border(left: BorderSide(color: color, width: 2)),
      ),
      alignment: Alignment.center,
      child: Text(
        _liuShenCN[yao.liuShen]!.substring(0, 1),
        style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  /// 世应标记
  Widget _buildShiYingMark(YaoModel yao, ThemeData theme) {    if (yao.isShi) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
        decoration: BoxDecoration(
          color: const Color(0xFFD32F2F).withAlpha(30),
          borderRadius: BorderRadius.circular(3),
        ),
        child: const Text('世', style: TextStyle(fontSize: 12.5, color: Color(0xFFD32F2F), fontWeight: FontWeight.bold)),
      );
    }
    if (yao.isYing) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
        decoration: BoxDecoration(
          color: const Color(0xFF1976D2).withAlpha(30),
          borderRadius: BorderRadius.circular(3),
        ),
        child: const Text('应', style: TextStyle(fontSize: 12.5, color: Color(0xFF1976D2), fontWeight: FontWeight.bold)),
      );
    }
    return const SizedBox.shrink();
  }

  /// 化进神/化退神标记（仅动爻）
  Widget _buildHuaJinTuiMark(YaoModel yao) {
    final h = yao.huaJinTui;
    if (h == null) return const SizedBox.shrink();
    final isJin = h == HuaJinTui.jin;
    final color = isJin ? const Color(0xFF00695C) : const Color(0xFF6D4C41);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
        decoration: BoxDecoration(
          color: color.withAlpha(25),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Text(isJin ? '化进' : '化退',
            style: TextStyle(fontSize: 11.5, color: color)),
      ),
    );
  }

  /// 纳音小字（如「海中金」）
  Widget _buildNaYinMark(YaoModel yao) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(yao.naYin!,
          style: const TextStyle(fontSize: 10.5, color: Color(0xFF8D6E63))),
    );
  }

  /// 神煞标记（如「驿马」「天乙」；空间有限时最多显示两个）
  Widget _buildShenShaMarks(YaoModel yao) {
    if (yao.shenSha.isEmpty) return const SizedBox.shrink();
    final shown = yao.shenSha.take(2).toList();
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(children: [
        for (final sha in shown)
          Container(
            margin: const EdgeInsets.only(right: 2),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFF6A1B9A).withAlpha(20),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(sha,
                style: const TextStyle(fontSize: 10.5, color: Color(0xFF6A1B9A))),
          ),
      ]),
    );
  }

  /// 月破/日破/暗动标记（月破优先展示：月破影响大于日破）
  Widget _buildRiPoAnDongMark(YaoModel yao, ThemeData theme) {
    if (yao.isYuePo) {
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFFB71C1C).withAlpha(25),
            borderRadius: BorderRadius.circular(3),
          ),
          child: const Text('月破', style: TextStyle(fontSize: 11.5, color: Color(0xFFB71C1C))),
        ),
      );
    }
    if (yao.isRiPo) {
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFF546E7A).withAlpha(25),
            borderRadius: BorderRadius.circular(3),
          ),
          child: const Text('日破', style: TextStyle(fontSize: 11.5, color: Color(0xFF546E7A))),
        ),
      );
    }
    if (yao.isAnDong) {
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xFF2E7D32).withAlpha(25),
            borderRadius: BorderRadius.circular(3),
          ),
          child: const Text('暗动', style: TextStyle(fontSize: 11.5, color: Color(0xFF2E7D32))),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  /// 爻画 — 阴阳爻
  Widget _buildYaoLine(YaoModel yao, ThemeData theme) {
    final lineColor = theme.colorScheme.onSurface;
    final movingColor = Colors.orange.shade700;

    if (yao.yinYang == YaoYinYang.yang) {
      // 阳爻 ————
      final color = yao.isMoving ? movingColor : lineColor;
      return Container(
        height: 4,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      );
    } else {
      // 阴爻 — —
      final color = yao.isMoving ? movingColor : lineColor;
      return Row(
        children: [
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
              margin: const EdgeInsets.symmetric(vertical: 6),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
              margin: const EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        ],
      );
    }
  }

  /// 地支五行小标记
  Widget _diZhiWuXingBadge(DiZhi dz, ThemeData theme) {
    final wx = _diZhiWuXing(dz);
    final color = _wuXingColor(wx);
    return Text(
      _wuXingCN[wx] ?? '',
      style: TextStyle(fontSize: 11.5, color: color.withAlpha(180)),
    );
  }

  /// 六亲标签
  Widget _liuQinBadge(YaoModel yao, ThemeData theme) {
    final color = _liuQinTextColor(yao.liuQin);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Text(
        _liuQinCN[yao.liuQin] ?? '',
        style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w500),
      ),
    );
  }

  /// 旺衰徽章
  Widget _wangShuaiBadge(WangShuaiLevel level, ThemeData theme) {
    final color = _wangShuaiColors[level]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        _wangShuaiCN[level] ?? '',
        style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  /// 刑冲合害特殊标记
  Widget _buildSpecialMarks(YaoModel yao, ThemeData theme) {
    final marks = <String, Color>{};
    final isDark = theme.brightness == Brightness.dark;

    if (yao.isXing) marks['刑'] = const Color(0xFF7B1FA2);
    if (yao.isChong) marks['冲'] = const Color(0xFFD32F2F);
    if (yao.isHe) marks['合'] = const Color(0xFF2E7D32);
    if (yao.isHai) marks['害'] = const Color(0xFFE65100);
    if (yao.sanHeJu.isNotEmpty) marks['三合'] = const Color(0xFF1565C0);

    if (marks.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: marks.entries.map((e) {
        return Container(
          margin: const EdgeInsets.only(left: 2),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: e.value.withAlpha(isDark ? 60 : 30),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            e.key,
            style: TextStyle(fontSize: 11.5, color: e.value, fontWeight: FontWeight.bold),
          ),
        );
      }).toList(),
    );
  }

  /// 底部信息
  Widget _buildFooter(ThemeData theme, DisplaySettings ds) {
    final textColor = theme.colorScheme.onSurface;
    final shiStr = _shiYingStr(gua);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Text(
        shiStr,
        style: TextStyle(fontSize: 12.5, color: textColor.withAlpha(200), fontWeight: FontWeight.w500),
      ),
    );
  }

  /// 世应文本
  String _shiYingStr(GuaModel gua) {
    final shiCN = _yaoPosCN[gua.yaos[gua.shiYaoIndex].position] ?? '';
    final yingCN = _yaoPosCN[gua.yaos[gua.yingYaoIndex].position] ?? '';
    return '世在$shiCN爻 · 应在$yingCN爻';
  }

  /// 爻位参考资料弹窗 — 小白友好版
  void _showYaoRef(BuildContext context, YaoModel yao, ThemeData theme) {
    final pos = _yaoPosCN[yao.position] ?? yao.positionName;
    final bgColor = theme.colorScheme.surfaceContainerLow;
    final textColor = theme.colorScheme.onSurface;
    final cardColor = theme.colorScheme.surfaceContainerHigh;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (ctx2, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 标题 ──
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: textColor.withAlpha(60),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('📖 爻位详解 · $pos爻',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
              const SizedBox(height: 4),
              Text('点击任意处可关闭', style: TextStyle(fontSize: 13.5, color: textColor.withAlpha(100))),
              const SizedBox(height: 16),

              // ── 1. 基本信息 ──
              _refSection('基本信息', [
                _refRow('爻位', '$pos爻（从下往上第${yao.position.index + 1}爻）',
                    '六爻从下往上数，依次为初爻、二爻……上爻', textColor),
                _refRow('阴阳', yao.yinYang == YaoYinYang.yang ? '阳爻（———）' : '阴爻（— —）',
                    '阳爻代表刚健、主动；阴爻代表柔顺、被动', textColor),
                _refRow('动静', yao.isMoving ? '动爻 ⚡（有变化）' : '静爻（无变化）',
                    yao.isMoving ? '动爻表示该爻发生变化，会生出一个变爻' : '静爻表示该爻没有变化', textColor),
              ], cardColor, textColor, theme.colorScheme.primary),

              // ── 2. 天干地支 ──
              if (yao.tianGan != null && yao.diZhi != null) ...[
                const SizedBox(height: 12),
                _refSection('天干地支', [
                  _refRow('天干', '${_tianGanCN[yao.tianGan!]}', '天干代表天时、外在环境的影响', textColor),
                  _refRow('地支', '${_diZhiCN[yao.diZhi!]}', '地支代表地利、内在品质', textColor),
                  _refRow('五行', '${_wuXingCN[_diZhiWuXing(yao.diZhi!)]}',
                      '五行决定生克关系：金木水火土相生相克', textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 3. 六亲 ──
              if (yao.liuQin != LiuQin.none) ...[
                const SizedBox(height: 12),
                _refSection('六亲（核心关系）', [
                  _refRow('六亲', '${_liuQinCN[yao.liuQin]}',
                      liuQinDesc(yao.liuQin), textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 4. 六神 ──
              if (yao.liuShen != null) ...[
                const SizedBox(height: 12),
                _refSection('六神（辅助信息）', [
                  _refRow('六神', '${_liuShenCN[yao.liuShen]}',
                      liuShenDesc(yao.liuShen!), textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 5. 世应 ──
              if (yao.isShi || yao.isYing) ...[
                const SizedBox(height: 12),
                _refSection('世应（主客定位）', [
                  if (yao.isShi)
                    _refRow('世爻', '✅ 此爻为世爻', shiYaoDesc, textColor),
                  if (yao.isYing)
                    _refRow('应爻', '✅ 此爻为应爻', yingYaoDesc, textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 6. 旺衰 ──
              if (yao.wangShuai != null) ...[
                const SizedBox(height: 12),
                _refSection('旺衰（力量强弱）', [
                  _refRow('旺衰', '${_wangShuaiCN[yao.wangShuai]}',
                      wangShuaiDesc(yao.wangShuai!), textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 7. 旬空 ──
              if (yao.isKongWang) ...[
                const SizedBox(height: 12),
                _refSection('旬空（空亡）', [
                  _refRow('旬空', '✅ 此爻逢空', kongWangDesc, textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 7之2. 纳音 ──
              if (yao.naYin != null) ...[
                const SizedBox(height: 12),
                _refSection('纳音', [
                  _refRow('纳音', yao.naYin!, naYinDesc, textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 7之3. 神煞（按日辰推算） ──
              if (yao.shenSha.isNotEmpty) ...[
                const SizedBox(height: 12),
                _refSection('神煞（按日辰推算）', [
                  for (final sha in yao.shenSha)
                    _refRow(sha, '✅ 此爻带$sha', shenShaDesc(sha), textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 8. 刑冲合害 ──
              if (yao.isXing || yao.isChong || yao.isHe || yao.isHai || yao.sanHeJu.isNotEmpty) ...[
                const SizedBox(height: 12),
                _refSection('刑冲合害（特殊关系）', [
                  if (yao.isXing) _refRow('刑', '✅ 相刑', xingDesc, textColor),
                  if (yao.isChong) _refRow('冲', '✅ 相冲', chongDesc, textColor),
                  if (yao.isHe) _refRow('合', '✅ 相合', heDesc, textColor),
                  if (yao.isHai) _refRow('害', '✅ 相害', haiDesc, textColor),
                  if (yao.sanHeJu.isNotEmpty)
                    _refRow('三合', yao.sanHeJu.join('、'), sanHeDesc, textColor),
                ], cardColor, textColor, theme.colorScheme.primary),
              ],

              // ── 关闭按钮 ──
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('关闭'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// 分区卡片标题
  Widget _refSection(String title, List<Widget> rows, Color cardColor, Color textColor, Color primary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: textColor.withAlpha(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primary)),
          const SizedBox(height: 8),
          ...rows,
        ],
      ),
    );
  }

  /// 一行：名称 + 值 + 小白解释
  Widget _refRow(String label, String value, String desc, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 56,
                child: Text(label,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor.withAlpha(180))),
              ),
              Expanded(
                child: Text(value,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: textColor)),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 56, top: 1),
            child: Text(desc,
                style: TextStyle(fontSize: 13.5, color: textColor.withAlpha(120))),
          ),
        ],
      ),
    );
  }

  // ============ 辅助函数 ============

  Color _wuXingColor(WuXing wx) {
    switch (wx) {
      case WuXing.jin: return const Color(0xFFF9A825);
      case WuXing.mu: return const Color(0xFF2E7D32);
      case WuXing.shui: return const Color(0xFF1565C0);
      case WuXing.huo: return const Color(0xFFD32F2F);
      case WuXing.tu: return const Color(0xFF8D6E63);
    }
  }

  WuXing _diZhiWuXing(DiZhi dz) {
    switch (dz) {
      case DiZhi.zi: return WuXing.shui;
      case DiZhi.chou: return WuXing.tu;
      case DiZhi.yin: return WuXing.mu;
      case DiZhi.mao: return WuXing.mu;
      case DiZhi.chen: return WuXing.tu;
      case DiZhi.si: return WuXing.huo;
      case DiZhi.wu: return WuXing.huo;
      case DiZhi.wei: return WuXing.tu;
      case DiZhi.shen: return WuXing.jin;
      case DiZhi.you: return WuXing.jin;
      case DiZhi.xu: return WuXing.tu;
      case DiZhi.hai: return WuXing.shui;
    }
  }

  Color _liuQinTextColor(LiuQin lq) {
    switch (lq) {
      case LiuQin.parent: return const Color(0xFF1565C0);
      case LiuQin.brother: return const Color(0xFF2E7D32);
      case LiuQin.officer: return const Color(0xFFD32F2F);
      case LiuQin.wife: return const Color(0xFFE65100);
      case LiuQin.child: return const Color(0xFFF9A825);
      case LiuQin.none: return Colors.transparent;
    }
  }
}