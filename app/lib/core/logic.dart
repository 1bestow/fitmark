// 数据与计算：食物、宏量、三线、周报、恢复。纯 Dart。
import 'dart:math' as math;

/// 餐次：顺序即一天中的顺序；[meal] 为空表示未分组（老数据）。
const mealKeys = ['breakfast', 'lunch', 'dinner', 'snack'];
const mealNames = {'breakfast': '早餐', 'lunch': '午餐', 'dinner': '晚餐', 'snack': '加餐'};

String mealName(String key) => mealNames[key] ?? key;

/// 按当前时间猜默认餐次。
String defaultMealFor(DateTime t) {
  final h = t.hour;
  if (h >= 4 && h < 10) return 'breakfast';
  if (h >= 10 && h < 15) return 'lunch';
  if (h >= 16 && h < 21) return 'dinner';
  return 'snack';
}

class FoodEntry {
  final String name;
  final double grams;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// 餐次（breakfast/lunch/dinner/snack）；老数据为空串，归到「其他」。
  final String meal;

  /// 进食时间：当天分钟数（0-1439），-1 表示未填。
  final int time;

  const FoodEntry(this.name, this.grams, this.kcal, this.protein, this.carbs, this.fat,
      {this.meal = '', this.time = -1});

  FoodEntry copyWith({String? name, double? grams, int? kcal, double? protein, double? carbs, double? fat, String? meal, int? time}) =>
      FoodEntry(name ?? this.name, grams ?? this.grams, kcal ?? this.kcal, protein ?? this.protein,
          carbs ?? this.carbs, fat ?? this.fat,
          meal: meal ?? this.meal, time: time ?? this.time);

  String get timeText {
    if (time < 0) return '';
    final h = time ~/ 60, m = time % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
        'n': name, 'g': grams, 'k': kcal, 'p': protein, 'c': carbs, 'f': fat,
        'm': meal, 't': time,
      };
  factory FoodEntry.fromJson(Map<String, dynamic> j) => FoodEntry(
      j['n'] as String, (j['g'] as num).toDouble(), (j['k'] as num).toInt(),
      (j['p'] as num).toDouble(), (j['c'] as num).toDouble(), (j['f'] as num).toDouble(),
      meal: j['m'] as String? ?? '', time: (j['t'] as num?)?.toInt() ?? -1);
}

class WorkoutRecord {
  final String title;
  final int minutes;
  final int burn;
  final List<String> muscles;
  final DateTime at;
  final int sets; // 计划总组数
  final int doneSets; // 实际完成组数
  final int rpe; // 主观强度 1-10；0 = 未填
  final String pain; // 疼痛标记，如「无」「膝 · 3/10」
  final String note;
  final double volume; // 本次训练容量（kg，按完成组 × 次数 × 重量估算；0 = 未记录）
  final List<String> exs; // 本次包含的动作 key（用于动线分析限定三大项）
  const WorkoutRecord(this.title, this.minutes, this.burn, this.muscles, this.at,
      {this.sets = 0, this.doneSets = 0, this.rpe = 0, this.pain = '', this.note = '', this.volume = 0, this.exs = const []});
  WorkoutRecord copyWith({int? rpe, String? pain, String? note}) => WorkoutRecord(
        title, minutes, burn, muscles, at,
        sets: sets, doneSets: doneSets, rpe: rpe ?? this.rpe, pain: pain ?? this.pain, note: note ?? this.note,
        volume: volume, exs: exs,
      );
  Map<String, dynamic> toJson() => {
        't': title, 'm': minutes, 'b': burn, 'mu': muscles, 'at': at.toIso8601String(),
        's': sets, 'ds': doneSets, 'r': rpe, 'p': pain, 'n': note, 'v': volume,
        'x': exs,
      };
  factory WorkoutRecord.fromJson(Map<String, dynamic> j) => WorkoutRecord(
      j['t'] as String, (j['m'] as num).toInt(), (j['b'] as num).toInt(),
      (j['mu'] as List).cast<String>(), DateTime.parse(j['at'] as String),
      sets: (j['s'] as num?)?.toInt() ?? 0,
      doneSets: (j['ds'] as num?)?.toInt() ?? 0,
      rpe: (j['r'] as num?)?.toInt() ?? 0,
      pain: j['p'] as String? ?? '',
      note: j['n'] as String? ?? '',
      volume: (j['v'] as num?)?.toDouble() ?? 0,
      exs: (j['x'] as List?)?.cast<String>() ?? const []);
}

/// 有氧运动记录：MET 法估算消耗，计入当天「锻炼」一栏。
class CardioEntry {
  final String type;
  final int minutes;
  final int kcal;
  final DateTime at;
  const CardioEntry(this.type, this.minutes, this.kcal, this.at);
  Map<String, dynamic> toJson() => {'t': type, 'm': minutes, 'k': kcal, 'at': at.toIso8601String()};
  factory CardioEntry.fromJson(Map<String, dynamic> j) => CardioEntry(
      j['t'] as String, (j['m'] as num).toInt(), (j['k'] as num).toInt(),
      DateTime.parse(j['at'] as String));
}

class WeightPoint {
  final DateTime at;
  final double kg;
  const WeightPoint(this.at, this.kg);
  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'kg': kg};
  factory WeightPoint.fromJson(Map<String, dynamic> j) =>
      WeightPoint(DateTime.parse(j['at'] as String), (j['kg'] as num).toDouble());
}

/// 食物库（每 100g）：kcal / 蛋白 / 碳水 / 脂肪
const foodTable = <String, List<double>>{
  '鸡胸肉': [133, 31, 0, 3],
  '米饭': [116, 2.6, 25.9, 0.3],
  '全麦面包': [247, 9, 41, 3.4],
  '鸡蛋': [144, 13.3, 2.8, 9.5],
  '牛奶': [54, 3, 3.4, 3.2],
  '燕麦': [389, 16.9, 66.3, 6.9],
  '牛肉': [250, 26, 0, 15],
  '三文鱼': [208, 20, 0, 13],
  '西兰花': [34, 2.8, 6.6, 0.4],
  '苹果': [52, 0.3, 13.8, 0.2],
  '香蕉': [89, 1.1, 22.8, 0.3],
  '鸡蛋清': [52, 10.9, 0.7, 0.2],
};

/// 文本 → 食物条目：支持「鸡胸肉 200g」「米饭150克」「鸡蛋2个」
FoodEntry? parseFood(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final num = RegExp(r'(\d+(\.\d+)?)').firstMatch(t);
  final grams = num == null ? null : double.parse(num.group(1)!);
  String? key;
  for (final k in foodTable.keys) {
    if (t.contains(k)) {
      key = k;
      break;
    }
  }
  if (key == null) return null;
  var g = grams ?? 100;
  if (t.contains('个')) {
    if (key == '鸡蛋') {
      g = 50 * (grams ?? 1);
    } else if (key == '鸡蛋清') {
      g = 33 * (grams ?? 1);
    } else if (key == '苹果') {
      g = 200 * (grams ?? 1);
    } else if (key == '香蕉') {
      g = 120 * (grams ?? 1);
    }
  }
  final v = foodTable[key]!;
  final ratio = g / 100.0;
  return FoodEntry(key, g, (v[0] * ratio).round(), v[1] * ratio, v[2] * ratio, v[3] * ratio);
}

/// 三线：预算 B = 目标 T + 运动 E − 摄入 G；目标线 I；还可吃 R = B − I
class Lines {
  final int target, burn, intake;
  const Lines(this.target, this.burn, this.intake);
  int get budget => target + burn - intake;
  int get remaining => budget;
}

/// 周报行
class WeekRow {
  final DateTime date;
  final int food, burn, remain;
  final double protein;
  const WeekRow(this.date, this.food, this.burn, this.remain, this.protein);
}

/// 体重标尺：起点→目标 分 5 个刻度（含起止）
List<double> weightRuler(double start, double goal) {
  final n = 4;
  return List.generate(n + 1, (i) => start + (goal - start) * i / n);
}

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);

/// 恢复：距上次训练的小时数 → 红/黄/绿
class MuscleState {
  final String name;
  final double hours; // 距上次训练小时数；从未训练 = 999
  const MuscleState(this.name, this.hours);
  String get level => hours < 48 ? 'red' : (hours < 72 ? 'amber' : 'green');
  String get label => hours < 48 ? '训练中' : (hours < 72 ? '恢复中' : (hours > 900 ? '未记录' : '可训练'));
}

const muscleNames = ['胸', '背', '肩', '肱二', '肱三', '核心', '臀', '股四', '腘绳', '小腿'];

/// 训练强度 → 恢复窗口（小时）：力量 72，增肌 48，保持 24
int recoveryWindow(String title) => title.contains('力量') ? 72 : (title.contains('增肌') ? 48 : 24);

int clampInt(int v, int lo, int hi) => math.max(lo, math.min(hi, v));
