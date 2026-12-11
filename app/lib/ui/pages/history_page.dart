import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../components.dart';
import '../../core/logic.dart';

/// 训练记录：倒序列出，点开看组数、RPE、疼痛与备注。
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final list = [...app.workouts]..sort((a, b) => b.at.compareTo(a.at));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text('训练记录', style: fs(17, w: FontWeight.w700)),
      ),
      body: list.isEmpty
          ? Center(child: Text('还没有训练记录', style: fs(13, color: C.muted)))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final w = list[i];
                return InkWell(
                  onTap: () => _detail(context, w),
                  borderRadius: BorderRadius.circular(14),
                  child: FmCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(w.title, style: fs(15, w: FontWeight.w700)),
                        const Spacer(),
                        Text('${w.minutes} 分钟', style: num(14, color: C.amber)),
                      ]),
                      const SizedBox(height: 6),
                      Text(
                        '${_fmt(w.at)} · ${w.doneSets > 0 ? '${w.doneSets}/${w.sets} 组' : '${w.minutes} 分钟'} · ${w.burn} kcal'
                        '${w.rpe > 0 ? ' · RPE ${w.rpe}' : ''}'
                        '${w.pain.isNotEmpty ? ' · 疼痛：${w.pain}' : ''}',
                        style: fs(11.5, color: C.muted),
                      ),
                      if (w.note.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(w.note, style: fs(11.5, color: C.dim), maxLines: 2, overflow: TextOverflow.ellipsis),
                      ],
                    ]),
                  ),
                );
              },
            ),
    );
  }

  void _detail(BuildContext context, WorkoutRecord w) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(w.title, style: fs(18, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('${_fmt(w.at)} · ${w.minutes} 分钟', style: fs(12, color: C.muted)),
          const SizedBox(height: 14),
          _row('完成组数', w.sets > 0 ? '${w.doneSets} / ${w.sets}' : '—'),
          _row('估算消耗', '${w.burn} kcal'),
          _row('RPE', w.rpe > 0 ? '${w.rpe} / 10' : '未填'),
          _row('疼痛', w.pain.isEmpty ? '无记录' : w.pain),
          _row('涉及肌群', w.muscles.isEmpty ? '—' : w.muscles.join('、')),
          if (w.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('备注', style: fs(12, color: C.muted)),
            const SizedBox(height: 4),
            Text(w.note, style: fs(13)),
          ],
        ]),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Text(k, style: fs(12.5, color: C.muted)),
          const Spacer(),
          Text(v, style: fs(13, w: FontWeight.w600)),
        ]),
      );

  String _fmt(DateTime d) {
    const wk = ['一', '二', '三', '四', '五', '六', '日'];
    return '${d.year}/${d.month}/${d.day} 周${wk[d.weekday - 1]} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
