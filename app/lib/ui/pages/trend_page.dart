import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../components.dart';
import 'week_page.dart';

class TrendPage extends StatelessWidget {
  const TrendPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pts = [...app.weights]..sort((a, b) => a.at.compareTo(b.at));
    final values = pts.map((e) => e.kg).toList();
    final cur = app.bodyweight;
    final diff = cur - app.goalWeight;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        Row(children: [
          const Spacer(),
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WeekPage())),
            child: Text('每周总结 ›', style: fs(12.5, color: C.amber)),
          ),
        ]),
        const SizedBox(height: 12),
        FmCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('体重', style: fs(14, w: FontWeight.w600)),
              const Spacer(),
              Text('目标 ${app.goalWeight.toStringAsFixed(0)} kg', style: fs(11, color: C.dim)),
            ]),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(cur.toStringAsFixed(1), style: num(40)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('公斤', style: fs(12, color: C.muted)),
              ),
              const Spacer(),
              Text('距目标 ${diff.toStringAsFixed(1)} kg', style: fs(12, color: diff > 0 ? C.amber : C.green)),
            ]),
            const SizedBox(height: 10),
            if (values.length >= 2) Spark(values, height: 120),
            if (values.length < 2)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text('至少记录两次体重才能画趋势线', style: fs(12, color: C.dim)),
              ),
            const SizedBox(height: 6),
            Text('均线基于每次记录；采样少时趋势带不可靠，只做参考', style: fs(10.5, color: C.dim)),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('记录', style: fs(14, w: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final w in pts.reversed.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Text('${w.at.month}月${w.at.day}日', style: fs(12, color: C.muted)),
                  const Spacer(),
                  Text('${w.kg.toStringAsFixed(1)} kg', style: num(13)),
                ]),
              ),
          ]),
        ),
      ],
    );
  }
}
