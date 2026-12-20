import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'logic.dart' show FoodEntry;

/// 食物库一条：营养值按每 100g 计。
class FoodItem {
  final String name;
  final String alias;
  final String group;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// 一「份」的克数：成分表条目统一 100g；外卖/熟食按常见单份给（如米饭一碗 200g）。
  final int unitGrams;

  /// 数据来源：false = 《中国食物成分表》第 6 版，true = 项目估算（误差 ±30%）。
  final bool estimated;

  /// 用户自建条目：不在内置库里，存本机。
  final bool custom;

  const FoodItem({
    required this.name,
    required this.alias,
    required this.group,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.unitGrams,
    required this.estimated,
    this.custom = false,
  });

  String get sourceLabel => custom ? '自建' : (estimated ? '估算' : '成分表');

  Map<String, dynamic> toCustomJson() => {
        'n': name, 'k': kcal, 'p': protein, 'c': carbs, 'f': fat, 'u': unitGrams,
      };

  FoodEntry toEntry(double grams) {
    final r = grams / 100.0;
    return FoodEntry(name, grams, (kcal * r).round(), protein * r, carbs * r, fat * r);
  }
}

/// 食物库：`assets/data/foods.json` 是紧凑数组 [名称, kcal, 蛋白, 碳水, 脂肪, 份量g, 是否估算, 大类, 别名]。
class FoodDb {
  static List<FoodItem>? _items;
  static final List<FoodItem> _custom = [];

  static bool get ready => _items != null;

  /// 内置 + 自建，搜索/匹配都走这一份。
  static List<FoodItem> get all => [...?_items, ..._custom];

  /// 把用户自建的条目加入本进程的检索池（同名替换）。
  static void registerCustom(FoodItem f) {
    _custom.removeWhere((e) => e.name == f.name);
    _custom.add(f);
  }

  static void removeCustom(String name) {
    _custom.removeWhere((e) => e.name == name);
  }

  static void resetCustom() => _custom.clear();

  static int get count => _items?.length ?? 0;

  /// 测试用：不读 asset，直接注入条目，避免 widget 测试里等 rootBundle。
  static void seedForTest(List<FoodItem> items) {
    _items = items;
  }

  static Future<void> ensure() async {
    if (_items != null) return;
    final raw = await rootBundle.loadString('assets/data/foods.json');
    final arr = jsonDecode(raw) as List;
    final out = <FoodItem>[];
    for (final e in arr) {
      final row = e as List;
      out.add(FoodItem(
        name: row[0] as String,
        kcal: (row[1] as num).toInt(),
        protein: (row[2] as num).toDouble(),
        carbs: (row[4] as num).toDouble(),
        fat: (row[3] as num).toDouble(),
        unitGrams: (row[5] as num).toInt(),
        estimated: (row[6] as num).toInt() == 1,
        group: row[7] as String? ?? '',
        alias: row[8] as String? ?? '',
      ));
    }
    _items = out;
  }

  static FoodItem? byName(String name) {
    final list = all;
    if (list.isEmpty) return null;
    final n = name.trim();
    if (n.isEmpty) return null;
    for (final f in list) {
      if (f.name == n) return f;
    }
    for (final f in list) {
      if (f.alias == n) return f;
    }
    return null;
  }

  /// 搜索：名称完全匹配 > 前缀 > 别名包含 > 名称包含；同档优先成分表、名字短的。
  static List<FoodItem> search(String q, {int limit = 20}) {
    final list = all;
    if (list.isEmpty || q.trim().isEmpty) return const [];
    final s = q.trim();
    final scored = <(int, FoodItem)>[];
    for (final f in list) {
      int rank;
      if (f.name == s) {
        rank = 0;
      } else if (f.name.startsWith(s)) {
        rank = 1;
      } else if (f.alias.contains(s)) {
        rank = 2;
      } else if (f.name.contains(s)) {
        rank = 3;
      } else {
        continue;
      }
      scored.add((rank, f));
    }
    scored.sort((a, b) {
      if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
      if (a.$2.estimated != b.$2.estimated) return a.$2.estimated ? 1 : -1;
      return a.$2.name.length.compareTo(b.$2.name.length);
    });
    final out = <FoodItem>[];
    final seen = <String>{};
    for (final e in scored) {
      if (!seen.add(e.$2.name)) continue;
      out.add(e.$2);
      if (out.length >= limit) break;
    }
    return out;
  }

  /// 首页快捷：优先常见主食/肉/蛋/奶，成分表条目在前。
  static List<FoodItem> popular({int limit = 6}) {
    final list = _items;
    if (list == null) return const [];
    const keys = ['米饭', '馒头', '鸡蛋', '牛奶', '鸡胸肉', '苹果', '香蕉', '全麦面包', '豆浆', '酸奶'];
    final out = <FoodItem>[];
    for (final k in keys) {
      for (final f in list) {
        if (f.name == k) {
          out.add(f);
          break;
        }
      }
      if (out.length >= limit) break;
    }
    return out;
  }
}

/// 在整句里找最长的食物名（含别名），用于「馒头 2 个」这类自由输入。
FoodItem? matchItem(String text) {
  final list = FoodDb.all;
  if (list.isEmpty) return null;
  FoodItem? best;
  var bestLen = 0;
  for (final f in list) {
    if (f.name.length > bestLen && text.contains(f.name)) {
      best = f;
      bestLen = f.name.length;
    }
    if (f.alias.isNotEmpty && f.alias.length > bestLen && text.contains(f.alias)) {
      best = f;
      bestLen = f.alias.length;
    }
  }
  return best;
}

/// 自由输入 → 一条记录：先按库匹配名称，再解析份量；匹配不到返回 null。
FoodEntry? parseFoodText(String text) {
  final f = matchItem(text);
  if (f == null) return null;
  final grams = gramsFrom(text, f) ?? f.unitGrams.toDouble();
  return f.toEntry(grams);
}

/// 「2个」「150g」「半斤」「一碗」→ 克数。识别不了返回 null。
///
/// 口径：g/克/ml/毫升 直接当克；斤/两 按 500/50 克；个数类量词（个/只/根/片/碗/杯/盒/份/勺）
/// 按该食物「一份」的克数乘数量——一份是多少由食物库给出，不是统一 100g。
double? gramsFrom(String text, FoodItem f) {
  final s = text
      .replaceAll('半斤', '250g')
      .replaceAll('一斤', '500g')
      .replaceAll('半碗', '0.5碗')
      .replaceAll('一碗', '1碗');
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*(g|克|ml|毫升|斤|两|个|只|根|片|碗|杯|盒|份|勺)').firstMatch(s);
  if (m == null) return null;
  final n = double.parse(m.group(1)!);
  final unit = m.group(2)!;
  switch (unit) {
    case 'g':
    case '克':
    case 'ml':
    case '毫升':
      return n; // 近似 1ml = 1g
    case '斤':
      return n * 500;
    case '两':
      return n * 50;
    default:
      return f.unitGrams * n;
  }
}
