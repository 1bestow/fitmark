// 食谱包：解析 / 导出 / 推荐 / AI 提示词（纯 Dart，不接网络）。
import 'food_db.dart';
import 'diet_parser.dart';
import 'logic.dart';

/// 食谱里的一行（一餐）。
class RecipeLine {
  final String meal; // breakfast/lunch/dinner/snack 或 ''
  final String title;
  final String ingredients; // 原文，如「鸡蛋2个 牛奶200ml」
  final int? kcal;
  final double? p, c, f;
  final int? priceCents;
  final List<String> tags;
  final String note;
  final List<ParsedFood> ings;

  RecipeLine({
    required this.meal,
    required this.title,
    required this.ingredients,
    this.kcal,
    this.p,
    this.c,
    this.f,
    this.priceCents,
    this.tags = const [],
    this.note = '',
    this.ings = const [],
  });

  bool get matchedAll => ings.isNotEmpty && ings.every((e) => e.matched);

  /// 估算营养：行里给了就用行的；否则按食材库里能匹配到的食材累加。
  int get kcalEff {
    if (kcal != null && kcal! > 0) return kcal!;
    var s = 0.0;
    for (final i in ings) {
      final f0 = i.food;
      if (f0 == null) continue;
      s += f0.kcal * i.grams / 100.0;
    }
    return s.round();
  }

  double get pEff => (p != null && p! > 0) ? p! : _sum((f0, g) => f0.protein * g / 100);
  double get cEff => (c != null && c! > 0) ? c! : _sum((f0, g) => f0.carbs * g / 100);
  double get fEff => (f != null && f! > 0) ? f! : _sum((f0, g) => f0.fat * g / 100);

  double _sum(double Function(FoodItem, double) f) {
    var s = 0.0;
    for (final i in ings) {
      final f0 = i.food;
      if (f0 == null) continue;
      s += f(f0, i.grams);
    }
    return s;
  }

  String get priceText => priceCents == null ? '未标价' : '¥${(priceCents! / 100).toStringAsFixed(2)}';
  String get kcalText => kcal != null || ings.any((e) => e.matched) ? '$kcalEff kcal' : '未知';
}

class RecipePack {
  String name;
  String goalTag;
  String note;
  final List<RecipeLine> lines;
  bool enabled;
  bool builtin;
  bool favorite;

  RecipePack({
    required this.name,
    this.goalTag = '',
    this.note = '',
    required this.lines,
    this.enabled = true,
    this.builtin = false,
    this.favorite = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'goal': goalTag,
        'note': note,
        'en': enabled,
        'bi': builtin,
        'fav': favorite,
        'lines': lines.map((l) {
          final m = <String, dynamic>{
            'm': l.meal,
            't': l.title,
            'i': l.ingredients,
            'tags': l.tags,
            'note': l.note,
          };
          if (l.kcal != null) m['k'] = l.kcal;
          if (l.p != null) m['p'] = l.p;
          if (l.c != null) m['c'] = l.c;
          if (l.f != null) m['f'] = l.f;
          if (l.priceCents != null) m['pr'] = l.priceCents;
          return m;
        }).toList(),
      };

  static RecipePack fromJson(Map<dynamic, dynamic> j) {
    final lines = <RecipeLine>[];
    for (final e in (j['lines'] as List? ?? [])) {
      final m = (e as Map).cast<String, dynamic>();
      lines.add(RecipeLine(
        meal: (m['m'] as String?) ?? '',
        title: (m['t'] as String?) ?? '',
        ingredients: (m['i'] as String?) ?? '',
        kcal: (m['k'] as num?)?.toInt(),
        p: (m['p'] as num?)?.toDouble(),
        c: (m['c'] as num?)?.toDouble(),
        f: (m['f'] as num?)?.toDouble(),
        priceCents: (m['pr'] as num?)?.toInt(),
        tags: ((m['tags'] as List?) ?? []).map((x) => x.toString()).toList(),
        note: (m['note'] as String?) ?? '',
        ings: parseDietText(
                ((m['i'] as String?) ?? ''), unitGrams: (f0, u) => builtinUnitGrams[u] ?? f0.unitGrams)
            .items,
      ));
    }
    return RecipePack(
      name: (j['name'] as String?) ?? '食谱包',
      goalTag: (j['goal'] as String?) ?? '',
      note: (j['note'] as String?) ?? '',
      lines: lines,
      enabled: j['en'] != false,
      builtin: j['bi'] == true,
      favorite: j['fav'] == true,
    );
  }
}

String _mealKey(String s) {
  final t = s.trim();
  if (t.contains('早')) return 'breakfast';
  if (t.contains('午') || t.contains('中')) return 'lunch';
  if (t.contains('晚')) return 'dinner';
  if (t.contains('加') || t.contains('零食') || t.contains('夜宵') || t.contains('宵夜')) return 'snack';
  return '';
}

int? _money(String s) {
  final t = s.trim().replaceAll('¥', '').replaceAll('￥', '').replaceAll('元', '').trim();
  if (t.isEmpty || t == '-') return null;
  final v = double.tryParse(t);
  if (v == null) return null;
  return (v * 100).round();
}

int? _intOrNull(String s) {
  final t = s.trim().replaceAll(RegExp(r'[^\d.]'), '');
  if (t.isEmpty) return null;
  final v = double.tryParse(t);
  return v?.round();
}

double? _dOrNull(String s) {
  final t = s.trim().replaceAll(RegExp(r'[^\d.]'), '');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

/// 解析标准文本格式的食谱包。返回 [包或 null, 错误行列表]。
List<dynamic> parseRecipePack(String text, {required int Function(FoodItem, String) unitGrams}) {
  final errors = <String>[];
  var name = '';
  var goal = '';
  var note = '';
  final lines = <RecipeLine>[];
  final rawLines = text.split(RegExp(r'\r?\n'));
  for (var i = 0; i < rawLines.length; i++) {
    var ln = rawLines[i].trim();
    if (ln.isEmpty) continue;
    if (ln.startsWith('```')) continue;
    if (ln.startsWith('#')) {
      final body = ln.replaceFirst(RegExp(r'^#+'), '').trim();
      if (body.contains('食谱包')) {
        name = body.split(RegExp(r'[:：]')).skip(1).join(':').trim();
      } else if (body.contains('目标') || body.contains('标签')) {
        final parts = body.split(RegExp(r'[:：]'));
        goal = parts.length > 1 ? parts[1].trim() : '';
      } else if (body.contains('说明')) {
        final parts = body.split(RegExp(r'[:：]'));
        note = parts.length > 1 ? parts[1].trim() : '';
      }
      continue;
    }
    final cols = ln.split('|').map((e) => e.trim()).toList();
    if (cols.length < 3) {
      errors.add('第 ${i + 1} 行格式不对（至少：餐次 | 名称 | 食材分量）');
      continue;
    }
    final title = cols[1];
    if (title.isEmpty) continue;
    final ingText = cols[2];
    final parsed = parseDietText(ingText, unitGrams: unitGrams);
    lines.add(RecipeLine(
      meal: _mealKey(cols[0]),
      title: title,
      ingredients: ingText,
      kcal: cols.length > 3 ? (() {
        final k = _intOrNull(cols[3]);
        return (k == null || k <= 0) ? null : k;
      })() : null,
      p: cols.length > 4 ? _dOrNull(cols[4].split(RegExp(r'[\s/]+')).first) : null,
      c: cols.length > 4 && cols[4].split(RegExp(r'[\s/]+')).length > 1 ? _dOrNull(cols[4].split(RegExp(r'[\s/]+'))[1]) : null,
      f: cols.length > 4 && cols[4].split(RegExp(r'[\s/]+')).length > 2 ? _dOrNull(cols[4].split(RegExp(r'[\s/]+'))[2]) : null,
      priceCents: cols.length > 5 ? _money(cols[5]) : null,
      tags: cols.length > 6 ? cols[6].split(RegExp(r'[,，、/\s]+')).where((e) => e.isNotEmpty).toList() : const [],
      note: cols.length > 7 ? cols[7] : '',
      ings: parsed.items,
    ));
  }
  if (name.isEmpty) name = '未命名食谱包';
  if (lines.isEmpty) {
    errors.add('没有解析出任何食谱行（至少需要一行「餐次 | 名称 | 食材分量」）');
    return [null, errors];
  }
  return [
    RecipePack(name: name, goalTag: goal, note: note, lines: lines, builtin: false),
    errors,
  ];
}

String packToText(RecipePack p) {
  final sb = StringBuffer();
  sb.writeln('# 食谱包：${p.name}');
  if (p.goalTag.isNotEmpty) sb.writeln('# 目标/标签：${p.goalTag}');
  if (p.note.isNotEmpty) sb.writeln('# 说明：${p.note}');
  for (final l in p.lines) {
    final meal = l.meal.isEmpty ? '' : (mealNames[l.meal] ?? l.meal);
    final price = l.priceCents == null ? '' : (l.priceCents! / 100).toStringAsFixed(2);
    final nutr = (l.kcal == null && l.p == null) ? '' : '${l.kcal ?? ''} | ${l.p ?? ''} ${l.c ?? ''} ${l.f ?? ''}';
    sb.writeln('$meal | ${l.title} | ${l.ingredients} | $nutr | $price | ${l.tags.join(',')} | ${l.note}');
  }
  return sb.toString();
}

/// 推荐：按 标签匹配 → 餐次匹配 → 收藏 → 预算内 排序。仅筛选与排序，不自动入账。
List<RecipeLine> recommendRecipes({
  required List<RecipePack> packs,
  String? meal,
  Set<String> tags = const {},
  int? budgetCents,
  required List<String> favorites,
}) {
  final list = <RecipeLine>[];
  for (final p in packs) {
    if (!p.enabled) continue;
    for (final l in p.lines) {
      if (meal != null && meal.isNotEmpty && l.meal.isNotEmpty && l.meal != meal) continue;
      list.add(l);
    }
  }
  int score(RecipeLine l) {
    var s = 0;
    for (final t in l.tags) {
      if (tags.contains(t)) s += 4;
    }
    if (meal != null && l.meal == meal) s += 2;
    if (budgetCents != null && l.priceCents != null && l.priceCents! <= budgetCents) s += 2;
    if (favorites.contains(l.title)) s += 3;
    return s;
  }

  list.sort((a, b) {
    final d = score(b) - score(a);
    if (d != 0) return d;
    return a.title.compareTo(b.title);
  });
  // 同一标题去重
  final seen = <String>{};
  final out = <RecipeLine>[];
  for (final l in list) {
    if (seen.add(l.title)) out.add(l);
  }
  return out;
}

/// 内置参考食谱包（日常参考，不是医疗建议）。
List<RecipePack> builtinRecipePacks() {
  RecipeLine l(String meal, String title, String ing, int k, String pcf, String price, String tags, String note) {
    final parts = pcf.split(' ');
    return RecipeLine(
      meal: meal,
      title: title,
      ingredients: ing,
      kcal: k,
      p: double.tryParse(parts[0]),
      c: double.tryParse(parts[1]),
      f: double.tryParse(parts[2]),
      priceCents: (double.parse(price) * 100).round(),
      tags: tags.split(','),
      note: note,
      ings: parseDietText(ing, unitGrams: (f, u) => builtinUnitGrams[u] ?? f.unitGrams).items,
    );
  }

  return [
    RecipePack(
      name: '家常快手',
      goalTag: '家常,均衡',
      note: '参考用，食材按自己口味替换',
      builtin: true,
      lines: [
        l('breakfast', '鸡蛋牛奶燕麦', '鸡蛋2个 纯牛奶1盒 燕麦40g', 420, '24 45 12', '6', '家常,高蛋白', '燕麦用热牛奶泡开'),
        l('lunch', '番茄炒蛋配米饭', '番茄炒蛋1份 米饭1碗', 331, '15 40 13', '9', '家常', '少油'),
        l('dinner', '鸡胸肉杂蔬饭', '鸡胸肉100g 米饭1碗 西兰花150g', 330, '35 35 6', '14', '高蛋白,减脂', '鸡胸肉煎或水煮'),
        l('snack', '苹果加酸奶', '苹果1个 酸奶1杯', 190, '7 28 6', '5', '加餐', ''),
        l('breakfast', '馒头豆浆', '馒头2个 豆浆1碗', 480, '20 82 8', '5', '家常', ''),
      ],
    ),
    RecipePack(
      name: '减脂参考',
      goalTag: '减脂,高蛋白',
      note: '日常参考，长期减脂请结合专业建议',
      builtin: true,
      lines: [
        l('breakfast', '水煮蛋全麦面包', '鸡蛋2个 全麦面包2片 纯牛奶1盒', 440, '26 45 12', '8', '减脂,高蛋白', ''),
        l('lunch', '鸡胸肉蔬菜饭', '鸡胸肉120g 米饭1碗 西兰花200g', 370, '38 38 7', '15', '减脂,高蛋白', ''),
        l('dinner', '清蒸鱼蔬菜', '清蒸鱼1份 炒青菜1份 红薯1个', 400, '35 40 8', '20', '减脂', ''),
        l('snack', '酸奶苹果', '酸奶1杯 苹果1个', 190, '7 28 6', '5', '减脂,加餐', ''),
      ],
    ),
    RecipePack(
      name: '增肌参考',
      goalTag: '增肌,高蛋白',
      note: '参考用，训练日可加餐',
      builtin: true,
      lines: [
        l('breakfast', '燕麦鸡蛋牛奶', '燕麦60g 鸡蛋2个 纯牛奶1盒 香蕉1根', 560, '28 70 16', '8', '增肌,高蛋白', ''),
        l('lunch', '牛肉面加蛋', '兰州拉面1碗 鸡蛋1个', 693, '35 78 22', '26', '增肌', ''),
        l('dinner', '鸡胸肉红薯饭', '鸡胸肉150g 红薯1个 米饭1碗', 620, '48 80 8', '18', '增肌,高蛋白', ''),
        l('snack', '牛奶香蕉', '纯牛奶1盒 香蕉1根', 227, '9 30 7', '5', '增肌,加餐', ''),
      ],
    ),
    RecipePack(
      name: '控糖参考',
      goalTag: '控糖,清淡',
      note: '日常饮食参考，请遵医嘱',
      builtin: true,
      lines: [
        l('breakfast', '鸡蛋牛奶', '鸡蛋1个 纯牛奶1盒', 203, '13 12 9', '5', '控糖', ''),
        l('lunch', '清蒸鱼拼青菜', '清蒸鱼1份 炒青菜1份 米饭半碗', 330, '30 30 8', '20', '控糖,清淡', ''),
        l('dinner', '豆腐青菜鸡蛋', '鸡蛋1个 炒青菜1份 豆腐100g', 250, '20 12 12', '10', '控糖,清淡', ''),
      ],
    ),
    RecipePack(
      name: '病号清淡参考',
      goalTag: '清淡,易消化',
      note: '仅日常饮食参考，不替代医疗建议；请遵医嘱',
      builtin: true,
      lines: [
        l('breakfast', '小米粥鸡蛋', '小米粥1碗 鸡蛋1个', 230, '10 32 6', '4', '清淡,病号', ''),
        l('lunch', '软饭青菜鱼', '米饭半碗 清蒸鱼1份 炒青菜1份', 300, '28 26 8', '18', '清淡,病号', ''),
        l('dinner', '鸡蛋面条', '面条1碗 鸡蛋1个 炒青菜1份', 480, '20 60 12', '10', '清淡,病号', ''),
      ],
    ),
  ];
}

/// 生成给外部 AI 的固定格式提示词（一键复制）。
String buildRecipePrompt({
  String goal = '均衡',
  int days = 3,
  Set<String> meals = const {'breakfast', 'lunch', 'dinner'},
  double? budgetPerMeal,
  String kcalNote = '',
  String avoid = '',
  String extra = '',
}) {
  final sb = StringBuffer();
  sb.writeln('你是一名营养食谱助手。请按下面的固定格式输出一份“食谱包”，方便我直接粘贴进 App 导入。');
  sb.writeln('参数：');
  sb.writeln('- 目标/标签：$goal');
  sb.writeln('- 天数：$days');
  sb.writeln('- 餐次：${meals.map((e) => mealNames[e] ?? e).join('、')}');
  if (budgetPerMeal != null) sb.writeln('- 每餐参考预算：¥${budgetPerMeal.toStringAsFixed(1)}');
  if (kcalNote.isNotEmpty) sb.writeln('- 营养参考：$kcalNote');
  if (avoid.isNotEmpty) sb.writeln('- 忌口：$avoid');
  if (extra.isNotEmpty) sb.writeln('- 其他要求：$extra');
  sb.writeln('- 优先使用常见家常食材，份量用克或常见量词（如 2个、1碗、200g）。');
  sb.writeln('');
  sb.writeln('输出格式（严格照抄，不要输出解释文字，每行一条食谱）：');
  sb.writeln('# 食谱包：{名称}');
  sb.writeln('# 目标/标签：{标签用逗号分隔}');
  sb.writeln('# 说明：{一句话说明，如“参考用，非医疗建议”}');
  sb.writeln('餐次 | 食谱名 | 食材分量 | 热量 | 蛋白 碳水 脂肪 | 参考金额 | 标签 | 备注');
  sb.writeln('早餐 | 鸡蛋牛奶燕麦 | 鸡蛋2个 牛奶250ml 燕麦40g | 420 | 24 45 12 | 6.5 | 高蛋白,均衡 | 简单做法备注');
  sb.writeln('');
  sb.writeln('要求：');
  sb.writeln('1. 餐次只能是 早餐/午餐/晚餐/加餐；');
  sb.writeln('2. 食材分量写清数量和单位；');
  sb.writeln('3. 热量与三大营养素尽量给出，不确定可留空；');
  sb.writeln('4. 参考金额写到分，不确定写“未标价”或留空；');
  sb.writeln('5. 不要包含任何医疗建议或治疗承诺，特殊人群食谱注明“请遵医嘱”；');
  sb.writeln('6. 只输出上述格式内容。');
  return sb.toString();
}
