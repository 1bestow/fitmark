import 'package:flutter/material.dart';

import '../../core/plan.dart';
import '../../state.dart';
import '../theme.dart';
import '../components.dart';
import '../icons.dart';

/// 练后反馈（定稿 05）：总览三数 + RPE（可空）+ 疼痛部位 + 备注。
class WorkoutSummaryPage extends StatefulWidget {
  const WorkoutSummaryPage({super.key});
  @override
  State<WorkoutSummaryPage> createState() => _WorkoutSummaryPageState();
}

class _WorkoutSummaryPageState extends State<WorkoutSummaryPage> {
  int? _rpe;
  final Set<String> _pain = {};
  final _note = TextEditingController();
  bool _saved = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = app.sessionPlan;
    if (p == null) {
      return const Scaffold(backgroundColor: C.bg, body: SizedBox.shrink());
    }
    final done = app.sessionDoneSets;
    final total = app.sessionTotal;
    final mins = app.sessionElapsed.inMinutes.clamp(1, 240);
    var volume = 0.0;
    for (var i = 0; i < p.blocks.length; i++) {
      final b = p.blocks[i];
      final w = estimateWeight(b, app.bodyweight, app.lastWeights, app.energy) ?? 0;
      final d = app.sessionDone[i] ?? 0;
      volume += w * 10 * d;
    }
    final tons = (volume / 1000).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              Text('完成训练', style: fs(15, w: FontWeight.w600)),
              const Spacer(),
              Text('$mins 分钟', style: num(12.5, color: C.muted)),
              const SizedBox(width: 10),
            ]),
          ),
          Container(height: 1, color: C.line),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              children: [
                Text('OVERVIEW · ${p.muscle == Muscle.full ? '全身' : muscleLabel[p.muscle]!}',
                    style: fs(9.5, color: C.dim, ls: 1.4)),
                const SizedBox(height: 10),
                FmCard(
                  pad: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(children: [
                    Text(p.title, style: fs(20, w: FontWeight.w600, ls: -0.3)),
                    const SizedBox(height: 12),
                    Row(children: [
                      _stat('$done/$total', '完成组数'),
                      _sep(),
                      _stat('$tons t', '总容量'),
                      _sep(),
                      _stat('$mins', '分钟'),
                    ]),
                    const SizedBox(height: 12),
                    Container(height: 1, color: C.line),
                    const SizedBox(height: 10),
                    Text(
                      done >= total
                          ? '全部完成。下次同动作按 +2.5kg 起步（除非今天很累）。'
                          : '少完成 ${total - done} 组：下次同动作回退本次重量，不减组数。',
                      style: fs(11, color: C.muted, h: 1.5),
                    ),
                  ]),
                ),
                const SizedBox(height: 18),
                Text('这次练得怎么样', style: fs(13, w: FontWeight.w600)),
                const SizedBox(height: 3),
                Text('可不填：不填就按完成度与偏离项推算（全完成且无偏离 = 偏低）。',
                    style: fs(10.5, color: C.dim, h: 1.5)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 6; i <= 10; i++)
                      GestureDetector(
                        onTap: () => setState(() => _rpe = _rpe == i ? null : i),
                        child: Container(
                          width: 46,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _rpe == i ? C.ember : C.card,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _rpe == i ? C.ember : C.line),
                          ),
                          child: Text('$i',
                              style: num(13,
                                  color: _rpe == i ? C.onEmber : C.muted,
                                  w: FontWeight.w600)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Text('有没有疼痛', style: fs(13, w: FontWeight.w600)),
                const SizedBox(height: 3),
                Text('疼 ≥4/10 或肿胀：下次别练该动作，先记录', style: fs(10.5, color: C.dim)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in const ['无', '膝', '腰', '肩', '腕', '肘'])
                      Chip2(
                        s,
                        on: (s == '无' ? _pain.isEmpty : _pain.contains(s)),
                        accent: s == '无' ? C.ok : C.rose,
                        onTap: () => setState(() {
                          if (s == '无') {
                            _pain.clear();
                          } else if (!_pain.remove(s)) {
                            _pain.add(s);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: _saved ? null : () => _addExtra(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.ink,
                      side: BorderSide(color: C.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const FmIcon(FmIcons.plus, size: 14, color: C.ink),
                    label: Text('加练一个动作', style: fs(13, w: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 18),
                Text('备注', style: fs(13, w: FontWeight.w600)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  child: TextField(
                    controller: _note,
                    maxLines: 3,
                    style: fs(12.5),
                    cursorColor: C.ember,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: '例如：卧推最后两组动作变形，下次降 2.5kg',
                      hintStyle: fs(11.5, color: C.dim),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: SizedBox(
                height: 76,
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saved ? null : () => _save(),
                  style: FilledButton.styleFrom(
                    backgroundColor: C.ember,
                    foregroundColor: C.onEmber,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_saved ? '已保存' : '保存训练记录',
                      style: fs(16, w: FontWeight.w600, color: C.onEmber)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _stat(String v, String label) => Expanded(
        child: Column(children: [
          Text(v, style: num(22, w: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(label, style: fs(9.5, color: C.dim, ls: 0.4)),
        ]),
      );

  Widget _sep() => Container(width: 1, height: 28, color: C.line);

  Future<void> _addExtra() async {
    final existing = app.sessionPlan!.blocks.map((b) => b.ex).toSet();
    var syncFuture = false;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 580),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
                child: Row(children: [
                  Text('加练一个动作', style: fs(15, w: FontWeight.w700)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: const FmIcon(FmIcons.close, size: 18, color: C.muted),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('选一个动作加到这次训练；组数、次数、休息按当前训练体系。',
                      style: fs(11, color: C.dim)),
                ),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
                  shrinkWrap: true,
                  children: [
                    for (final m in catalog.keys) ...[
                      if (catalog[m]!.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 6),
                          child: Text(muscleLabel[m] ?? '',
                              style: fs(11, color: C.dim, ls: 1)),
                        ),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final ex in catalog[m]!)
                            if (!existing.contains(ex.key))
                              GestureDetector(
                                onTap: () {
                                  final b = extraBlock(
                                    ex.key,
                                    goal: app.activeCard.goal,
                                    equip: app.equip,
                                    minutes: app.minutes,
                                    last: app.lastWeights,
                                  );
                                  app.addSessionExtra(b, forFuture: syncFuture);
                                  Navigator.pop(ctx);
                                },
                                child: Chip2(ex.nameFor(app.equip), on: false),
                              ),
                        ]),
                      ],
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
                child: Row(children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Checkbox(
                      value: syncFuture,
                      onChanged: (v) => setSheet(() => syncFuture = v!),
                      activeColor: C.ember,
                      checkColor: C.onEmber,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('以后也默认排这个动作', style: fs(11.5, color: C.muted)),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    app.completeSession(rpe: _rpe ?? 0, pain: _pain.join('、'), note: _note.text.trim());
    setState(() => _saved = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }
}
