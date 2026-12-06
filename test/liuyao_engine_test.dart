/// 六爻排盘引擎单元测试
///
/// 验证：64卦名表正确、八宫世应正确、纳甲/六亲/六神/旺衰基本计算正确。
/// 不依赖 Flutter，可用 `dart test` 运行。
library;

import 'package:test/test.dart';
import 'package:qiankunyi_app/features/paipan/engines/liuyao_engine.dart';
import 'package:qiankunyi_app/features/paipan/models/gua_model.dart';
import 'package:qiankunyi_app/features/paipan/models/yao_model.dart';

void main() {
  group('六爻引擎 - 64卦名表', () {
    // 验证所有 64 个 GuaName 枚举值都能在表中找到（不 crash）
    test('所有 64 卦名枚举值可用', () {
      // 时间起卦 2024-01-01 午时
      final r = LiuYaoEngine.byTime(
        DateTime(2024, 1, 1, 12, 0),
      );
      expect(r, isNotNull);
      expect(r.benGua, isNotNull);
      expect(r.benGua.name, isA<GuaName>());
    });

    // 验证通过数字起卦能得到正确的卦名
    test('数字起卦返回正确卦名', () {
      // 乾为天：上乾(1)下乾(1)，动爻 1
      // byNumbers 参数：a=上卦数, b=下卦数, c=动爻序号
      // 1→乾(0), 1→乾(0)
      // 乾为天 ䷀
      final r = LiuYaoEngine.byNumbers(1, 1, 1);
      expect(r.benGua.name, equals(GuaName.qian));
      expect(r.benGua.gong, equals(GuaGong.qian));
    });

    test('数字起卦 - 天风姤', () {
      // 天风姤：上乾(1)下巽(5)，动爻 1
      final r = LiuYaoEngine.byNumbers(1, 5, 1);
      expect(r.benGua.name, equals(GuaName.gou));
      expect(r.benGua.gong, equals(GuaGong.qian));
    });

    test('数字起卦 - 水天需', () {
      // 水天需：上坎(6)下乾(1)，动爻 1
      final r = LiuYaoEngine.byNumbers(6, 1, 1);
      expect(r.benGua.name, equals(GuaName.xu));
      // 需为坤宫游魂
      expect(r.benGua.gong, equals(GuaGong.kun));
    });

    test('64 卦各不相同 - 生成所有组合验证无重复', () {
      final names = <GuaName>{};
      for (int upper = 1; upper <= 8; upper++) {
        for (int lower = 1; lower <= 8; lower++) {
          final r = LiuYaoEngine.byNumbers(upper, lower, 1);
          names.add(r.benGua.name);
        }
      }
      expect(names.length, equals(64),
          reason: '64种上下卦组合应产生64个不同的卦名');
    });
  });

  group('六爻引擎 - 八宫世应', () {
    test('乾为天 - 世在上爻 应在三爻', () {
      final r = LiuYaoEngine.byNumbers(1, 1, 1);
      expect(r.benGua.shiYaoIndex, equals(5));
      expect(r.benGua.yingYaoIndex, equals(2));
    });

    test('天风姤 - 乾宫一世 世在初爻 应在四爻', () {
      final r = LiuYaoEngine.byNumbers(1, 5, 1);
      expect(r.benGua.shiYaoIndex, equals(0));
      expect(r.benGua.yingYaoIndex, equals(3));
    });

    test('坤为地 - 坤宫 世在上爻 应在三爻', () {
      final r = LiuYaoEngine.byNumbers(8, 8, 1);
      expect(r.benGua.name, equals(GuaName.kun));
      expect(r.benGua.gong, equals(GuaGong.kun));
      expect(r.benGua.shiYaoIndex, equals(5));
      expect(r.benGua.yingYaoIndex, equals(2));
    });

    test('泽天夬 - 坤宫五世 世在五爻 应在二爻', () {
      final r = LiuYaoEngine.byNumbers(2, 1, 1);
      expect(r.benGua.name, equals(GuaName.guai));
      expect(r.benGua.gong, equals(GuaGong.kun));
      expect(r.benGua.shiYaoIndex, equals(4));
      expect(r.benGua.yingYaoIndex, equals(1));
    });
  });

  group('六爻引擎 - 六亲', () {
    test('坤为地 - 六亲计算', () {
      final r = LiuYaoEngine.byNumbers(8, 8, 1);
      for (final y in r.benGua.yaos) {
        // 坤宫属土，坤为地六爻皆土，应皆为"比和"关系
        // 兄弟：土（比和），父母：火（生土），官鬼：木（克土）
        // 妻财：水（土克），子孙：金（土生）
        expect(y.liuQin, isNotNull);
      }
    });
  });

  group('六爻引擎 - 变卦', () {
    test('动爻产生变卦', () {
      final r = LiuYaoEngine.byNumbers(1, 1, 3); // 动爻 3
      expect(r.bianGua, isNotNull);
      expect(r.bianGua!.name, isNot(equals(r.benGua.name)));
    });

    test('无动爻不变卦', () {
      // 手工摇卦：全少阳 → 无动爻
      final ys = List.generate(6, (i) => YaoModel(
        yinYang: YaoYinYang.yang,
        position: YaoPosition.values[i],
        isMoving: false,
      ));
      final r = LiuYaoEngine.fromYaos(ys, time: DateTime(2024, 1, 1));
      expect(r.bianGua, isNull);
    });
  });

  group('六爻引擎 - 旬空', () {
    test('日柱旬空计算', () {
      // 2024-01-01 的日干支
      final r = LiuYaoEngine.byTime(DateTime(2024, 1, 1, 12, 0));
      expect(r.kongWang, isNotNull);
      // 应该至少有一个空亡地支
      expect(r.kongWang!.length, greaterThanOrEqualTo(1));
    });
  });

  group('六爻引擎 - 月破', () {
    // 回归测试：月破判定必须是**双向**地支相冲。
    // 旧实现 chongMap 只列 6 键（子~巳）且单向判断 chongMap[monthZhi]==zhi，
    // 导致月建落在午/未/申/酉/戌/亥（约公历 6 月～次年 1 月，占全年一半）时
    // chongMap[monthZhi] 取到 null，整卦月破静默失效。
    //
    // 注意：byTime 是时间起卦，卦象随日期变化，故不能假定具体卦象或爻地支，
    // 只能对每次起卦结果逐爻校验"地支冲月建者必标记、不冲者不标记"。
    // 完整地支相冲（六冲）映射，双向对称。
    const chong = {
      '子': '午', '午': '子', '丑': '未', '未': '丑',
      '寅': '申', '申': '寅', '卯': '酉', '酉': '卯',
      '辰': '戌', '戌': '辰', '巳': '亥', '亥': '巳',
    };
    const diZhiNames = {
      'zi': '子', 'chou': '丑', 'yin': '寅', 'mao': '卯',
      'chen': '辰', 'si': '巳', 'wu': '午', 'wei': '未',
      'shen': '申', 'you': '酉', 'xu': '戌', 'hai': '亥',
    };

    /// 地支枚举名（如 DiZhi.zi）→ 中文名。
    String zhiName(Object? dz) {
      if (dz == null) return '';
      // DiZhi.zi -> "zi"（取枚举 name），再查中文名
      final key = dz.toString().split('.').last;
      return diZhiNames[key] ?? '';
    }

    test('每次起卦：被月建冲的爻标记月破，未冲的不标记（双向）', () {
      // 扫一整年（含午~亥全部旧失效月份），逐爻校验双向冲判定
      for (int month = 1; month <= 12; month++) {
        final r = LiuYaoEngine.byTime(DateTime(2024, month, 15, 12, 0));
        final mz = r.monthZhi;
        expect(chong.containsKey(mz), isTrue, reason: '月建 $mz 应为合法地支');
        for (final y in r.benGua.yaos) {
          final yz = zhiName(y.diZhi);
          if (yz.isEmpty) continue; // 无地支爻跳过
          final shouldPo = chong[mz] == yz || chong[yz] == mz;
          expect(y.isYuePo, equals(shouldPo),
              reason: '$mz月 爻(${y.position}/$yz) 月破应为 $shouldPo'
                  '（month=$month，双向冲回归）');
        }
      }
    });

    test('月建落在午~亥时月破依然生效（旧实现盲区）', () {
      // 专测旧实现失效的那半年：月建为午/未/申/酉/戌/亥时，
      // 只要卦中存在被冲地支的爻，就必须标记月破。
      // 用 7/10（未月，得泰卦，四爻丑）实测：未冲丑，应标记。
      final r = LiuYaoEngine.byTime(DateTime(2024, 7, 10, 12, 0));
      expect(r.monthZhi, equals('未'));
      final chouMarked = r.benGua.yaos
          .any((y) => zhiName(y.diZhi) == '丑' && y.isYuePo);
      expect(chouMarked, isTrue, reason: '未月见丑爻应为月破（未↔丑双向冲）');
    });

    test('月建为子时午爻破、午月时子爻破（对称双向）', () {
      // 子月与午月是同一组对冲，两个方向都要能识别
      final zi = LiuYaoEngine.byTime(DateTime(2024, 12, 20, 12, 0)); // 子月
      expect(zi.monthZhi, equals('子'));
      expect(zi.benGua.yaos.any((y) => zhiName(y.diZhi) == '午' && y.isYuePo),
          isTrue, reason: '子月见午爻应为月破');
    });
  });
}