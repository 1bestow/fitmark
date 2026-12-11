import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../components.dart';
import '../../core/logic.dart';

/// 训练记录：先给本周概况，再按月倒序列出，点开看单次明细。
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final list = [...app.workouts]..sort((a, b) => b.at.compareTo(a.at));
    final now = DateTime.now();
    final wkStart = dayStart(now).subtract(Duration(days: now.weekday - 1));
    final thisWeek = list.where((w) => w.at.isAfter(wkStart)).toList();
    final rpeList = list.where((w) => w.rpe > 0).toList();
    final avgRpe = rpeList.isEmpty
        ? 0.0
        : rpeList.fold<int>(0, (a, b) => a + b.rpe) / rpeList.length;
    final totalMin = list.fold<int>(0, (a, b) => a + b.minutes);
    const wkn = ['一', '二', '三', '四', '五', '六', '日'];

    final byMonth = <String, List<WorkoutRecord>>{};
    for (final w in list) {
      final k = '${w.at.year} 年 ${w.at.month} 月';
      byMonth.putIfAbsent(k, () => []).add(w);
    }

    return Scaffold(
      backgroundColor: C.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, size: 20, color: C.muted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  const SizedBox(width: 4),
                  Text('训练记录', style: fs(17, w: FontWeight.w700)),
                  const Spacer(),
                  Text('${list.length} 次 · 共 $totalMin 分钟',
                      style: fs(11.5, color: C.dim)),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _stat('本周', '${thisWeek.length}', '次')),
                  const SizedBox(width: 10),
                  Expanded(child: _stat('本周时长', '${thisWeek.fold<int>(0, (a, b) => a + b.minutes)}', '分钟')),
                  const SizedBox(width: 10),
                  Expanded(child: _stat('平均 RPE', rpeList.isEmpty ? '—' : avgRpe.toStringAsFixed(1), ' / 10')),
                  const SizedBox(width: 10),
                  Expanded(child: _stat('最近一次', list.isEmpty ? '—' : _ago(list.first.at), '')),
                ]),
                const SizedBox(height: 18),
                if (list.isEmpty)
                  FmCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 26),
                      child: Column(children: [
                        Text('还没有训练记录', style: fs(14, w: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text('练完一次，这里就会出现当天的时间、组数与复盘', style: fs(12, color: C.muted)),
                      ]),
                    ),
                  )
                else
                  for (final e in byMonth.entries) ...[
                    Text(e.key, style: fs(11.5, color: C.dim, ls: 0.6)),
                    const SizedBox(height: 8),
                    for (final w in e.value)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => _detail(context, w),
                          borderRadius: BorderRadius.circular(18),
                          child: FmCard(
                            pad: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Text(w.title, style: fs(15.5, w: FontWeight.w600)),
                                const Spacer(),
                                Text('${w.minutes}',
                                    style: num(20, w: FontWeight.w700, color: C.orange)),
                                const SizedBox(width: 3),
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text('分钟', style: fs(10.5, color: C.dim)),
                                ),
                              ]),
                              const SizedBox(height: 6),
                              Text(
                                '周${wkn[w.at.weekday - 1]} · ${w.at.month}/${w.at.day} '
                                '${w.at.hour.toString().padLeft(2, '0')}:${w.at.minute.toString().padLeft(2, '0')}'
                                '${w.sets > 0 ? ' · ${w.doneSets}/${w.sets} 组' : ''}'
                                ' · ${w.burn} kcal'
                                '${w.rpe > 0 ? ' · RPE ${w.rpe}' : ''}',
                                style: fs(11.5, color: C.muted, h: 1.5),
                              ),
                              if (w.muscles.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(spacing: 6, runSpacing: 4, children: [
                                  for (final m in w.muscles)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: C.card2,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: C.line),
                                      ),
                                      child: Text(m, style: fs(10.5, color: C.muted)),
                                    ),
                                ]),
                              ],
                              if (w.note.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text('“${w.note}”',
                                    style: fs(11.5, color: C.dim, h: 1.5),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ]),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, String unit) => FmCard(
        pad: const EdgeInsets.fromLTRB(12, 11, 12, 11),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: fs(10.5, color: C.dim)),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(value, style: num(19, w: FontWeight.w600)),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 3),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(unit, style: fs(10, color: C.dim)),
              ),
            ],
          ]),
        ]),
      );

  void _detail(BuildContext context, WorkoutRecord w) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(width: 34, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 14),
            Text(w.title, style: fs(18, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${w.at.year}/${w.at.month}/${w.at.day} ${w.at.hour.toString().padLeft(2, '0')}:${w.at.minute.toString().padLeft(2, '0')}',
                style: fs(12, color: C.muted)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _kv('时长', '${w.minutes}', '分钟')),
              Expanded(child: _kv('完成组数', w.sets > 0 ? '${w.doneSets}/${w.sets}' : '—', '组')),
              Expanded(child: _kv('消耗', '${w.burn}', 'kcal')),
              Expanded(child: _kv('RPE', w.rpe > 0 ? '${w.rpe}' : '—', '/10')),
            ]),
            const SizedBox(height: 14),
            Container(height: 1, color: C.line),
            const SizedBox(height: 12),
            _line('涉及肌群', w.muscles.isEmpty ? '—' : w.muscles.join('、')),
            _line('疼痛', w.pain.isEmpty ? '无记录' : w.pain),
            if (w.note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('复盘', style: fs(11.5, color: C.dim)),
              const SizedBox(height: 4),
              Text(w.note, style: fs(13, h: 1.6)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _kv(String k, String v, String u) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: fs(10.5, color: C.dim)),
        const SizedBox(height: 3),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(v, style: num(18, w: FontWeight.w600)),
          const SizedBox(width: 2),
          Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(u, style: fs(9.5, color: C.dim))),
        ]),
      ]);

  Widget _line(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Text(k, style: fs(12, color: C.muted)),
          const Spacer(),
          Text(v, style: fs(13, w: FontWeight.w600)),
        ]),
      );

  String _ago(DateTime d) {
    final h = DateTime.now().difference(d).inHours;
    if (h < 1) return '刚刚';
    if (h < 24) return '$h 小时前';
    return '${(h / 24).floor()} 天前';
  }
}
