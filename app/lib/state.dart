// 应用状态：单一数据源 + 持久化 + 组间计时 + 提醒调度
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'services/store.dart';
import 'core/logic.dart';
import 'core/plan.dart' as pe;
import 'core/nutrition.dart';
import 'core/mood.dart';
import 'core/food_db.dart';
import 'core/recipes.dart';
import 'core/diet_parser.dart';
import 'core/profile.dart';
import 'core/tcard.dart';
import 'core/reward.dart';
import 'services/notif.dart';
import 'ui/theme.dart' show defaultThemeId, palettes, themeNotifier;

final app = AppState();

/// 首页「今日推荐」的候选：一个部位组 + 恢复状态。
/// level: new（没练过）/ green（≥72h，已恢复）/ amber（48–72h，恢复中）/ red（<48h，训练中）
class RecChoice {
  final String group;
  final pe.Muscle muscle;
  final double hours;
  final String level;
  const RecChoice(this.group, this.muscle, this.hours, this.level);
}

class AppState extends ChangeNotifier {
  bool ready = false;

  // 设置：身体资料（目标热量由公式推算，不手填）
  bool female = false;
  int age = 0;
  double heightCm = 0;
  int activity = 1; // 活动水平档位（1.2/1.375/1.55/1.725/1.9）
  double lossRate = 0.5; // 每周减重 kg
  double bodyweight = 0;
  double goalWeight = 0;
  bool get profileReady => bodyweight > 0 && heightCm > 0 && age > 0;

  TargetPlan get targetPlan => computeTargetPlan(
        female: female,
        weightKg: bodyweight,
        heightCm: heightCm,
        age: age,
        activity: activity,
        speedKg: lossRate,
        goalWeight: goalWeight,
      );
  double get targetKcal => profileReady ? targetPlan.target.toDouble() : 0;
  double get proteinTarget => profileReady ? targetPlan.protein.toDouble() : 0;
  double get carbsTarget => profileReady ? targetPlan.carbs.toDouble() : 0;
  double get fatTarget => profileReady ? targetPlan.fat.toDouble() : 0;
  pe.Goal goal = pe.Goal.hypertrophy;
  pe.Equip equip = pe.Equip.gym;
  int minutes = 60;
  pe.Energy energy = pe.Energy.normal;
  pe.Muscle muscle = pe.Muscle.full;
  /// 首页「换一个」用的方案序号（不持久化，重启回到第一套）
  int variant = 0;
  /// 首页样式：false=卡片版（当前），true=极简三线版（演示页样式）
  bool compactHome = false;
  /// 主题 id：whiteOrange（默认）/ blackOrange / blueOrange / blackPurple
  String themeId = defaultThemeId;
  int tab = 0; // 0 今日 1 计划 2 饮食 3 趋势 4 恢复

  // ---- 训练卡 ----
  final List<TrainingCard> cards = [...builtinTrainingCards];
  String activeCardId = builtinTrainingCards.first.id;
  TrainingCard get activeCard => cards.firstWhere((c) => c.id == activeCardId,
      orElse: () => builtinTrainingCards.first);

  // 角色卡档案：首次启用日期（id → yyyy-MM-dd）、用户评价（1..5 星）
  final Map<String, String> cardSince = {};
  final Map<String, int> cardRating = {};
  final Map<String, Uint8List> _builtinCovers = {};

  /// 某张卡的封面字节：自定义/导入卡取 base64，内置卡取打包资源。
  Uint8List? coverBytesOf(TrainingCard c) {
    if (c.cover.isNotEmpty) {
      try {
        return base64Decode(c.cover);
      } catch (_) {
        return null;
      }
    }
    if (c.coverAsset.isNotEmpty) return _builtinCovers[c.id];
    return null;
  }

  Future<void> _loadBuiltinCovers() async {
    for (final c in builtinTrainingCards) {
      if (c.coverAsset.isEmpty) continue;
      try {
        final data = await rootBundle.load(c.coverAsset);
        _builtinCovers[c.id] = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } catch (_) {}
    }
    notifyListeners();
  }

  // 数据
  final Map<String, List<FoodEntry>> foods = {};
  final List<WorkoutRecord> workouts = [];
  final List<WeightPoint> weights = [];
  final List<FoodItem> customFoods = [];
  final Map<String, MoodEntry> moods = {};

  // ---- 饮食模块（餐次/时间/量词/餐费/食谱） ----
  /// 餐次开销：yyyy-MM-dd → 餐次 → 分
  final Map<String, Map<String, int>> mealCosts = {};
  /// 用户全局量词标准：量词 → 克数
  final Map<String, int> unitOverrides = {};
  /// 按食物单独覆盖：食物名 → 量词 → 克数
  final Map<String, Map<String, int>> foodUnitOverrides = {};
  final List<String> foodFavorites = [];
  final List<String> foodRecents = [];
  final List<RecipePack> recipePacks = [];
  final List<String> recipeFavorites = [];

  // ---- 奖励 ----
  int income = 5000; // 可支配月收入（元），只在本机
  RewardGoal? reward;
  final List<LifeEntry> life = [];
  final List<Redemption> redemptions = [];

  /// 各动作上次用的重量（kg）：训练完成或手动改重量时写入，供计划页估算起始重量。
  final Map<String, double> lastWeights = {};

  /// 加练动作（用户勾选「以后计划也加」后持久化，生成计划时追加在末尾）
  final List<String> extraEx = [];

  /// 有氧运动记录
  final List<CardioEntry> cardio = [];

  // 选中日期（日期下拉）
  DateTime selected = dayStart(DateTime.now());

  // 组间休息（按结束时间戳计算，切后台/锁屏不会冻结）
  DateTime? restEndAt;
  int restTotal = 90;
  String? restLabel;
  bool overlayDenied = false;
  Timer? _restTimer;

  bool get restRunning => restEndAt != null && restEndAt!.isAfter(DateTime.now());
  int get restLeft {
    final e = restEndAt;
    if (e == null) return 0;
    final ms = e.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  // 训练会话：草稿存于状态层，离开训练页不丢
  pe.PlanResult? sessionPlan;
  DateTime? sessionStart;
  final Map<int, int> sessionDone = {}; // block 下标 → 已完成组数
  // 本次训练每组的重量覆盖：block 下标 → 组下标 → kg（未覆盖的组沿用基准/上次重量）
  final Map<int, Map<int, double>> sessionWeights = {};

  double? sessionWeightAt(int blockIndex, int setIndex, pe.PlanBlock b) =>
      sessionWeights[blockIndex]?[setIndex] ??
      pe.estimateWeight(b, bodyweight, lastWeights, energy);

  /// 修改当前组（及其后未完成组）的重量；已完成组不受影响。
  void setSessionWeights(int blockIndex,
      {required int fromSet, required int sets, required double kg, required bool onlyCurrent}) {
    final m = sessionWeights.putIfAbsent(blockIndex, () => {});
    if (onlyCurrent) {
      m[fromSet] = kg;
    } else {
      for (var s = fromSet; s < sets; s++) {
        m[s] = kg;
      }
    }
    notifyListeners();
  }

  bool get sessionActive => sessionPlan != null;
  int get sessionTotal =>
      sessionPlan?.blocks.fold<int>(0, (a, b) => a + b.sets) ?? 0;
  int get sessionDoneSets => sessionDone.values.fold(0, (a, b) => a + b);
  Duration get sessionElapsed =>
      sessionStart == null ? Duration.zero : DateTime.now().difference(sessionStart!);

  // 通知
  final NotifService notif = NotifService();
  bool notifReady = false;

  /// 首次启动写入 3 天演示数据，便于周报与恢复页有内容；用户记录一次即覆盖。
  Future<void> init() async {
    try {
      final raw = await Store.read();
      if (raw != null && raw.isNotEmpty) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        female = m['sex'] == 1;
        age = (m['age'] as num?)?.toInt() ?? 0;
        heightCm = (m['ht'] as num?)?.toDouble() ?? 0;
        activity = (m['act'] as num?)?.toInt() ?? 1;
        lossRate = (m['loss'] as num?)?.toDouble() ?? 0.5;
        bodyweight = (m['bw'] as num?)?.toDouble() ?? 0;
        goalWeight = (m['gw'] as num?)?.toDouble() ?? 0;
        minutes = (m['min'] as num?)?.toInt() ?? minutes;
        goal = pe.Goal.values[(m['g'] as num?)?.toInt() ?? pe.Goal.hypertrophy.index];
        equip = pe.Equip.values[(m['e'] as num?)?.toInt() ?? pe.Equip.gym.index];
        energy = pe.Energy.values[(m['en'] as num?)?.toInt() ?? pe.Energy.normal.index];
    muscle = pe.Muscle.values[(m['mu'] as num?)?.toInt() ?? pe.Muscle.full.index];
        compactHome = m['ch'] == true;
        final th = m['th'] as String?;
        themeId = (th != null && palettes.containsKey(th)) ? th : defaultThemeId;
        themeNotifier.value = themeId;
        for (final e in (m['cards'] as List? ?? [])) {
          try {
            final c = TrainingCard.fromJson(e, local: true);
            if (!cards.any((x) => x.id == c.id)) cards.add(c);
          } catch (_) {}
        }
        final ac = m['ac'] as String?;
        if (ac != null && cards.any((c) => c.id == ac)) activeCardId = ac;
        final cs = m['cs'] as Map? ?? {};
        cs.forEach((k, v) => cardSince[k.toString()] = v.toString());
        final cr = m['cr'] as Map? ?? {};
        cr.forEach((k, v) {
          if (v is num) cardRating[k.toString()] = v.toInt();
        });
        final f = m['foods'] as Map<String, dynamic>? ?? {};
        f.forEach((k, v) => foods[k] = (v as List).map((e) => FoodEntry.fromJson(e as Map<String, dynamic>)).toList());
        final w = m['workouts'] as List? ?? [];
        workouts.addAll(w.map((e) => WorkoutRecord.fromJson(e as Map<String, dynamic>)));
        final wp = m['weights'] as List? ?? [];
        weights.addAll(wp.map((e) => WeightPoint.fromJson(e as Map<String, dynamic>)));
        income = (m['inc'] as num?)?.toInt() ?? income;
        final rw = m['rw'] as Map<String, dynamic>?;
        if (rw != null) reward = RewardGoal.fromJson(rw);
        for (final e in (m['life'] as List? ?? [])) {
          life.add(LifeEntry.fromJson(e as Map<String, dynamic>));
        }
        for (final e in (m['red'] as List? ?? [])) {
          redemptions.add(Redemption.fromJson(e as Map<String, dynamic>));
        }
        final lw = m['lw'] as Map<String, dynamic>? ?? {};
        lw.forEach((k, v) => lastWeights[k] = (v as num).toDouble());
        for (final e in (m['cfoo'] as List? ?? [])) {
          try {
            final j = e as Map<String, dynamic>;
            final f = FoodItem(
              name: j['n'] as String,
              alias: (j['a'] as String?) ?? '',
              group: (j['g'] as String?) ?? '其他',
              kcal: (j['k'] as num).toInt(),
              protein: (j['p'] as num).toDouble(),
              carbs: (j['c'] as num).toDouble(),
              fat: (j['f'] as num).toDouble(),
              unitGrams: (j['u'] as num?)?.toInt() ?? 100,
              estimated: false,
              custom: true,
              units: j['un'] is Map
                  ? (j['un'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
                  : const {},
            );
            customFoods.add(f);
            FoodDb.registerCustom(f);
          } catch (_) {}
        }
        (m['mc'] as Map? ?? {}).forEach((k, v) {
          final mm = <String, int>{};
          (v as Map).forEach((mk, mv) {
            if (mv is num) mm[mk.toString()] = mv.toInt();
          });
          if (mm.isNotEmpty) mealCosts[k.toString()] = mm;
        });
        (m['uo'] as Map? ?? {}).forEach((k, v) {
          if (v is num) unitOverrides[k.toString()] = v.toInt();
        });
        (m['fuo'] as Map? ?? {}).forEach((k, v) {
          final mm = <String, int>{};
          (v as Map).forEach((uk, uv) {
            if (uv is num) mm[uk.toString()] = uv.toInt();
          });
          if (mm.isNotEmpty) foodUnitOverrides[k.toString()] = mm;
        });
        foodFavorites.addAll((m['faf'] as List? ?? []).map((e) => e.toString()));
        foodRecents.addAll((m['fre'] as List? ?? []).map((e) => e.toString()));
        recipeFavorites.addAll((m['rfav'] as List? ?? []).map((e) => e.toString()));
        for (final e in (m['recipes'] as List? ?? [])) {
          try {
            recipePacks.add(RecipePack.fromJson((e as Map).cast<String, dynamic>()));
          } catch (_) {}
        }
        (m['moods'] as Map? ?? {}).forEach((k, v) {
          final e = MoodEntry.fromJson(v);
          if (e != null) moods[k.toString()] = e;
        });
        extraEx.addAll((m['xex'] as List? ?? []).cast<String>());
        for (final e in (m['cardio'] as List? ?? [])) {
          try {
            cardio.add(CardioEntry.fromJson((e as Map).cast<String, dynamic>()));
          } catch (_) {}
        }
      }
    } catch (_) {
      // 解析失败按新用户处理，不写入任何演示数据
    }
    ready = true;
    notifyListeners();
    _initNotif();
    _loadBuiltinCovers();
  }

  Future<void> _initNotif() async {
    try {
      notifReady = await notif.init();
      if (notifReady) await notif.scheduleDaily(21, 0, '今天的三线还没收口');
    } catch (_) {
      notifReady = false;
    }
    notifyListeners();
  }

  int saveCount = 0;
  String saveTrace = '-';

  Future<void> _save() async {
    saveCount++;
    try {
      final ok = await Store.write(jsonEncode({
        'sex': female ? 1 : 0, 'age': age, 'ht': heightCm, 'act': activity, 'loss': lossRate,
        'bw': bodyweight, 'gw': goalWeight, 'min': minutes,
        'g': goal.index, 'e': equip.index, 'en': energy.index, 'mu': muscle.index,
        'ch': compactHome,
        'th': themeId,
        'cards': cards.where((c) => !c.isBuiltin).map((c) => c.toStoreJson()).toList(),
        'ac': activeCardId,
        'cs': cardSince,
        'cr': cardRating,
        'foods': foods.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
        'workouts': workouts.map((e) => e.toJson()).toList(),
        'weights': weights.map((e) => e.toJson()).toList(),
        'inc': income,
        'rw': reward?.toJson(),
        'life': life.map((e) => e.toJson()).toList(),
        'red': redemptions.map((e) => e.toJson()).toList(),
        'lw': lastWeights,
        'cfoo': customFoods.map((f) => f.toCustomJson()).toList(),
        'moods': moods.map((k, v) => MapEntry(k, v.toJson())),
        'mc': mealCosts,
        'uo': unitOverrides,
        'fuo': foodUnitOverrides,
        'faf': foodFavorites,
        'fre': foodRecents,
        'recipes': recipePacks.where((p) => !p.builtin).map((p) => p.toJson()).toList(),
        'rfav': recipeFavorites,
        'xex': extraEx,
        'cardio': cardio.map((e) => e.toJson()).toList(),
      }));
      saveTrace = ok ? 'ok#$saveCount' : 'fail#$saveCount ${Store.lastError}';
      if (!ok) _diag(saveTrace);
    } catch (e) {
      Store.lastError = 'encode/write: $e';
      saveTrace = 'err#$saveCount $e';
      _diag(saveTrace);
    }
  }

  /// 诊断用：把每次保存结果写到临时目录，便于在真机/桌面核对。
  void _diag(String line) {
    try {
      final f = File('${Directory.systemTemp.path}\\fitmark_save.log');
      f.writeAsStringSync('[${DateTime.now().toIso8601String()}] $line\n',
          mode: FileMode.append);
    } catch (_) {}
  }

  void persist() {
    _save();
    notifyListeners();
  }

  // ---- 奖励与票 ----
  bool hasWeightOn(DateTime d) =>
      weights.any((w) => dateKey(w.at) == dateKey(d));

  bool anyRecordOn(DateTime d) =>
      intakeOn(d) > 0 || burnOn(d) > 0 || hasWeightOn(d);

  /// 自律票：从奖励创建日到今天，每个有记录的日子 1 票。
  int get earnedTickets {
    final g = reward;
    if (g == null) return 0;
    return countQualifiedDays(
      start: g.createdAt,
      today: DateTime.now(),
      qualified: anyRecordOn,
    );
  }

  int get lifeTickets => life.fold(0, (a, b) => a + b.tickets);

  int get rewardProgress => earnedTickets + lifeTickets;

  int get rewardRemaining {
    final g = reward;
    if (g == null) return 0;
    return (g.tickets - rewardProgress).clamp(0, g.tickets);
  }

  bool get todayEarned => anyRecordOn(DateTime.now());

  void setReward(RewardGoal g) {
    reward = g;
    persist();
  }

  void removeReward() {
    reward = null;
    persist();
  }

  /// 记一笔生活票；返回实际记入的票数（受「剩余−1」限制）。
  int addLife({required String title, required String note, required int wanted, required int amount, required bool byAmount}) {
    final g = reward;
    if (g == null) return 0;
    final base = byAmount ? lifeTicketsForAmount(amount, income) : wanted;
    final v = capLifeEntry(base, rewardRemaining);
    if (v <= 0) return 0;
    life.add(LifeEntry(title: title, note: note, tickets: v, at: DateTime.now()));
    _checkDone();
    persist();
    return v;
  }

  void redeem({required String title, required int tickets}) {
    redemptions.add(Redemption(title: title, tickets: tickets, at: DateTime.now()));
    persist();
  }

  void _checkDone() {
    final g = reward;
    if (g == null || g.done) return;
    if (rewardProgress >= g.tickets) {
      g.doneAt = DateTime.now();
      redemptions.add(Redemption(title: g.title, tickets: g.tickets, at: DateTime.now()));
    }
  }

  // ---- 当日三线 ----
  List<FoodEntry> foodsOn(DateTime d) => foods[dateKey(d)] ?? [];

  int intakeOn(DateTime d) => foodsOn(d).fold(0, (a, b) => a + b.kcal);
  double proteinOn(DateTime d) => foodsOn(d).fold(0.0, (a, b) => a + b.protein);
  double carbsOn(DateTime d) => foodsOn(d).fold(0.0, (a, b) => a + b.carbs);
  double fatOn(DateTime d) => foodsOn(d).fold(0.0, (a, b) => a + b.fat);

  int burnOn(DateTime d) => workouts
          .where((w) => dateKey(w.at) == dateKey(d))
          .fold(0, (a, b) => a + b.burn) +
      cardioOn(d).fold(0, (a, b) => a + b.kcal);

  List<CardioEntry> cardioOn(DateTime d) => cardio
      .where((c) => dateKey(c.at) == dateKey(d))
      .toList()
    ..sort((a, b) => b.at.compareTo(a.at));

  void addCardio(CardioEntry e) {
    cardio.add(e);
    persist();
    notifyListeners();
  }

  void removeCardio(CardioEntry e) {
    cardio.remove(e);
    persist();
    notifyListeners();
  }

  /// 加练：把动作追加到当前训练会话；可选同步写入以后计划。
  void addSessionExtra(pe.PlanBlock b, {bool forFuture = false}) {
    final p = sessionPlan;
    if (p == null) return;
    final nb = [...p.blocks, b];
    sessionPlan = pe.PlanResult(p.title, nb,
        (nb.fold(0, (a, x) => a + x.seconds) / 60).round(), p.notes,
        muscle: p.muscle, goal: p.goal, why: p.why,
        weeklySets: nb.fold(0, (a, x) => a + x.sets));
    if (forFuture && !extraEx.contains(b.ex)) extraEx.add(b.ex);
    persist();
    notifyListeners();
  }

  /// 某一天的全部训练记录（新的在前）。用于计划页的「当天记录」视图。
  List<WorkoutRecord> workoutsOn(DateTime d) => workouts
      .where((w) => dateKey(w.at) == dateKey(d))
      .toList()
    ..sort((a, b) => b.at.compareTo(a.at));

  Lines linesOn(DateTime d) => Lines(targetKcal.round(), burnOn(d), intakeOn(d));

  int get streakDays {
    var n = 0;
    var cur = dayStart(DateTime.now());
    while (foods.containsKey(dateKey(cur)) || workouts.any((w) => dateKey(w.at) == dateKey(cur))) {
      n++;
      cur = cur.subtract(const Duration(days: 1));
      if (n > 365) break;
    }
    return n;
  }

  void addFood(FoodEntry e) {
    final k = dateKey(selected);
    foods.putIfAbsent(k, () => []).add(e);
    persist();
  }

  void removeFood(int index) {
    final k = dateKey(selected);
    final list = foods[k];
    if (list != null && index < list.length) {
      list.removeAt(index);
      persist();
    }
  }

  // ---- 饮食模块：量词 / 餐费 / 加减 / 收藏 / 最近 / 食谱 ----

  /// 解析某食物某量词的克数：按食物覆盖 > 食物自带 > 用户全局 > 内置 > 食物一份。
  int unitGramsFor(FoodItem f, String unit) {
    final perFood = foodUnitOverrides[f.name]?[unit];
    if (perFood != null) return perFood;
    final own = f.units[unit];
    if (own != null) return own;
    final g = unitOverrides[unit];
    if (g != null) return g;
    return fallbackUnitGrams(f, unit);
  }

  void setUnitOverride({String? foodName, required String unit, required int grams}) {
    if (grams <= 0) return;
    if (foodName == null) {
      unitOverrides[unit] = grams;
    } else {
      foodUnitOverrides.putIfAbsent(foodName, () => {})[unit] = grams;
    }
    persist();
    notifyListeners();
  }

  void clearUnitOverride({String? foodName, required String unit}) {
    if (foodName == null) {
      unitOverrides.remove(unit);
    } else {
      final m = foodUnitOverrides[foodName];
      if (m != null) {
        m.remove(unit);
        if (m.isEmpty) foodUnitOverrides.remove(foodName);
      }
    }
    persist();
    notifyListeners();
  }

  /// 解析一句自然语言（用当前量词标准）。
  DietParseResult parseDiet(String text) =>
      parseDietText(text, unitGrams: (f, u) => unitGramsFor(f, u));

  /// 餐次开销（分）。
  int mealCostOn(DateTime d, String meal) => mealCosts[dateKey(d)]?[meal] ?? 0;

  int dayCostOn(DateTime d) => (mealCosts[dateKey(d)] ?? {}).values.fold(0, (a, b) => a + b);

  int monthCostOn(DateTime ref) {
    final y = ref.year, m = ref.month;
    var s = 0;
    mealCosts.forEach((k, v) {
      if (k.startsWith('$y-${m.toString().padLeft(2, '0')}')) {
        s += v.values.fold(0, (a, b) => a + b);
      }
    });
    return s;
  }

  void setMealCost(DateTime d, String meal, int cents) {
    final k = dateKey(d);
    final m = mealCosts.putIfAbsent(k, () => {});
    if (cents <= 0) {
      m.remove(meal);
      if (m.isEmpty) mealCosts.remove(k);
    } else {
      m[meal] = cents;
    }
    persist();
    notifyListeners();
  }

  /// 修改/移动一条食物记录（改餐次、改份量、改时间）。
  void updateFood(int index, FoodEntry e) {
    final list = foods[dateKey(selected)];
    if (list == null || index < 0 || index >= list.length) return;
    list[index] = e;
    persist();
    notifyListeners();
  }

  void touchFoodRecent(String name) {
    foodRecents.remove(name);
    foodRecents.insert(0, name);
    while (foodRecents.length > 12) {
      foodRecents.removeLast();
    }
    persist();
  }

  void toggleFoodFavorite(String name) {
    if (!foodFavorites.remove(name)) foodFavorites.add(name);
    persist();
    notifyListeners();
  }

  // ---- 食谱包 ----
  List<RecipePack> allRecipePacks() => [...builtinRecipePacks(), ...recipePacks];

  /// 某天/某餐的食谱推荐（只筛选排序，不自动入账）。
  List<RecipeLine> recRecipes({String? meal, Set<String> tags = const {}, int? budgetCents}) {
    return recommendRecipes(
        packs: allRecipePacks(),
        meal: meal,
        tags: tags,
        budgetCents: budgetCents,
        favorites: recipeFavorites);
  }

  /// 导入食谱包文本：[新增或覆盖同名包, 错误列表]。
  List<dynamic> importRecipePack(String text, {bool overwrite = false}) {
    final res = parseRecipePack(text, unitGrams: (f, u) => unitGramsFor(f, u));
    final pack = res[0] as RecipePack?;
    final errs = res[1] as List<String>;
    if (pack == null) return [null, errs];
    final exist = recipePacks.indexWhere((p) => p.name == pack.name);
    if (exist >= 0) {
      if (!overwrite) {
        return [null, [...errs, '已有同名食谱包「${pack.name}」，选择覆盖或改名']];
      }
      recipePacks[exist] = pack;
    } else {
      recipePacks.add(pack);
    }
    persist();
    notifyListeners();
    return [pack, errs];
  }

  void setRecipeEnabled(RecipePack p, bool on) {
    final idx = recipePacks.indexOf(p);
    if (idx >= 0) {
      recipePacks[idx].enabled = on;
      persist();
      notifyListeners();
    }
  }

  void deleteRecipePack(RecipePack p) {
    recipePacks.remove(p);
    persist();
    notifyListeners();
  }

  void toggleRecipeFavorite(String title) {
    if (!recipeFavorites.remove(title)) recipeFavorites.add(title);
    persist();
    notifyListeners();
  }

  bool dishInRecent(String name) => foodRecents.contains(name);
  bool dishFavorite(String name) => foodFavorites.contains(name);

  /// 保存（或覆盖）一条自建食物。
  void saveCustomFood(FoodItem f) {
    customFoods.removeWhere((e) => e.name == f.name);
    customFoods.add(f);
    FoodDb.registerCustom(f);
    persist();
    notifyListeners();
  }

  void addWorkout(WorkoutRecord w) {
    workouts.add(w);
    weights.add(WeightPoint(w.at, bodyweight));
    persist();
  }

  // ---- 训练会话 ----
  void startSession(pe.PlanResult plan) {
    sessionPlan = plan;
    sessionStart = DateTime.now();
    sessionDone.clear();
    sessionWeights.clear();
    persist();
  }

  /// 记录一组完成；返回该动作的休息秒数（由调用方启动计时）。
  int markSessionSet(int blockIndex, int rest) {
    final plan = sessionPlan;
    if (plan == null || blockIndex < 0 || blockIndex >= plan.blocks.length) return 0;
    final max = plan.blocks[blockIndex].sets;
    final cur = sessionDone[blockIndex] ?? 0;
    if (cur < max) sessionDone[blockIndex] = cur + 1;
    persist();
    return rest;
  }

  /// 收口：写入训练记录并清空会话。rpe/pain/note 来自练后反馈。
  WorkoutRecord completeSession({int rpe = 0, String pain = '', String note = ''}) {
    final plan = sessionPlan!;
    final mins = sessionElapsed.inSeconds ~/ 60;
    final minutes = mins.clamp(1, 240);
    final done = sessionDoneSets;
    final burn = (minutes * 7).round();
    final List<String> muscles = switch (plan.muscle) {
      pe.Muscle.full => ['股四', '胸', '背', '肩', '核心'],
      pe.Muscle.chest => ['胸', '肱三'],
      pe.Muscle.back => ['背', '肱二'],
      pe.Muscle.legs => ['股四', '臀', '腘绳'],
      pe.Muscle.shoulders => ['肩'],
      pe.Muscle.arms => ['肱二', '肱三'],
      pe.Muscle.core => ['核心'],
    };
    // 训练容量：按已完成组 × 次数区中值 × 该组实际重量计算；自重动作不计入
    var vol = 0.0;
    for (var i = 0; i < plan.blocks.length; i++) {
      final b = plan.blocks[i];
      final dn = sessionDone[i] ?? 0;
      if (dn <= 0) continue;
      for (var k = 0; k < dn; k++) {
        final w = sessionWeightAt(i, k, b);
        if (w != null) vol += w * pe.repsMid(b.reps);
      }
    }
    final rec = WorkoutRecord(plan.title, minutes, burn, muscles, sessionStart ?? DateTime.now(),
        sets: sessionTotal, doneSets: done, rpe: rpe, pain: pain, note: note, volume: vol,
        exs: plan.blocks.map((b) => b.ex).toList());
    // 记下这次各动作最后一组的实际重量，下次生成时按「历史」估算
    for (var i = 0; i < plan.blocks.length; i++) {
      final b = plan.blocks[i];
      final dn = sessionDone[i] ?? 0;
      if (dn <= 0) continue;
      final w = sessionWeightAt(i, dn - 1, b);
      if (w != null) lastWeights[b.ex] = w;
    }
    workouts.add(rec);
    weights.add(WeightPoint(rec.at, bodyweight));
    sessionPlan = null;
    sessionStart = null;
    sessionDone.clear();
    sessionWeights.clear();
    stopRest();
    persist();
    return rec;
  }

  void cancelSession() {
    sessionPlan = null;
    sessionStart = null;
    sessionDone.clear();
    sessionWeights.clear();
    stopRest();
    persist();
  }

  void goTab(int i) {
    tab = i;
    notifyListeners();
  }

  void setCompactHome(bool v) {
    compactHome = v;
    persist();
  }

  /// 切换主题：立即生效并持久化（themeNotifier 驱动 MaterialApp 与页面重建）
  void setTheme(String id) {
    if (!palettes.containsKey(id) || id == themeId) return;
    themeId = id;
    themeNotifier.value = id;
    persist();
  }

  void setFeedback(int index, {int? rpe, String? pain, String? note}) {    if (index < 0 || index >= workouts.length) return;
    workouts[index] = workouts[index].copyWith(rpe: rpe, pain: pain, note: note);
    persist();
  }

  void setWeight(double kg) {
    bodyweight = kg;
    weights.add(WeightPoint(DateTime.now(), kg));
    persist();
  }

  /// 手动改某个动作的起始重量（计划页行内编辑）
  void nextVariant() {
    variant = (variant + 1) % 6;
    notifyListeners();
  }

  void setLastWeight(String ex, double kg) {
    lastWeights[ex] = kg;
    persist();
  }

  void setDate(DateTime d) {
    selected = dayStart(d);
    notifyListeners();
  }

  // ---- 周报 ----
  List<WeekRow> weekRows(DateTime anchor) {
    final rows = <WeekRow>[];
    for (var i = 6; i >= 0; i--) {
      final d = dayStart(anchor).subtract(Duration(days: i));
      final l = linesOn(d);
      rows.add(WeekRow(d, l.intake, burnOn(d), l.budget, proteinOn(d)));
    }
    return rows;
  }

  // ---- 恢复 ----
  List<MuscleState> muscleStates() {
    final now = DateTime.now();
    return muscleNames.map((m) {
      WorkoutRecord? last;
      for (final w in workouts) {
        if (w.muscles.contains(m) && (last == null || w.at.isAfter(last.at))) last = w;
      }
      final h = last == null ? 999.0 : now.difference(last.at).inMinutes / 60.0;
      return MuscleState(m, h);
    }).toList();
  }

  // ---- 今日推荐：按恢复状态 + 训练记录排序 ----
  static const _recGroups = <(String, pe.Muscle, List<String>)>[
    ('胸', pe.Muscle.chest, ['胸', '肱三']),
    ('背', pe.Muscle.back, ['背', '肱二']),
    ('腿', pe.Muscle.legs, ['股四', '臀', '腘绳', '小腿']),
    ('肩', pe.Muscle.shoulders, ['肩']),
    ('臂', pe.Muscle.arms, ['肱二', '肱三']),
    ('核心', pe.Muscle.core, ['核心']),
  ];

  /// 今日推荐的部位候选：已恢复（绿）优先，其次恢复中（黄），最后训练中（红）；
  /// 同档内按「距上次训练最久」优先；从未练过的排在同档末尾。
  List<RecChoice> recChoices() {
    final states = {for (final s in muscleStates()) s.name: s};
    final list = <RecChoice>[];
    final rot = activeCard.rotation;
    final groups = activeCard.isFullBody
        ? _recGroups
        : [for (final m in rot) ..._recGroups.where((g) => g.$2 == m)];
    for (final g in groups) {
      final hs = g.$3.map((p) => states[p]?.hours ?? 999.0).reduce((a, b) => a < b ? a : b);
      final level = hs > 900 ? 'new' : (hs >= 72 ? 'green' : (hs >= 48 ? 'amber' : 'red'));
      list.add(RecChoice(g.$1, g.$2, hs, level));
    }
    int rank(RecChoice c) => c.level == 'new' || c.level == 'green' ? 0 : (c.level == 'amber' ? 1 : 2);
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      // 同档：练过的按「更久没练」优先；未练过的排在同档末尾
      final ah = a.hours > 900 ? -1.0 : a.hours;
      final bh = b.hours > 900 ? -1.0 : b.hours;
      return bh.compareTo(ah);
    });
    return list;
  }

  RecChoice get recChoice {
    final c = recChoices();
    return c[variant % c.length];
  }

  /// 首页主任务：按恢复状态选部位 + 目标/器械/时长/状态/历史重量生成
  pe.PlanResult recommendedPlan() {
    final pick = recChoice;
    return pe.buildPlan(
      goal: activeCard.goal,
      equip: equip,
      minutes: minutes,
      energy: energy,
      muscle: pick.muscle,
      variant: variant,
      bodyweight: bodyweight > 0 ? bodyweight : 75,
      last: lastWeights,
      templates: activeCard.templates,
      extraEx: extraEx,
    );
  }

  // ---- 训练卡管理 ----
  void _touchCard(String id) {
    final now = DateTime.now();
    cardSince.putIfAbsent(id, () => dateKey(now));
  }

  String? _registerCard(TrainingCard card) {
    final exist = cards.where((c) => c.id == card.id).toList();
    if (exist.isNotEmpty && exist.first.isBuiltin) {
      return 'id「${card.id}」与内置训练卡冲突，请换一个 id';
    }
    cards.removeWhere((c) => c.id == card.id);
    cards.add(card);
    notifyListeners();
    persist();
    return null;
  }

  /// 导入训练卡 JSON 文本；返回 null 表示成功，否则是给用户看的错误信息。
  String? importCard(String text) {
    try {
      final card = TrainingCard.fromJson(jsonDecode(text));
      return _registerCard(_resolveImportId(_asImported(card)));
    } on FormatException catch (e) {
      return e.message;
    } catch (e) {
      return '不是合法的 JSON：$e';
    }
  }

  /// 导入 .tcard 角色卡包或 .json 文件（字节）；返回 null 表示成功。
  String? importCardBytes(Uint8List bytes) {
    try {
      final card = parseCardBytes(bytes);
      return _registerCard(_resolveImportId(_asImported(card)));
    } on TcardException catch (e) {
      return e.message;
    } on FormatException catch (e) {
      return e.message;
    } catch (e) {
      return '导入失败：$e';
    }
  }

  TrainingCard _resolveImportId(TrainingCard c) {
    // 与内置卡撞 id 时（例如别人导出的正是内置卡）改名保留为导入副本，不覆盖内置卡
    if (cards.any((x) => x.id == c.id && x.isBuiltin)) {
      final suffix = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
      return c.copyWith(id: '${c.id}-imp-$suffix');
    }
    return c;
  }

  TrainingCard _asImported(TrainingCard card) {
    // 外部导入的训练卡不能声称自己是内置卡；来源记为导入并保留衍生来源
    final src = card.source == 'builtin' ? 'imported' : card.source;
    return card.copyWith(
      source: src == 'imported' || src == 'custom' || src == 'merged' ? src : 'imported',
      origin: card.origin.isEmpty ? (card.author.isNotEmpty ? card.author : '外部导入') : card.origin,
      previous: null,
    );
  }

  void setActiveCard(String id) {
    if (!cards.any((c) => c.id == id)) return;
    activeCardId = id;
    _touchCard(id);
    notifyListeners();
    persist();
  }

  void deleteCard(String id) {
    if (id == activeCardId) return;
    cards.removeWhere((c) => c.id == id && !c.isBuiltin);
    cardSince.remove(id);
    cardRating.remove(id);
    notifyListeners();
    persist();
  }

  /// 保存自定义训练卡（基于某张卡的副本改字段），返回新卡 id。
  String saveCustomCard({
    required String baseId,
    required String name,
    required pe.Goal goal,
    required int freqMin,
    required int freqMax,
    required List<pe.Muscle> rotation,
    String? description,
    String? progression,
    String? version,
    String? cover,
    String? category,
  }) {
    final base = cards.firstWhere((c) => c.id == baseId, orElse: () => activeCard);
    final id = 'custom-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    final card = TrainingCard(
      id: id,
      name: name,
      author: '我',
      version: version ?? '1.0',
      description: description ?? '基于「${base.name}」修改：${base.description}',
      tags: [...base.tags, '自定义'],
      goal: goal,
      priorities: base.priorities,
      freqMin: freqMin,
      freqMax: freqMax,
      rotation: rotation,
      progression: progression ?? base.progression,
      recovery: base.recovery,
      restrictions: base.restrictions,
      source: 'custom',
      category: category ?? base.roleLabel,
      philosophy: base.philosophy,
      decisionRules: base.decisionRules,
      safety: base.safety,
      templates: base.templates,
      cover: cover ?? base.cover,
      origin: base.isBuiltin ? base.name : (base.origin.isNotEmpty ? base.origin : base.name),
    );
    cards.add(card);
    activeCardId = id;
    _touchCard(id);
    notifyListeners();
    persist();
    return id;
  }

  /// 更新一张非内置卡（保留上一版快照用于回退）。
  String? updateCustomCard(TrainingCard updated) {
    final i = cards.indexWhere((c) => c.id == updated.id);
    if (i < 0) return '找不到这张训练卡';
    if (cards[i].isBuiltin) return '内置训练卡不能直接修改，请创建衍生版本';
    final old = cards[i];
    final snap = old.toJson(includeCover: false)..remove('cover');
    final next = updated.copyWith(
      source: old.source,
      origin: old.origin,
      coverAsset: old.coverAsset,
      previous: old.previous == null ? {...snap, 'version': old.version} : old.previous,
    );
    cards[i] = next;
    notifyListeners();
    persist();
    return null;
  }

  /// 回退到上一版（仅一层）。
  void rollbackCard(String id) {
    final i = cards.indexWhere((c) => c.id == id);
    if (i < 0) return;
    final c = cards[i];
    final prev = c.previous;
    if (prev == null || c.isBuiltin) return;
    try {
      final restored = TrainingCard.fromJson(prev, local: false).copyWith(
        id: c.id,
        source: c.source,
        origin: c.origin,
        cover: c.cover,
        previous: null,
      );
      cards[i] = restored;
      notifyListeners();
      persist();
    } catch (_) {}
  }

  void rateCard(String id, int stars) {
    cardRating[id] = stars.clamp(1, 5);
    notifyListeners();
    persist();
  }

  /// 角色卡档案：从本卡首次启用起累计的训练数据（训练记录本身独立保存）。
  Map<String, dynamic> cardStats(String id) {
    final sinceStr = cardSince[id];
    DateTime? since;
    if (sinceStr != null) since = DateTime.tryParse(sinceStr);
    final now = DateTime.now();
    final start = since ?? now;
    final days = now.difference(start).inDays + 1;
    final rows = <WorkoutRecord>[];
    for (final w in workouts) {
      if (since == null || !w.at.isBefore(start)) rows.add(w);
    }
    final totalPlanned = rows.fold<int>(0, (a, w) => a + w.sets);
    final totalDone = rows.fold<int>(0, (a, w) => a + w.doneSets);
    final rate = totalPlanned > 0 ? totalDone / totalPlanned : null;
    double sumVol(DateTime from, DateTime to) => rows
        .where((w) => !w.at.isBefore(from) && w.at.isBefore(to))
        .fold<double>(0, (a, w) => a + w.volume);
    final recent = sumVol(now.subtract(const Duration(days: 28)), now.add(const Duration(days: 1)));
    final prior = sumVol(now.subtract(const Duration(days: 56)), now.subtract(const Duration(days: 28)));
    double? volumeDelta;
    if (recent > 0 && prior > 0) volumeDelta = (recent - prior) / prior;
    return {
      'since': sinceStr,
      'days': since == null ? null : days,
      'workouts': rows.length,
      'completion': rate,
      'recentVolume': recent,
      'volumeDelta': volumeDelta,
      'rating': cardRating[id],
      'hasData': rows.isNotEmpty,
    };
  }

  Future<Uint8List> exportTcardOf(TrainingCard card) async {
    return buildTcard(card, coverPng: coverBytesOf(card));
  }

  /// 把另一张卡与当前卡融合：保留当前卡的哲学/目标/频率，采纳另一张的轮换与进阶方式。
  String mergeWithActive(String otherId) {
    TrainingCard? other;
    for (final c in cards) {
      if (c.id == otherId) other = c;
    }
    if (other == null) return activeCardId;
    final base = activeCard;
    final id = 'merge-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    final tpl = <String, List<String>>{...base.templates};
    other.templates.forEach((k, v) => tpl.putIfAbsent(k, () => v));
    final card = TrainingCard(
      id: id,
      name: '${base.name} × ${other.name}',
      author: '我',
      version: '1.0',
      description: '融合自「${base.name}」与「${other.name}」：训练哲学与频率取前者，部位轮换与进阶方式取后者',
      tags: [...{...base.tags, ...other.tags, '融合'}],
      goal: base.goal,
      priorities: base.priorities,
      freqMin: base.freqMin,
      freqMax: base.freqMax,
      rotation: other.rotation,
      progression: other.progression,
      recovery: base.recovery,
      restrictions: [...{...base.restrictions, ...other.restrictions}],
      source: 'merged',
      category: base.roleLabel,
      philosophy: base.philosophy,
      decisionRules: base.decisionRules,
      safety: '${base.safety}\n\n${other.safety}'.trim(),
      templates: tpl,
      cover: base.cover,
      origin: '${base.name} × ${other.name}',
    );
    cards.add(card);
    activeCardId = id;
    _touchCard(id);
    notifyListeners();
    persist();
    return id;
  }

  // ---- 自建食物 ----
  void addCustomFood(FoodItem f) {
    customFoods.removeWhere((e) => e.name == f.name);
    customFoods.add(f);
    FoodDb.registerCustom(f);
    persist();
  }

  void removeCustomFood(String name) {
    customFoods.removeWhere((e) => e.name == name);
    FoodDb.removeCustom(name);
    persist();
  }

  // ---- 心情日记 ----
  MoodEntry? moodOn(DateTime d) => moods[dateKey(d)];

  void saveMood(DateTime d, int mood, String note) {
    moods[dateKey(d)] = MoodEntry(
      mood: mood.clamp(0, moodLabels.length - 1),
      note: note.trim(),
      savedAt: DateTime.now().toIso8601String(),
    );
    persist();
  }

  void removeMood(DateTime d) {
    moods.remove(dateKey(d));
    persist();
  }

  /// 全部清空，回到新用户初始状态（设置、食物、训练、体重、心情、奖励、训练卡）。
  void resetAll() {
    _restTimer?.cancel();
    _restTimer = null;
    restEndAt = null;
    restTotal = 90;
    restLabel = null;
    overlayDenied = false;
    notif.cancelRest();
    notif.overlayHide();
    sessionPlan = null;
    sessionStart = null;
    sessionDone.clear();
    sessionWeights.clear();
    female = false;
    age = 0;
    heightCm = 0;
    activity = 1;
    lossRate = 0.5;
    bodyweight = 0;
    goalWeight = 0;
    goal = pe.Goal.hypertrophy;
    equip = pe.Equip.gym;
    minutes = 60;
    energy = pe.Energy.normal;
    muscle = pe.Muscle.full;
    variant = 0;
    compactHome = false;
    themeId = defaultThemeId;
    themeNotifier.value = themeId;
    foods.clear();
    workouts.clear();
    weights.clear();
    lastWeights.clear();
    customFoods.clear();
    FoodDb.resetCustom();
    moods.clear();
    income = 5000;
    reward = null;
    life.clear();
    redemptions.clear();
    cards
      ..clear()
      ..addAll(builtinTrainingCards);
    activeCardId = builtinTrainingCards.first.id;
    cardSince.clear();
    cardRating.clear();
    selected = dayStart(DateTime.now());
    persist();
  }

  // ---- 组间休息 ----
  /// 开始组间休息：以「结束时间戳」为准，计时器只负责刷新与到点收尾。
  void startRest(int seconds, {String? label}) {
    _restTimer?.cancel();
    restEndAt = DateTime.now().add(Duration(seconds: seconds));
    restTotal = seconds;
    restLabel = label;
    overlayDenied = false;
    notifyListeners();
    _scheduleNativeRest(seconds);
    _restTimer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      final e = restEndAt;
      if (e == null) {
        t.cancel();
        return;
      }
      if (!e.isAfter(DateTime.now())) {
        t.cancel();
        _restTimer = null;
        _onRestDone();
      } else {
        notifyListeners();
        if (Platform.isAndroid) _refreshOverlay();
      }
    });
  }

  Future<void> _scheduleNativeRest(int seconds) async {
    if (!Platform.isAndroid) return;
    final label = restLabel ?? '该下一组了';
    await notif.scheduleRest(seconds, title: '休息结束', body: '$label · 该下一组了');
    final ok = await notif.overlayShow('刻练 · 休息 ${seconds}s · 点击返回训练');
    if (!ok) {
      overlayDenied = true;
      notifyListeners();
    }
  }

  Future<void> _refreshOverlay() async {
    await notif.overlayShow('刻练 · 休息 ${restLeft}s · 点击返回训练');
  }

  void _onRestDone() {
    restEndAt = null;
    notif.cancelRest();
    notif.overlayHide();
    notifyListeners();
  }

  /// App 回到前台时调用：若已到点，直接清零；否则继续走。
  void syncRest() {
    final e = restEndAt;
    if (e == null) return;
    if (!e.isAfter(DateTime.now())) {
      _restTimer?.cancel();
      _restTimer = null;
      _onRestDone();
    } else {
      notifyListeners();
    }
  }

  void stopRest() {
    _restTimer?.cancel();
    _restTimer = null;
    restEndAt = null;
    notif.cancelRest();
    notif.overlayHide();
    notifyListeners();
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    notif.cancelRest();
    notif.dispose();
    super.dispose();
  }
}
