// 落·乾坤 - 百宝箱：易学入门教程
import '../../reference/data/liuren_reference_data.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../reference/data/liuyao_reference_data.dart';

/// 入门教程页：周易 / 六爻 / 梅花 / 八字 + 速查卡片
class TutorialPage extends StatelessWidget {
  const TutorialPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('易学入门教程'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: scheme.primary,
            unselectedLabelColor: scheme.onSurfaceVariant,
            indicatorColor: scheme.primary,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w400),
            tabs: const [
              Tab(text: '周易'),
              Tab(text: '六爻'),
              Tab(text: '梅花'),
              Tab(text: '八字'),
              Tab(text: '小六壬'),
              Tab(text: '大六壬'),
              Tab(text: '速查卡'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ZhouYiTab(),
            _LiuYaoTab(),
            _MeiHuaTab(),
            _BaZiTab(),
            _XiaoLiuRenTab(),
            _DaLiuRenTab(),
            _QuickRefTab(),
          ],
        ),
      ),
    );
  }
}

// ═══════════════ 通用组件 ═══════════════

/// 大标题
class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text,
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w600, color: p)),
    );
  }
}

/// 小节标题
class _S extends StatelessWidget {
  final String text;
  const _S(this.text);
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(text,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: t)),
    );
  }
}

/// 正文段落
class _P extends StatelessWidget {
  final String text;
  const _P(this.text);
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).colorScheme.onSurface.withAlpha(210);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: TextStyle(fontSize: 15, height: 1.65, color: t)),
    );
  }
}

/// 落落气泡（可爱俏皮口吻）
class _LuoLuoCard extends StatelessWidget {
  final String text;
  final String mood; // 表情
  const _LuoLuoCard(this.text, {this.mood = '🌸'});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppSurfaces.card(scheme),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary.withAlpha(22),
              shape: BoxShape.circle,
            ),
            child: Text(mood, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('落落说：',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary)),
                const SizedBox(height: 3),
                Text(text,
                    style: TextStyle(
                        fontSize: 15,
                        height: 1.65,
                        color: scheme.onSurface.withAlpha(215))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 提示框（重要/示例）
class _Tip extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  const _Tip(this.text,
      {this.icon = Icons.lightbulb_outline,
      this.color = const Color(0xFFB08A3E)});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: scheme.onSurface.withAlpha(210))),
          ),
        ],
      ),
    );
  }
}

/// 步骤条目
class _Step extends StatelessWidget {
  final int n;
  final String title;
  final String desc;
  const _Step(this.n, this.title, this.desc);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = scheme.primary;
    final t = scheme.onSurface.withAlpha(210);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p, shape: BoxShape.circle),
            child: Text('$n',
                style: TextStyle(
                    color: scheme.onPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: t)),
                const SizedBox(height: 2),
                Text(desc,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: scheme.onSurface.withAlpha(180))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 通用 Tab 容器（可滚动、限宽）
class _ScrollBody extends StatelessWidget {
  final List<Widget> children;
  const _ScrollBody(this.children);
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, c) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        ),
      );
    });
  }
}

/// 表格：两列键值
class _KVTable extends StatelessWidget {
  final Map<String, String> data;
  const _KVTable(this.data);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final b = scheme.outlineVariant;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppSurfaces.card(scheme),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: data.entries.map((e) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: b.withAlpha(80), width: 0.5),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                  width: 96,
                  child: Text(e.key,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface))),
              Expanded(
                  child: Text(e.value,
                      style: TextStyle(
                          fontSize: 15,
                          color: scheme.onSurfaceVariant))),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

/// 五行色卡片（速查用）
class _WxCard extends StatelessWidget {
  final String wx;
  final Color color;
  final String content;
  const _WxCard(this.wx, this.color, this.content);
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(wx,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: color)),
          ]),
          const SizedBox(height: 6),
          Text(content,
              style: TextStyle(
                  fontSize: 15,
                  height: 1.6,
                  color: scheme.onSurface.withAlpha(215))),
        ],
      ),
    );
  }
}

// ═══════════════ 周易 ═══════════════

class _ZhouYiTab extends StatelessWidget {
  const _ZhouYiTab();
  @override
  Widget build(BuildContext context) {
    return _ScrollBody([
      const _LuoLuoCard('欢迎来到周易小课堂呀～落落带你三分钟入门！✨\n咱们先记住一句话：周易就是讲"变化"的学问，阴阳一换、八卦一摆，天地万物的规律就藏在这六十四卦里啦。放轻松，跟着落落慢慢看～', mood: '📜'),
      const _H('📜 周易是什么'),
      const _P('《周易》又称《易经》，是中国最古老的经典之一，被尊为"群经之首、大道之源"。'
          '它以阴阳八卦为基础，通过六十四卦的卦象与卦辞爻辞，阐释天地万物的变化规律，'
          '是中华哲学、文化、数术的总源头。'),
      const _S('历史源流'),
      const _P('• 伏羲氏仰观天文、俯察地理，始画八卦（先天八卦），是为《易经》之源。\n'
          '• 周文王被囚羑里时推演六十四卦，并作卦辞、爻辞，故名《周易》。\n'
          '• 孔子晚年读易，"韦编三绝"，作《十翼》（彖、象、系辞等十篇传文），'
          '使《易》由占筮之书升华为哲学经典。\n'
          '• 后世"象数派"与"义理派"并传，共同构成易学两大传统。'),
      const _S('核心思想'),
      const _P('• 阴阳：万物皆分阴阳，如天地、日月、男女、刚柔。\n'
          '• 变化：易有三义——变易（万事皆变）、简易（大道至简）、不易（规律不变）。\n'
          '• 象数理占：观象、取数、明理、占断四位一体。'),
      const _S('八卦生成示意'),
      const _P('"易有太极，是生两仪，两仪生四象，四象生八卦。"'),
      const _Tip('太极 ☯  →  两仪：☰阳 / ☷阴  →  四象：太阳、少阴、少阳、太阴  →  八卦：乾兑离震巽坎艮坤'),
      const _KVTable({
        '乾 ☰': '天，刚健，父，西北，金',
        '兑 ☱': '泽，喜悦，少女，西，金',
        '离 ☲': '火，光明，中女，南，火',
        '震 ☳': '雷，震动，长男，东，木',
        '巽 ☴': '风，入，长女，东南，木',
        '坎 ☵': '水，险陷，中男，北，水',
        '艮 ☶': '山，静止，少男，东北，土',
        '坤 ☷': '地，柔顺，母，西南，土',
      }),
      const _Tip('记住口诀：乾三连、坤六断、震仰盂、艮覆碗、离中虚、坎中满、兑上缺、巽下断。',
          icon: Icons.memory, color: Color(0xFF2E7D32)),
      // ── 思辨部分：周易对我们有什么意义 ──
      const _H('🤔 为什么学周易？它到底教我们什么'),
      const _P('很多人以为周易就是算卦，其实不然。落落觉得，周易最珍贵的地方，'
          '是它给了我们一套看待世界的"思维框架"——而且这套框架放到今天依然好用。'),
      const _S('1. 变化观：唯一不变的就是变化本身'),
      const _P('"穷则变，变则通，通则久。"周易教我们：没有什么状态是永恒的。'
          '得意时想想"亢龙有悔"，别飘；失意时想想"否极泰来"，别灰心。'
          '放到现代，这不就是"拥抱变化、保持弹性"吗？创业、职场、感情，'
          '哪一样不是起起落落？读懂了"变"，你就拥有了抗挫折的韧性。'),
      const _S('2. 阴阳观：对立统一，不走极端'),
      const _P('周易说"一阴一阳之谓道"——光明背后有阴影，优点背后有缺点，'
          '快慢、刚柔、进退都是相对的。现代心理学讲的"接纳不完美""整合人格"，'
          '和阴阳思维其实是相通的。遇事不必非黑即白，试着"阴阳平衡"，'
          '这就是一种成熟。'),
      const _S('3. 居安思危，与时偕行'),
      const _P('"君子安而不忘危，存而不忘亡。"周易时刻提醒我们：顺境时要为逆境做准备，'
          '做决定要顺应时机。这不就是现代人说的"风险管理""把握趋势"吗？'
          '学易，学的其实是做人的分寸与处世的智慧。'),
      const _H('🧐 周易、玄学、占卜、迷信：落落的立场'),
      const _P('这一点落落要认真地跟你聊聊。周易包含三部分：哲学（义理）、文化（象数）、'
          '数术（占卜应用）。它们层次不同，价值也不同。'),
      const _S('周易 ≠ 迷信'),
      const _P('迷信是"盲目的相信"，而周易恰恰鼓励"理性的思考"。它教你的不是"听天由命"，'
          '而是"知命而不认命"——了解趋势，把握自己能做到的部分。'
          '占卜只是周易的一个工具，就像计算器是数学的工具一样：工具没有好坏，'
          '关键看你怎么用。'),
      const _S('落落的三个原则'),
      const _P('① 把占卜当"思维练习"和"自我对话"，不当"判决书"。\n'
          '② 重大决定（医疗、法律、投资、人生选择）请交给专业与理性，'
          '占卜只能提供参考角度。\n'
          '③ 尊重传统、不迷信玄学：我们学的是古人观察世界的智慧，'
          '而不是把命运拱手交给未知。'),
      const _S('为什么要尊敬周易这样的传统文化？'),
      const _P('因为它是先民几千年的经验与智慧结晶，是理解中国人思维方式的钥匙。'
          '读周易，你会懂得"天行健，君子以自强不息"为什么能成为民族精神的一部分，'
          '也会明白"地势坤，君子以厚德载物"里的格局。'
          '这份遗产值得被认真对待——不是因为它"灵验"，而是因为它"深刻"。'),
      const _H('🌈 落落给你的小建议'),
      const _P('想真正学好周易，落落建议三步走：\n'
          '① 先读"理"：《系辞》《彖传》里的人生哲学，培养思辨；\n'
          '② 再学"象"：认识八卦、六十四卦的卦象与卦辞，培养直觉；\n'
          '③ 后习"术"：了解了原理再碰占卜，才不会被玄学带偏。\n'
          '把周易当成一面镜子，照见自己、理解世界——这才是它最大的价值。'),
      const _Tip('记住落落的话：易学是"观察世界的智慧"，不是"逃避现实的借口"。'
          '带着思辨去学，你会收获比"预测"多得多的东西。',
          icon: Icons.psychology_outlined, color: Color(0xFF6C3FAA)),
    ]);
  }
}

// ═══════════════ 六爻 ═══════════════

class _LiuYaoTab extends StatelessWidget {
  const _LiuYaoTab();
  @override
  Widget build(BuildContext context) {
    return _ScrollBody([
      const _LuoLuoCard('排六爻一点也不难哦！落落手把手教你：\n① 摇卦前先在心里默念你想问的事（比如"我这工作能不能成呀"）\n② 摇六次铜钱，从下往上记，动爻最特殊！\n③ 排出来之后看世应、六亲、空亡，再点开卦象看详解～\n跟着步骤走，包你第一次就排得像模像样！🎉', mood: '🔮'),
      const _H('🪙 六爻占卜教程'),
      const _P('六爻（六爻纳甲）以三枚铜钱摇动成卦，通过"装卦"（安世应、配六亲、纳甲、装六神）'
          '对卦象进行解读。是民间最流行的占卜法之一。'),
      const _S('术数原理'),
      const _P('每摇一次得一个爻，三枚铜钱有四种组合：三个正面为老阳（动爻○）、'
          '三个反面为老阴（动爻×）、两正一反为少阳（—）、一正两反为少阴（--）。'
          '自下而上摇六次，即得本卦六爻。'),
      const _S('🪙 记爻成卦：硬币正反与爻位（手把手）'),
      const _P('用三枚"乾隆通宝"（或其他硬币）摇卦。先分清正反面：'
          '有"乾隆通宝"四个汉字的一面为【字面】（记作 反），'
          '无字、只有满文/花纹的一面为【背面】（记作 正）。'),
      const _KVTable({
        '三个背面（三正）': '老阳 ○（动爻，变阴）',
        '三个字面（三反）': '老阴 ×（动爻，变阳）',
        '两背一字': '少阳 —（静爻）',
        '一背两字': '少阴 --（静爻）',
      }),
      const _Tip('记忆口诀："背面多则阳"——三背老阳（动）、两背少阳、一背少阴、三字老阴（动）。'
          '动爻会变：老阳变阴、老阴变阳，本卦变出变卦。',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
      const _P('摇卦操作：净手静心，心中默念所问之事（越具体越好），'
          '把三枚铜钱合于掌心摇动，掷于桌面，看正反面记录一次结果。'
          '如此共摇六次，从下往上依次记为初爻、二爻、三爻、四爻、五爻、上爻。'
          '（注意：是从下往上排！第一爻在卦的最下面。）'),
      const _S('手动排盘步骤'),
      const _Step(1, '摇卦', '净手端坐，默念所问之事，将三枚铜钱握于掌心摇动后掷出，'
          '记录一次结果。共摇六次，自下而上记为初爻至六爻。'),
      const _Step(2, '记爻成卦', '老阳记○（阳动）、老阴记×（阴动）、少阳记—、少阴记--。'
          '本卦即六爻所成之卦；有动爻则变化为变卦（老阳变阴、老阴变阳）。'),
      const _S('🧰 装卦五步（保姆级）'),
      const _Step(1, '定世应', '按八宫世应口诀定位世爻（代表自己）与应爻（代表对方/所测之事）。'
          '口诀："八卦之首世六当，以下初爻轮上扬；游魂八宫四爻位，归魂八宫三爻详。"'
          '（首卦世在六爻，二卦世在初爻，三卦在二爻…八宫各卦依次）'),
      const _KVTable({
        '乾兑离震巽坎艮坤 八纯卦': '世在上爻（六爻），应在三爻',
        '第二卦（一世）': '世在初爻，应在四爻',
        '第三卦（二世）': '世在二爻，应在五爻',
        '第四卦（三世）': '世在三爻，应在六爻',
        '第五卦（四世）': '世在四爻，应在初爻',
        '第六卦（五世）': '世在五爻，应在二爻',
        '游魂卦': '世在四爻，应在初爻',
        '归魂卦': '世在三爻，应在六爻',
      }),
      const _Step(2, '纳甲（装干支）', '给六个爻配上干支（纳甲）。按八宫各卦内卦/外卦分别纳甲：'
          '乾内卦纳甲子甲寅甲辰、外卦纳壬午壬申壬戌；'
          '兑内丁巳丁卯丁丑、外丁亥丁酉丁未；离内己卯己丑己亥、外己酉己未己巳；'
          '震内庚子庚寅庚辰、外庚午庚申庚戌；'
          '巽内辛丑辛亥辛酉、外辛未辛巳辛卯；'
          '坎内戊寅戊辰戊午、外戊申戊戌戊子；'
          '艮内丙辰丙午丙申、外丙戌丙子丙寅；'
          '坤内乙未乙巳乙卯、外癸丑癸亥癸酉。'),
      const _Tip('纳甲不必死记！排盘时 App 自动纳甲。想手排时记住规律：'
          '阳卦（乾坎艮震）纳阳干，阴卦（坤离兑巽）纳阴干；'
          '每卦内卦三爻配地支从初爻起依次顺推。',
          icon: Icons.memory, color: Color(0xFFB08A3E)),
      const _Step(3, '填五行', '按地支查五行：寅卯=木、巳午=火、申酉=金、亥子=水、辰戌丑未=土。'
          '每个爻的地支确定后，其五行随之确定。'),
      const _KVTable({
        '寅卯': '木', '巳午': '火', '申酉': '金', '亥子': '水', '辰戌丑未': '土',
      }),
      const _Step(4, '配六亲', '以本宫（八纯卦）五行为"我"，看各爻地支五行与我的生克关系：'
          '生我者父母、我生者子孙、克我者官鬼、我克者妻财、同我者兄弟。'
          '（注意：六亲以"宫"五行为基准，不是日干！）'),
      const _KVTable({
        '生我者': '父母（如宫属木、水爻生木）',
        '我生者': '子孙（如宫属木、火爻泄木）',
        '克我者': '官鬼（如宫属木、金爻克木）',
        '我克者': '妻财（如宫属木、土爻受木克）',
        '同我者': '兄弟（如宫属木、木爻比和）',
      }),
      const _Step(5, '配六神（六兽）', '按日柱天干起青龙：甲乙日初爻起青龙，丙丁日起朱雀，'
          '戊日起勾陈，己日起螣蛇，庚辛日起白虎，壬癸日起玄武。'
          '从初爻到上爻依次排列。'),
      const _KVTable({
        '甲乙日': '青龙起（初爻青龙、二爻朱雀…）',
        '丙丁日': '朱雀起',
        '戊日': '勾陈起',
        '己日': '螣蛇起',
        '庚辛日': '白虎起',
        '壬癸日': '玄武起',
      }),
      const _S('🔍 断卦：按问事分类给步骤'),
      const _P('断卦第一步永远是【定用神】：你要问的事对应哪个六亲，它就是你断卦的主线。'
          '用神旺相有气则事易成，休囚无气则事难成；再看动变、生克、空亡。'),
      const _KVTable({
        '问财运/求财': '用神妻财。财爻旺相、不空、不受克 → 得财；财空财破 → 破财。',
        '问事业/官运': '用神官鬼。官爻旺相、临青龙/贵人 → 升迁；官鬼休囚 → 事业不顺。',
        '问婚姻/感情': '用神妻财（男）/官鬼（女）+ 世应相生。世应相合 → 感情和顺。',
        '问考试/文书': '用神父母（文书）。父母旺相 → 考运佳；父母空亡 → 不利。',
        '问子女/平安': '用神子孙。子孙旺相 → 平安健康；子孙受克 → 需注意。',
        '问疾病': '用神官鬼为病、子孙为医药。子孙旺 → 药到病除。',
      }),
      const _S('落落的经验之谈'),
      const _P('① 先看世应：世代表自己，应代表对方/事体，世应相生相合为吉，相克相冲为凶。\\n'
          '② 再看用神：用神是主线，一切判断围绕它展开。\\n'
          '③ 后看动爻：动爻主"变化"，动爻生合用神为吉，克冲用神为凶。\\n'
          '④ 空亡：用神旬空，谋事落空（出空填实后可成）。\\n'
          '⑤ 综合六神：青龙主喜、朱雀主口舌、白虎主凶灾、玄武主暧昧暗昧，辅助判断性质。'),
      const _Tip('新手断卦公式：定用神 → 看旺衰（月令日辰）→ 看动变 → 看生克合冲 → 综合六神。'
          '先别贪多，把用神和旺衰抓准，你已经赢过一半人了。',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
      const _S('纳甲装卦（乾宫）示例'),
      const _P('乾为天：内卦（初二三爻）纳 甲子、甲寅、甲辰；外卦（四五上爻）纳 壬午、壬申、壬戌。'
          '其余各宫依八宫纳甲规律类推。'),
      // ── 神煞 / 纳音 / 月破 / 化进退（本轮新增要素） ──
      const _H('🔖 神煞与纳音怎么看'),
      const _P('App 结果里每爻会标出「纳音」与「神煞」，两者都是辅助取象，'
          '不能单凭它们断吉凶，要与用神旺衰合参。'),
      const _S('神煞（按日辰推算）'),
      const _P('· 天乙贵人：最吉之神，主贵人相助、逢凶化吉，临世应或用神多有扶持。\n'
          '· 文昌：主聪明文采、文书考试顺遂。\n'
          '· 羊刃：主刚烈、血光、刑伤，临动爻须防冲动与刀伤。\n'
          '· 禄神：主衣食俸禄、身体康健，临世爻多主自身有依靠。\n'
          '· 驿马：主变动、出行、迁移，临动爻主奔波调动。\n'
          '· 桃花：主情感人缘，临妻财/官鬼多主男女之事。\n'
          '· 华盖：主孤高、宗教、艺术。\n'
          '· 将星：主统领权柄、担当任事。\n'
          '· 劫煞：主意外夺取、阻难，临动爻防突发变故。\n'
          '· 亡神：主暗昧、遗失、思虑不安。'),
      const _S('纳音'),
      const _P('纳音是把干支组合归入五行（六十甲子纳音，如「甲子」为海中金）。'
          '古籍多以纳音看年命性情；六爻中作参考——例如问财而妻财爻纳音为「金」、'
          '月令为秋，则金旺，可作辅助印证。'),
      const _S('月破与化进/化退'),
      const _P('· 月破：爻支被**月建**冲（子月见午、寅月见申…），静动皆论，'
          '主伤病、离散、事难成；得日辰生扶或他爻来生可解。\n'
          '· 化进神：动爻变出与自身同五行且地支顺进（亥→子、寅→卯、巳→午、'
          '申→酉、丑→辰、辰→未、未→戌、戌→丑），主力量增强、事情推进。\n'
          '· 化退神：反向（子→亥、卯→寅…），主力量衰退、事情退步。'),
      const _Tip('顺序建议：先用神 → 旺衰 → 动变 → 生克合冲，再以神煞、纳音、'
          '月破、化进退补细节。神煞只作「加分项/风险提示」，不要喧宾夺主。',
          icon: Icons.info_outline, color: Color(0xFF1565C0)),

      // ── 六神详解（合并自参考资料） ──
      const _H('🐉 六神详解'),
      ...liuShenList.map((s) {
        final c = Color(int.parse(s.colorHex.replaceFirst('#', '0xFF')));
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.withAlpha(14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(s.name,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: c)),
                  const SizedBox(width: 8),
                  Text('${s.wuXing} · ${s.season}',
                      style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ]),
                const SizedBox(height: 4),
                Text(s.meaning,
                    style: TextStyle(
                        fontSize: 15,
                        height: 1.6,
                        color: Theme.of(context).colorScheme.onSurface)),
              ]),
        );
      }),
    ]);
  }
}

// ═══════════════ 梅花 ═══════════════

class _MeiHuaTab extends StatelessWidget {
  const _MeiHuaTab();
  @override
  Widget build(BuildContext context) {
    return _ScrollBody([
      const _LuoLuoCard('梅花易数是落落最喜欢的玩法啦，因为它超级方便！💮\n随手报几个数字、看一眼时间，甚至听到鸟叫都能起卦，"以数起卦、以象断事"，特别适合生活里的小问题～\n不会也没关系，跟着下面的步骤，三个数字就能起卦！', mood: '🌸'),
      const _H('🌸 梅花易数教程'),
      const _P('梅花易数相传为北宋邵雍（康节）所创。其法"以数起卦、以象断事"，'
          '简便灵活，随时随地可起卦，是初学者最易入门的占卜法。'),
      const _S('术数原理：先天八卦数'),
      const _KVTable({
        '乾': '1', '兑': '2', '离': '3', '震': '4',
        '巽': '5', '坎': '6', '艮': '7', '坤': '8',
      }),
      const _S('时间起卦（最常用）'),
      const _Step(1, '取数', '以农历年月日取数：年（地支序数）、月（1-12）、日（1-30）、'
          '再加上时辰序数（子1丑2…亥12）。'),
      const _Step(2, '定上下卦', '上卦 =（年+月+日）÷ 8 的余数，余0取8（坤）。'
          '下卦 =（年+月+日+时）÷ 8 的余数，余0取8。'),
      const _Step(3, '定动爻', '动爻 =（年+月+日+时）÷ 6 的余数，余0取6（上爻）。'),
      const _Step(4, '体用断事', '不含动爻的卦为体卦（代表自己），动爻所在卦为用卦（代表所问之事）。'
          '体克用吉、用生体吉；体生用泄气、用克体凶；比和（同五行）为吉。'),
      const _Tip('示例：某日午时起卦。上卦（年+月+日）取8，下卦加时辰取数，动爻取6。'
          '结合先天数与万物类象即可断事。', icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
      const _S('体用生克速查'),
      const _KVTable({
        '体克用': '吉，主动，事情利于我',
        '用生体': '吉，得助，事情有进展',
        '体生用': '凶（泄气），付出多收获少',
        '用克体': '凶，受制，事情不利',
        '比和': '吉，同气相求，顺利',
      }),
      // ── 梅花保姆级：数字起卦 + 完整示例 + 断卦 ──
      const _H('🔢 数字起卦（两个数就能起）'),
      const _P('看到两个数（如车牌号、页码、随手报的数），就可以起卦：'),
      const _Step(1, '取两数', '第一个数a、第二个数b（如 3、5）。'),
      const _Step(2, '定上下卦', '上卦 = a ÷ 8 的余数（余0取8=坤）；下卦 = b ÷ 8 的余数。'
          '余数对应先天八卦数：1乾、2兑、3离、4震、5巽、6坎、7艮、8坤。'),
      const _Step(3, '定动爻', '动爻 =（a + b）÷ 6 的余数（余0取6=上爻）。'),
      const _Step(4, '体用断事', '动爻所在卦为用卦（所问之事），另一卦为体卦（自己），'
          '按体用生克断吉凶。'),
      const _Tip('完整例子：数 3、5 起卦——上卦=3÷8余3=离☲，下卦=5÷8余5=巽☴，'
          '得卦"火风鼎"；动爻=（3+5）÷6余2，二爻动。'
          '体卦为巽（木），用卦为离（火），木生火——体生用，泄气之象，'
          '断"此事需付出较多，短期见利但耗神"。',
          icon: Icons.auto_awesome, color: Color(0xFFB08A3E)),
      const _S('🌿 断卦三看（落落版）'),
      const _P('① 看体用生克：先定吉凶大方向（用生体、比和吉；用克体、体生用凶）。\\n'
          '② 看动爻：动爻所在卦代表"变化点"，结合爻辞与卦象看事情走向。\\n'
          '③ 看旺衰：体卦得月令旺相则有力（如体卦属木，春天占事有利）；'
          '体卦休囚则事弱难成。'),
      const _S('💡 梅花实用经验'),
      const _P('① 问事越具体越好："我下月能升职吗"比"我最近怎么样"好断得多。\\n'
          '② 体卦旺相且用生体 → 大胆去做的信号；体卦衰且用克体 → 谨慎。\\n'
          '③ 外应极重要：起卦瞬间看到的颜色、声音、动物，都是"活的象"。\\n'
          '④ 同一件事不要反复起卦，越问越乱——落落建议一事一占，间隔期再问。'),
      const _Tip('梅花入门公式：报数 → 取余定卦 → 定动爻 → 分体用 → 生克断吉凶 → 外应辅助。'
          '练熟这六步，你就能"随手起卦"啦！',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
      // ── 梅花外应补充（合并自参考资料） ──
      const _H('🌸 梅花外应与取象'),
      const _P('梅花易数重"观物取象"：听到、看到、想到的人事物都可为外应。'
          '如见红色主火（离）、见水主坎、见东方主木（震巽）。'
          '断卦时把外应纳入体用，往往能直指要害。'),
      const _Tip('取象口诀：观其象、察其数、辨其色、听其声、感其气。'
          '象数理占融为一体，方为梅花真谛。',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
    ]);
  }
}

// ═══════════════ 八字 ═══════════════

class _BaZiTab extends StatelessWidget {
  const _BaZiTab();
  @override
  Widget build(BuildContext context) {
    return _ScrollBody([
      const _LuoLuoCard('想知道自己的命盘长啥样吗？落落来帮你！🌟\n八字嘛，就是"出生时间+天干地支"的组合，年柱、月柱、日柱、时柱四柱凑齐。填好出生信息点排盘，五行旺衰、十神关系全都有～\n先看日主（日柱天干）是什么，再看它旺不旺，这是入门第一步哦！', mood: '🐣'),
      const _H('📜 八字命理教程'),
      const _P('八字（四柱）以人出生的年、月、日、时四柱干支推算命运。'
          '日柱天干为"日主"（代表自己），是论命的核心。'),
      const _S('术数原理'),
      const _P('十天干：甲乙丙丁戊己庚辛壬癸；十二地支：子丑寅卯辰巳午未申酉戌亥。'
          '干支相配六十甲子循环。年柱看祖上与外界，月柱看父母兄弟，日柱看自身与配偶，时柱看子女与晚年。'),
      const _S('手动排盘步骤'),
      const _Step(1, '排四柱', '年柱以立春为界；月柱以节气（十二节）分月；日柱查万年历；'
          '时柱由日干按"五鼠遁"定天干。'),
      const _Step(2, '定十神', '以日主为基准：生我者印、我生者食伤、克我者官杀、我克者财、同我者比劫。'
          '阴阳相同为偏（偏印、伤官、七杀、偏财、劫财），不同为正。'),
      const _Step(3, '看旺衰喜忌', '看日主在月令的旺衰（得令、得地、得势），五行缺旺补衰，'
          '定出喜用神与忌神。'),
      const _Step(4, '大运流年', '大运十年一运，从起运岁数起顺逆排；流年逐年更替，'
          '结合大运与日主生克判断吉凶。'),
      const _S('十天干五行'),
      const _KVTable({
        '甲乙': '木', '丙丁': '火', '戊己': '土',
        '庚辛': '金', '壬癸': '水',
      }),
      const _S('五行相生相克'),
      const _P('相生：木→火→土→金→水→木（循环相生）。\n'
          '相克：木→土→水→火→金→木（循环相克）。'),
      // ── 八字基础补充（合并自参考资料） ──
      const _H('📖 八字基础'),
      const _P('• 年柱以立春为界，月柱以十二节气分月，日柱查万年历，时柱由日干按五鼠遁定。\n'
          '• 看旺衰：日主得令（月令同气）、得地（地支通根）、得势（同党多）则旺，反之弱。\n'
          '• 十神以日干为基准，阴阳同为正神、异为偏神，是论命的重要框架。'),
      const _S('十二地支五行'),
      const _KVTable({
        '子亥': '水', '寅卯': '木', '巳午': '火',
        '申酉': '金', '辰戌丑未': '土',
      }),
      const _S('十神生克'),
      const _P('印生身（比劫），比劫生食伤，食伤生财，财生官杀，官杀克身；'
          '同者相帮，异者相耗。顺逆流转，环环相扣。'),
      // ── 八字保姆级：旺衰实操 + 断命思路 + 经验 ──
      const _H('🔍 保姆级：三步判断日主旺衰'),
      const _Step(1, '看月令（最重）', '日主五行与月支五行相同或相生 → 得令（旺）。'
          '例：日主甲木生在寅月（寅属木）→ 得令；生在申月（金克木）→ 失令。'),
      const _Step(2, '看地支通根', '日主在四柱地支中见到自己的本气五行 → 有根（得地）。'
          '例：甲木日主，地支见寅、卯、辰（木余气）→ 有根。'),
      const _Step(3, '看天干帮扶', '四柱天干出现与日主同五行（比劫）或生日主（印）的干 → 得势。'
          '例：甲木日主，天干见甲、乙（比劫）或壬、癸（印）→ 有助。'),
      const _P('综合判断：得令+有根+得势 → 身旺（自己能担财官）；'
          '三者皆无 → 身弱（需印比帮扶）。身旺喜克泄耗（财官食伤），'
          '身弱喜生扶（印星比劫）——这就是"喜用神"的来由。'),
      const _H('🧭 保姆级：断命四步走'),
      const _Step(1, '定日主强弱', '用上面三步判断身旺身弱，确定喜用神。'),
      const _Step(2, '看十神分布', '数一数四柱里财官印比食各占几个：财多 → 重物质；'
          '官多 → 重责任；印多 → 重学习；食伤多 → 重表达与才华。'),
      const _Step(3, '看五行流通', '四柱五行齐全、生克有情 → 命局流通，人生顺遂；'
          '五行偏枯 → 某方面突出但易有短板。'),
      const _Step(4, '看大运走势', '结合当前大运五行：走喜用神运 → 顺遂；'
          '走忌神运 → 需谨慎（如身弱走财官运，反而压力大）。'),
      const _S('💡 八字实用经验（落落版）'),
      const _P('① 初学先抓"日主+月令"：日主是什么、旺不旺，是命局的主干。\\n'
          '② 十神看"重心"：哪类十神多，命主就偏重哪方面（如财旺者重视实际收益）。\\n'
          '③ 别迷信"缺什么补什么"：五行不全不代表不好，流通有情才是关键。\\n'
          '④ 八字是"参考地图"不是"宿命判决"：了解自己的禀赋与趋势，'
          '是为了更好地做选择，而不是躺平认命。'),
      const _Tip('断命公式：定旺衰 → 找喜用 → 看十神分布 → 看五行流通 → 结合大运流年。'
          '先练熟旺衰判断，你已经超过大部分入门者啦。',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
    ]);
  }
}

// ═══════════════ 小六壬 ═══════════════

class _XiaoLiuRenTab extends StatelessWidget {
  const _XiaoLiuRenTab();
  @override
  Widget build(BuildContext context) {
    return _ScrollBody([
      const _LuoLuoCard('小六壬是落落超爱的小巧占法！🖐️ 六个掌诀六个位置，'
          '报个月日时就能断事，出门在外随手可用。跟落落把六掌诀记牢，'
          '你就是行走的"小神算"啦～', mood: '🖐️'),
      const _H('🖐️ 小六壬教程'),
      const _P('小六壬也叫"六掌诀"，仅用左手六个指节位置，配月、日、时起课，'
          '快速断吉凶。简单易学、随时随地可用，是民间流传极广的小占法。'),
      const _S('六掌诀位置（左手）'),
      const _KVTable({
        '大安': '食指根部，吉，主安定平稳',
        '留连': '食指指尖，凶，主拖延纠缠',
        '速喜': '中指指尖，吉，主喜事速至',
        '赤口': '无名指指尖，凶，主口舌是非',
        '小吉': '无名指根部，吉，主小吉顺遂',
        '空亡': '中指根部，凶，主谋事落空',
      }),
      const _Tip('记忆：大安→留连→速喜→赤口→小吉→空亡，绕指节一圈'
          '（食指根→食指尖→中指尖→无名指尖→无名指根→中指根）。',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
      const _S('起课方法（月日时起课）'),
      const _P('① 定月份：从"大安"起正月，顺数至所求之月（一月大安、二月留连…）\n'
          '② 定日期：从月份落位起，顺数至所求之日（初一、初二…）\n'
          '③ 定时辰：从日期落位起，顺数至所求之时辰（子丑寅卯…）\n'
          '最终落位即断卦结果。'),
      const _Tip('例子：正月十五辰时占事——正月从大安起，落大安(0)；'
          '十五日从大安顺数15步，落小吉；辰时从落位顺数5步，得结果。'
          '（App 里选日期时辰会自动算好，不必手数）',
          icon: Icons.auto_awesome, color: Color(0xFFB08A3E)),
      const _S('六掌诀五行·方位·应期'),
      _KVTable({
        for (final p in xiaoliurenPalmDetails)
          '${p.name}（${p.wuxing}·${p.direction}）':
              '${p.goodBad}｜${p.yingQi}',
      }),
      const _S('数字起课（三数起课）'),
      const _P('不方便看月日时时，可默想三个数字（也可用当时看到的任意三数）：\n'
          '① 第一个数从大安顺数（数 1 即大安）；\n'
          '② 第二个数从上一步落位顺数；\n'
          '③ 第三个数再顺数，落位即结果。\n'
          'App「数字起课」会自动取数并落位，适合临事即占。'),
      const _S('组合断法（进阶）'),
      const _P('① 月/日落位看起因与环境，末位（终）看结果：如「日落小吉、终落留连」'
          '＝事本顺遂但拖延反复。\n'
          '② 同一事不宜反复起课；起课时心念专一，问事要具体（谁、何事、何时）。\n'
          '③ 吉凶是三吉三凶的定性，具体吉凶程度还要看所问何事：'
          '问失物、问行人重方位与应期；问求财、问官讼重吉凶与建议。'),
      const _Tip('小六壬以**农历**月日起课（App 已自动换算）。'
          '六掌诀是"定调"，不是细节盘；重大决定仍请理性判断。',
          icon: Icons.info_outline, color: Color(0xFF1565C0)),
      const _S('断卦要诀'),
      const _P('大安：诸事安定，宜守成，出行顺利。\n'
          '留连：事有拖延，急事难成，宜等待。\n'
          '速喜：喜事临近，求财求事皆速成，宜主动。\n'
          '赤口：口舌是非，官非防小人，宜谨慎。\n'
          '小吉：诸事小吉，谋事有成，宜把握。\n'
          '空亡：谋事落空，劳而无功，宜止损。'),
      const _Tip('小六壬吉凶分明（三吉三凶），上手极快。'
          '多用于日常小事参考，重大决策还是要理性判断哦。',
          icon: Icons.psychology_outlined, color: Color(0xFF6C3FAA)),
      // ── 小六壬保姆级：完整例子 + 其他起课 + 经验 ──
      const _H('✍️ 保姆级：完整起课例子（手把手）'),
      const _P('假设今天农历三月十五，辰时（早7-9点）占"下午的面试能成吗"：'),
      const _Step(1, '定月份', '从大安(0)起正月，顺数到三月：大安→留连→速喜，三月落【速喜】(2)。'),
      const _Step(2, '定日期', '从速喜(2)起初一，顺数到十五日：速喜(2)→赤口(3)→小吉(4)→空亡(5)→'
          '大安(0)→留连(1)→速喜(2)→赤口(3)→小吉(4)→空亡(5)→大安(0)→留连(1)→速喜(2)→赤口(3)→小吉(4)，'
          '十五日落【小吉】(4)。'),
      const _Step(3, '定时辰', '从小吉(4)起子时，顺数到辰时（第5个时辰）：小吉(4)→空亡(5)→大安(0)→'
          '留连(1)→速喜(2)，辰时落【速喜】(2)。'),
      const _Step(4, '断结果', '最终得【速喜】：主喜事临近、快速达成——面试有机会！'
          '再结合速喜属火、主文书口才，落落建议：准备充分、主动表达。'),
      const _S('其他起课方式'),
      const _P('• 数字起课：报三个数（如 3、5、7），第一个数从大安起定落位，'
          '第二个数从落位起，第三个数从落位起，最终落位即结果。\\n'
          '• 随机起课：心中默念所问之事，心里蹦出三个数或看时间数字起课，'
          '重在"当下之心念"。'),
      const _S('💡 小六壬经验（落落版）'),
      const _P('① 一事一占：同一问题反复占，心念会乱，结果反而不准。\\n'
          '② 吉卦不骄、凶卦不馁：大安速喜小吉主顺，留连赤口空亡主阻，'
          '但事在人为，凶卦提醒你"谨慎准备"。\\n'
          '③ 结合时辰看轻重：子午卯酉四正时辰起课更"正"，仅供参考。\\n'
          '④ 小六壬适合快问快答，重大决策请结合六爻/八字等综合判断。'),
      const _Tip('手数太麻烦？App 里选好日期时辰直接排盘，'
          '断语和象义都帮你列好了，专心看结果就行～',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),
    ]);
  }
}

// ═══════════════ 大六壬 ═══════════════

class _DaLiuRenTab extends StatelessWidget {
  const _DaLiuRenTab();

  @override
  Widget build(BuildContext context) {
    return _ScrollBody([
      const _LuoLuoCard('大六壬是"三式"之一，被誉为最高深的占法之一！🏛️ '
          '别怕，落落带你按"月将 → 天地盘 → 四课 → 三传 → 天将"五步走，'
          '懂了骨架，剩下的就是查资料填血肉啦。', mood: '🏛️'),
      const _H('🏛️ 大六壬教程（对齐 App 实际算法）'),
      const _P('大六壬与奇门遁甲、太乙神数并称"三式"，以月将加时起天地盘，'
          '经四课、三传推演事物发展。下面每一步都和 App 排盘页的分区一一对应。'),

      // ── 步骤 1：月将 ──
      const _Step(1, '定月将（按中气换将）',
          '月将随**中气**更换：雨水后登明(亥)、春分后河魁(戌)、谷雨后从魁(酉)、'
          '小满后传送(申)、夏至后小吉(未)、大暑后胜光(午)、处暑后太乙(巳)、'
          '秋分后天罡(辰)、霜降后太冲(卯)、小雪后功曹(寅)、冬至后大吉(丑)、'
          '大寒后神后(子)。\n'
          '⚠️ 注意：月建（月支）随「节」换，月将随「中气」换，两者相差约半个月；'
          'App 取起课日最近一个中气，不必自己算。'),
      // ── 步骤 2：天地盘 ──
      const _Step(2, '月将加时 → 天地盘',
          '地盘固定十二支（子在北、午在南）。把月将支放到**时支**所在的位置，'
          '其余十一支顺次排列，即得天盘。\n'
          'App 的「天地盘」十筕盘：每格外圈是「天将 / 天盘 / 地盘」，'
          '中央两格分别是日干支与时支，时支宫会高亮。'),
      // ── 步骤 3：四课 ──
      const _Step(3, '立四课（十干寄宫）',
          '先用十干寄宫把日干落地：甲寅、乙辰、丙戊巳、丁己未、庚申、辛戌、壬亥、癸丑。\n'
          '· 一课·日阳神：寄宫为下神，取其上神\n'
          '· 二课·日阴神：以**一课上神**为下神，再取其上神\n'
          '· 三课·辰阳神：日支为下神，取其上神\n'
          '· 四课·辰阴神：以**三课上神**为下神，再取其上神\n'
          '然后看每课「下神克上神＝贼」「上神克下神＝克」，这是取三传的依据。'),
      // ── 步骤 4：三传 ──
      const _Step(4, '推三传（九宗门）',
          '按固定顺序取用：\n'
          '① 贼克法：有「贼」（下克上）先取贼，无贼取「克」（上克下）\n'
          '② 比用法：贼/克不止一课，取上神与日干阴阳相同者\n'
          '③ 涉害法：仍多课，取涉害深（受克多）者\n'
          '④ 遥克法：无贼无克，取上神与日干遥相克者\n'
          '⑤ 昴星法：无克无遥，阳日取酉上神、阴日取卯上神\n'
          '⑥ 别责 / ⑦ 八专：四课不全时的取法\n'
          '⑧ 伏吟：天地盘重合（月将临本位）\n'
          '⑨ 返吟：天地盘全冲\n'
          '常规传法：中传取初传的地盘上神，末传再取中传的地盘上神；'
          '特殊课体见参考页「大六壬 → 九宗门课体」。\n'
          '（App 会直接标出「取传：X法」并附一句说明，照着读就能复盘）'),
      // ── 步骤 5：天将 ──
      const _Step(5, '配十二天将（贵人昼夜与顺逆）',
          '贵人按日干取：甲戊庚牛羊、乙己鼠猴乡、丙丁猪鸡位、壬癸兔蛇藏、六辛逢马虎；'
          '**卯至申为昼**用阳贵，**酉至寅为夜**用阴贵。\n'
          '贵人临地盘阳位（子丑寅卯辰巳）则天将**顺布**，临阴位（午未申酉戌亥）则**逆布**。\n'
          '十二天将顺序：贵人 → 螣蛇 → 朱雀 → 六合 → 勾陈 → 青龙 → 天空 → 白虎 → 太常 → 玄武 → 太阴 → 天后。'),
      // ── 步骤 6：辅助要素 ──
      const _Step(6, '读辅助要素：遁干 / 旬空 / 神煞',
          '· 遁干（旬遁）：按当日所在旬，旬首起甲配给本旬十个地支；三传所带的遁干'
          '（如「申(甲)」）用于看事情的显隐。\n'
          '· 旬空：本旬未配到的两支，力量虚浮，事多落空或延迟。\n'
          '· 神煞：驿马主变动、桃花主情缘、华盖主孤高、天乙贵人/月德为辅佐吉神。'),
      const _Tip('新手上手顺序：月将 → 天地盘 → 四课 → 三传 → 天将 → 辅助要素。'
          'App 排盘页把六步都排成区块，还有「事态推演」与「断课提示」，'
          '照着从一看到五就能把一课读完。',
          icon: Icons.tips_and_updates_outlined, color: Color(0xFF2E7D32)),

      // ── 课体速查（来自参考数据，单一来源）──
      const _S('九宗门课体速查'),
      _KVTable({
        for (final k in daliurenKeTiDetails) k.name: '${k.goodBad}｜${k.rule}',
      }),
      const _S('十二天将吉凶速记'),
      _KVTable({
        for (final g in daliurenGeneralDetails)
          '${g.name}（${g.wuxing}）': '${g.goodBad}｜${g.xiang}',
      }),

      // ── 断课思路 ──
      const _S('断课思路（落落版）'),
      const _P('① 看课体：元首主分明、重审需详审、涉害多纠葛、伏吟主滞留、返吟主反复。\n'
          '② 看三传：初传起因、中传过程、末传归宿；三传相生递进为顺、相克为阻。\n'
          '③ 看天将：三传所临天将的吉凶性质（青龙贵人吉、白虎玄武凶）。\n'
          '④ 看用神与类神：问财看妻财、问官看官鬼、问婚看六合天后——类神上三传则事已发动。\n'
          '⑤ 看辅助：旬空则力虚、驿马则主变动、末传得吉将多主结局向好。'),
      const _Tip('同一课不同人问，结论会因「问事类型 + 年命」而不同——'
          'App 的实例仅供参考，熟练后要结合自己的用神体系判断。',
          icon: Icons.info_outline, color: Color(0xFF1565C0)),
    ]);
  }
}

// ═══════════════ 速查卡 ═══════════════

class _QuickRefTab extends StatelessWidget {
  const _QuickRefTab();
  @override
  Widget build(BuildContext context) {
    const wxColors = {
      '木': Color(0xFF2E7D32),
      '火': Color(0xFFD32F2F),
      '土': Color(0xFFEF6C00),
      '金': Color(0xFFF9A825),
      '水': Color(0xFF1565C0),
    };
    return _ScrollBody([
      const _LuoLuoCard('速查卡是落落的小宝库！🧮\n天干地支的五行、六亲、纳甲装卦……排盘时突然忘了哪个，来这里一翻就有，比翻书快多啦！建议收藏慢慢看～', mood: '🗂️'),
      const _H('⚡ 五行速查卡'),
      _WxCard('木', wxColors['木']!, '天干：甲乙；地支：寅卯；方位：东；季节：春。'
          '性情：仁、直、生长。旺相时曲直向上，休囚则弯曲。'),
      _WxCard('火', wxColors['火']!, '天干：丙丁；地支：巳午；方位：南；季节：夏。'
          '性情：礼、明、热烈。旺相时炎上明亮，休囚则灰暗。'),
      _WxCard('土', wxColors['土']!, '天干：戊己；地支：辰戌丑未；方位：中；季节：四季末。'
          '性情：信、厚、承载。旺相时生育万物，休囚则板滞。'),
      _WxCard('金', wxColors['金']!, '天干：庚辛；地支：申酉；方位：西；季节：秋。'
          '性情：义、刚、果断。旺相时肃杀锋利，休囚则脆折。'),
      _WxCard('水', wxColors['水']!, '天干：壬癸；地支：亥子；方位：北；季节：冬。'
          '性情：智、润下、流动。旺相时滋润万物，休囚则泛滥。'),
      const _H('📇 十二地支速查'),
      const _KVTable({
        '子': '水，23-01时，鼠，北方',
        '丑': '土，01-03时，牛，东北',
        '寅': '木，03-05时，虎，东北',
        '卯': '木，05-07时，兔，东方',
        '辰': '土，07-09时，龙，东南',
        '巳': '火，09-11时，蛇，东南',
        '午': '火，11-13时，马，南方',
        '未': '土，13-15时，羊，西南',
        '申': '金，15-17时，猴，西南',
        '酉': '金，17-19时，鸡，西方',
        '戌': '土，19-21时，狗，西北',
        '亥': '水，21-23时，猪，西北',
      }),
      const _H('🔗 六亲速查（以日干为基准）'),
      const _KVTable({
        '生我（印）': '正印 / 偏印',
        '我生（食伤）': '食神 / 伤官',
        '克我（官杀）': '正官 / 七杀',
        '我克（财）': '正财 / 偏财',
        '同我（比劫）': '比肩 / 劫财',
      }),
      const _H('🧮 纳甲装卦（八宫首卦）'),
      const _KVTable({
        '乾宫': '内甲子甲寅甲辰 / 外壬午壬申壬戌',
        '兑宫': '内丁巳丁卯丁丑 / 外丁亥丁酉丁未',
        '离宫': '内己卯己丑己亥 / 外己酉己未己巳',
        '震宫': '内庚子庚寅庚辰 / 外庚午庚申庚戌',
        '巽宫': '内辛丑辛亥辛酉 / 外辛未辛巳辛卯',
        '坎宫': '内戊寅戊辰戊午 / 外戊申戊戌戊子',
        '艮宫': '内丙辰丙午丙申 / 外丙戌丙子丙寅',
        '坤宫': '内乙未乙巳乙卯 / 外癸丑癸亥癸酉',
      }),
      const _Tip('小卡片速查：看天干地支的五行、排六亲、纳甲装卦，一键即得。',
          icon: Icons.auto_awesome, color: Color(0xFFB08A3E)),
      // ── 纳音速查（合并自参考资料） ──
      const _H('🎵 六十甲子纳音速查'),
      const _P('纳音以六十甲子每两柱一组，共 30 组。前 12 组：'),
      const _KVTable({
        '甲子乙丑': '海中金', '丙寅丁卯': '炉中火', '戊辰己巳': '大林木',
        '庚午辛未': '路旁土', '壬申癸酉': '剑锋金', '甲戌乙亥': '山头火',
        '丙子丁丑': '涧下水', '戊寅己卯': '城头土', '庚辰辛巳': '白蜡金',
        '壬午癸未': '杨柳木', '甲申乙酉': '泉中水', '丙戌丁亥': '屋上土',
      }),
      const _Tip('完整 30 组纳音与命理解读详见"参考资料 → 纳音"页。',
          icon: Icons.menu_book_outlined, color: Color(0xFF1565C0)),
      // ── 八卦象意（合并自参考资料） ──
      const _H('🌿 八卦象意简表'),
      const _KVTable({
        '乾 ☰': '天·刚健，父，西北，金，君/大人/马',
        '兑 ☱': '泽·喜悦，少女，西，金，口舌/巫/羊',
        '离 ☲': '火·光明，中女，南，火，目/文/雉',
        '震 ☳': '雷·震动，长男，东，木，足/龙/稼',
        '巽 ☴': '风·入，长女，东南，木，股/鸡/草木',
        '坎 ☵': '水·险陷，中男，北，水，耳/猪/轮',
        '艮 ☶': '山·静止，少男，东北，土，手/狗/路',
        '坤 ☷': '地·柔顺，母，西南，土，腹/牛/布',
      }),
      // ── 神煞速查（合并自参考资料） ──
      const _H('✨ 常用神煞速查'),
      const _KVTable({
        '天乙贵人': '吉，遇难有贵人相助（甲戊庚牛羊…）',
        '文昌贵人': '吉，利学业文采（甲巳乙午…）',
        '桃花': '情缘人缘（申子辰见酉…）',
        '驿马': '动迁出行（申子辰马在寅…）',
        '华盖': '艺术孤高（寅午戌见戌…）',
        '羊刃': '刚烈强势，宜慎',
        '空亡': '旬空，谋事落虚',
      }),
      const _Tip('完整神煞象义详见"参考资料 → 神煞"页。',
          icon: Icons.menu_book_outlined, color: Color(0xFF6C3FAA)),
    ]);
  }
}
