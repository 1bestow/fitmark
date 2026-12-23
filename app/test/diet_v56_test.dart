import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/food_db.dart';
import 'package:fitmark_app/core/diet_parser.dart';
import 'package:fitmark_app/core/recipes.dart';
import 'package:fitmark_app/core/logic.dart';

void main() {
  const egg = FoodItem(
      name: '鸡蛋', alias: '水煮蛋', group: '蛋奶', kcal: 139, protein: 13.1, carbs: 2.4, fat: 8.6,
      unitGrams: 50, estimated: false, units: {'个': 50, '颗': 50, '枚': 50});
  const bun = FoodItem(
      name: '馒头', alias: '白馒头', group: '主食', kcal: 223, protein: 7.0, carbs: 47.0, fat: 1.1,
      unitGrams: 100, estimated: false, units: {'个': 100});
  const rice = FoodItem(
      name: '米饭', alias: '白米饭', group: '主食', kcal: 116, protein: 2.6, carbs: 25.9, fat: 0.3,
      unitGrams: 200, estimated: false, units: {'碗': 200});
  const crisp = FoodItem(
      name: '酥肉', alias: '小酥肉', group: '家常菜', kcal: 280, protein: 15, carbs: 12, fat: 20,
      unitGrams: 100, estimated: true, units: {'碗': 200, '碟': 80, '份': 120});
  const pickle = FoodItem(
      name: '咸菜', alias: '小咸菜', group: '家常菜', kcal: 30, protein: 1, carbs: 5, fat: 0,
      unitGrams: 50, estimated: true, units: {'碟': 50, '份': 50});
  const tomatoEgg = FoodItem(
      name: '番茄炒蛋', alias: '西红柿炒鸡蛋', group: '家常菜', kcal: 86, protein: 6, carbs: 5, fat: 5,
      unitGrams: 120, estimated: true, units: {'份': 120, '碟': 120});

  int unitGrams(FoodItem f, String u) => f.units[u] ?? builtinUnitGrams[u] ?? f.unitGrams;

  setUpAll(() {
    FoodDb.seedForTest([egg, bun, rice, crisp, pickle, tomatoEgg]);
    FoodDb.resetCustom();
  });

  test('中文数字量词', () {
    expect(parseQty('半'), 0.5);
    expect(parseQty('一'), 1);
    expect(parseQty('两'), 2);
    expect(parseQty('十'), 10);
    expect(parseQty('十二'), 12);
    expect(parseQty('2.5'), 2.5);
  });

  test('gramsFrom 支持中文数字与自定义量词', () {
    expect(gramsFrom('两碗米饭', rice), 400);
    expect(gramsFrom('半碗米饭', rice), 100);
    expect(gramsFrom('三个鸡蛋', egg), 150);
    expect(gramsFrom('一碗酥肉', crisp), 200);
    expect(gramsFrom('一碟咸菜', pickle), 50);
    expect(gramsFrom('一碟咸菜', pickle, resolver: (f, u) => u == '碟' ? 70 : unitGrams(f, u)), 70);
    expect(gramsFrom('1.5个馒头', bun), 150);
  });

  test('整句拆分：一碗酥肉一个馒头一碟咸菜', () {
    final r = parseDietText('一碗酥肉一个馒头一碟咸菜', unitGrams: unitGrams);
    expect(r.items.map((e) => e.food!.name).toList(), ['酥肉', '馒头', '咸菜']);
    expect(r.items.map((e) => e.grams).toList(), [200, 100, 50]);
    expect(r.unmatched, isEmpty);
  });

  test('食物在前：馒头100g / 鸡蛋2个', () {
    final r = parseDietText('馒头100g 鸡蛋2个', unitGrams: unitGrams);
    expect(r.items.length, 2);
    expect(r.items[0].food!.name, '馒头');
    expect(r.items[0].grams, 100);
    expect(r.items[1].food!.name, '鸡蛋');
    expect(r.items[1].grams, 100);
  });

  test('没认出的食物进入 unmatched', () {
    final r = parseDietText('红烧排骨200g', unitGrams: unitGrams);
    expect(r.items, isEmpty);
    expect(r.unmatched, ['红烧排骨200g']);
  });

  test('餐次词识别', () {
    final r = parseDietText('早餐吃了鸡蛋2个', unitGrams: unitGrams);
    expect(r.meal, 'breakfast');
    expect(r.items.single.food!.name, '鸡蛋');
  });

  test('食谱包解析与推荐', () {
    const text = '# 食谱包：测试包\n# 目标/标签：减脂,高蛋白\n# 说明：参考\n'
        '早餐 | 鸡蛋牛奶 | 鸡蛋2个 牛奶250ml | 300 | 20 12 15 | 6.50 | 减脂,高蛋白 | 简单\n'
        '午餐 | 番茄炒蛋饭 | 番茄炒蛋1份 米饭1碗 | 0 | 0 0 0 | 12 | 减脂 | \n';
    final res = parseRecipePack(text, unitGrams: unitGrams);
    final pack = res[0] as RecipePack?;
    final errs = res[1] as List<String>;
    expect(pack, isNotNull);
    expect(errs, isEmpty);
    expect(pack!.lines.length, 2);
    expect(pack.lines[0].meal, 'breakfast');
    expect(pack.lines[0].priceCents, 650);
    expect(pack.lines[1].meal, 'lunch');
    // 行里营养写 0，按食材库计算
    expect(pack.lines[1].kcalEff, greaterThan(0));

    final rec = recommendRecipes(packs: [pack], meal: 'breakfast', tags: {'减脂'}, budgetCents: 1000, favorites: []);
    expect(rec.map((e) => e.title).toList(), ['鸡蛋牛奶']);
    final rec2 = recommendRecipes(packs: [pack], meal: 'lunch', tags: {}, budgetCents: 500, favorites: []);
    expect(rec2.single.title, '番茄炒蛋饭');
  });

  test('内置食谱包都存在且餐次合法', () {
    final packs = builtinRecipePacks();
    expect(packs.length, 5);
    for (final p in packs) {
      for (final l in p.lines) {
        expect(mealKeys.contains(l.meal), isTrue, reason: '${p.name}/${l.title} 餐次非法');
        expect(l.title.trim(), isNotEmpty);
      }
    }
    expect(recommendRecipes(packs: packs, meal: null, tags: {}, favorites: []).isNotEmpty, isTrue);
  });

  test('AI 提示词包含标准格式', () {
    final p = buildRecipePrompt(goal: '减脂', days: 2, budgetPerMeal: 20, avoid: '香菜');
    expect(p, contains('# 食谱包：'));
    expect(p, contains('餐次 | 食谱名 | 食材分量'));
    expect(p, contains('忌口：香菜'));
    expect(p, contains('请遵医嘱'));
  });
}
