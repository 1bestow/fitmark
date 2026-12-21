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

/// 次数区间的代表值（训练量估算用）：取区间中点。
int repsMid(String reps) => switch (reps) {
      '6-10' => 8,
      '5-8' => 6,
      '10-15' => 12,
      '12-15' => 12,
      '8-12' => 10,
      _ => 10,
    };

/// 宽屏/卡片副标题用的部位名。
const muscleFull = <Muscle, String>{
  Muscle.full: '全身',
  Muscle.chest: '胸部',
  Muscle.back: '背部',
  Muscle.legs: '腿部',
  Muscle.shoulders: '肩部',
  Muscle.arms: '手臂',
  Muscle.core: '核心',
};

/// 目测主项肌群（动作卡片副标题「主项 · 股四头肌 / 臀大肌」用）。
const primaryMuscles = <String, String>{
  // 胸
  'bench': '胸大肌 / 三角肌前束 / 肱三头肌',
  'incline': '胸大肌上束 / 三角肌前束',
  'decline': '胸大肌下束 / 肱三头肌',
  'fly': '胸大肌',
  'peck': '胸大肌',
  'dip': '胸大肌下束 / 肱三头肌',
  'pullover': '胸大肌 / 前锯肌',
  'machine_press': '胸大肌',
  'cable_cross': '胸大肌',
  // 背
  'row': '背阔肌 / 斜方肌 / 肱二头肌',
  'pulldown': '背阔肌',
  'seated_row': '背阔肌 / 菱形肌',
  'tbar': '背阔肌 / 斜方肌',
  'pullup': '背阔肌 / 肱二头肌',
  'facepull': '斜方肌 / 三角肌后束',
  'straight_arm': '背阔肌',
  'row_machine': '背阔肌 / 菱形肌',
  'shrug': '斜方肌上束',
  'goodmorning': '腘绳肌 / 竖脊肌',
  // 腿
  'squat': '股四头肌 / 臀大肌',
  'front_squat': '股四头肌',
  'legpress': '股四头肌 / 臀大肌',
  'rdl': '腘绳肌 / 臀大肌',
  'legcurl': '腘绳肌',
  'lunge': '股四头肌 / 臀大肌',
  'hack': '股四头肌',
  'calf': '小腿三头肌',
  'hipthrust': '臀大肌 / 腘绳肌',
  'leg_ext': '股四头肌',
  // 肩
  'ohp': '三角肌 / 肱三头肌',
  'press_db': '三角肌',
  'lateral': '三角肌中束',
  'front_raise': '三角肌前束',
  'reardelt': '三角肌后束',
  'upright': '斜方肌 / 三角肌中束',
  'facepull_sh': '三角肌后束',
  'shrug_sh': '斜方肌',
  'yraise': '斜方肌下束',
  // 手臂
  'curl': '肱二头肌',
  'pushdown': '肱三头肌',
  'hammer': '肱肌 / 肱桡肌',
  'skull': '肱三头肌',
  'preacher': '肱二头肌',
  'close_grip': '肱三头肌',
  'cable_curl': '肱二头肌',
  'overhead_ext': '肱三头肌',
  'wrist': '前臂屈肌',
  // 核心
  'plank': '腹横肌 / 腹直肌',
  'hanging': '腹直肌 / 髂腰肌',
  'crunch': '腹直肌',
  'pallof': '腹斜肌',
  'roll': '腹直肌',
  'side_plank': '腹斜肌',
  'deadbug': '腹横肌',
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
    ExDef('incline', '上斜杠铃卧推', '上斜哑铃卧推', '抬脚俯卧撑', 0.55),
    ExDef('decline', '下斜杠铃卧推', '下斜哑铃卧推', '高位俯卧撑', 0.60),
    ExDef('fly', '绳索夹胸', '哑铃飞鸟', '宽距俯卧撑', 0.25),
    ExDef('peck', '蝴蝶机夹胸', '哑铃窄距卧推', '钻石俯卧撑', 0.35),
    ExDef('dip', '双杠臂屈伸', '凳上臂屈伸', '凳上臂屈伸', 0.45),
    ExDef('pullover', '直臂上拉', '哑铃上拉', '仰卧屈臂上拉', 0.30),
    ExDef('machine_press', '坐姿推胸', '哑铃单臂卧推', '靠墙俯卧撑', 0.60),
    ExDef('cable_cross', '高位绳索夹胸', '弹力带夹胸', '弹力带夹胸', 0.20),
  ],
  Muscle.back: [
    ExDef('row', '杠铃划船', '单臂哑铃划船', '反向划船', 0.75, compound: true),
    ExDef('pulldown', '高位下拉', '弹力带下拉', '毛巾下拉', 0.60),
    ExDef('seated_row', '坐姿绳索划船', '俯身哑铃划船', '反向划船', 0.55),
    ExDef('tbar', 'T 杠划船', '俯身单臂划船', '桌下划船', 0.70),
    ExDef('pullup', '引体向上', '引体向上', '引体向上', 0.0, bodyweight: true, compound: true),
    ExDef('facepull', '面拉', '俯身反向飞鸟', '俯身 Y 字', 0.20),
    ExDef('straight_arm', '直臂下压', '哑铃仰卧上拉', '弹力带下压', 0.25),
    ExDef('row_machine', '器械划船', '哑铃耸肩划船', '脚抬高反向划船', 0.60),
    ExDef('shrug', '杠铃耸肩', '哑铃耸肩', '提肩', 0.60),
    ExDef('goodmorning', '早安式', '哑铃早安式', '臀桥', 0.50),
  ],
  Muscle.legs: [
    ExDef('squat', '杠铃深蹲', '高脚杯深蹲', '徒手深蹲', 0.90, compound: true),
    ExDef('front_squat', '前蹲', '哑铃前蹲', '箱子蹲', 0.80),
    ExDef('legpress', '腿举', '哑铃箭步蹲', '单腿箱式蹲', 1.10, compound: true),
    ExDef('rdl', '罗马尼亚硬拉', '哑铃直腿硬拉', '单腿硬拉', 0.80),
    ExDef('legcurl', '腿弯举', '哑铃腿弯举', '臀桥滑行', 0.40),
    ExDef('lunge', '保加利亚分腿蹲', '哑铃分腿蹲', '后撤步蹲', 0.65),
    ExDef('hack', '哈克深蹲', '哑铃台阶蹲', '靠墙静蹲', 0.70),
    ExDef('calf', '站姿提踵', '哑铃提踵', '单腿提踵', 0.90),
    ExDef('hipthrust', '臀推', '哑铃臀推', '单腿臀桥', 0.90),
    ExDef('leg_ext', '腿屈伸', '哑铃直腿抬高', '慢速靠墙静蹲', 0.35),
  ],
  Muscle.shoulders: [
    ExDef('ohp', '站姿推举', '坐姿哑铃推举', '靠墙倒立撑', 0.40, compound: true),
    ExDef('press_db', '器械肩推', '哑铃阿诺德推举', '下斜俯卧撑', 0.35),
    ExDef('lateral', '侧平举', '哑铃侧平举', '弹力带侧平举', 0.12),
    ExDef('front_raise', '前平举', '哑铃前平举', '抬臂', 0.12),
    ExDef('reardelt', '反向飞鸟', '俯身飞鸟', '俯身 Y 字', 0.10),
    ExDef('upright', '直立划船', '哑铃直立划船', '靠墙肩推', 0.25),
    ExDef('facepull_sh', '绳索面拉', '弹力带面拉', '俯身 W 字', 0.15),
    ExDef('shrug_sh', '杠铃耸肩', '哑铃耸肩', '提肩', 0.55),
    ExDef('yraise', 'Y 字举', '哑铃 Y 字举', '俯卧 Y 字', 0.08),
  ],
  Muscle.arms: [
    ExDef('curl', '杠铃弯举', '哑铃弯举', '毛巾弯举', 0.25),
    ExDef('pushdown', '绳索下压', '哑铃颈后臂屈伸', '凳上臂屈伸', 0.30),
    ExDef('hammer', '锤式弯举', '哑铃锤式弯举', '反手引体', 0.18),
    ExDef('skull', '仰卧臂屈伸', '哑铃仰卧臂屈伸', '窄距俯卧撑', 0.22),
    ExDef('preacher', '牧师凳弯举', '哑铃集中弯举', '单臂弯举', 0.20),
    ExDef('close_grip', '窄距卧推', '哑铃窄距卧推', '钻石俯卧撑', 0.55),
    ExDef('cable_curl', '绳索弯举', '哑铃交替弯举', '弹力带弯举', 0.18),
    ExDef('overhead_ext', '颈后臂屈伸', '哑铃颈后臂屈伸', '窄距俯卧撑', 0.20),
    ExDef('wrist', '腕弯举', '哑铃腕弯举', '握力捏', 0.08),
  ],
  Muscle.core: [
    ExDef('plank', '平板支撑', '平板支撑', '平板支撑', 0.0, bodyweight: true),
    ExDef('hanging', '悬垂举腿', '悬垂举腿', '仰卧举腿', 0.0, bodyweight: true),
    ExDef('crunch', '绳索卷腹', '负重卷腹', '卷腹', 0.15),
    ExDef('pallof', '帕洛夫推', '弹力带抗旋', '鸟狗式', 0.08),
    ExDef('roll', '腹肌轮', '哑铃腹肌轮', '跪姿收腹', 0.15),
    ExDef('side_plank', '侧平板', '侧平板', '侧平板', 0.0, bodyweight: true),
    ExDef('deadbug', '死虫式', '死虫式', '死虫式', 0.0, bodyweight: true),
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

  /// 换掉其中一行动作后重算总时长与总组数（标题与理由保持不变）。
  PlanResult replacedBlock(int index, PlanBlock b) {
    final list = [...blocks];
    if (index < 0 || index >= list.length) return this;
    list[index] = b;
    final est2 = (list.fold(0, (a, x) => a + x.seconds) / 60).round();
    return PlanResult(title, list, est2, notes,
        muscle: muscle,
        goal: goal,
        why: why,
        weeklySets: list.fold(0, (a, x) => a + x.sets));
  }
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

/// 按部位 + 方案序号挑动作。
/// 变体从动作池里按 `索引 % 3 == variant % 3` 取，所以同一输入的三套方案
/// 用的是**不同动作**，而不是同一批动作换顺序。
List<ExDef> _pick(Muscle muscle, Goal goal, int variant,
    [Map<String, List<String>> templates = const {}]) {
  final r = variant % 3;
  // 训练卡模板优先：模板里列出的动作（按 key 或任意器械名匹配）排在前面
  List<ExDef> prefer(Muscle m, List<ExDef> list) {
    final want = templates[m.name] ?? const <String>[];
    if (want.isEmpty) return list;
    final hit = <ExDef>[];
    for (final w in want) {
      for (final d in list) {
        if ((d.key == w || d.gym == w || d.db == w || d.bw == w) && !hit.contains(d)) hit.add(d);
      }
    }
    if (hit.isEmpty) return list;
    return [...hit, ...list.where((d) => !hit.contains(d))];
  }

  List<ExDef> window(List<ExDef> list, int n) {
    final pool = <ExDef>[for (var i = 0; i < list.length; i++) if (i % 3 == r) list[i]];
    if (pool.isEmpty) return list.take(n).toList();
    return pool.take(n).toList();
  }

  if (muscle == Muscle.full) {
    var order = [Muscle.legs, Muscle.chest, Muscle.back, Muscle.shoulders, Muscle.arms];
    if (variant > 0) {
      final k = variant % order.length;
      order = [...order.sublist(k), ...order.sublist(0, k)];
    }
    final picked = <ExDef>[];
    for (final m in order) {
      final list = prefer(m, catalog[m]!);
      final w = window(list, 1);
      picked.add(w.isEmpty ? list.first : w.first);
    }
    if (goal == Goal.hypertrophy || goal == Goal.functional) {
      final core = window(prefer(Muscle.core, catalog[Muscle.core]!), 1);
      if (core.isNotEmpty) picked.add(core.first);
    }
    return picked;
  }
  final list = prefer(muscle, catalog[muscle] ?? const <ExDef>[]);
  if (list.isEmpty) return const <ExDef>[];
  return window(list, list.length);
}

PlanBlock extraBlock(String ex, {required Goal goal, required Equip equip, required int minutes, Map<String, double> last = const {}}) {
  final spec = _spec(goal, minutes);
  final d = exDefOf(ex);
  final name = d == null ? ex : d.nameFor(equip);
  final bw = d?.bodyweight ?? false;
  return PlanBlock(
    name: name,
    ex: ex,
    sets: spec.sets,
    reps: spec.reps,
    pct: bw ? null : spec.pct,
    rest: spec.rest,
    main: false,
    source: bw ? 'bodyweight' : (last.containsKey(ex) ? 'history' : 'first'),
    lastHint: bw ? '自重' : lastHintOf(ex, last),
  );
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
  Map<String, List<String>> templates = const {},
  List<String> extraEx = const [],
}) {
  final spec = _spec(goal, minutes);

  // 选择动作：指定部位取该部位轮换窗口；全身按 腿/胸/背/肩 各取主项
  final picked = _pick(muscle, goal, variant, templates);
  // 同一输入的三种排法：基础 / 多一个动作 / 少一个动作但每组更多
  final delta = variant % 3;
  final wantN = delta == 1 ? spec.n + 1 : (delta == 2 ? spec.n - 1 : spec.n);
  final n = math.min(wantN, picked.length).clamp(1, 6);
  final chosen = picked.take(n).toList();
  final base = muscle == Muscle.full ? '全身' : '${muscleLabel[muscle]}部';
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
  // 加练同步：用户设为「以后计划也加练」的动作，追加在计划末尾
  for (final ex in extraEx) {
    if (blocks.any((b) => b.ex == ex)) continue;
    final d = exDefOf(ex);
    if (d == null) continue;
    blocks.add(PlanBlock(
      name: d.nameFor(equip),
      ex: ex,
      sets: spec.sets,
      reps: spec.reps,
      pct: d.bodyweight ? null : spec.pct,
      rest: math.max(45, spec.rest - 15),
      main: false,
      source: d.bodyweight ? 'bodyweight' : (last.containsKey(ex) ? 'history' : 'first'),
      lastHint: d.bodyweight ? '自重' : lastHintOf(ex, last),
    ));
  }
  total = blocks.fold(0, (a, b) => a + b.sets);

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

/// 动线分析目前只覆盖三大项：卧推 / 深蹲 / 硬拉。返回对应 lift key 或 null。
String? liftOf(String ex) {
  switch (ex) {
    case 'bench':
    case 'incline':
    case 'decline':
    case 'close_grip':
      return 'bench';
    case 'squat':
    case 'front_squat':
    case 'hack':
      return 'squat';
    case 'rdl':
      return 'deadlift';
  }
  return null;
}

const liftLabel = {'bench': '卧推', 'squat': '深蹲', 'deadlift': '硬拉'};

String exName(String ex, Equip equip) {
  for (final list in catalog.values) {
    for (final d in list) {
      if (d.key == ex) return d.nameFor(equip);
    }
  }
  return ex;
}

/// 某动作所属部位。
Muscle? muscleOf(String ex) {
  for (final e in catalog.entries) {
    for (final d in e.value) {
      if (d.key == ex) return e.key;
    }
  }
  return null;
}

ExDef? exDefOf(String ex) {
  for (final list in catalog.values) {
    for (final d in list) {
      if (d.key == ex) return d;
    }
  }
  return null;
}

/// 同部位的其他动作：用于「单独换一个动作」。
/// 有颜色的动作池就是这一层的来源，换的时候不跨部位。
List<ExDef> alternativesFor(String ex, {int limit = 8}) {
  final m = muscleOf(ex);
  if (m == null) return const <ExDef>[];
  return catalog[m]!.where((d) => d.key != ex).take(limit).toList();
}

/// 把计划里的一行换成另一个动作，保留组数/次数/强度与主项标记。
PlanBlock swapBlock(PlanBlock b, ExDef d, Equip equip, Map<String, double> last) {
  final source = d.bodyweight
      ? 'bodyweight'
      : (last.containsKey(d.key) ? 'history' : 'first');
  return PlanBlock(
    name: d.nameFor(equip),
    ex: d.key,
    sets: b.sets,
    reps: b.reps,
    pct: d.bodyweight ? null : b.pct,
    note: b.note,
    rest: b.rest,
    main: b.main,
    source: source,
    lastHint: d.bodyweight ? '自重' : lastHintOf(d.key, last),
    optional: b.optional,
  );
}
