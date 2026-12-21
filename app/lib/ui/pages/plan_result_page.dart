import 'package:flutter/material.dart';
import '../icons.dart';

import '../../core/plan.dart';
import '../../state.dart';
import '../theme.dart';
import 'train_page.dart';

/// 生成计划页（定稿 03）：多套备选 + 为什么这么排 + 每行重量与来源。
class PlanResultPage extends StatefulWidget {
  const PlanResultPage({super.key, required this.candidates, required this.input});
  final List<PlanResult> candidates;
  final PlanInput input;

  @override
  State<PlanResultPage> createState() => _PlanResultPageState();
}

class _PlanResultPageState extends State<PlanResultPage> {
  late List<PlanResult> _list = widget.candidates;
  int _idx = 0;
  int _base = 3;

  PlanResult get plan => _list[_idx];

  void _more() {
    final next = <PlanResult>[
      for (var i = 0; i < 3; i++)
        buildPlan(
          goal: widget.input.goal,
          equip: widget.input.equip,
          minutes: widget.input.minutes,
          energy: widget.input.energy,
          muscle: widget.input.muscle,
          variant: _base + i,
          bodyweight: app.bodyweight,
          last: app.lastWeights,
          extraEx: app.extraEx,
          pr: widget.input.pr,
        ),
    ];
    setState(() {
      _base += 3;
      _list = next;
      _idx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < plan.blocks.length; i++) {
      rows.add(_row(context, i));
      if (i != plan.blocks.length - 1) {
        rows.add(const SizedBox(height: 1, child: DecoratedBox(decoration: BoxDecoration(color: C.line))));
      }
    }

    return Scaffold(
      backgroundColor: C.bg,
      body: Column(children: [
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
            IconButton(
              icon: const FmIcon(FmIcons.back, size: 20, color: C.ink),
              color: C.ink,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 2),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('生成计划', style: fs(15, w: FontWeight.w600)),
              Text('${plan.totalSets} 组 · 约 ${plan.est} 分钟', style: fs(10, color: C.dim)),
            ]),
            const Spacer(),
            _switchBar(),
            const SizedBox(width: 8),
          ]),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            children: [
              Text('GENERATED · ${goalEn[plan.goal]} · ${muscleEn[plan.muscle]} · 方案 ${_idx + 1}/${_list.length}',
                  style: fs(9.5, color: C.dim, ls: 1.4)),
              const SizedBox(height: 10),
              Text(plan.title, style: fs(30, w: FontWeight.w600, h: 1.05, ls: -0.4)),
              const SizedBox(height: 8),
              Text(plan.subtitle, style: fs(12, color: C.ink, h: 1.65)),
              const SizedBox(height: 12),
              _variantsStrip(),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.line),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 7, height: 7,
                        decoration: const BoxDecoration(color: C.jade, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Text('为什么是这套', style: fs(11.5, w: FontWeight.w600)),
                    const Spacer(),
                    Text('可核对', style: fs(9.5, color: C.dim)),
                  ]),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('· ', style: fs(11.5, color: C.jade)),
                      Expanded(
                        child: Text(
                          '训练体系「${app.activeCard.name}」：${app.activeCard.priorities.join('、')}；${app.activeCard.freqText}，部位轮换 ${app.activeCard.rotationText}',
                          style: fs(11.5, color: C.muted, h: 1.6),
                        ),
                      ),
                    ]),
                  ),
                  for (final w in plan.why)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('· ', style: fs(11.5, color: C.jade)),
                        Expanded(child: Text(w, style: fs(11.5, color: C.muted, h: 1.6))),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: C.clay.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: C.clay.withValues(alpha: 0.28)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const FmIcon(FmIcons.info, size: 14, color: C.err),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('首组先热身 · 估算的重量标了「估算」 · 不超过历史最佳重量',
                        style: fs(10.5, color: C.clay, h: 1.5)),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.line),
                ),
                child: Column(children: rows),
              ),
              const SizedBox(height: 10),
              Text('点任意一行可改重量或换动作；换动作只在同部位里挑，组数不变。',
                  style: fs(10.5, color: C.dim, h: 1.6)),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
            child: Row(children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 84,
                  child: OutlinedButton(
                    onPressed: _more,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: C.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('换一套', style: fs(13, color: C.muted)),
                      const SizedBox(height: 2),
                      Text('再出 3 套', style: fs(9, color: C.dim)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: 84,
                  child: FilledButton(
                    onPressed: () {
                      app.startSession(plan);
                      Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const TrainPage()));
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: C.ember,
                      foregroundColor: C.onEmber,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('开始训练', style: fs(17, w: FontWeight.w700, color: C.onEmber)),
                      const SizedBox(height: 3),
                      Text('第一组前先热身', style: fs(10, color: C.onEmber.withValues(alpha: 0.72))),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _switchBar() {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: C.line),
      ),
      child: Row(children: [
        InkWell(
          onTap: _idx == 0 ? null : () => setState(() => _idx -= 1),
          child: SizedBox(
            width: 28, height: 30,
            child: FmIcon(FmIcons.back, size: 18, color: _idx == 0 ? C.dim : C.ink),
          ),
        ),
        Text('${_idx + 1} / ${_list.length}', style: num(11, color: C.muted)),
        InkWell(
          onTap: _idx == _list.length - 1 ? null : () => setState(() => _idx += 1),
          child: SizedBox(
            width: 28, height: 30,
            child: FmIcon(FmIcons.chevronRight, size: 18, color: _idx == _list.length - 1 ? C.dim : C.ink),
          ),
        ),
      ]),
    );
  }

  Widget _variantsStrip() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _list.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          if (i == _list.length) {
            return InkWell(
              onTap: _more,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.line, style: BorderStyle.solid),
                ),
                child: Row(children: [
                  const FmIcon(FmIcons.plus, size: 13, color: C.muted),
                  const SizedBox(width: 4),
                  Text('再生成 3 套', style: fs(10.5, color: C.muted)),
                ]),
              ),
            );
          }
          final p = _list[i];
          final on = i == _idx;
          return InkWell(
            onTap: () => setState(() => _idx = i),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: on ? C.ember.withValues(alpha: 0.12) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: on ? C.ember.withValues(alpha: 0.5) : C.line),
              ),
              child: Row(children: [
                Text('方案 ${i + 1}', style: fs(10.5, color: on ? C.ember : C.muted, w: on ? FontWeight.w600 : FontWeight.w400)),
                const SizedBox(width: 6),
                Text('${p.totalSets}组·${p.est}分', style: fs(9.5, color: C.dim)),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, int i) {
    final b = plan.blocks[i];
    final w = b.pct == null ? null : estimateWeight(b, app.bodyweight, app.lastWeights, app.energy);
    final (label, color) = switch (b.source) {
      'history' => (b.lastHint.isEmpty ? '按历史' : b.lastHint, C.jade),
      'first' => ('首次', C.muted),
      'bodyweight' => ('自重', C.muted),
      _ => ('估算', C.gold),
    };
    return InkWell(
      onTap: () => _edit(context, i),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 26,
            child: Text('${i + 1}'.padLeft(2, '0'), style: num(11, color: C.dim, w: FontWeight.w600)),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(b.name, style: fs(13.5, w: FontWeight.w600))),
                const SizedBox(width: 6),
                if (b.main) _tag('主项', C.ember),
                if (b.optional) _tag('可选', C.dim),
              ]),
              const SizedBox(height: 3),
              Text(
                '${b.sets} × ${b.reps}'
                '${b.pct == null ? ' · 自重' : ' · ${b.pct!.round()}% 1RM'}'
                ' · 休 ${b.rest}s',
                style: fs(10.5, color: C.dim, h: 1.4),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(w == null ? '自重' : '${w.toStringAsFixed(1)} kg',
                style: num(15, color: w == null ? C.muted : C.ink)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: color.withValues(alpha: 0.45)),
              ),
              child: Text(label, style: fs(8.5, color: color, ls: 0.3)),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _tag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(3)),
        child: Text(t, style: fs(8.5, color: c)),
      );

  void _edit(BuildContext context, int i) {
    final b = plan.blocks[i];
    var w = b.pct == null ? 0.0 : (estimateWeight(b, app.bodyweight, app.lastWeights, app.energy) ?? 0.0);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.86),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${b.name} · 起始重量', style: fs(15, w: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('改动只作用于这一次；下次若完成全部组，会自动 +2.5kg。',
                style: fs(11, color: C.dim, h: 1.5)),
            const SizedBox(height: 14),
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
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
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
            const SizedBox(height: 18),
            Row(children: [
              Text('换个动作', style: fs(12, w: FontWeight.w700)),
              const SizedBox(width: 8),
              Text('同部位 · 组数次数不变', style: fs(10.5, color: C.dim)),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in alternativesFor(b.ex, limit: 6))
                InkWell(
                  onTap: () {
                    final nb = swapBlock(b, d, app.equip, app.lastWeights);
                    setState(() {
                      _list[_idx] = _list[_idx].replacedBlock(i, nb);
                    });
                    Navigator.of(ctx).pop();
                  },
                  borderRadius: BorderRadius.circular(C.rChip),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      color: C.card2,
                      borderRadius: BorderRadius.circular(C.rChip),
                      border: Border.all(color: C.line),
                    ),
                    child: Text(d.nameFor(app.equip), style: fs(11.5, color: C.muted)),
                  ),
                ),
            ]),
            ]),
          ),
        ),
      ),
    );
  }
}
