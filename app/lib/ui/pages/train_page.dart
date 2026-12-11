import 'dart:async';

import 'package:flutter/material.dart';
import '../icons.dart';

import '../../core/plan.dart';
import '../../state.dart';
import '../theme.dart';
import 'workout_summary_page.dart';

/// 训练页（定稿 04）：组进度、当前行朱砂左缘、完成这组大按钮、组间休息条。
class TrainPage extends StatefulWidget {
  const TrainPage({super.key});
  @override
  State<TrainPage> createState() => _TrainPageState();
}

class _TrainPageState extends State<TrainPage> {
  Timer? _tick;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  PlanResult get _plan => app.sessionPlan!;

  int _done() => app.sessionDoneSets;
  int _total() => app.sessionTotal;

  /// 当前应做的一组：第一个还有余量的动作
  (int, int)? _current() {
    for (var i = 0; i < _plan.blocks.length; i++) {
      final done = app.sessionDone[i] ?? 0;
      if (done < _plan.blocks[i].sets) return (i, done);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (app.sessionPlan == null) {
      return const Scaffold(backgroundColor: C.bg, body: SizedBox.shrink());
    }
    final cur = _current();
    final remainingMin = ((_total() - _done()) * 2.2).round();

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(children: [
              IconButton(
                icon: const FmIcon(FmIcons.back, size: 20, color: C.ink),
                color: C.ink,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('训练', style: fs(15, w: FontWeight.w600)),
                  Text(_mmss(app.sessionElapsed), style: num(10.5, color: C.dim)),
                ]),
              ),
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: C.card2,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: C.line),
                ),
                child: Text(
                    _plan.muscle == Muscle.full ? '全身' : muscleLabel[_plan.muscle]!,
                    style: fs(10, color: C.muted, ls: 0.4)),
              ),
              TextButton(
                onPressed: () => _confirmQuit(),
                child: Text('放弃', style: fs(12.5, color: C.dim)),
              ),
              TextButton(
                onPressed: () => _finish(),
                child: Text('完成', style: fs(12.5, color: C.ember, w: FontWeight.w600)),
              ),
              const SizedBox(width: 4),
            ]),
          ),
          Container(height: 1, color: C.line),
          if (app.restRunning) _restBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
            child: Row(children: [
              Text('${_done().toString().padLeft(2, '0')} / ${_total().toString().padLeft(2, '0')} 组',
                  style: num(13, w: FontWeight.w600)),
              const Spacer(),
              Text('预计剩 $remainingMin 分钟', style: fs(10.5, color: C.dim)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: _total() == 0 ? 0 : _done() / _total(),
                minHeight: 2,
                backgroundColor: C.line,
                valueColor: const AlwaysStoppedAnimation(C.ember),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
              children: [
                for (var i = 0; i < _plan.blocks.length; i++) _block(i),
              ],
            ),
          ),
          _bottomBar(cur),
        ]),
      ),
    );
  }

  Widget _restBar() => Container(
        color: C.card,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(children: [
          const FmIcon(FmIcons.timer, size: 15, color: C.dim),
          const SizedBox(width: 8),
          Text('组间休息', style: fs(12, color: C.muted)),
          const Spacer(),
          Text(_mmss(Duration(seconds: app.restLeft)),
              style: num(22, color: C.ink, w: FontWeight.w600)),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () => setState(() => app.stopRest()),
            child: Text('跳过', style: fs(12, color: C.ember)),
          ),
        ]),
      );

  Widget _block(int i) {
    final b = _plan.blocks[i];
    final done = app.sessionDone[i] ?? 0;
    final w = estimateWeight(b, app.bodyweight, app.lastWeights, app.energy);
    final cur = _current();
    final isCurBlock = cur != null && cur.$1 == i;

    return Opacity(
      opacity: isCurBlock ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isCurBlock ? C.ember.withValues(alpha: 0.45) : C.line),
        ),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(children: [
              Text(b.name, style: fs(14, w: FontWeight.w600)),
              const SizedBox(width: 6),
              if (b.main) Text('主项', style: fs(9, color: C.ember, ls: 0.6)),
              const Spacer(),
              Text(w == null ? '自重' : '${w.toStringAsFixed(1)} kg',
                  style: num(15, color: w == null ? C.muted : C.ink)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(children: [
              Text('$done / ${b.sets} 组', style: fs(10, color: C.dim)),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(1),
                  child: LinearProgressIndicator(
                    value: b.sets == 0 ? 0 : done / b.sets,
                    minHeight: 2,
                    backgroundColor: C.line,
                    valueColor: AlwaysStoppedAnimation(b.main ? C.ember : C.jade),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('休 ${b.rest}s', style: fs(9.5, color: C.dim)),
            ]),
          ),
          const SizedBox(height: 8),
          for (var s = 0; s < b.sets; s++) _setRow(i, s, b, done, w),
          if (b.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const FmIcon(FmIcons.info, size: 12, color: C.dim),
                const SizedBox(width: 6),
                Expanded(child: Text(b.note, style: fs(10.5, color: C.dim, h: 1.5))),
              ]),
            )
          else
            const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _setRow(int i, int s, PlanBlock b, int done, double? w) {
    final finished = s < done;
    final cur = _current();
    final isCurrent = !finished && cur != null && cur.$1 == i && cur.$2 == s;
    final reps = switch (b.reps) {
      '6-10' => '8',
      '5-8' => '6',
      '10-15' => '12',
      '12-15' => '12',
      '8-12' => '10',
      _ => '10',
    };

    return InkWell(
      onTap: _busy ? null : () => _completeSet(i, b, s),
      child: Container(
        decoration: BoxDecoration(
          color: isCurrent ? C.emberDim : Colors.transparent,
          border: Border(
            left: BorderSide(color: isCurrent ? C.ember : Colors.transparent, width: 2.5),
            top: const BorderSide(color: C.line, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
        child: Row(children: [
          SizedBox(
            width: 20,
            child: finished
                ? const FmIcon(FmIcons.check, size: 13, color: C.ok)
                : FmIcon(FmIcons.circle, size: 12, color: isCurrent ? C.orange : C.dim),
          ),
          SizedBox(
            width: 52,
            child: Text('第 ${s + 1} 组', style: fs(11.5, color: finished ? C.dim : C.ink)),
          ),
          Expanded(
            child: Text(
              '$reps 次${w == null ? ' · 自重' : ' × ${w.toStringAsFixed(1)}kg'}',
              style: fs(10.5, color: C.muted),
            ),
          ),
          if (isCurrent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: C.ember, borderRadius: BorderRadius.circular(10)),
              child: Text('当前', style: fs(8.5, color: C.onEmber, w: FontWeight.w600)),
            ),
        ]),
      ),
    );
  }

  Widget _bottomBar((int, int)? cur) {
    if (cur == null) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: SizedBox(
            height: 72,
            width: double.infinity,
            child: FilledButton(
              onPressed: () => _finish(),
              style: FilledButton.styleFrom(
                backgroundColor: C.ember,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('全部完成 · 写下感受',
                  style: fs(15, w: FontWeight.w600, color: C.onEmber)),
            ),
          ),
        ),
      );
    }
    final (i, s) = cur;
    final b = _plan.blocks[i];
    final w = estimateWeight(b, app.bodyweight, app.lastWeights, app.energy);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => _adjustWeight(i, b),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: C.line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('改重量', style: fs(11.5, color: C.muted)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => _skipExercise(i),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: C.line),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('跳过动作', style: fs(11.5, color: C.muted)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : () => _completeSet(i, b, s),
              style: FilledButton.styleFrom(
                backgroundColor: C.ember,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('完成这组', style: fs(17, w: FontWeight.w700, color: C.onEmber)),
                const SizedBox(height: 2),
                Text(
                  '${b.name} 第 ${s + 1} 组 · ${w == null ? '自重' : '${w.toStringAsFixed(1)}kg'} · 休 ${b.rest}s',
                  style: fs(10, color: C.onEmber.withValues(alpha: 0.75)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Text('到失败前 1–2 次停下；动作变形就停。', style: fs(9.5, color: C.dim)),
        ]),
      ),
    );
  }

  Future<void> _completeSet(int i, PlanBlock b, int s) async {
    if (_busy) return;
    final done = app.sessionDone[i] ?? 0;
    if (s != done) return; // 只能按顺序完成
    if (done >= b.sets) return;
    setState(() => _busy = true);
    app.markSessionSet(i, b.rest);
    app.startRest(b.rest);
    if (mounted) setState(() => _busy = false);
    if (_done() >= _total()) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (mounted) _finish();
    }
  }

  void _skipExercise(int i) {
    final b = _plan.blocks[i];
    final done = app.sessionDone[i] ?? 0;
    for (var k = done; k < b.sets; k++) {
      app.sessionDone[i] = k + 1;
    }
    app.persist();
    if (mounted) setState(() {});
  }

  void _adjustWeight(int i, PlanBlock b) {
    final cur = estimateWeight(b, app.bodyweight, app.lastWeights, app.energy) ?? 0;
    var w = cur;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${b.name} · 这组重量', style: fs(15, w: FontWeight.w600)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                onPressed: () => setS(() => w = (w - 2.5).clamp(0, 400)),
                icon: const FmIcon(FmIcons.minus, size: 18, color: C.muted),
                color: C.muted, iconSize: 26,
              ),
              SizedBox(
                width: 130,
                child: Text('${w.toStringAsFixed(1)} kg', textAlign: TextAlign.center, style: num(30)),
              ),
              IconButton(
                onPressed: () => setS(() => w = (w + 2.5).clamp(0, 400)),
                icon: const FmIcon(FmIcons.plus, size: 18, color: C.orange),
                color: C.ember, iconSize: 26,
              ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity, height: 46,
              child: FilledButton(
                onPressed: () {
                  app.setLastWeight(b.ex, w);
                  Navigator.of(ctx).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: C.ember, foregroundColor: C.onEmber,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text('用这个重量', style: fs(14, w: FontWeight.w600, color: C.onEmber)),
              ),
            ),
          ]),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _finish() async {
    if (_done() == 0) {
      _toast('至少完成一组再收口');
      return;
    }
    app.stopRest();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const WorkoutSummaryPage()),
    );
    if (mounted) setState(() {});
  }

  Future<void> _confirmQuit() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.card,
        title: Text('放弃这次训练？', style: fs(15, w: FontWeight.w600)),
        content: Text('已完成的 ${_done()} 组不会记入。', style: fs(12, color: C.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('继续', style: fs(12, color: C.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('放弃', style: fs(12, color: C.clay)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      app.cancelSession();
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  void _toast(String s) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(s, style: fs(12.5)),
      backgroundColor: C.card2,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
