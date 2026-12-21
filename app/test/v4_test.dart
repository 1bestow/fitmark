import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/services/store.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/core/logic.dart';
import 'package:fitmark_app/core/plan.dart' as pe;

void main() {
  late Directory tmp;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tmp = Directory.systemTemp.createTempSync('fitmark_v4_test');
    Store.rootOverride = tmp.path;
  });
  tearDown(() {
    Store.rootOverride = null;
    try { tmp.deleteSync(recursive: true); } catch (_) {}
  });

  test('有氧记一笔：计入当天消耗，删除后回到 0', () async {
    final a = AppState();
    await a.init();
    final d = DateTime.now();
    final base = a.burnOn(d);
    a.addCardio(CardioEntry('跑步', 30, 291, DateTime.now()));
    expect(a.burnOn(d), base + 291);
    expect(a.cardioOn(d).length, 1);
    a.removeCardio(a.cardioOn(d).first);
    expect(a.burnOn(d), base);
    expect(a.cardioOn(d).isEmpty, isTrue);
  });

  test('加练动作：追加到本次计划，勾选后下次也默认带上', () async {
    final a = AppState();
    await a.init();
    a.female = false;
    a.age = 25;
    a.heightCm = 170;
    a.bodyweight = 70;
    a.goalWeight = 72;
    a.activity = 1;
    a.lossRate = 0;
    a.startSession(a.recommendedPlan());
    final before = a.sessionPlan!.blocks.length;
    final b = pe.extraBlock('pullup',
        goal: a.activeCard.goal, equip: a.equip, minutes: a.minutes, last: a.lastWeights);
    a.addSessionExtra(b, forFuture: true);
    expect(a.sessionPlan!.blocks.length, before + 1);
    expect(a.sessionPlan!.blocks.last.ex, 'pullup');
    expect(a.extraEx.contains('pullup'), isTrue);
    final again = a.recommendedPlan();
    expect(again.blocks.any((x) => x.ex == 'pullup'), isTrue);
  });
}
