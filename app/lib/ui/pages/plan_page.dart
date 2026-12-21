import 'package:flutter/material.dart';

import '../../core/logic.dart';
import '../../core/plan.dart';
import '../../state.dart';
import '../brand.dart';
import '../theme.dart';
import '../icons.dart';
import 'day_record.dart';
import 'plan_result_page.dart';
import 'profiles_page.dart';

/// 计划页（定稿 02、05 合并）：五步递进——部位 → 目标 → 时长 → 状态 → 器械，再生成计划。
/// 每一步只问一个问题，选完自动进入下一步；底栏可回退或直接生成。
class PlanPage extends StatefulWidget {
  const PlanPage({super.key, this.initialMuscle});
  final Muscle? initialMuscle;

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  static const _steps = ['练什么部位', '这次的目标', '能练多久', '今天状态', '有什么器械'];
  static const _stepIcons = [
    FmIcons.target,
    FmIcons.bolt,
    FmIcons.timer,
    FmIcons.sparkle,
    FmIcons.dumbbell,
  ];

  int _step = 0;
  Muscle? _muscle;
  Goal? _goal;
  int? _minutes;
  Energy? _energy;
  Equip? _equip;

  @override
  void initState() {
    super.initState();
    _muscle = widget.initialMuscle;
    final cg = app.activeCard.goal;
    _goal = const [Goal.strength, Goal.power, Goal.hypertrophy, Goal.functional].contains(cg)
        ? cg
        : app.goal;
    _minutes = app.minutes;
    _energy = app.energy;
    _equip = app.equip;
    // 入口带了部位就落在目标这步
    if (_muscle != null) _step = 1;
  }

  bool get _ready => _muscle != null && _goal != null && _minutes != null && _energy != null;

  void _choose(int index) {
    setState(() {
      switch (_step) {
        case 0:
          _muscle = Muscle.values[index];
        case 1:
          _goal = const [Goal.strength, Goal.power, Goal.hypertrophy, Goal.functional][index];
        case 2:
          _minutes = const [30, 45, 60, 90][index];
        case 3:
          _energy = Energy.values[index];
        default:
          _equip = index == 0 ? Equip.gym : Equip.bodyweight;
      }
    });
    if (_step < 4) {
      Future<void>.delayed(const Duration(milliseconds: 160), () {
        if (mounted) setState(() => _step += 1);
      });
    }
  }

  void _generate() {
    if (!_ready) return;
    app.goal = _goal!;
    app.energy = _energy!;
    app.equip = _equip ?? Equip.gym;
    app.muscle = _muscle!;
    app.minutes = _minutes!;
    app.persist();
    final candidates = [
      for (var v = 0; v < 3; v++)
        buildPlan(
          goal: _goal!,
          equip: app.equip,
          minutes: _minutes!,
          energy: _energy!,
          muscle: _muscle!,
          variant: v,
          bodyweight: app.bodyweight,
          last: app.lastWeights,
          extraEx: app.extraEx,
        ),
    ];
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PlanResultPage(
        candidates: candidates,
        input: PlanInput(
          muscle: _muscle!,
          goal: _goal!,
          minutes: _minutes!,
          energy: _energy!,
          equip: app.equip,
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    // 一天只练一次：这一天已经有记录，就把计划页换成当天的记录与复盘。
    final recs = app.workoutsOn(d);
    if (recs.isNotEmpty) return DayRecordView(day: d, records: recs);
    // 翻到别的日子且没有记录：不给向导，避免误以为可以补练。
    if (dateKey(d) != dateKey(DateTime.now())) return EmptyDayView(day: d);
    const wd = ['一', '二', '三', '四', '五', '六', '日'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        Text('周${wd[d.weekday - 1]} · ${d.month} 月 ${d.day} 日',
            style: caps(10, color: C.dim, ls: 2.0)),
        const SizedBox(height: 10),
        Text('今天想怎么练', style: fs(29, w: FontWeight.w800, h: 1.05, ls: -0.5)),
        const SizedBox(height: 8),
        Text('先说练哪儿，再定目标、时长、状态和器械——五步之后才轮到计划。',
            style: fs(12.5, color: C.muted, h: 1.65)),
        const SizedBox(height: 12),
        const TrainingCardEntry(),
        const SizedBox(height: 14),
        _progress(),
        const SizedBox(height: 14),
        _question(),
        if (_step > 0) ...[
          const SizedBox(height: 14),
          _stepsBack(),
        ],
        const SizedBox(height: 18),
        _footer(),
      ],
    );
  }

  Widget _progress() {
    return Row(children: [
      Text('第 ${_step + 1} 步 / 5', style: fs(10.5, color: C.orange, w: FontWeight.w700)),
      const SizedBox(width: 12),
      for (var i = 0; i < 5; i++)
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == 4 ? 0 : 6),
            child: AnimatedContainer(
              duration: M.dMicro,
              curve: M.ease,
              height: 3,
              decoration: BoxDecoration(
                color: i <= _step ? C.orange : C.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      const SizedBox(width: 12),
      Text(_steps[_step], style: fs(10.5, color: C.dim)),
    ]);
  }

  Widget _question() {
    final (title, hint, options) = switch (_step) {
      0 => (
          '练什么部位',
          '决定动作池；选全身则按腿胸背肩各取一个主项',
          [
            for (final m in const [
              Muscle.full,
              Muscle.chest,
              Muscle.back,
              Muscle.legs,
              Muscle.shoulders,
              Muscle.arms,
            ])
              (muscleLabel[m]!, muscleEn[m]!, FmIcons.target),
          ],
        ),
      1 => (
          '这次的目标',
          '目标决定组数、次数区间、强度与组间歇',
          [
            ('力量', 'STRENGTH · 3–6 次 · 85% 1RM · 休 180s', FmIcons.dumbbell),
            ('爆发', 'POWER · 3–5 次快速 · 60% · 休 150s', FmIcons.bolt),
            ('增肌', 'HYPERTROPHY · 8–12 次 · 70% · 休 90s', FmIcons.barbell),
            ('灵活功能', 'FUNCTIONAL · 10–15 次 · 单边与核心 · 休 60s', FmIcons.stretch),
          ],
        ),
      2 => (
          '能练多久',
          '按可用时间反算总组数，不是把计划硬塞进去',
          [
            ('30 分钟', '约 8–10 组', FmIcons.timer),
            ('45 分钟', '约 10–14 组', FmIcons.timer),
            ('60 分钟', '约 12–18 组', FmIcons.timer),
            ('90 分钟', '约 18–24 组', FmIcons.timer),
          ],
        ),
      3 => (
          '今天状态',
          '状态差就整体降 10% 重量，不做力竭',
          [
            ('精力好', '可以冲一组 PR', FmIcons.bolt),
            ('一般', '按计划走，留 1–2 次余力', FmIcons.sparkle),
            ('累', '重量 −10%，减掉最后一组', FmIcons.sleep),
          ],
        ),
      _ => (
          '有什么器械',
          '器械决定动作名称与负荷形式，不影响动作模式',
          [
            ('器械', '杠铃 / 哑铃 / 固定器械，重量可渐进', FmIcons.barbell),
            ('徒手', '自重与弹力带，按次数与难度进阶', FmIcons.stretch),
          ],
        ),
    };

    final cur = _indexOfSelected();
    return FmCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: C.orangeA12, shape: BoxShape.circle),
            child: Center(child: FmIcon(_stepIcons[_step], size: 16, color: C.orange)),
          ),
          const SizedBox(width: 10),
          Text(title, style: fs(15.5, w: FontWeight.w700, ls: 0.4)),
          const Spacer(),
          Text('单选', style: fs(10, color: C.dim, ls: 1.2)),
        ]),
        const SizedBox(height: 6),
        Text(hint, style: fs(11.5, color: C.dim, h: 1.55)),
        const SizedBox(height: 14),
        for (var i = 0; i < options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _option(options[i].$1, options[i].$2, options[i].$3,
                () => _choose(i), on: i == cur),
          ),
      ]),
    );
  }

  int _indexOfSelected() => switch (_step) {
        0 => const [Muscle.full, Muscle.chest, Muscle.back, Muscle.legs, Muscle.shoulders, Muscle.arms]
            .indexOf(_muscle ?? Muscle.full),
        1 => const [Goal.strength, Goal.power, Goal.hypertrophy, Goal.functional].indexOf(_goal ?? Goal.strength),
        2 => const [30, 45, 60, 90].indexOf(_minutes ?? 60),
        3 => const [Energy.good, Energy.normal, Energy.tired].indexOf(_energy ?? Energy.normal),
        _ => const [Equip.gym, Equip.bodyweight].indexOf(_equip ?? Equip.gym),
      };

  Widget _option(String name, String sub, String icon, VoidCallback tap, {required bool on}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(C.rBtn),
        child: AnimatedContainer(
          duration: M.dMicro,
          curve: M.ease,
          padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
          decoration: BoxDecoration(
            color: on ? C.orangeA12 : C.card2,
            borderRadius: BorderRadius.circular(C.rBtn),
            border: Border.all(color: on ? C.orange.withValues(alpha: 0.6) : C.line),
          ),
          child: Row(children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: on ? C.orange.withValues(alpha: 0.18) : C.line,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: FmIcon(icon, size: 16, color: on ? C.orange : C.muted)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: fs(14, w: FontWeight.w700, color: on ? C.orange : C.ink)),
                const SizedBox(height: 2),
                Text(sub, style: fs(10.5, color: C.dim, h: 1.4, ls: 0.6)),
              ]),
            ),
            if (on)
              const FmIcon(FmIcons.check, size: 16, color: C.orange, stroke: 2.2)
            else
              const FmIcon(FmIcons.chevronRight, size: 16, color: C.dim),
          ]),
        ),
      ),
    );
  }

  Widget _stepsBack() {
    final labels = <String>[
      if (_muscle != null) '部位·${muscleLabel[_muscle]}',
      if (_goal != null) '目标·${goalLabel[_goal]}',
      if (_minutes != null) '时长·$_minutes 分钟',
      if (_energy != null)
        '状态·${switch (_energy!) { Energy.good => '精力好', Energy.normal => '一般', Energy.tired => '累' }}',
      if (_equip != null) '器械·${_equip == Equip.gym ? '器械' : '徒手'}',
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('已选', style: caps(9.5, color: C.dim, ls: 2.0)),
      const SizedBox(height: 8),
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final c in labels) FmChip(c),
      ]),
    ]);
  }

  Widget _footer() {
    final canNext = switch (_step) {
      0 => _muscle != null,
      1 => _goal != null,
      2 => _minutes != null,
      3 => _energy != null,
      _ => true,
    };
    return Row(children: [
      if (_step > 0) ...[
        SizedBox(
          height: 52,
          width: 92,
          child: OutlinedButton(
            onPressed: () => setState(() => _step -= 1),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: C.line),
              foregroundColor: C.muted,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
              textStyle: fs(12.5, w: FontWeight.w600),
            ),
            child: const Text('上一步'),
          ),
        ),
        const SizedBox(width: 10),
      ],
      Expanded(
        child: SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: !canNext ? null : (_step < 4 ? () => setState(() => _step += 1) : _generate),
            style: FilledButton.styleFrom(
              backgroundColor: _step < 4 ? C.card2 : C.orange,
              foregroundColor: _step < 4 ? C.ink : C.onEmber,
              disabledBackgroundColor: C.card2,
              disabledForegroundColor: C.dim,
              side: BorderSide(color: _step < 4 ? C.line : Colors.transparent),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
              textStyle: fs(14, w: FontWeight.w700, ls: 1.0),
            ),
            child: Text(_step < 4 ? '下一步' : '生成计划'),
          ),
        ),
      ),
    ]);
  }
}
