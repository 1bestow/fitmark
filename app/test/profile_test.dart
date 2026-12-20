import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/services/store.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/core/plan.dart' as pe;
import 'package:fitmark_app/core/profile.dart';
import 'package:fitmark_app/core/tcard.dart';

void main() {
  late Directory tmp;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('fitmark_card_test');
    Store.rootOverride = tmp.path;
  });
  tearDown(() {
    Store.rootOverride = null;
    try { tmp.deleteSync(recursive: true); } catch (_) {}
  });

  test('内置训练卡都能通过 Schema 校验且 id 唯一', () {
    final ids = <String>{};
    for (final c in builtinTrainingCards) {
      final back = TrainingCard.fromJson(c.toJson());
      expect(back.id, c.id);
      expect(back.rotation, c.rotation);
      expect(ids.add(c.id), isTrue);
    }
  });

  test('导入校验：未知字段 / 缺必填 / 非法部位 / 全身混用 都拒绝', () {
    Map<String, dynamic> base() => {
          'id': 'my-card',
          'name': '我的卡',
          'version': '1.0',
          'goal': 'strength',
          'rotation': ['legs', 'chest'],
        };
    expect(
      () => TrainingCard.fromJson({...base(), 'hack': true}),
      throwsA(isA<FormatException>().having((e) => e.message, 'msg', contains('未知字段'))),
    );
    expect(() => TrainingCard.fromJson({...base()}..remove('goal')), throwsFormatException);
    expect(() => TrainingCard.fromJson({...base(), 'rotation': ['abs']}), throwsFormatException);
    expect(() => TrainingCard.fromJson({...base(), 'rotation': ['full', 'legs']}), throwsFormatException);
    expect(() => TrainingCard.fromJson({...base(), 'id': 'X Y'}), throwsFormatException);
    // 合法导入
    final ok = TrainingCard.fromJson({...base(), 'frequency': {'min': 2, 'max': 4}});
    expect(ok.id, 'my-card');
    expect(ok.freqMin, 2);
    expect(ok.source, 'imported');
  });

  test('导入失败给出可读消息；成功后可设为当前并持久化到状态', () {
    final a = AppState();
    final err = a.importCard('{"id":"xx","name":"缺字段","version":"1","goal":"power"}');
    expect(err, isNotNull);
    expect(err, contains('rotation'));
    final ok = a.importCard('{"id":"power-5","name":"爆发五乘","version":"1","goal":"power","rotation":["full"],"frequency":{"min":2,"max":3}}');
    expect(ok, isNull);
    a.setActiveCard('power-5');
    expect(a.activeCard.name, '爆发五乘');
    expect(a.activeCard.rotation, [pe.Muscle.full]);
  });

  test('融合：保留当前卡的哲学与频率，采纳另一张的轮换与进阶方式', () {
    final a = AppState();
    a.setActiveCard('strength-progression');
    final mergedId = a.mergeWithActive('hypertrophy-volume');
    final m = a.activeCard;
    expect(m.id, mergedId);
    expect(m.name, '力量进阶体系 × 增肌体系');
    expect(m.goal, pe.Goal.strength);
    expect(m.priorities, builtinTrainingCards.first.priorities);
    expect(m.rotation, const [pe.Muscle.chest, pe.Muscle.back, pe.Muscle.legs, pe.Muscle.shoulders, pe.Muscle.arms]);
    expect(m.progression, '容量周期化');
    expect(m.source, 'merged');
  });

  test('当前训练卡决定推荐部位范围：全身卡给全部部位，分部位卡只给轮换部位', () {
    final a = AppState();
    a.setActiveCard('strength-progression');
    final groups = a.recChoices().map((e) => e.group).toSet();
    expect(groups, {'胸', '背', '腿', '肩'});
    a.setActiveCard('functional-keep');
    expect(a.recChoices().length, 6);
  });

  test('自定义训练卡：保存为新卡并设为当前', () {
    final a = AppState();
    final id = a.saveCustomCard(
      baseId: 'strength-progression',
      name: '我的推拉',
      goal: pe.Goal.hypertrophy,
      freqMin: 3,
      freqMax: 4,
      rotation: const [pe.Muscle.chest, pe.Muscle.back],
    );
    expect(a.activeCardId, id);
    expect(a.activeCard.name, '我的推拉');
    expect(a.activeCard.source, 'custom');
    expect(a.activeCard.rotation, const [pe.Muscle.chest, pe.Muscle.back]);
  });

  test('导入与内置卡同 id 的 tcard：内置卡保留，导入副本自动改名', () {
    final a = AppState();
    final c = builtinTrainingCards.firstWhere((x) => x.id == 'functional-keep');
    final err = a.importCardBytes(buildTcard(c));
    expect(err, isNull);
    expect(a.cards.where((x) => x.id == 'functional-keep').length, 1);
    final copies = a.cards.where((x) => x.id.startsWith('functional-keep-imp-')).toList();
    expect(copies, hasLength(1));
    expect(copies.first.source, 'imported');
  });
}
