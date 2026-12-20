import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/nutrition.dart';
import 'package:fitmark_app/core/food_db.dart';

void main() {
  test('目标热量：男性维持/减脂公式（Mifflin-St Jeor × PAL − 缺口）', () {
    final p = computeTargetPlan(
      female: false,
      weightKg: 77,
      heightCm: 178,
      age: 25,
      activity: 1, // 1.375
      speedKg: 0.5,
      goalWeight: 72,
    );
    expect(p.ready, isTrue);
    expect(p.bmr, 1763); // 770 + 1112.5 − 125 + 5
    expect(p.pal, 1.375);
    expect(p.tdee, 2424);
    expect(p.deficit, 550); // 0.5 kg/周 × 7700 / 7
    expect(p.target, 1874);
    expect(p.protein, 139); // 77 × 1.8
    expect(p.fat, 62); // 77 × 0.8
    expect(p.carbs, 190); // 余量 / 4
    expect(p.adjusted, isFalse);
    expect(p.formula, contains('1763'));
  });

  test('目标热量：低于安全下限时自动降速而不是硬压', () {
    final p = computeTargetPlan(
      female: true,
      weightKg: 45,
      heightCm: 160,
      age: 30,
      activity: 0, // 1.2
      speedKg: 0.75,
      goalWeight: 42,
    );
    expect(p.bmr, 1139);
    expect(p.tdee, 1367);
    // 0.75、0.5、0.25 都会跌破 1200，最终退到维持
    expect(p.adjusted, isTrue);
    expect(p.deficit, 0);
    expect(p.target, 1367);
    expect(p.formula, contains('维持'));
  });

  test('目标热量：资料不全返回 notReady', () {
    final p = computeTargetPlan(
      female: false,
      weightKg: 0,
      heightCm: 178,
      age: 25,
      activity: 1,
      speedKg: 0.5,
      goalWeight: 72,
    );
    expect(p.ready, isFalse);
    expect(p.target, 0);
  });

  test('自建食物：注册后可被检索与移除', () {
    FoodDb.seedForTest(const []);
    FoodDb.resetCustom();
    final f = FoodItem(
      name: '妈妈牌包子',
      alias: '',
      group: '自建',
      kcal: 220,
      protein: 8,
      carbs: 35,
      fat: 5,
      unitGrams: 100,
      estimated: true,
      custom: true,
    );
    FoodDb.registerCustom(f);
    expect(FoodDb.search('包子').any((e) => e.name == '妈妈牌包子'), isTrue);
    expect(FoodDb.byName('妈妈牌包子')?.sourceLabel, '自建');
    FoodDb.removeCustom('妈妈牌包子');
    expect(FoodDb.byName('妈妈牌包子'), isNull);
  });
}
