import 'package:flutter/material.dart';
import '../../state.dart';
import '../ambient.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';
import '../components.dart' show WeightCurve;
import '../widgets/energy_dashboard.dart';
import '../widgets/settings_sheet.dart';
import '../../core/plan.dart';
import '../../core/logic.dart';
import 'train_page.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key, this.variant = 0});
  final int variant;

  String _recReason() {
    final p = app.recChoice;
    if (p.level == 'new') return '${p.group}还没练过，先记一次基线';
    final days = (p.hours / 24).floor();
    final ago = days <= 0 ? '今天' : '$days 天前';
    return p.level == 'green'
        ? '${p.group}上次 $ago，已恢复'
        : p.level == 'amber'
            ? '${p.group}上次 $ago，仍在恢复，重量已按状态下调'
            : '${p.group}上次 $ago，仍在恢复，建议轻量';
  }

  void _startRecommended(BuildContext context, PlanResult plan) {
    app.startSession(plan);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrainPage()));
  }

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    if (app.compactHome) {
      return _compact(context, d);
    }
    return _cards(context, d);
  }

  // ---------------- 公共：能量仪表舱 / 洞察 / 主任务 ----------------

  Widget _energy(BuildContext context, DateTime d) {
    if (!app.profileReady) return _profilePrompt(context);
    final l = app.linesOn(d);
    return FmCard(
      elevated: true,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: EnergyDashboard(
        intake: l.intake,
        burn: l.burn,
        budget: l.budget,
        targetKcal: app.targetKcal,
        carbs: app.carbsOn(d),
        carbsT: app.carbsTarget,
        protein: app.proteinOn(d),
        proteinT: app.proteinTarget,
        fat: app.fatOn(d),
        fatT: app.fatTarget,
      ),
    );
  }

  /// 资料不全时的占位：引导去设置填身体资料，而不是显示一个假的目标。
  Widget _profilePrompt(BuildContext context) {
    return FmCard(
      elevated: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(children: [
        const FmIcon(FmIcons.info, size: 18, color: C.orange),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('先补全身体资料', style: fs(14, w: FontWeight.w700)),
            const SizedBox(height: 3),
            Text('填性别、年龄、身高、体重和活动量，目标热量与三大营养素会按公式自动推算。',
                style: fs(11, color: C.dim, h: 1.45)),
          ]),
        ),
        const SizedBox(width: 8),
        FmChip('去填写', onTap: () => showSettingsPanel(context)),
      ]),
    );
  }

  /// 轻量洞察：每天最多一条；没有可信结论时返回 null，不硬凑。
  String? _insight(DateTime d) {
    if (!app.profileReady) return null;
    final prog = app.proteinOn(d);
    final recs = app.workoutsOn(d);
    if (recs.isNotEmpty) {
      final gap = app.proteinTarget - prog;
      if (gap > 10) return '今天训练已完成，蛋白质还差 ${gap.round()} g';
      return '今天训练已完成，营养基本跟上，注意休息';
    }
    if (app.intakeOn(d) == 0 && DateTime.now().hour >= 11) {
      return '今天还没有进餐记录，记一笔就能算出今天还剩多少';
    }
    final w = _weightTrend7();
    if (w.length >= 3) {
      final drop = w.first - w.last;
      if (drop > 0.3) return '最近一周体重下降 ${drop.toStringAsFixed(1)} kg，节奏稳定';
      if (drop < -0.3) return '最近一周体重回升 ${(-drop).toStringAsFixed(1)} kg，留意饮食';
    }
    return null;
  }

  Widget _insightRow(DateTime d) {
    final s = _insight(d);
    if (s == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
      child: Row(children: [
        const FmIcon(FmIcons.sparkle, size: 13, color: C.dim),
        const SizedBox(width: 7),
        Expanded(
          child: Text(s, style: fs(11.5, color: C.muted, h: 1.35)),
        ),
      ]),
    );
  }

  Widget _mainTask(BuildContext context, DateTime d) {
    final isToday = dateKey(d) == dateKey(DateTime.now());
    if (isToday && app.sessionActive) return _sessionCard(context);
    final recs = app.workoutsOn(d);
    if (recs.isNotEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _achievementCard(context, recs.first, isToday: isToday),
        if (isToday && recs.first.pain.isEmpty) ...[
          const SizedBox(height: 12),
          _recoveryCard(d, recs.first),
        ],
      ]);
    }
    if (!isToday) {
      return FmCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("DAY REVIEW", style: caps(9.5, color: C.dim, ls: 1.8)),
          const SizedBox(height: 10),
          Text('这一天没有训练记录', style: fs(16, w: FontWeight.w700)),
          const SizedBox(height: 5),
          Text('切换到今天可以开始一次训练。', style: fs(11.5, color: C.dim)),
        ]),
      );
    }
    return _focusCard(context, d);
  }

  // 状态 A：训练尚未开始
  Widget _focusCard(BuildContext context, DateTime d) {
    final plan = app.recommendedPlan();
    return FmCard(
      accent: true,
      elevated: true,
      tech: true,
      background: _FocusBackdrop(plan: plan),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('02', style: caps(9, color: C.dim, ls: 1.2)),
          Container(
            width: 14,
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            color: C.line,
          ),
          Text("TODAY'S FOCUS", style: caps(9.5, color: C.muted, ls: 1.9)),
          const Spacer(),
          const StatusDot(color: C.orange, size: 5),
          const SizedBox(width: 6),
          Text('按恢复推荐', style: fs(10.5, color: C.orange, w: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),
        Text(plan.title, style: fs(21, w: FontWeight.w800, ls: 0.4)),
        const SizedBox(height: 6),
        Text(
            '${plan.totalSets} 组 · 约 ${plan.est} 分钟 · ${plan.blocks.take(3).map((b) => b.name).join(' / ')}',
            style: fs(12, color: C.muted)),
        const SizedBox(height: 4),
        Text(_recReason(), style: fs(11.5, color: C.dim)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: C.orange,
                  foregroundColor: C.onEmber,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                  minimumSize: const Size.fromHeight(48),
                  textStyle: fs(13.5, w: FontWeight.w700, ls: 1.2)),
              onPressed: () => _startRecommended(context, plan),
              child: const Text('开始训练'),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                side: const BorderSide(color: C.line),
                foregroundColor: C.ink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                minimumSize: const Size(0, 48)),
            onPressed: app.nextVariant,
            child: const Text('换一个'),
          ),
        ]),
      ]),
    );
  }

  // 状态 B：训练进行中
  Widget _sessionCard(BuildContext context) {
    final plan = app.sessionPlan!;
    final done = app.sessionDoneSets;
    final total = app.sessionTotal;
    String curName = plan.blocks.isEmpty ? '' : plan.blocks.first.name;
    for (var i = 0; i < plan.blocks.length; i++) {
      if ((app.sessionDone[i] ?? 0) < plan.blocks[i].sets) {
        curName = plan.blocks[i].name;
        break;
      }
    }
    final remMin = ((total - done) * 2.2).round();
    return FmCard(
      accent: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const PulseDot(size: 6),
          const SizedBox(width: 7),
          Text('TRAINING SESSION', style: caps(9.5, color: C.dim, ls: 1.8)),
          const Spacer(),
          FmTag('进行中', kind: FmTagKind.info),
        ]),
        const SizedBox(height: 10),
        Text(plan.title, style: fs(20, w: FontWeight.w800, ls: 0.4)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text('$done', style: num(30, color: C.orange, w: FontWeight.w800)),
          Text(' / $total', style: num(14, color: C.muted, w: FontWeight.w600)),
          const SizedBox(width: 8),
          Text('组已完成', style: fs(11.5, color: C.muted)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 6,
            backgroundColor: C.line,
            valueColor: const AlwaysStoppedAnimation(C.orange),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Text('当前动作：$curName', style: fs(11.5, color: C.muted)),
          ),
          Text('剩余约 $remMin 分钟', style: fs(11, color: C.dim)),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                minimumSize: const Size.fromHeight(48),
                textStyle: fs(13.5, w: FontWeight.w700, ls: 1.2)),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const TrainPage())),
            child: const Text('继续训练'),
          ),
        ),
      ]),
    );
  }

  // 状态 C：训练已完成 → 成果卡
  Widget _achievementCard(BuildContext context, WorkoutRecord rec, {required bool isToday}) {
    final vol = rec.volume;
    final volText = vol <= 0 ? '—' : (vol >= 1000 ? '${(vol / 1000).toStringAsFixed(1)}t' : '${vol.round()}kg');
    return FmCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text("TODAY'S ACHIEVEMENT", style: caps(9.5, color: C.dim, ls: 1.8)),
          const Spacer(),
          FmTag('已完成', kind: FmTagKind.ok),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: C.ok.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const FmIcon(FmIcons.check, size: 20, color: C.ok),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rec.title, style: fs(18, w: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(isToday ? '今日训练已完成' : '这一天的训练已完成', style: fs(11.5, color: C.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _achStat('完成组数', '${rec.doneSets}'),
          _achStat('训练分钟', '${rec.minutes}'),
          _achStat('训练容量', volText),
        ]),
        const SizedBox(height: 12),
        Container(height: 0.5, color: C.line),
        const SizedBox(height: 8),
        Row(children: [
          Text('训练记录已保存', style: fs(10.5, color: C.dim)),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => app.goTab(1),
            child: Row(children: [
              Text('查看详情', style: fs(11.5, color: C.orange, w: FontWeight.w600)),
              const SizedBox(width: 2),
              const FmIcon(FmIcons.chevronRight, size: 13, color: C.orange),
            ]),
          ),
        ]),
      ]),
    );
  }

  Widget _achStat(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: num(20, w: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(label, style: fs(10, color: C.dim)),
        ]),
      );

  // 状态 D：训练后恢复重点
  Widget _recoveryCard(DateTime d, WorkoutRecord rec) {
    final gap = app.profileReady ? app.proteinTarget - app.proteinOn(d) : 0.0;
    final proteinText = !app.profileReady
        ? '补全身体资料后，这里按蛋白目标给出缺口'
        : (gap > 5 ? '根据今日营养记录，还差 ${gap.round()} g 蛋白' : '蛋白质已达标，今天不用再补');
    final recoveryText = rec.muscles.isEmpty
        ? '刚练完的部位 48 小时内再练要降量'
        : '${rec.muscles.join(' / ')} 刚练完，48 小时内再练要降量';
    return FmCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('RECOVERY & INSIGHT', style: caps(9.5, color: C.dim, ls: 1.8)),
          const Spacer(),
          FmTag('训练后', kind: FmTagKind.info),
        ]),
        const SizedBox(height: 10),
        Text('今天的恢复重点', style: fs(16, w: FontWeight.w700)),
        const SizedBox(height: 10),
        _recoveryRow(FmIcons.meal, '补充蛋白质', proteinText),
        const SizedBox(height: 10),
        _recoveryRow(FmIcons.sleep, '关注恢复', recoveryText),
      ]),
    );
  }

  Widget _recoveryRow(String icon, String title, String sub) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: C.card2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: C.line),
            ),
            alignment: Alignment.center,
            child: FmIcon(icon, size: 16, color: C.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: fs(12.5, w: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(sub, style: fs(11, color: C.dim, h: 1.35)),
            ]),
          ),
        ],
      );

  // ---------------- 两种布局 ----------------

  /// 极简版：细分隔线 + 大数字，不用卡片底（与演示页同构）
  Widget _compact(BuildContext context, DateTime d) {
    Widget section(String t, Widget child, {String? tail}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(t, style: caps(10.5, color: C.dim, ls: 2.2)),
              const Spacer(),
              if (tail != null) Text(tail, style: fs(11, color: C.dim)),
            ]),
            const SizedBox(height: 11),
            child,
          ]),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('今天', style: fs(24, w: FontWeight.w800, h: 1.0, ls: 0.5)),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('目标 + 运动 − 摄入 = 预算', style: fs(10.5, color: C.dim, ls: 0.2)),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        _energy(context, d),
        if (app.sessionActive == false && app.workoutsOn(d).isEmpty && dateKey(d) == dateKey(DateTime.now()))
          _insightRow(d),
        const SizedBox(height: 6),
        _weeklyFor(d),
        SlantDivider(height: 12),
        section(
          '今天的主任务',
          _mainTask(context, d),
          tail: app.sessionActive ? '进行中' : (app.workoutsOn(d).isNotEmpty ? '已完成' : '按恢复推荐'),
        ),
        SlantDivider(height: 12),
        section('体重', _weightSection(context)),
      ],
    );
  }

  Widget _cards(BuildContext context, DateTime d) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('今天', style: fs(25, w: FontWeight.w800, h: 1.0, ls: 0.5)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text('目标 + 运动 − 摄入 = 预算', style: fs(11, color: C.dim)),
          ),
        ]),
        const SizedBox(height: 12),
        _energy(context, d),
        _insightRow(d),
        const SizedBox(height: 12),
        _mainTask(context, d),
        const SizedBox(height: 12),
        FmCard(child: _weightSection(context)),
      ],
    );
  }

  Widget _weeklyFor(DateTime d) {
    // 卡片模式不放本周刻度；极简模式保留品牌元素
    return _weekly(d);
  }

  Widget _weightSection(BuildContext context) {
    final trend = _weightTrend7();
    if (app.bodyweight <= 0) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const FmIcon(FmIcons.scale, size: 17, color: C.muted),
          const SizedBox(width: 7),
          Text('体重', style: fs(14, w: FontWeight.w700, ls: 0.5)),
          const Spacer(),
          GestureDetector(
            onTap: () => _editWeight(context),
            behavior: HitTestBehavior.opaque,
            child: Row(children: [
              const FmIcon(FmIcons.edit, size: 14, color: C.orange),
              const SizedBox(width: 4),
              Text('记录', style: fs(12, color: C.orange, w: FontWeight.w600)),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        Text('还没有体重记录，点右上角记一次，才能算趋势和目标差。', style: fs(11.5, color: C.dim, h: 1.5)),
      ]);
    }
    final hasGoal = app.goalWeight > 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const FmIcon(FmIcons.scale, size: 17, color: C.muted),
        const SizedBox(width: 7),
        Text('体重', style: fs(14, w: FontWeight.w700, ls: 0.5)),
        const Spacer(),
        GestureDetector(
          onTap: () => _editWeight(context),
          behavior: HitTestBehavior.opaque,
          child: Row(children: [
            const FmIcon(FmIcons.edit, size: 14, color: C.orange),
            const SizedBox(width: 4),
            Text('记录', style: fs(12, color: C.orange, w: FontWeight.w600)),
          ]),
        ),
      ]),
      const SizedBox(height: 6),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        AnimatedCount(value: app.bodyweight, decimals: 1, style: num(36)),
        const SizedBox(width: 7),
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(hasGoal ? '公斤 · 目标 ${app.goalWeight.toStringAsFixed(0)}' : '公斤',
              style: fs(12, color: C.muted)),
        ),
        const Spacer(),
        if (hasGoal)
          FmTag('${app.bodyweight >= app.goalWeight ? '−' : '+'}${(app.bodyweight - app.goalWeight).abs().toStringAsFixed(1)} kg',
              kind: FmTagKind.ok),
      ]),
      const SizedBox(height: 8),
      if (trend.length >= 2) ...[
        WeightCurve(trend, goal: app.goalWeight, height: 46),
        const SizedBox(height: 4),
        Row(children: [
          Text('7 天前', style: fs(9.5, color: C.dim)),
          const Spacer(),
          if (hasGoal) Text('目标 ${app.goalWeight.toStringAsFixed(1)}', style: fs(9.5, color: C.dim)),
          if (hasGoal) const Spacer(),
          Text('今天', style: fs(9.5, color: C.dim)),
        ]),
        const SizedBox(height: 6),
      ],
      if (hasGoal) _ruler(app.bodyweight, app.goalWeight),
    ]);
  }

  /// 最近 7 天的体重序列（每天取当天最新一条，缺的天沿用前值；不足 2 天返回空）。
  List<double> _weightTrend7() {
    final today = dayStart(DateTime.now());
    final byDay = <String, double>{};
    for (final w in app.weights) {
      final k = dateKey(w.at);
      if (w.at.isBefore(today.subtract(const Duration(days: 7)))) continue;
      byDay[k] = w.kg;
    }
    final vals = <double>[];
    double? last;
    for (var i = 6; i >= 0; i--) {
      final k = dateKey(today.subtract(Duration(days: i)));
      if (byDay.containsKey(k)) last = byDay[k];
      if (last != null) vals.add(last);
    }
    if (vals.length < 2) return const [];
    return vals;
  }

  /// 本周训练刻度：断档不消失、只变灰（品牌元素）
  Widget _weekly(DateTime d) {
    final days = List.generate(7, (i) => d.subtract(Duration(days: 6 - i)));
    final vals = <double>[];
    for (final day in days) {
      final kcal = app.burnOn(day).toDouble();
      vals.add((kcal / 320).clamp(0.0, 1.0));
    }
    final labels = ['一', '二', '三', '四', '五', '六', '日'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('本周刻度', style: caps(10.5, color: C.dim, ls: 2.2)),
        const Spacer(),
        Text('${vals.where((v) => v > 0).length} / 7 天有训练', style: fs(10.5, color: C.dim)),
      ]),
      const SizedBox(height: 10),
      SizedBox(
        width: 7 * 21.0,
        child: Column(children: [
          TicksBar(values: vals, nowIndex: 6, height: 42, barWidth: 13),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                SizedBox(
                  width: 13,
                  child: Center(
                    child: Text(labels[days[i].weekday - 1],
                        style: fs(9.5, color: i == 6 ? C.ink : C.dim)),
                  ),
                ),
            ],
          ),
        ]),
      ),
    ]);
  }

  Widget _ruler(double current, double goal) {
    final ticks = List.generate(5, (i) => current + (goal - current) * i / 4);
    return SizedBox(
      height: 44,
      child: LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        return Stack(children: [
          Positioned(left: 0, right: 0, top: 20, child: Container(height: 1, color: C.line)),
          for (var i = 0; i < ticks.length; i++)
            Positioned(
              left: w * i / 4 - 24,
              top: 10,
              child: SizedBox(
                width: 48,
                child: Column(children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: i == 0 ? C.orange : C.bg,
                      border: Border.all(color: i == 0 ? C.orange : C.line, width: 2),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(ticks[i].toStringAsFixed(1), style: fs(9.5, color: C.dim)),
                ]),
              ),
            ),
        ]);
      }),
    );
  }

  Future<void> _editWeight(BuildContext context) async {
    final tc = TextEditingController(text: app.bodyweight.toStringAsFixed(1));
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.card,
        title: const Text('记录体重（公斤）'),
        content: TextField(
          controller: tc,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: '例如 76.8'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn))),
            onPressed: () => Navigator.pop(ctx, tc.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (v != null) {
      final kg = double.tryParse(v);
      if (kg != null && kg > 20 && kg < 300) app.setWeight(kg);
    }
  }
}


/// 今日重点卡的装饰背景：低透明度肌群/线框/卧推素材 + 左侧可读性渐变 + 左下橙色环境光。
class _FocusBackdrop extends StatelessWidget {
  final PlanResult plan;
  const _FocusBackdrop({required this.plan});

  String _asset() {
    final names = plan.blocks.map((b) => b.name).join(' ');
    if (names.contains('卧推')) return 'assets/img/bench.png';
    switch (plan.muscle) {
      case Muscle.chest:
        return 'assets/img/chest.png';
      case Muscle.back:
      case Muscle.shoulders:
      case Muscle.arms:
        return 'assets/img/shoulder.png';
      default:
        return 'assets/img/wireframe.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          right: -16,
          top: -10,
          bottom: -10,
          width: 210,
          child: Opacity(
            opacity: 0.34,
            child: Image.asset(_asset(), fit: BoxFit.contain, alignment: Alignment.centerRight),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                C.cardTop.withValues(alpha: 0.96),
                C.cardTop.withValues(alpha: 0.80),
                C.cardTop.withValues(alpha: 0.0),
              ],
              stops: const [0, 0.46, 0.92],
            ),
          ),
        ),
        Positioned(
          left: -70,
          bottom: -100,
          child: Container(
            width: 230,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [C.orange.withValues(alpha: 0.15), C.orange.withValues(alpha: 0.0)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
