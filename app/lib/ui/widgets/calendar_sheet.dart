import 'package:flutter/material.dart';
import '../../state.dart';
import '../../core/logic.dart';
import '../theme.dart';

/// 居中日历弹窗（底部抽屉）：月份翻页、日期网格、本月平均剩余与体重标尺。
/// 选完直接返回所选日期。
Future<DateTime?> showCalendarSheet(BuildContext context) {
  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    // 保持小窗口比例：宽屏时抽屉只占 420 宽并居中，不随窗口拉伸。
    builder: (_) => Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: const _CalendarSheet(),
      ),
    ),
  );
}

class _CalendarSheet extends StatefulWidget {
  const _CalendarSheet();
  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  late DateTime month = DateTime(app.selected.year, app.selected.month);

  static const _wd = ['一', '二', '三', '四', '五', '六', '日'];

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = (first.weekday - 1) % 7; // 周一开头
    final today = dayStart(DateTime.now());

    // 本月平均剩余：已记录过的日子取三线预算，未记录的日子按目标算
    final trackDays = <int>[];
    var sum = 0;
    for (var d = 1; d <= days; d++) {
      final dt = DateTime(month.year, month.month, d);
      if (dt.isAfter(today)) break;
      final l = app.linesOn(dt);
      if (l.intake > 0 || l.burn > 0) {
        trackDays.add(d);
        sum += l.budget;
      }
    }
    final avgRemain = trackDays.isEmpty
        ? app.targetKcal.round()
        : (sum / trackDays.length).round();

    return Container(
      decoration: const BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 14),
          Row(children: [
            Text('${month.year}年${month.month}月', style: fs(18, w: FontWeight.w700)),
            const Spacer(),
            IconButton(
              onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)),
              icon: const Icon(Icons.chevron_left, color: C.muted),
            ),
            IconButton(
              onPressed: () => setState(() => month = DateTime(month.year, month.month + 1)),
              icon: const Icon(Icons.chevron_right, color: C.muted),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, today),
              child: Text('今天', style: fs(13, color: C.amber, w: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            for (final w in _wd)
              Expanded(child: Center(child: Text(w, style: fs(11, color: C.dim)))),
          ]),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.15,
            ),
            itemCount: lead + days,
            itemBuilder: (ctx, i) {
              if (i < lead) return const SizedBox.shrink();
              final d = i - lead + 1;
              final dt = DateTime(month.year, month.month, d);
              final isSel = dateKey(dt) == dateKey(app.selected);
              final isToday = dateKey(dt) == dateKey(today);
              final hasData = app.linesOn(dt).intake > 0 || app.burnOn(dt) > 0;
              return InkWell(
                onTap: () => Navigator.pop(context, dt),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSel ? C.amberDim : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isSel ? C.amber : Colors.transparent, width: 1.2),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('$d', style: fs(14, color: isSel ? C.amber : C.ink, w: isSel ? FontWeight.w700 : FontWeight.w500)),
                    const SizedBox(height: 2),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: hasData ? (isToday ? C.amber : C.green) : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.donut_small_outlined, size: 15, color: C.muted),
              const SizedBox(width: 6),
              Text(trackDays.isEmpty ? '本月还没记录' : '低于目标的平均剩余', style: fs(11.5, color: C.muted)),
              const Spacer(),
              Text('$avgRemain kcal/天', style: fs(12.5, w: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('体重', style: fs(12, color: C.muted)),
                const SizedBox(width: 8),
                Text('${app.bodyweight.toStringAsFixed(1)} 公斤', style: num(18)),
                const Spacer(),
                Text('目标 ${app.goalWeight.toStringAsFixed(0)}', style: fs(11, color: C.dim)),
              ]),
              const SizedBox(height: 8),
              _ruler(app.bodyweight, app.goalWeight),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _ruler(double current, double goal) {
    final ticks = List.generate(5, (i) => current + (goal - current) * i / 4);
    return SizedBox(
      height: 34,
      child: LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, right: 0, top: 14, child: Container(height: 1.5, color: C.line)),
          for (var i = 0; i < ticks.length; i++)
            Positioned(
              left: (w * i / 4 - 20).clamp(0.0, w - 44),
              top: 4,
              child: SizedBox(
                width: 44,
                child: Column(children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: i == 0 ? C.amber : C.card2,
                      border: Border.all(color: i == 0 ? C.amber : C.line, width: 1.6),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(ticks[i].toStringAsFixed(1), style: fs(8.5, color: C.dim)),
                ]),
              ),
            ),
        ]);
      }),
    );
  }
}
