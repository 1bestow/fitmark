import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/plan.dart';

void main() {
  test('时长反算：30 分钟时总组数受控', () {
    final p = buildPlan(goal: Goal.hypertrophy, equip: Equip.gym, minutes: 30, energy: Energy.normal);
    expect(p.totalSets <= 12, isTrue, reason: '30 分钟不应排超过 12 组');
    expect(p.est <= 36, isTrue, reason: '估算时长不应明显超出可用时间');
  });

  test('自重替换会改动作名', () {
    final p = buildPlan(goal: Goal.quick, equip: Equip.bodyweight, minutes: 45, energy: Energy.normal);
    expect(p.title, contains('时间少'));
    expect(p.blocks.any((b) => b.name == '俯卧撑'), isTrue);
  });

  test('估算重量按体重比例并四舍五入到 2.5kg', () {
    final p = buildPlan(goal: Goal.strength, equip: Equip.gym, minutes: 60, energy: Energy.normal, bodyweight: 75);
    final squat = p.blocks.firstWhere((b) => b.ex == 'squat');
    final w = estimateWeight(squat, 75, {}, Energy.normal);
    expect(w, isNotNull);
    expect((w! / 2.5).round() * 2.5, closeTo(w, 1e-9));
  });

  test('累状态整体降 10% 起始重量（不靠文案断言）', () {
    final p = buildPlan(goal: Goal.strength, equip: Equip.gym, minutes: 60, energy: Energy.tired);
    final squat = p.blocks.firstWhere((b) => b.ex == 'squat');
    final tired = estimateWeight(squat, 75, {}, Energy.tired)!;
    final normal = estimateWeight(squat, 75, {}, Energy.normal)!;
    // 0.9 与 0.95 的差，四舍五入到 2.5kg 后应体现为更低
    expect(tired, lessThan(normal));
    expect(tired, closeTo(normal * 0.9 / 0.95, 2.5));
  });
}
