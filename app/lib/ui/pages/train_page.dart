import 'dart:async';

import 'package:flutter/material.dart';
import '../icons.dart';

import '../../core/plan.dart';
import '../../state.dart';
import '../theme.dart';
import 'workout_summary_page.dart';

/// 训练页（按「训练页面优化」建议重做）：顶部训练状态区、中间主次动作层次、
/// 底部固定操作栏、状态色与完成反馈。
class TrainPage extends StatefulWidget {
  const TrainPage({super.key});
  @override
  State<TrainPage> createState() => _TrainPageState();
}

class _TrainPageState extends State<TrainPage> {
  Timer? _tick;
  bool _busy = false;
  int? _open;
  int _restTotal = 90;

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

  int _remainingBlocks() {
    var n = 0;
    for (var i = 0; i < _plan.blocks.length; i++) {
      if ((app.sessionDone[i] ?? 0) < _plan.blocks[i].sets) n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    if (app.sessionPlan == null) {
      return const Scaffold(backgroundColor: C.bg, body: SizedBox.shrink());
    }
    final cur = _current();
    final remainingMin = ((_total() - _done()) * 2.2).round();
    final expanded = _open ?? cur?.$1;

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          _header(),
          Container(height: 1, color: C.line),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              children: [
                _statusCard(cur, remainingMin),
                if (app.restRunning) _restCard(),
                const SizedBox(height: 16),
                Row(children: [
                  Text('动作', style: fs(12, w: FontWeight.w600, color: C.muted, ls: 0.6)),
                  const Spacer(),
                  Text('点动作可展开', style: fs(10, color: C.dim)),
                ]),
                const SizedBox(height: 10),
                for (var i = 0; i < _plan.blocks.length; i++)
                  i == expanded ? _blockExpanded(i, cur) : _blockCollapsed(i, cur),
              ],
            ),
          ),
          _bottomBar(cur),
        ]),
      ),
    );
  }

  Widget _header() => Container(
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
              Row(children: [
                const _PulseDot(color: C.ember, size: 6),
                const SizedBox(width: 6),
                Text('训练中', style: fs(10, color: C.ember, w: FontWeight.w600, ls: 0.6)),
              ]),
              Text(_plan.title, style: fs(15, w: FontWeight.w600)),
            ]),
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
      );

  Widget _statusCard((int, int)? cur, int remainingMin) {
    final pct = _total() == 0 ? 0 : (_done() / _total() * 100).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const _PulseDot(color: C.ok, size: 6),
          const SizedBox(width: 6),
          Text('训练进度', style: fs(11, w: FontWeight.w600, color: C.muted, ls: 0.4)),
          const Spacer(),
          Text('$pct%', style: num(15, color: C.ember, w: FontWeight.w700)),
        ]),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: _stat('训练时间', _mmss(app.sessionElapsed))),
          Expanded(child: _stat('预计剩余', '$remainingMin 分钟')),
          Expanded(child: _stat('剩余动作', '${_remainingBlocks()}')),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _total() == 0 ? 0 : _done() / _total(),
            minHeight: 5,
            backgroundColor: C.line,
            valueColor: const AlwaysStoppedAnimation(C.ember),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Text('${_done().toString().padLeft(2, '0')} / ${_total().toString().padLeft(2, '0')} 组',
              style: num(11.5, color: C.muted, w: FontWeight.w600)),
          const Spacer(),
          Text('${_plan.blocks.length} 个动作', style: fs(10, color: C.dim)),
        ]),
      ]),
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: fs(10, color: C.dim)),
          const SizedBox(height: 4),
          Text(value, style: num(17, w: FontWeight.w600)),
        ],
      );

  Widget _restCard() {
    final total = _restTotal <= 0 ? 1 : _restTotal;
    final frac = (app.restLeft / total).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
      decoration: BoxDecoration(
        color: C.ember.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.ember.withValues(alpha: 0.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const FmIcon(FmIcons.timer, size: 15, color: C.ember),
          const SizedBox(width: 8),
          Text('组间休息', style: fs(12, w: FontWeight.w600, color: C.ink)),
          const Spacer(),
          TextButton(
            onPressed: () => setState(() => app.stopRest()),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text('跳过', style: fs(12, color: C.ember, w: FontWeight.w600)),
          ),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_mmss(Duration(seconds: app.restLeft)),
              style: num(34, color: C.ember, w: FontWeight.w700)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('后下一组开始', style: fs(10.5, color: C.muted)),
          ),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: 4,
            backgroundColor: C.ember.withValues(alpha: 0.18),
            valueColor: const AlwaysStoppedAnimation(C.ember),
          ),
        ),
      ]),
    );
  }

  String _targetLabel() =>
      _plan.muscle == Muscle.full ? '全身' : muscleLabel[_plan.muscle]!;

  Widget _blockExpanded(int i, (int, int)? cur) {
    final b = _plan.blocks[i];
    final done = app.sessionDone[i] ?? 0;
    final w = estimateWeight(b, app.bodyweight, app.lastWeights, app.energy);
    final isCur = cur != null && cur.$1 == i;
    final allDone = done >= b.sets;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCur ? C.ember.withValues(alpha: 0.55) : C.line,
          width: isCur ? 1.3 : 1,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          onTap: () => setState(() => _open = _open == i ? null : i),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _indexBadge(i + 1, active: isCur, done: allDone),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                        child: Text(b.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: fs(19, w: FontWeight.w600)),
                      ),
                      if (b.main) ...[
                        const SizedBox(width: 6),
                        _miniTag('主项', C.ember),
                      ],
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      '$done / ${b.sets} 组已完成',
                      style: fs(10.5, color: allDone ? C.ok : C.muted),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/img/anatomy_figure.png',
                    width: 48,
                    height: 66,
                    fit: BoxFit.contain,
                    opacity: const AlwaysStoppedAnimation(0.9),
                  ),
                ),
                const SizedBox(width: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(w == null ? '自重' : w.toStringAsFixed(1),
                      style: num(26, color: w == null ? C.muted : C.ink, w: FontWeight.w700)),
                  Text(w == null ? '' : 'kg', style: fs(10, color: C.dim)),
                ]),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                _chip(_targetLabel()),
                _chip('${b.sets} 组 × ${b.reps} 次'),
                _chip('休 ${b.rest}s'),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: b.sets == 0 ? 0 : done / b.sets,
                  minHeight: 2,
                  backgroundColor: C.line,
                  valueColor: AlwaysStoppedAnimation(allDone ? C.ok : C.ember),
                ),
              ),
            ]),
          ),
        ),
        Container(height: 0.5, color: C.line),
        for (var s = 0; s < b.sets; s++) _setRow(i, s, b, done, w, isCur),
        if (b.note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FmIcon(FmIcons.info, size: 12, color: C.dim),
              const SizedBox(width: 6),
              Expanded(child: Text(b.note, style: fs(10.5, color: C.dim, h: 1.5))),
            ]),
          )
        else
          const SizedBox(height: 6),
      ]),
    );
  }

  Widget _blockCollapsed(int i, (int, int)? cur) {
    final b = _plan.blocks[i];
    final done = app.sessionDone[i] ?? 0;
    final w = estimateWeight(b, app.bodyweight, app.lastWeights, app.energy);
    final allDone = done >= b.sets;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: allDone ? C.card.withValues(alpha: 0.55) : C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _open = i),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(children: [
            _indexBadge(i + 1, active: false, done: allDone),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: fs(14, w: FontWeight.w600, color: allDone ? C.muted : C.ink)),
                const SizedBox(height: 3),
                Text('$done / ${b.sets} 组 · ${b.reps} 次${b.main ? ' · 主项' : ''}',
                    style: fs(10, color: C.dim)),
              ]),
            ),
            const SizedBox(width: 8),
            Text(w == null ? '自重' : '${w.toStringAsFixed(1)} kg',
                style: num(13, color: allDone ? C.dim : C.muted)),
            const SizedBox(width: 8),
            const FmIcon(FmIcons.chevronRight, size: 15, color: C.dim),
          ]),
        ),
      ),
    );
  }

  Widget _indexBadge(int n, {required bool active, required bool done}) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: active
            ? C.ember
            : done
                ? C.ok.withValues(alpha: 0.18)
                : C.card2,
        borderRadius: BorderRadius.circular(7),
      ),
      alignment: Alignment.center,
      child: done
          ? const FmIcon(FmIcons.check, size: 13, color: C.ok)
          : Text('$n',
              style: num(11,
                  color: active ? C.onEmber : C.muted, w: FontWeight.w700)),
    );
  }

  Widget _miniTag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(t, style: fs(9.5, color: c, w: FontWeight.w600, ls: 0.4)),
      );

  Widget _chip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: C.card2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: C.line),
        ),
        child: Text(t, style: fs(9.5, color: C.muted)),
      );

  Widget _setRow(int i, int s, PlanBlock b, int done, double? w, bool blockCur) {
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

    final status = Text(
      finished ? '已完成' : (isCurrent ? '当前' : '待完成'),
      style: fs(
        9,
        color: finished ? C.ok : (isCurrent ? C.ember : C.dim),
        w: isCurrent || finished ? FontWeight.w600 : FontWeight.normal,
      ),
    );

    return InkWell(
      onTap: _busy ? null : () => _completeSet(i, b, s),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: isCurrent
              ? C.ember.withValues(alpha: 0.10)
              : finished
                  ? C.ok.withValues(alpha: 0.05)
                  : Colors.transparent,
          border: Border(
            left: BorderSide(
                color: isCurrent
                    ? C.ember
                    : finished
                        ? C.ok.withValues(alpha: 0.5)
                        : Colors.transparent,
                width: 2.5),
            top: const BorderSide(color: C.line, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(children: [
          SizedBox(
            width: 20,
            child: finished
                ? const FmIcon(FmIcons.check, size: 13, color: C.ok)
                : FmIcon(FmIcons.circle,
                    size: 12, color: isCurrent ? C.ember : C.dim),
          ),
          SizedBox(
            width: 50,
            child: Text('第 ${s + 1} 组',
                style: fs(11.5,
                    color: finished ? C.dim : C.ink, w: FontWeight.w600)),
          ),
          Expanded(
            child: Text(
              '$reps 次${w == null ? ' · 自重' : ' × ${w.toStringAsFixed(1)}kg'}',
              style: fs(10.5, color: finished ? C.dim : C.muted),
            ),
          ),
          status,
          if (isCurrent) ...[
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(color: C.ember, shape: BoxShape.circle),
            ),
          ],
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
      child: Container(
        decoration: BoxDecoration(
          color: C.bg,
          border: Border(top: BorderSide(color: C.line, width: 0.5)),
        ),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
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
                  child: Text('修改重量', style: fs(11.5, color: C.muted)),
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
          Text('完成后自动进入组间休息 · 到失败前 1–2 次停下，动作变形就停。',
              style: fs(9.5, color: C.dim)),
        ]),
      ),
    );
  }

  Future<void> _completeSet(int i, PlanBlock b, int s) async {
    if (_busy) return;
    final done = app.sessionDone[i] ?? 0;
    if (s != done) return; // 只能按顺序完成
    if (done >= b.sets) return;
    setState(() {
      _busy = true;
      _restTotal = b.rest;
      _open = null; // 完成后回到「当前动作」自动展开
    });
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
    if (mounted) {
      setState(() {
        _open = null;
      });
    }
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

/// 呼吸状态点：训练中 / 进度提示用。
class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color, this.size = 6});
  final Color color;
  final double size;
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
