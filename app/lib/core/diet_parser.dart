// 饮食文本解析（纯 Dart）：整句「一碗酥肉一个馒头一碟咸菜」/「馒头100g」→ 可预览、可改的食物条目。
import 'food_db.dart';

/// 解析出的一条待确认食物。
class ParsedFood {
  final String raw;
  final FoodItem? food;
  final double qty;
  final String unit; // 量词；按克计时为 g/ml/kg/斤/两/升
  final double grams;
  final String note;

  const ParsedFood({
    required this.raw,
    this.food,
    this.qty = 1,
    this.unit = '',
    this.grams = 0,
    this.note = '',
  });

  bool get matched => food != null;

  /// 展示用份量文字：如「一碗 200g」「100g」「半碗 100g」。
  String get portionText {
    if (food == null) return '';
    final g = grams == grams.roundToDouble() ? grams.toStringAsFixed(0) : grams.toStringAsFixed(1);
    if (unit.isEmpty) return '1${food!.name.length <= 4 ? '份' : ''} $g g';
    final q = qty == qty.roundToDouble() ? qty.toStringAsFixed(0) : qty.toStringAsFixed(1);
    return '$q$unit $g g';
  }
}

class DietParseResult {
  final List<ParsedFood> items;

  /// 没认出食物的片段（原文），供用户新建食物条目。
  final List<String> unmatched;

  /// 句子里的餐次词（早餐/午餐/晚餐/加餐），没提到为 null。
  final String? meal;

  const DietParseResult(this.items, this.unmatched, this.meal);
}

/// 句子里的餐次词。
const _mealWords = {
  '早餐': 'breakfast', '早饭': 'breakfast', '早上': 'breakfast', '早晨': 'breakfast',
  '午餐': 'lunch', '午饭': 'lunch', '中午': 'lunch', '中饭': 'lunch',
  '晚餐': 'dinner', '晚饭': 'dinner', '晚上': 'dinner', '傍晚': 'dinner',
  '加餐': 'snack', '夜宵': 'snack', '宵夜': 'snack', '零食': 'snack',
};

const _filler = ['今天', '刚才', '我', '吃了', '喝了', '吃', '喝', '了', '还', '又', '再', '和', '跟', '与', '加上', '还有', '外加', '的', '大概', '大约', '约'];

String _stripMealWords(String s) {
  var t = s;
  for (final w in _mealWords.keys) {
    t = t.replaceAll(w, '');
  }
  return t;
}

String _stripFiller(String s) {
  var t = s;
  for (final w in _filler) {
    t = t.replaceAll(w, '');
  }
  return t.replaceAll(RegExp(r'[\s，,。.；;：:、!！?？]'), '');
}

/// 解析整句。 [unitGrams] 提供「某食物某量词 = 多少克」的解析（由状态层给出，含用户覆盖）。
DietParseResult parseDietText(String text, {required int Function(FoodItem, String) unitGrams}) {
  // 关键词索引：首字 → [(关键词, 食物)] 按长度降序
  final idx = <String, List<(String, FoodItem)>>{};
  for (final f in FoodDb.all) {
    for (final k in [f.name, ...f.aliases]) {
      if (k.isEmpty) continue;
      idx.putIfAbsent(k[0], () => []).add((k, f));
    }
  }
  for (final l in idx.values) {
    l.sort((a, b) => b.$1.length.compareTo(a.$1.length));
  }

  String? meal;
  final items = <ParsedFood>[];
  final unmatched = <String>[];

  // 1) 找餐次词
  for (final e in _mealWords.entries) {
    if (text.contains(e.key)) {
      meal = e.value;
      break;
    }
  }
  final cleaned = _stripMealWords(text);

  // 2) 按标点切分句
  final clauses = cleaned.split(RegExp(r'[，,。.；;：:、!！?？\n]+')).where((e) => e.trim().isNotEmpty).toList();

  for (final clauseRaw in clauses) {
    final clause = clauseRaw.trim();
    if (clause.isEmpty) continue;

    // 3) 扫描 token：数量+单位 / 食物名
    final toks = <_Tok>[];
    var i = 0;
    while (i < clause.length) {
      final m = qtyUnitRe.matchAsPrefix(clause, i);
      if (m != null) {
        final q = parseQty(m.group(1)!) ?? 0;
        final unit = _normUnit(m.group(2)!);
        toks.add(_Tok.qty(q, unit));
        i = m.end;
        continue;
      }
      // 跳过空格
      if (clause[i].trim().isEmpty) {
        i++;
        continue;
      }
      // 尝试食物名（最长匹配）
      FoodItem? hit;
      var hitLen = 0;
      for (final e in idx[clause[i]] ?? const <(String, FoodItem)>[]) {
        if (clause.startsWith(e.$1, i) && e.$1.length > hitLen) {
          hit = e.$2;
          hitLen = e.$1.length;
        }
      }
      if (hit != null) {
        // 避免「米饭」把「蛋炒饭」拆坏：要求后一个字符不是食物名可继续的字（简化：只要最长匹配就接受）
        toks.add(_Tok.food(hit));
        i += hitLen;
        continue;
      }
      // 跳过填充词
      var skipped = false;
      for (final w in _filler) {
        if (clause.startsWith(w, i)) {
          i += w.length;
          skipped = true;
          break;
        }
      }
      if (skipped) continue;
      i++;
    }

    if (toks.isEmpty) {
      final name = _stripFiller(clause);
      if (name.isNotEmpty) unmatched.add(name);
      continue;
    }

    // 4) 配对：数量找相邻食物
    final used = List<bool>.filled(toks.length, false);
    var anyMatched = false;
    for (var t = 0; t < toks.length; t++) {
      final tk = toks[t];
      if (tk.kind != _TokKind.qty) continue;
      // 紧邻前一个未使用食物 → 食物在前（鸡胸肉200g）
      var foodIdx = -1;
      if (t > 0 && toks[t - 1].kind == _TokKind.food && !used[t - 1]) {
        foodIdx = t - 1;
      } else {
        // 下一个食物，且中间不再出现数量
        for (var k = t + 1; k < toks.length; k++) {
          if (toks[k].kind == _TokKind.qty) break;
          if (toks[k].kind == _TokKind.food && !used[k]) {
            foodIdx = k;
            break;
          }
        }
      }
      if (foodIdx < 0) continue;
      used[foodIdx] = true;
      final f = toks[foodIdx].food!;
      final unit = tk.unit!;
      double grams;
      if (gramUnits.contains(unit)) {
        grams = switch (unit) {
          'g' || '克' || 'ml' || '毫升' => tk.qty!,
          'kg' || '千克' || '升' => tk.qty! * 1000,
          '斤' => tk.qty! * 500,
          '两' => tk.qty! * 50,
          _ => tk.qty! * f.unitGrams,
        };
      } else {
        grams = tk.qty! * unitGrams(f, unit).toDouble();
      }
      items.add(ParsedFood(raw: '${tk.qty}${unit} ${f.name}', food: f, qty: tk.qty!, unit: unit, grams: grams));
      anyMatched = true;
    }

    // 5) 没有数量词的孤立食物 → 1 份（unitGrams）
    for (var t = 0; t < toks.length; t++) {
      final tk = toks[t];
      if (tk.kind != _TokKind.food || used[t]) continue;
      final f = tk.food!;
      items.add(ParsedFood(raw: f.name, food: f, qty: 1, unit: '', grams: f.unitGrams.toDouble()));
      anyMatched = true;
    }

    if (!anyMatched) {
      final name = _stripFiller(clause);
      if (name.isNotEmpty) unmatched.add(name);
    }
  }

  return DietParseResult(items, unmatched, meal);
}

String _normUnit(String u) {
  switch (u) {
    case '克':
      return 'g';
    case '毫升':
      return 'ml';
    case '千克':
      return 'kg';
    default:
      return u;
  }
}

enum _TokKind { qty, food }

class _Tok {
  final _TokKind kind;
  final double? qty;
  final String? unit;
  final FoodItem? food;
  const _Tok._(this.kind, {this.qty, this.unit, this.food});
  factory _Tok.qty(double q, String unit) => _Tok._(_TokKind.qty, qty: q, unit: unit);
  factory _Tok.food(FoodItem f) => _Tok._(_TokKind.food, food: f);
}
