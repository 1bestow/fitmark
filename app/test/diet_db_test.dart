import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/food_db.dart';
import 'package:fitmark_app/ui/pages/diet_page.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 300));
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
    FoodDb.resetCustom();
  });

  testWidgets('整句输入 → 识别预览 → 确认入账；没认出的名字 → 打开新建', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 2400));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DietPage())));
    await settle(tester);

    await tester.enterText(find.byType(TextField), '馒头100g');
    await settle(tester);
    await tester.tap(find.text('识别'));
    await settle(tester);

    // 预览弹层出现，先确认不入账
    expect(find.text('识别结果'), findsOneWidget);
    expect(find.textContaining('馒头'), findsWidgets);
    expect(find.textContaining('约 223 kcal'), findsWidgets);
    await tester.tap(find.text('确认入账'));
    await settle(tester);
    expect(find.text('馒头'), findsWidgets);
    expect(find.textContaining('223 kcal'), findsWidgets);

    // 没认出的词：点识别直接打开新建条目
    await tester.enterText(find.byType(TextField), '叫不出名字的菜');
    await settle(tester);
    await tester.tap(find.text('识别'));
    await settle(tester);
    expect(find.text('新建食物条目'), findsOneWidget);
  });
}
