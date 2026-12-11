import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../components.dart';
import '../../core/logic.dart';

/// 每周总结：先给这一周的三个数（记录天数 / 日均剩余 / 预算内天数），
/// 再用一根七天柱状图看走向，最后才是明细表。
class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = app.weekRows(app.selected);
    final tracked = rows.where((r) => r.food > 0).toList();
    final inBudget = tracked.where((r) => r.remain >= 0).length;
    final avgRemain = tracked.isEmpty
        ? 0
        : (tracked.fold<int>(0, (a, b) => a + b.remain) / tracked.length).round();
    final start = rows.isEmpty ? app.selected : rows.first.date;
    final end = rows.isEmpty ? app.selected : rows.last.date;
    final totalFood = rows.fold<int>(0, (a, b) => a + b.food);
    final totalBurn = rows.fold<int>(0, (a, b) => a + b.burn);
    const wk = ['一', '二', '三', '四', '五', '六', '日'];

    return Scaffold(
      backgroundColor: C.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, size: 20, color: C.muted),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
                const SizedBox(width: 4),
                Text('每周总结', style: fs(17, w: FontWeight.w700)),
                const SizedBox(width: 10),
                Text('${start.month}/${start.day} – ${end.month}/${end.day}',
                    style: fs(11.5, color: C.dim)),
              ]),
              const SizedBox(height: 14),

              Row(children: [
                Expanded(child: _stat('记录天数', '${tracked.length}', '/7 天', C.ink)),
                const SizedBox(width: 10),
                Expanded(child: _stat('日均剩余', '$avgRemain', 'kcal', avgRemain < 0 ? C.rose : C.orange)),
                const SizedBox(width: 10),
                Expanded(child: _stat('预算内', '$inBudget', '天', inBudget >= tracked.length ? C.ok : C.warn)),
              ]),
              const SizedBox(height: 14),

              FmCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('这一周剩下的额度', style: fs(12.5, w: FontWeight.w600)),
                    const Spacer(),
                    Text('目标 ${app.targetKcal.round()} kcal/天', style: fs(10.5, color: C.dim)),
                  ]),
                  const SizedBox(height: 14),
                  SizedBox(height: 120, child: _bars(rows, wk)),
                ]),
              ),
              const SizedBox(height: 14),

              FmCard(
                pad: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(children: [
                  Row(children: [
                    _h('日期', 20), _h('摄入', 12), _h('消耗', 12), _h('剩余(日均)', 12, right: true),
                  ]),
                  const SizedBox(height: 6),
                  for (final r in rows) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(children: [
                        Expanded(
                          flex: 20,
                          child: Row(children: [
                            SizedBox(
                              width: 26,
                              child: Text('周${wk[r.date.weekday - 1]}', style: fs(11.5, color: C.dim)),
                            ),
                            Text('${r.date.month}/${r.date.day}',
                                style: fs(12.5, color: r.food > 0 ? C.ink : C.dim)),
                          ]),
                        ),
                        Expanded(flex: 12, child: Text(r.food > 0 ? '${r.food}' : '—', style: num(12.5))),
                        Expanded(
                            flex: 12,
                            child: Text(r.burn > 0 ? '${r.burn}' : '—',
                                style: num(12.5, color: r.burn > 0 ? C.orange : C.dim))),
                        Expanded(
                          flex: 12,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              r.food > 0 ? '${r.remain}' : '—',
                              style: num(13, w: FontWeight.w600, color: r.remain < 0 ? C.rose : C.ink),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    Container(height: 1, color: C.lineSoft),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Expanded(flex: 20, child: Text('合计', style: fs(12, color: C.muted))),
                      Expanded(flex: 12, child: Text('$totalFood', style: num(12.5, color: C.muted))),
                      Expanded(flex: 12, child: Text('$totalBurn', style: num(12.5, color: C.orange))),
                      Expanded(
                        flex: 12,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text('$avgRemain', style: num(13, w: FontWeight.w600)),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Text('* 剩余 = 目标 + 运动 − 摄入；只统计有记录的日期', style: fs(10.5, color: C.dim)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, String unit, Color color) => FmCard(
        pad: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: fs(11, color: C.dim)),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(value, style: num(24, color: color)),
            const SizedBox(width: 3),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(unit, style: fs(10.5, color: C.dim)),
            ),
          ]),
        ]),
      );

  Widget _bars(List<WeekRow> rows, List<String> wk) {
    final maxAbs = rows.fold<int>(1, (m, r) => math.max(m, r.remain.abs())).toDouble();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final r in rows)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(r.food > 0 ? '${r.remain}' : '',
                    style: fs(9.5, color: r.remain < 0 ? C.rose : C.muted)),
                const SizedBox(height: 3),
                Container(
                  height: r.food > 0 ? (r.remain.abs() / maxAbs * 74).clamp(6, 74) : 4,
                  decoration: BoxDecoration(
                    color: r.food > 0
                        ? (r.remain < 0 ? C.rose : C.orange)
                        : C.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text('周${wk[r.date.weekday - 1]}',
                    style: fs(10, color: r.date.day == app.selected.day ? C.orange : C.dim)),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _h(String t, int flex, {bool right = false}) => Expanded(
        flex: flex,
        child: Align(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t, style: fs(10.5, color: C.dim)),
        ),
      );
}
