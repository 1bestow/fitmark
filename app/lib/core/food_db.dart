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

  /// 该食物自己的量词克数表（如 鸡蛋 {'个':50,'颗':50}）。
  final Map<String, int> units;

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
    this.units = const {},
  });

  String get sourceLabel => custom ? '自建' : (estimated ? '估算' : '成分表');

  /// 别名列表（分号分隔）。
  List<String> get aliases =>
      alias.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Map<String, dynamic> toCustomJson() => {
        'n': name, 'k': kcal, 'p': protein, 'c': carbs, 'f': fat, 'u': unitGrams,
        'un': units, 'g': group, 'a': alias,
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
        units: row.length > 9 && row[9] is Map
            ? (row[9] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
            : const {},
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

  static const categories = ['全部', '主食', '家常菜', '零食', '饮品', '快餐', '水果', '蛋奶', '其他'];

  /// 把成分表的细分类并到 8 个常见分类里（用于食物库浏览）。
  static String categoryOf(FoodItem f) {
    if (f.custom) return '其他';
    const g = {
      '主食': '主食', '谷类及其制品': '主食', '薯类淀粉及其制品': '主食',
      '家常菜': '家常菜', '蔬菜类及其制品': '家常菜', '畜肉类及其制品': '家常菜', '禽肉类及其制品': '家常菜',
      '鱼虾蟹贝类': '家常菜', '干豆类及其制品': '家常菜', '菌藻类': '家常菜', '植物油': '家常菜',
      '动物油脂类': '家常菜', '肉': '家常菜', '水产': '家常菜', '加工肉': '家常菜', '轻食': '家常菜',
      '零食': '零食', '坚果种子类': '零食', '甜点': '零食', '其他类': '零食', '坚果': '零食',
      '饮品': '饮品', '饮料': '饮品',
      '快餐': '快餐', '外卖': '快餐',
      '水果': '水果', '水果类及其制品': '水果',
      '蛋奶': '蛋奶', '蛋类及其制品': '蛋奶', '乳类及其制品': '蛋奶',
    };
    return g[f.group] ?? '其他';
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

/// 常见量词的内置默认克数。解析顺序：按食物单独覆盖 > 食物自带量词表 > 用户全局默认 > 这里 > 食物「一份」克数。
const builtinUnitGrams = <String, int>{
  '个': 50, '颗': 50, '枚': 50, '只': 50,
  '碗': 200, '碟': 80, '盘': 200, '份': 200, '杯': 250,
  '片': 20, '块': 50, '袋': 100, '包': 100, '盒': 250, '瓶': 500, '罐': 330, '听': 330,
  '根': 100, '条': 100, '串': 50, '把': 50, '勺': 10, '张': 100, '套': 200, '支': 50, '瓣': 50,
};

/// 没有用户覆盖时的量词克数：食物自带量词 > 内置默认（仅限带量词表的食物）> 食物「一份」克数。
int fallbackUnitGrams(FoodItem f, String unit) {
  final own = f.units[unit];
  if (own != null) return own;
  if (f.units.isNotEmpty) {
    final b = builtinUnitGrams[unit];
    if (b != null) return b;
  }
  return f.unitGrams;
}

/// 绝对克数单位（不参与基础克数查表）。
const gramUnits = {'g', '克', 'ml', '毫升', 'kg', '千克', '斤', '两', '升'};

/// 常用个数类量词（界面里的下拉/编辑顺序）。
const commonUnits = ['个', '颗', '枚', '碗', '碟', '份', '杯', '片', '袋', '包', '盒', '瓶', '罐', '根', '只', '块', '勺', '盘', '串', '条', '把'];

/// 「2个」「150g」「半斤」「一碗」→ 克数。识别不了返回 null。
///
/// 口径：g/克/ml/毫升 直接当克；斤/两 按 500/50 克；个数类量词按
/// [resolver]（或食物量词表 → 内置默认 → 一份克数）乘数量。
double? gramsFrom(String text, FoodItem f, {int Function(FoodItem, String)? resolver}) {
  final s = _cnNum(text
      .replaceAll('半斤', '0.5斤')
      .replaceAll('一斤', '1斤'));
  final m = RegExp(
          '(${_numPat})\\s*(${commonUnits.join('|')}|g|克|ml|毫升|kg|千克|斤|两|升)')
      .firstMatch(s);
  if (m == null) return null;
  final n = double.tryParse(m.group(1)!);
  if (n == null) return null;
  final unit = m.group(2)!;
  switch (unit) {
    case 'g':
    case '克':
    case 'ml':
    case '毫升':
      return n; // 近似 1ml = 1g
    case 'kg':
    case '千克':
    case '升':
      return n * 1000;
    case '斤':
      return n * 500;
    case '两':
      return n * 50;
    default:
      final per = resolver != null ? resolver(f, unit) : fallbackUnitGrams(f, unit);
      return per * n;
  }
}

/// 数量模式：小数或中文数字（半、一~十、两）。
const _numPat = r'(?:\d+(?:\.\d+)?|半|一|二|两|三|四|五|六|七|八|九|十)';

/// 供解析器复用：完整量词正则（数量 + 单位，可带空格）。
final qtyUnitRe = RegExp('($_numPat)\\s*(${commonUnits.join('|')}|g|克|ml|毫升|kg|千克|斤|两|升)');

const _cnDigits = {'零': 0, '一': 1, '二': 2, '两': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9};

/// 把句子里的中文数字（半、一~十、十二、二十）换成可解析的阿拉伯数字。
String _cnNum(String s) {
  return s.replaceAllMapped(RegExp('([半一二两三四五六七八九十]{1,3})(?=\\s*(?:${commonUnits.join('|')}|g|克|ml|毫升|kg|千克|斤|两|升))'), (m) {
    final t = m.group(1)!;
    double v;
    if (t == '半') {
      v = 0.5;
    } else if (t == '十') {
      v = 10;
    } else if (t.contains('十')) {
      final parts = t.split('十');
      final tens = parts[0].isEmpty ? 1 : (_cnDigits[parts[0]] ?? 1);
      final ones = parts.length > 1 && parts[1].isNotEmpty ? (_cnDigits[parts[1]] ?? 0) : 0;
      v = tens * 10 + ones * 1.0;
    } else if (t == '半') {
      v = 0.5;
    } else {
      v = (_cnDigits[t] ?? 1).toDouble();
    }
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  });
}

/// 解析「半碗」「1.5个」这类数量文本为数字。
double? parseQty(String q) {
  final t = q.trim();
  if (t == '半') return 0.5;
  final d = double.tryParse(t);
  if (d != null) return d;
  if (t == '十') return 10;
  if (t.contains('十')) {
    final parts = t.split('十');
    final tens = parts[0].isEmpty ? 1 : (_cnDigits[parts[0]] ?? 1);
    final ones = parts.length > 1 && parts[1].isNotEmpty ? (_cnDigits[parts[1]] ?? 0) : 0;
    return tens * 10.0 + ones;
  }
  return _cnDigits[t]?.toDouble();
}
