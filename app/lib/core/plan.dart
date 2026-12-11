// 计划引擎：部位 × 目标 × 时长 × 器械 → 可执行计划
// 纯 Dart、无 Flutter 依赖，可被单测直接覆盖。
import 'dart:math' as math;

enum Goal { strength, hypertrophy, maintain, quick, power, functional }
enum Equip { gym, dumbbell, bodyweight }
enum Energy { good, normal, tired }

/// 训练部位。`full` = 全身（不指定部位时的兜底）。
enum Muscle { full, chest, back, legs, shoulders, arms, core }

const muscleLabel = <Muscle, String>{
  Muscle.full: '全身',
  Muscle.chest: '胸',
  Muscle.back: '背',
  Muscle.legs: '腿',
  Muscle.shoulders: '肩',
  Muscle.arms: '手臂',
  Muscle.core: '核心',
};

const muscleEn = <Muscle, String>{
  Muscle.full: 'FULL BODY',
  Muscle.chest: 'CHEST',
  Muscle.back: 'BACK',
  Muscle.legs: 'LEGS',
  Muscle.shoulders: 'SHOULDERS',
  Muscle.arms: 'ARMS',
  Muscle.core: 'CORE',
};

const goalEn = <Goal, String>{
  Goal.strength: 'STRENGTH',
  Goal.hypertrophy: 'HYPERTROPHY',
  Goal.maintain: 'MAINTAIN',
  Goal.quick: 'TIME-BOXED',
  Goal.power: 'POWER',
  Goal.functional: 'FUNCTIONAL',
};

const goalLabel = <Goal, String>{
  Goal.strength: '力量',
  Goal.hypertrophy: '增肌',
  Goal.maintain: '保持',
  Goal.quick: '时间少',
  Goal.power: '爆发',
  Goal.functional: '灵活功能',
};

/// 动作定义：一个动作键对应三种器械下的名字。
class ExDef {
  final String key;
  final String gym;
  final String db;
  final String bw;
  final double ratio; // 体重比，用于首练估算
  final bool bodyweight;
  final bool compound;
  const ExDef(this.key, this.gym, this.db, this.bw, this.ratio,
      {this.bodyweight = false, this.compound = false});

  String nameFor(Equip e) => switch (e) {
        Equip.gym => gym,
        Equip.dumbbell => db,
        Equip.bodyweight => bw,
      };
}

const catalog = <Muscle, List<ExDef>>{
  Muscle.chest: [
    ExDef('bench', '杠铃卧推', '哑铃卧推', '俯卧撑', 0.65, compound: true),
    ExDef('incline_db', '上斜杠铃卧推', '上斜哑铃卧推', '抬脚俯卧撑', 0.55),
    ExDef('fly', '绳索夹胸', '哑铃飞鸟', '宽距俯卧撑', 0.25),
    ExDef('dip', '双杠臂屈伸', '凳上臂屈伸', '凳上臂屈伸', 0.45),
  ],
  Muscle.back: [
    ExDef('row', '杠铃划船', '单臂哑铃划船', '反向划船', 0.75, compound: true),
    ExDef('pulldown', '高位下拉', '弹力带下拉', '毛巾下拉', 0.60),
    ExDef('seated_row', '坐姿绳索划船', '俯身哑铃划船', '反向划船', 0.55),
    ExDef('facepull', '面拉', '俯身反向飞鸟', '俯身 Y 字', 0.20),
    ExDef('pullup', '引体向上', '引体向上', '引体向上', 0.0, bodyweight: true, compound: true),
  ],
  Muscle.legs: [
    ExDef('squat', '杠铃深蹲', '高脚杯深蹲', '徒手深蹲', 0.90, compound: true),
    ExDef('legpress', '腿举', '哑铃箭步蹲', '单腿箱式蹲', 1.10, compound: true),
    ExDef('rdl', '罗马尼亚硬拉', '哑铃直腿硬拉', '单腿硬拉', 0.80),
    ExDef('legcurl', '腿弯举', '哑铃腿弯举', '臀桥滑行', 0.40),
    ExDef('calfraise', '站姿提踵', '哑铃提踵', '单腿提踵', 0.90),
  ],
  Muscle.shoulders: [
    ExDef('ohp', '站姿推举', '坐姿哑铃推举', '靠墙倒立撑', 0.40, compound: true),
    ExDef('lateral', '侧平举', '哑铃侧平举', '弹力带侧平举', 0.12),
    ExDef('reardelt', '反向飞鸟', '俯身飞鸟', '俯身 Y 字', 0.10),
    ExDef('upright', '直立划船', '哑铃直立划船', '靠墙肩推', 0.25),
  ],
  Muscle.arms: [
    ExDef('curl', '杠铃弯举', '哑铃弯举', '毛巾弯举', 0.25),
    ExDef('pushdown', '绳索下压', '哑铃颈后臂屈伸', '凳上臂屈伸', 0.30),
    ExDef('hammer', '锤式弯举', '哑铃锤式弯举', '反手引体', 0.18),
    ExDef('skull', '仰卧臂屈伸', '哑铃仰卧臂屈伸', '窄距俯卧撑', 0.22),
  ],
  Muscle.core: [
    ExDef('plank', '平板支撑', '平板支撑', '平板支撑', 0.0, bodyweight: true),
    ExDef('hanging', '悬垂举腿', '悬垂举腿', '仰卧举腿', 0.0, bodyweight: true),
    ExDef('crunch', '绳索卷腹', '负重卷腹', '卷腹', 0.15),
    ExDef('pallof', '帕洛夫推', '弹力带抗旋', '鸟狗式', 0.08),
  ],
};

class PlanBlock {
  final String name;
  final String ex;
  int sets;
  final String reps;
  final double? pct;
  final String note;
  final int rest;
  final bool main;
  final String source; // history | estimated | first | bodyweight
  final String lastHint; // 上次 60 / 上次 8/8/7/6 / 首次
  final bool optional;

  PlanBlock({
    required this.name,
    required this.ex,
    required this.sets,
    required this.reps,
    this.pct,
    this.note = '',
    this.rest = 90,
    this.main = false,
    this.source = 'estimated',
    this.lastHint = '',
    this.optional = false,
  });

  int get seconds => sets * (45 + rest);

  PlanBlock copyWith({int? sets, String? name, bool? optional}) => PlanBlock(
        name: name ?? this.name,
        ex: ex,
        sets: sets ?? this.sets,
        reps: reps,
        pct: pct,
        note: note,
        rest: rest,
        main: main,
        source: source,
        lastHint: lastHint,
        optional: optional ?? this.optional,
      );
}

class PlanResult {
  final String title;
  final List<PlanBlock> blocks;
  final int est;
  final List<String> notes;
  final Muscle muscle;
  final Goal goal;
  final List<String> why;
  final int weeklySets;

  PlanResult(this.title, this.blocks, this.est, this.notes,
      {this.muscle = Muscle.full,
      this.goal = Goal.hypertrophy,
      this.why = const [],
      this.weeklySets = 0});

  int get totalSets => blocks.fold(0, (a, b) => a + b.sets);
  String get subtitle =>
      '${muscleEn[muscle]} · ${blocks.length} 个动作 · $totalSets 组';
}

/// 起始重量估算（kg）：有历史按历史，无历史按体重比例并标注估算。
double? estimateWeight(PlanBlock b, double bodyweight, Map<String, double> last, Energy energy) {
  final pct = b.pct;
  if (pct == null) return null;
  final hist = last[b.ex];
  // 有历史：沿用上次实际工作重量；无历史：按体重比例 × 目标 %1RM 估算
  var w = hist ?? (bodyweight * ratioOf(b.ex) * pct / 100.0);
  final k = energy == Energy.tired ? 0.9 : (energy == Energy.good ? 1.0 : 0.95);
  w = w * k;
  return (w / 2.5).round() * 2.5;
}

double ratioOf(String ex) {
  for (final list in catalog.values) {
    for (final d in list) {
      if (d.key == ex) return d.ratio;
    }
  }
  return 0.5;
}

/// 上次记录 → 界面上的「上次 60」提示
String lastHintOf(String ex, Map<String, double> last) {
  final w = last[ex];
  return w == null ? '首次' : '上次 ${w % 1 == 0 ? w.toStringAsFixed(0) : w.toStringAsFixed(1)}';
}

class _Spec {
  final int n;
  final int sets;
  final String reps;
  final double pct;
  final int rest;
  const _Spec(this.n, this.sets, this.reps, this.pct, this.rest);
}

_Spec _spec(Goal g, int minutes) {
  if (minutes <= 25) {
    return switch (g) {
      Goal.strength => const _Spec(2, 3, '3–5 次', 82, 150),
      Goal.hypertrophy => const _Spec(2, 2, '8–12 次', 65, 60),
      Goal.maintain => const _Spec(2, 2, '6–10 次', 65, 60),
      Goal.quick => const _Spec(2, 2, '8–12 次', 60, 45),
      Goal.power => const _Spec(2, 3, '3–5 次 快速', 55, 120),
      Goal.functional => const _Spec(2, 2, '10–15 次', 55, 45),
    };
  }
  return switch (g) {
    Goal.strength => const _Spec(3, 4, '3–6 次', 85, 180),
    Goal.hypertrophy => const _Spec(4, 3, '8–12 次', 70, 90),
    Goal.maintain => const _Spec(3, 3, '6–10 次', 65, 75),
    Goal.quick => const _Spec(3, 3, '8–12 次', 62, 60),
    Goal.power => const _Spec(3, 5, '3–5 次 快速', 60, 150),
    Goal.functional => const _Spec(4, 3, '10–15 次', 55, 60),
  };
}

/// 生成计划时用户做的五个选择，用于「再生成几套」时保持一致。
class PlanInput {
  final Muscle muscle;
  final Goal goal;
  final int minutes;
  final Energy energy;
  final Equip equip;
  final bool pr;
  const PlanInput({
    required this.muscle,
    required this.goal,
    required this.minutes,
    required this.energy,
    required this.equip,
    this.pr = false,
  });
}

/// 按部位 + 目标 + 方案序号挑动作。
/// variant 0/1/2 给同一输入产出不同的动作组合，用于「再生成几套」。
List<ExDef> _pick(Muscle muscle, Goal goal, int variant) {
  if (muscle == Muscle.full) {
    var order = [Muscle.legs, Muscle.chest, Muscle.back, Muscle.shoulders, Muscle.arms];
    if (variant > 0) {
      order = [...order.sublist(variant % order.length), ...order.sublist(0, variant % order.length)];
    }
    final picked = <ExDef>[];
    for (final m in order) {
      final list = catalog[m]!;
      final compound = list.firstWhere((d) => d.compound, orElse: () => list.first);
      picked.add(compound);
    }
    if (goal == Goal.hypertrophy || goal == Goal.functional) {
      picked.add(catalog[Muscle.core]!.first);
    }
    return picked;
  }
  final list = catalog[muscle] ?? const <ExDef>[];
  if (variant == 0 || list.isEmpty) return List<ExDef>.from(list);
  final k = variant % list.length;
  return [...list.sublist(k), ...list.sublist(0, k)];
}

PlanResult buildPlan({
  required Goal goal,
  required Equip equip,
  required int minutes,
  required Energy energy,
  bool pr = false,
  double bodyweight = 75,
  Map<String, double> last = const {},
  Muscle muscle = Muscle.full,
  int variant = 0,
}) {
  final spec = _spec(goal, minutes);

  // 选择动作：指定部位取该部位轮换窗口；全身按 腿/胸/背/肩 各取主项
  final picked = _pick(muscle, goal, variant);
  // 同一输入的三种排法：基础 / 多一个动作 / 少一个动作但每组更多
  final delta = variant % 3;
  final wantN = delta == 1 ? spec.n + 1 : (delta == 2 ? spec.n - 1 : spec.n);
  final n = math.min(wantN, picked.length).clamp(1, 6);
  final chosen = picked.take(n).toList();
  final base = muscle == Muscle.full ? '全身' : muscleLabel[muscle]!;
  final title = '$base${goalLabel[goal]}日';

  var blocks = <PlanBlock>[];
  for (var i = 0; i < chosen.length; i++) {
    final d = chosen[i];
    final isMain = i == 0;
    final pct = isMain ? spec.pct + 2 : spec.pct;
    final source = d.bodyweight
        ? 'bodyweight'
        : (last.containsKey(d.key) ? 'history' : 'first');
    blocks.add(PlanBlock(
      name: d.nameFor(equip),
      ex: d.key,
      sets: spec.sets,
      reps: spec.reps,
      pct: d.bodyweight ? null : pct,
      rest: isMain ? spec.rest : math.max(45, spec.rest - 15),
      main: isMain,
      source: source,
      lastHint: d.bodyweight ? '自重' : lastHintOf(d.key, last),
      note: '',
    ));
  }

  // 时间反算：总组数上限 = (可用分钟 − 换项缓冲) / 单组均耗时
  if (delta == 2 && blocks.isNotEmpty) blocks.first.sets += 1;
  final restAvg =
      blocks.map((b) => b.rest).reduce((a, b) => a + b) / math.max(1, blocks.length);
  final cap = math.max(3, ((minutes - 5) * 60 / (45 + restAvg)).floor());
  while (blocks.fold(0, (a, b) => a + b.sets) > cap) {
    final shrinkable = blocks.where((b) => b.sets > 2).toList();
    if (shrinkable.isEmpty) break;
    shrinkable.last.sets -= 1;
  }
  // 组数不足时，末尾动作标「时间不够可跳过」
  var total = blocks.fold(0, (a, b) => a + b.sets);
  // 时间有余：把剩余时间折算成组数（每个动作最多 +2），避免 45 分钟只排 20 分钟的量
  var guard = 0;
  while (guard++ < 12 && total + blocks.length <= cap) {
    for (var i = 0; i < blocks.length; i++) {
      if (total + blocks.length > cap) break;
      if (blocks[i].sets >= spec.sets + 2) continue;
      blocks[i].sets += 1;
      total += 1;
    }
    if (blocks.every((b) => b.sets >= spec.sets + 2)) break;
  }
  total = blocks.fold(0, (a, b) => a + b.sets);
  if (total > cap && blocks.isNotEmpty) {
    blocks = [...blocks.take(blocks.length - 1), blocks.last.copyWith(optional: true)];
    total = blocks.fold(0, (a, b) => a + b.sets);
  }

  final est = (blocks.fold(0, (a, b) => a + b.seconds) / 60).round();
  final notes = <String>[];
  if (energy == Energy.tired) notes.add('状态一般：主项重量 −10%、不做力竭');
  if (pr && goal == Goal.strength && energy != Energy.good) notes.add('今天不适合冲 PR，已按技术组安排');
  if (equip != Equip.gym) {
    notes.add(equip == Equip.dumbbell ? '哑铃替代：重量按单手计，左右对称' : '自重替代：次数按能力微调，保留 2 次余力');
  }
  if (last.isEmpty) notes.add('起始重量为估算：按体重比例给出，旧伤或不适再减 20%');

  // Why this（生成理由，界面绿色卡）
  final why = <String>[];
  if (muscle != Muscle.full) {
    why.add('今天按你的选择只练${muscleLabel[muscle]}，不做全身堆量。');
  } else {
    why.add('没指定部位：按 腿/胸/背/肩 各一个主项排，避免只练上半身。');
  }
  why.add(switch (goal) {
    Goal.strength => '目标「力量」：主项 4 组 3–6 次，强度 85% 1RM，组间歇 180 秒。',
    Goal.power => '目标「爆发」：3–5 次快速发力，强度降到 60%，留下速度、不做到力竭。',
    Goal.hypertrophy => '目标「增肌」：8–12 次、70% 1RM，组间歇 90 秒，总容量优先。',
    Goal.functional => '目标「灵活功能」：10–15 次、单边与核心为主，组间歇 60 秒。',
    Goal.maintain => '目标「保持」：6–10 次中强度，维持容量不追进步。',
    Goal.quick => '时间少：8–12 次中强度，缩短组间休息。',
  });
  if (variant > 0) {
    why.add(switch (variant % 3) {
      1 => '这是第 ${variant + 1} 套备选：多放一个动作，单动作组数相应减少。',
      2 => '这是第 ${variant + 1} 套备选：少一个动作、主项多一组，更省换项时间。',
      _ => '这是第 ${variant + 1} 套备选：同一目标的另一种动作组合。',
    });
  }
  final histCount = blocks.where((b) => b.source == 'history').length;
  if (histCount > 0) {
    why.add('$histCount 个动作有历史记录，起始重量直接沿用上次。');
  } else {
    why.add('这几个动作还没有记录，重量先按体重系数估，练完会自动记下。');
  }
  if (cap >= total) {
    why.add('可用 $minutes 分钟，按 ${blocks.length} 个动作排满 $total 组，实际约 $est 分钟。');
  } else {
    why.add('时间 $minutes 分钟 → 单组含休息约 ${(45 + restAvg).round()} 秒，反算 $total 组。');
  }

  final named = blocks;
  return PlanResult(title, named, est, notes,
      muscle: muscle, goal: goal, why: why, weeklySets: total);
}

String exName(String ex, Equip equip) {
  for (final list in catalog.values) {
    for (final d in list) {
      if (d.key == ex) return d.nameFor(equip);
    }
  }
  return ex;
}
