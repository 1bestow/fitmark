import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/food_db.dart';

void main() {
  const rice = FoodItem(
      name: '米饭', alias: '', group: '谷类', kcal: 116, protein: 2.6, carbs: 25.9, fat: 0.3, unitGrams: 200, estimated: false);
  const bun = FoodItem(
      name: '馒头', alias: '馒头（代表值）', group: '谷类', kcal: 223, protein: 7.0, carbs: 47.0, fat: 1.1, unitGrams: 100, estimated: false);

  test('份量解析：个数按一份克数、克数按字面', () {
    expect(gramsFrom('馒头 2 个', bun), 200);
    expect(gramsFrom('米饭 150g', rice), 150);
    expect(gramsFrom('米饭一碗', rice), 200);
    expect(gramsFrom('米饭 0.5 碗', rice), 100);
    expect(gramsFrom('半斤米饭', rice), 250);
    expect(gramsFrom('米饭 3两', rice), 150);
    expect(gramsFrom('米饭', rice), isNull);
  });

  test('换算一条记录', () {
    final e = bun.toEntry(200);
    expect(e.name, '馒头');
    expect(e.grams, 200);
    expect(e.kcal, 446); // 223 * 2
    expect(e.protein, closeTo(14.0, 1e-9));
  });

  test('食物库资源可用且字段合法', () {
    final f = File('assets/data/foods.json');
    expect(f.existsSync(), isTrue, reason: '打包资源必须随仓库存在');
    final rows = jsonDecode(f.readAsStringSync()) as List;
    expect(rows.length, greaterThan(1000), reason: '至少收进成分表全部可用条目');

    final names = <String>{};
    for (final r in rows) {
      final row = r as List;
      expect(row.length, anyOf(9, 10));
      final name = row[0] as String;
      expect(name.trim(), isNotEmpty);
      names.add(name);
      final kcal = (row[1] as num).toInt();
      expect(kcal, inInclusiveRange(0, 900), reason: '$name 热量越界');
      final u = (row[5] as num).toInt();
      expect(u, inInclusiveRange(1, 1000), reason: '$name 份量越界');
      final s = (row[6] as num).toInt();
      expect(s, anyOf(0, 1));
      if (row.length > 9) {
        expect(row[9], isA<Map>(), reason: '$name 量词表应为对象');
        (row[9] as Map).forEach((k, v) {
          expect(k, isA<String>());
          expect((v as num).toInt(), inInclusiveRange(1, 3000), reason: '$name 量词 $k 克数越界');
        });
      }
    }

    final byName = {for (final r in rows) (r as List)[0] as String: r};
    expect(byName.containsKey('馒头'), isTrue, reason: '用户点名的馒头必须在库里');
    expect((byName['馒头']![5] as num).toInt(), 100);
    expect(byName.containsKey('米饭'), isTrue);
    expect((byName['米饭']![5] as num).toInt(), 200);
    expect(names.length, rows.length, reason: '名称不应重复');
  });

  test('自由输入能匹配到库里的食物（不依赖 UI）', () {
    // 直接验证最长匹配逻辑所需的名称都真实存在
    final f = File('assets/data/foods.json');
    final rows = jsonDecode(f.readAsStringSync()) as List;
    final names = rows.map((r) => (r as List)[0] as String).toSet();
    for (final p in ['馒头', '米饭', '鸡蛋', '纯牛奶', '鸡胸肉（熟）', '方便面', '薯片', '番茄炒蛋', '酥肉', '咸菜', '全麦面包', '奶茶']) {
      expect(names.contains(p), isTrue, reason: '缺少 $p');
    }
  });
}
