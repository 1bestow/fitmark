// 应用状态：单一数据源 + 持久化 + 组间计时 + 提醒调度
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'services/store.dart';
import 'core/logic.dart';
import 'core/plan.dart' as pe;
import 'services/notif.dart';

final app = AppState();

class AppState extends ChangeNotifier {
  bool ready = false;

  // 设置
  double targetKcal = 1574;
  double bodyweight = 77.0;
  double goalWeight = 72.0;
  pe.Goal goal = pe.Goal.hypertrophy;
  pe.Equip equip = pe.Equip.gym;
  int minutes = 60;
  pe.Energy energy = pe.Energy.normal;
  pe.Muscle muscle = pe.Muscle.full;
  /// 首页「换一个」用的方案序号（不持久化，重启回到第一套）
  int variant = 0;
  /// 首页样式：false=卡片版（当前），true=极简三线版（演示页样式）
  bool compactHome = false;
  int tab = 0; // 0 今日 1 计划 2 饮食 3 趋势 4 恢复

  // 数据
  final Map<String, List<FoodEntry>> foods = {};
  final List<WorkoutRecord> workouts = [];
  final List<WeightPoint> weights = [];

  /// 各动作上次用的重量（kg）：训练完成或手动改重量时写入，供计划页估算起始重量。
  final Map<String, double> lastWeights = {};

  // 选中日期（日期下拉）
  DateTime selected = dayStart(DateTime.now());

  // 组间休息
  int restLeft = 0;
  bool restRunning = false;
  Timer? _restTimer;

  // 训练会话：草稿存于状态层，离开训练页不丢
  pe.PlanResult? sessionPlan;
  DateTime? sessionStart;
  final Map<int, int> sessionDone = {}; // block 下标 → 已完成组数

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
        targetKcal = (m['tk'] as num?)?.toDouble() ?? targetKcal;
        bodyweight = (m['bw'] as num?)?.toDouble() ?? bodyweight;
        goalWeight = (m['gw'] as num?)?.toDouble() ?? goalWeight;
        minutes = (m['min'] as num?)?.toInt() ?? minutes;
        goal = pe.Goal.values[(m['g'] as num?)?.toInt() ?? pe.Goal.hypertrophy.index];
        equip = pe.Equip.values[(m['e'] as num?)?.toInt() ?? pe.Equip.gym.index];
        energy = pe.Energy.values[(m['en'] as num?)?.toInt() ?? pe.Energy.normal.index];
    muscle = pe.Muscle.values[(m['mu'] as num?)?.toInt() ?? pe.Muscle.full.index];
        compactHome = m['ch'] == true;
        final f = m['foods'] as Map<String, dynamic>? ?? {};
        f.forEach((k, v) => foods[k] = (v as List).map((e) => FoodEntry.fromJson(e as Map<String, dynamic>)).toList());
        final w = m['workouts'] as List? ?? [];
        workouts.addAll(w.map((e) => WorkoutRecord.fromJson(e as Map<String, dynamic>)));
        final wp = m['weights'] as List? ?? [];
        weights.addAll(wp.map((e) => WeightPoint.fromJson(e as Map<String, dynamic>)));
        final lw = m['lw'] as Map<String, dynamic>? ?? {};
        lw.forEach((k, v) => lastWeights[k] = (v as num).toDouble());
      } else {
        _seed();
      }
    } catch (_) {
      _seed();
    }
    ready = true;
    notifyListeners();
    _initNotif();
  }

  void _seed() {
    final now = DateTime.now();
    weights.add(WeightPoint(now, 77.0));
    weights.add(WeightPoint(now.subtract(const Duration(days: 3)), 77.6));
    weights.add(WeightPoint(now.subtract(const Duration(days: 7)), 77.9));
    workouts.add(WorkoutRecord('增肌日', 47, 295, ['胸', '背', '肩'], now.subtract(const Duration(days: 1, hours: 3))));
    workouts.add(WorkoutRecord('保持日', 32, 190, ['股四', '臀', '核心'], now.subtract(const Duration(days: 3))));
    final key = dateKey(now);
    foods[key] = [
      const FoodEntry('鸡胸肉', 200, 266, 62, 0, 6),
      const FoodEntry('米饭', 200, 232, 5.2, 51.8, 0.6),
    ];
    final y = dateKey(now.subtract(const Duration(days: 1)));
    foods[y] = [
      const FoodEntry('燕麦', 80, 311, 13.5, 53.0, 5.5),
      const FoodEntry('牛奶', 250, 135, 7.5, 8.5, 8.0),
      const FoodEntry('牛肉', 150, 375, 39, 0, 22.5),
    ];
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
        'tk': targetKcal, 'bw': bodyweight, 'gw': goalWeight, 'min': minutes,
        'g': goal.index, 'e': equip.index, 'en': energy.index, 'mu': muscle.index,
        'ch': compactHome,
        'foods': foods.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
        'workouts': workouts.map((e) => e.toJson()).toList(),
        'weights': weights.map((e) => e.toJson()).toList(),
        'lw': lastWeights,
      }));
      saveTrace = ok ? 'ok#$saveCount' : 'fail#$saveCount ${Store.lastError}';
    } catch (e) {
      Store.lastError = 'encode/write: $e';
      saveTrace = 'err#$saveCount $e';
    }
  }

  void persist() {
    _save();
    notifyListeners();
  }

  // ---- 当日三线 ----
  List<FoodEntry> foodsOn(DateTime d) => foods[dateKey(d)] ?? [];

  int intakeOn(DateTime d) => foodsOn(d).fold(0, (a, b) => a + b.kcal);
  double proteinOn(DateTime d) => foodsOn(d).fold(0.0, (a, b) => a + b.protein);
  double carbsOn(DateTime d) => foodsOn(d).fold(0.0, (a, b) => a + b.carbs);
  double fatOn(DateTime d) => foodsOn(d).fold(0.0, (a, b) => a + b.fat);

  int burnOn(DateTime d) => workouts
      .where((w) => dateKey(w.at) == dateKey(d))
      .fold(0, (a, b) => a + b.burn);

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
    final rec = WorkoutRecord(plan.title, minutes, burn, muscles, sessionStart ?? DateTime.now(),
        sets: sessionTotal, doneSets: done, rpe: rpe, pain: pain, note: note);
    // 记下这次各动作用的重量，下次生成时按「历史」估算
    for (final b in plan.blocks) {
      final w = pe.estimateWeight(b, bodyweight, lastWeights, energy);
      if (w != null) lastWeights[b.ex] = w;
    }
    workouts.add(rec);
    weights.add(WeightPoint(rec.at, bodyweight));
    sessionPlan = null;
    sessionStart = null;
    sessionDone.clear();
    stopRest();
    persist();
    return rec;
  }

  void cancelSession() {
    sessionPlan = null;
    sessionStart = null;
    sessionDone.clear();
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

  // ---- 组间休息 ----
  void startRest(int seconds) {
    _restTimer?.cancel();
    restLeft = seconds;
    restRunning = true;
    notifyListeners();
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      restLeft -= 1;
      if (restLeft <= 0) {
        t.cancel();
        restRunning = false;
        restLeft = 0;
        notif.restDone();
      }
      notifyListeners();
    });
  }

  void stopRest() {
    _restTimer?.cancel();
    restRunning = false;
    restLeft = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    notif.dispose();
    super.dispose();
  }
}
