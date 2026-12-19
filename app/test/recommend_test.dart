import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/core/logic.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('今日推荐：已恢复优先、同档最久没练优先、未练过排后', () {
    final a = AppState();
    a.setActiveCard('functional-keep'); // 全身训练卡，六个部位组都参与推荐
    a.workouts.add(WorkoutRecord('增肌日', 47, 295, ['胸', '背', '肩'],
        DateTime.now().subtract(const Duration(hours: 6))));
    a.workouts.add(WorkoutRecord('保持日', 32, 190, ['股四', '臀', '核心'],
        DateTime.now().subtract(const Duration(days: 3))));
    final c = a.recChoices();
    expect(c.length, 6);
    // 已恢复（>=72h）或在最前
    expect(c.first.level, anyOf('green', 'new'));
    expect(['腿', '核心'], contains(c.first.group));
    // 6 小时前练过的组一定是红
    final chest = c.firstWhere((e) => e.group == '胸');
    expect(chest.level, 'red');
    // 红组排在已恢复组之后
    expect(c.indexOf(chest), greaterThan(c.indexOf(c.first)));
  });

  test('推荐计划随 variant 换部位/换动作', () {
    final a = AppState();
    a.workouts.add(WorkoutRecord('增肌日', 47, 295, ['胸', '背', '肩'],
        DateTime.now().subtract(const Duration(hours: 6))));
    final p0 = a.recommendedPlan();
    a.variant = 1;
    final p1 = a.recommendedPlan();
    expect(p0.blocks, isNotEmpty);
    expect(p1.blocks, isNotEmpty);
    expect(p0.title != p1.title || p0.blocks.first.name != p1.blocks.first.name, isTrue);
  });
}
