import 'package:flutter/material.dart';

import '../../core/logic.dart';
import '../../state.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';
import 'weight_page.dart';

/// 体重与饮食详情页：按周查看体重趋势与饮食热量缺口。
/// 设计参照「每周总结」：顶部周切换 Tab、卡片化表格、分隔线、汇总行与脚注。
class WeightDetailPage extends StatefulWidget {
  const WeightDetailPage({super.key});

  @override
  State<WeightDetailPage> createState() => _WeightDetailPageState();
}

class _WeightDetailPageState extends State<WeightDetailPage> {
  /// 0=本周 1=上周 … 5=5 周前
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    app.addListener(_onApp);
  }

  @override
  void dispose() {
    app.removeListener(_onApp);
    super.dispose();
  }

  void _onApp() {
    if (mounted) setState(() {});
  }

  static const _tabLabels = ['本周', '上周', '2 周前', '3 周前', '4 周前', '5 周前'];
  static const _wk = ['一', '二', '三', '四', '五', '六', '日'];

  /// 以今天所在自然周的周一为锚，往前推 offset 周。
  DateTime _monday(int offset) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return monday.subtract(Duration(days: 7 * offset));
  }

  Map<String, double> _weightByDay() {
    final map = <String, double>{};
    final sorted = [...app.weights]..sort((a, b) => a.at.compareTo(b.at));
    for (final w in sorted) {
      map[dateKey(w.at)] = w.kg;
    }
    return map;
  }

  List<_DayRow> _rowsFor(DateTime monday) {
    final wmap = _weightByDay();
    final target = app.targetKcal.round();
    return [
      for (var i = 0; i < 7; i++)
        () {
          final d = monday.add(Duration(days: i));
          final w = wmap[dateKey(d)];
          final prev = wmap[dateKey(d.subtract(const Duration(days: 1)))];
          final intake = app.intakeOn(d);
          final burn = app.burnOn(d);
          return _DayRow(
            date: d,
            weight: w,
            prevWeight: prev,
            intake: intake,
            burn: burn,
            target: target,
          );
        }(),
    ];
  }

  double? _weekMean(List<_DayRow> rows) {
    final v = rows.where((r) => r.weight != null).map((r) => r.weight!).toList();
    if (v.isEmpty) return null;
    return v.reduce((a, b) => a + b) / v.length;
  }

  double? _weekChange(List<_DayRow> rows) {
    final v = rows.where((r) => r.weight != null).map((r) => r.weight!).toList();
    if (v.length < 2) return null;
    return v.last - v.first;
  }

  String _kg(double? v) => v == null ? '—' : v.toStringAsFixed(1);

  String _delta(double? v) {
    if (v == null) return '—';
    if (v.abs() < 0.05) return '0.0';
    return '${v > 0 ? '+' : ''}${v.toStringAsFixed(1)}';
  }

  Color _deltaColor(double? v) {
    if (v == null || v.abs() < 0.05) return C.dim;
    return v > 0 ? C.warn : C.ok;
  }

  @override
  Widget build(BuildContext context) {
    final monday = _monday(_offset);
    final sunday = monday.add(const Duration(days: 6));
    final rows = _rowsFor(monday);
    final prevRows = _rowsFor(monday.subtract(const Duration(days: 7)));

    final mean = _weekMean(rows);
    final chg = _weekChange(rows);
    final prevMean = _weekMean(prevRows);
    final meanVsPrev = (mean != null && prevMean != null) ? mean - prevMean : null;

    final tracked = rows.where((r) => r.tracked).toList();
    final totalIntake = tracked.fold<int>(0, (a, b) => a + b.intake);
    final totalGap = tracked.fold<int>(0, (a, b) => a + (b.gap ?? 0));
    final inBudget = tracked.where((r) => (r.gap ?? 0) >= 0).length;

    final prevTracked = prevRows.where((r) => r.tracked).toList();
    final prevIntake = prevTracked.fold<int>(0, (a, b) => a + b.intake);
    final prevGap = prevTracked.fold<int>(0, (a, b) => a + (b.gap ?? 0));
    final hasPrevDiet = prevTracked.isNotEmpty;
    final canCompareDiet = tracked.isNotEmpty && hasPrevDiet;

    final today = DateTime.now();
    final isTodayInWeek = !today.isBefore(monday) && !today.isAfter(sunday);

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back, size: 20, color: C.muted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  const SizedBox(width: 4),
                  Text('体重与饮食', style: fs(17, w: FontWeight.w700)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${monday.month}/${monday.day} – ${sunday.month}/${sunday.day}',
                        style: fs(11.5, color: C.dim), overflow: TextOverflow.ellipsis),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      await showWeightDialog(context);
                      if (mounted) setState(() {});
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Row(children: [
                        FmIcon(FmIcons.edit, size: 12, color: C.orange),
                        const SizedBox(width: 3),
                        Text('记录体重', style: fs(12, color: C.orange, w: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),

                // 周切换 Tab
                Container(
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
                  child: Row(
                    children: [
                      for (var i = 0; i < _tabLabels.length; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _offset = i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Text(
                                  _tabLabels[i],
                                  textAlign: TextAlign.center,
                                  style: fs(12.5,
                                      w: _offset == i ? FontWeight.w700 : FontWeight.w500,
                                      color: _offset == i ? C.ink : C.muted),
                                ),
                                const SizedBox(height: 7),
                                Container(
                                  height: 2,
                                  width: 26,
                                  decoration: BoxDecoration(
                                    color: _offset == i ? C.accent : Colors.transparent,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 顶部摘要卡
                FmCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          FmIcon(FmIcons.scale, size: 14, color: C.muted),
                          const SizedBox(width: 6),
                          Text('体重概览', style: fs(12, w: FontWeight.w600, color: C.muted)),
                        ]),
                        const SizedBox(height: 8),
                        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(_kg(mean), style: num(26)),
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('kg 均值', style: fs(10.5, color: C.dim)),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          mean == null
                              ? '本周还没有体重记录'
                              : '记录 ${rows.where((r) => r.weight != null).length}/7 天 · 周变化 ${_delta(chg)} · 较上周 ${_delta(meanVsPrev)}',
                          style: fs(10.5, color: C.dim, h: 1.5),
                        ),
                      ]),
                    ),
                    Container(
                      width: 1,
                      height: 74,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: C.lineSoft,
                    ),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          FmIcon(FmIcons.meal, size: 14, color: C.muted),
                          const SizedBox(width: 6),
                          Text('饮食概览', style: fs(12, w: FontWeight.w600, color: C.muted)),
                        ]),
                        const SizedBox(height: 8),
                        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('${tracked.length}', style: num(26)),
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('/ 7 天已记录', style: fs(10.5, color: C.dim)),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          tracked.isEmpty
                              ? '本周还没有饮食记录'
                              : '预算内 $inBudget 天 · 缺口合计 $totalGap kcal',
                          style: fs(10.5, color: C.dim, h: 1.5),
                        ),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),

                // 体重趋势周表
                FmCard(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      FmIcon(FmIcons.scale, size: 14, color: C.muted),
                      const SizedBox(width: 6),
                      Text('体重趋势', style: fs(12.5, w: FontWeight.w600)),
                      const Spacer(),
                      Text('${monday.month}/${monday.day} – ${sunday.month}/${sunday.day}', style: fs(10.5, color: C.dim)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      _h('日期', 22),
                      _h('体重', 18),
                      _h('较前日', 18, right: true),
                    ]),
                    const SizedBox(height: 4),
                    for (final r in rows)
                      _row(
                        highlight: isTodayInWeek && _isSameDay(r.date, today),
                        children: [
                          Expanded(
                            flex: 22,
                            child: Row(children: [
                              SizedBox(
                                width: 26,
                                child: Text('周${_wk[r.date.weekday - 1]}',
                                    style: fs(11.5, color: C.dim)),
                              ),
                              Text('${r.date.month}/${r.date.day}',
                                  style: fs(12.5, color: r.weight != null ? C.ink : C.dim)),
                            ]),
                          ),
                          Expanded(
                            flex: 18,
                            child: Text(
                              r.weight == null ? '—' : r.weight!.toStringAsFixed(1),
                              style: num(13, w: r.weight != null ? FontWeight.w600 : FontWeight.w400,
                                  color: r.weight == null ? C.dim : C.ink),
                            ),
                          ),
                          Expanded(
                            flex: 18,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(_delta(r.change),
                                  style: num(12.5, color: _deltaColor(r.change))),
                            ),
                          ),
                        ],
                      ),
                    Container(height: 1, color: C.line, margin: const EdgeInsets.only(top: 4, bottom: 8)),
                    _sumRow('周均值', mean == null ? '—' : '${mean.toStringAsFixed(1)} kg'),
                    _sumRow('周变化', chg == null ? '—' : '${_delta(chg)} kg', color: _deltaColor(chg)),
                    _sumRow('与上周相比', meanVsPrev == null ? '—' : '${_delta(meanVsPrev)} kg', color: _deltaColor(meanVsPrev)),
                  ]),
                ),
                const SizedBox(height: 8),
                Text('* 体重取每日最后一条记录；较前日 = 当日体重 − 前一日体重；周均值为有记录日期的平均值。',
                    style: fs(10.5, color: C.dim, h: 1.5)),
                const SizedBox(height: 14),

                // 饮食热量表
                FmCard(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      FmIcon(FmIcons.meal, size: 14, color: C.muted),
                      const SizedBox(width: 6),
                      Text('饮食热量', style: fs(12.5, w: FontWeight.w600)),
                      const Spacer(),
                      Text('摄入 · 热量缺口', style: fs(10.5, color: C.dim)),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      _h('日期', 24),
                      _h('摄入热量', 20, right: true),
                      _h('热量缺口', 20, right: true),
                    ]),
                    const SizedBox(height: 4),
                    for (final r in rows)
                      _row(
                        highlight: isTodayInWeek && _isSameDay(r.date, today),
                        children: [
                          Expanded(
                            flex: 24,
                            child: Row(children: [
                              SizedBox(
                                width: 26,
                                child: Text('周${_wk[r.date.weekday - 1]}',
                                    style: fs(11.5, color: C.dim)),
                              ),
                              Text('${r.date.month}/${r.date.day}',
                                  style: fs(12.5, color: r.tracked ? C.ink : C.dim)),
                            ]),
                          ),
                          Expanded(
                            flex: 20,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                r.tracked ? '${r.intake}' : '—',
                                style: num(12.5, color: r.tracked ? C.ink : C.dim),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 20,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                r.tracked ? '${r.gap}' : '—',
                                style: num(13, w: FontWeight.w600,
                                    color: !r.tracked ? C.dim : ((r.gap ?? 0) < 0 ? C.err : C.ok)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    Container(height: 1, color: C.line, margin: const EdgeInsets.only(top: 4, bottom: 8)),
                    Row(children: [
                      Expanded(flex: 24, child: Text('总计', style: fs(12, color: C.muted))),
                      Expanded(
                        flex: 20,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(tracked.isEmpty ? '—' : '$totalIntake',
                              style: num(12.5, color: tracked.isEmpty ? C.dim : C.ink)),
                        ),
                      ),
                      Expanded(
                        flex: 20,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(tracked.isEmpty ? '—' : '$totalGap',
                              style: num(13, w: FontWeight.w600, color: tracked.isEmpty ? C.dim : C.ink)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 7),
                    Row(children: [
                      Expanded(flex: 24, child: Text('与上周相比', style: fs(12, color: C.muted))),
                      Expanded(
                        flex: 20,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            canCompareDiet ? '${_signed(totalIntake - prevIntake)}' : '—',
                            style: num(12.5,
                                color: canCompareDiet ? _diffColor(totalIntake - prevIntake) : C.dim),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 20,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            canCompareDiet ? '${_signed(totalGap - prevGap)}' : '—',
                            style: num(13, w: FontWeight.w600,
                                color: canCompareDiet ? _diffColor(totalGap - prevGap) : C.dim),
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 8),
                Text(
                  '* 热量缺口 = 总消耗 − 摄入热量；总消耗 = 每日目标热量（${app.profileReady ? app.targetKcal.round() : '—'} kcal）'
                  '${app.profileReady ? ' + 当日运动消耗' : '推算得出'}；只统计有饮食记录的日期。',
                  style: fs(10.5, color: C.dim, h: 1.5),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _signed(int v) => v > 0 ? '+$v' : '$v';

  Color _diffColor(int v) => v > 0 ? C.warn : (v < 0 ? C.ok : C.dim);

  Widget _row({required bool highlight, required List<Widget> children}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: highlight
            ? BoxDecoration(
                color: C.accent.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
              )
            : null,
        child: Row(children: children),
      );

  Widget _sumRow(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(label, style: fs(12, color: C.muted)),
          const Spacer(),
          Text(value, style: num(12.5, w: FontWeight.w600, color: color ?? C.ink)),
        ]),
      );

  Widget _h(String t, int flex, {bool right = false}) => Expanded(
        flex: flex,
        child: Align(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t, style: fs(10.5, color: C.dim)),
        ),
      );
}

class _DayRow {
  final DateTime date;
  final double? weight;
  final double? prevWeight;
  final int intake;
  final int burn;
  final int target;

  const _DayRow({
    required this.date,
    required this.weight,
    required this.prevWeight,
    required this.intake,
    required this.burn,
    required this.target,
  });

  bool get tracked => intake > 0;

  double? get change =>
      (weight != null && prevWeight != null) ? weight! - prevWeight! : null;

  /// 热量缺口 = 总消耗（每日目标 + 运动）− 摄入
  int? get gap => tracked ? (target + burn - intake) : null;
}
