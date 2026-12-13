import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/food_db.dart';
import 'package:fitmark_app/ui/pages/diet_page.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUp(() {
    FoodDb.seedForTest(const [
      FoodItem(
          name: '馒头',
          alias: '馒头（代表值）',
          group: '谷类及其制品',
          kcal: 223,
          protein: 7.0,
          carbs: 47.0,
          fat: 1.1,
          unitGrams: 100,
          estimated: false),
      FoodItem(
          name: '米饭',
          alias: '',
          group: '谷类及其制品',
          kcal: 116,
          protein: 2.6,
          carbs: 25.9,
          fat: 0.3,
          unitGrams: 200,
          estimated: false),
    ]);
  });

  testWidgets('输入食物名 → 出现成分表联想（含量与每份克数）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 2400));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DietPage())));
    await settle(tester);

    await tester.enterText(find.byType(TextField), '馒头');
    await settle(tester);

    expect(find.textContaining('每 100g 223 kcal'), findsOneWidget);
    expect(find.textContaining('谷类及其制品'), findsWidgets);

    // 换成库里没有的词 → 给出可执行的兜底提示，而不是静默失败
    await tester.enterText(find.byType(TextField), '叫不出名字的菜');
    await settle(tester);
    expect(find.textContaining('食物库里没有'), findsOneWidget);
  });
}
