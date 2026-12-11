import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../components.dart';

class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) {
    final rows = app.weekRows(app.selected);
    final inBudget = rows.where((r) => r.food > 0 && r.remain >= 0).length;
    final tracked = rows.where((r) => r.food > 0).length;
    final avgRemain = rows.isEmpty ? 0 : (rows.fold(0, (a, b) => a + b.remain) / rows.length).round();
    const wk = ['一', '二', '三', '四', '五', '六', '日'];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text('每周总结', style: fs(17, w: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          FmCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('$tracked', style: num(26, color: C.green)),
                const SizedBox(width: 8),
                Text('卡路里', style: fs(12, color: C.muted)),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: C.green.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                  child: Text(inBudget >= tracked ? '预算内' : '有超支', style: fs(11, color: C.green)),
                ),
              ]),
              const SizedBox(height: 6),
              Text('本周已跟踪 $tracked 天，共 7 天；平均剩余 $avgRemain kcal/天',
                  style: fs(12, color: C.muted)),
            ]),
          ),
          const SizedBox(height: 14),
          FmCard(
            pad: const EdgeInsets.all(14),
            child: Column(children: [
              Row(children: [
                _h('日期', 2), _h('食物', 1), _h('锻炼', 1), _h('剩余', 1),
              ]),
              const Divider(color: C.line, height: 12),
              for (final r in rows) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Expanded(
                      flex: 2,
                      child: Text('周${wk[r.date.weekday - 1]}  ${r.date.month}/${r.date.day}',
                          style: fs(12, color: C.muted)),
                    ),
                    Expanded(flex: 1, child: Text(r.food > 0 ? '${r.food}' : '—', style: num(12.5))),
                    Expanded(flex: 1, child: Text(r.burn > 0 ? '${r.burn}' : '—', style: num(12.5, color: C.blue))),
                    Expanded(
                      flex: 1,
                      child: Text(
                        r.food > 0 ? '${r.remain}' : '—',
                        style: num(12.5, color: r.remain < 0 ? C.rose : C.ink),
                      ),
                    ),
                  ]),
                ),
                const Divider(color: C.line, height: 1),
              ],
              const SizedBox(height: 8),
              Row(children: [
                Expanded(flex: 2, child: Text('总计', style: fs(12, color: C.muted))),
                Expanded(flex: 1, child: Text('${rows.fold(0, (a, b) => a + b.food)}', style: num(12.5))),
                Expanded(flex: 1, child: Text('${rows.fold(0, (a, b) => a + b.burn)}', style: num(12.5, color: C.blue))),
                Expanded(flex: 1, child: Text('$avgRemain', style: num(12.5))),
              ]),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('* 基于每日 ${app.targetKcal.round()} 卡路里目标', style: fs(10.5, color: C.dim)),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _h(String t, int flex) => Expanded(
        flex: flex,
        child: Text(t, style: fs(11, color: C.dim)),
      );
}
