import 'package:flutter/material.dart';

import '../../core/logic.dart';
import '../../state.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';

/// 某一天已经有训练记录时，计划页改成这一天的记录 + 复盘 + 动线分析入口。
/// 用户的原则是「一天只练一次」，所以练完之后这里不再出现向导。
class DayRecordView extends StatelessWidget {
  const DayRecordView({super.key, required this.day, required this.records});

  final DateTime day;
  final List<WorkoutRecord> records;

  @override
  Widget build(BuildContext context) {
    final d = day;
    const wd = ['一', '二', '三', '四', '五', '六', '日'];
    final isToday = dateKey(d) == dateKey(DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        Text('周${wd[d.weekday - 1]} · ${d.month} 月 ${d.day} 日',
            style: caps(10, color: C.dim, ls: 2.0)),
        const SizedBox(height: 10),
        Text(isToday ? '今天的训练' : '这天的训练',
            style: fs(29, w: FontWeight.w800, h: 1.05, ls: -0.5)),
        const SizedBox(height: 8),
        Text(
          isToday
              ? '已经练过了。下面是这次的记录与复盘，动线分析也从这里进。'
              : '这一天的训练记录与复盘。切换上方日期可以看到别的日子。',
          style: fs(12.5, color: C.muted, h: 1.65),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < records.length; i++) ...[
          _RecordCard(record: records[i], index: app.workouts.indexOf(records[i])),
          const SizedBox(height: 14),
        ],
        const MotionAnalysisCard(),
        const SizedBox(height: 14),
        const _OnePerDayNote(),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record, required this.index});
  final WorkoutRecord record;
  final int index;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final hh = r.at.hour.toString().padLeft(2, '0');
    final mm = r.at.minute.toString().padLeft(2, '0');
    return FmCard(
      accent: true,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(r.title, style: fs(20, w: FontWeight.w800, h: 1.1)),
          ),
          Text('$hh:$mm', style: caps(10, color: C.dim, ls: 1.6)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _stat('${r.minutes}', '分钟'),
          _stat('${r.burn}', '千卡'),
          _stat('${r.doneSets}/${r.sets}', '组'),
          _stat(r.rpe == 0 ? '–' : '${r.rpe}', 'RPE'),
        ]),
        const SizedBox(height: 14),
        SlantDivider(),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final m in r.muscles) FmTag(m)],
        ),
        const SizedBox(height: 14),
        Row(children: [
          const FmIcon(FmIcons.sparkle, size: 14, color: C.orange),
          const SizedBox(width: 8),
          Text('复盘', style: fs(12, w: FontWeight.w700, color: C.ink)),
          const Spacer(),
          TextButton(
            onPressed: () => _edit(context),
            style: TextButton.styleFrom(
              foregroundColor: C.orange,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(r.note.isEmpty ? '写一句' : '修改', style: fs(12, w: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(
          r.note.isEmpty ? '还没写。下次想知道「这次为什么没做完」，这里的一句话比数字有用。' : r.note,
          style: fs(12.5, color: r.note.isEmpty ? C.dim : C.muted, h: 1.7),
        ),
        if (r.pain.isNotEmpty && r.pain != '无') ...[
          const SizedBox(height: 10),
          Row(children: [
            const FmIcon(FmIcons.info, size: 13, color: C.err),
            const SizedBox(width: 6),
            Text('疼痛：${r.pain}', style: fs(12, color: C.err)),
          ]),
        ],
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _stat(String v, String label) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v, style: num(22, color: C.ink)),
          const SizedBox(height: 2),
          Text(label, style: caps(9, color: C.dim, ls: 1.8)),
        ]),
      );

  Future<void> _edit(BuildContext context) async {
    final noteCtrl = TextEditingController(text: record.note);
    var rpe = record.rpe;
    var pain = record.pain.isEmpty ? '无' : record.pain.split('·').first.trim();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('编辑复盘', style: fs(18, w: FontWeight.w800)),
            const SizedBox(height: 14),
            Text('这次练完感觉如何（RPE，可不填）', style: fs(12, color: C.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final v in [0, 6, 7, 8, 9, 10])
                FmChip(v == 0 ? '不评' : '$v', on: rpe == v, onTap: () => setS(() => rpe = v)),
            ]),
            const SizedBox(height: 14),
            Text('有没有疼痛', style: fs(12, color: C.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final p in const ['无', '膝', '腰', '肩', '腕', '肘'])
                FmChip(p, on: pain == p, onTap: () => setS(() => pain = p)),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              style: fs(13),
              decoration: InputDecoration(
                hintText: '一句话：哪里没做到、下次改什么',
                hintStyle: fs(12.5, color: C.dim),
                filled: true,
                fillColor: C.card2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: C.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: C.line),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.orange,
                  foregroundColor: C.onEmber,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  app.setFeedback(index,
                      rpe: rpe,
                      pain: pain == '无' ? '无' : pain,
                      note: noteCtrl.text.trim());
                  Navigator.pop(ctx);
                },
                child: Text('保存', style: fs(15, w: FontWeight.w700, color: C.onEmber)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 动线分析入口：这一版先提供入口与说明，视频解码与姿态推理在 fitmark-motion 里。
class MotionAnalysisCard extends StatelessWidget {
  const MotionAnalysisCard({super.key});

  @override
  Widget build(BuildContext context) {
    return FmCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const FmIcon(FmIcons.camera, size: 16, color: C.ink),
          const SizedBox(width: 8),
          Text('动线分析', style: fs(15, w: FontWeight.w700)),
          const Spacer(),
          Text('导入视频', style: caps(9.5, color: C.dim, ls: 1.8)),
        ]),
        const SizedBox(height: 8),
        Text('看这一次的杠铃 / 哑铃轨迹偏了多少厘米、关节角度和节奏在哪一帧掉下来。',
            style: fs(12.5, color: C.muted, h: 1.7)),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: () => _explain(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: C.ink,
              side: BorderSide(color: C.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const FmIcon(FmIcons.play, size: 14, color: C.ink),
            label: Text('选择训练视频', style: fs(13, w: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }

  void _explain(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('动线分析还没有接进这个包', style: fs(17, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(
            '分析逻辑已经在仓库的 fitmark-motion 里跑通：导入视频 → 33 点姿态 → 杠铃/哑铃轨迹 → '
            '偏差 cm、髋角、节奏与左右对称 → 扣分项和一句纠正。\n\n'
            '这一版的客户端还没把解码器与姿态模型打进去（会把包体撑大十几 MB），'
            '所以先留入口与位置，下一版接入后这里直接显示这一次的轨迹图。',
            style: fs(12.5, color: C.muted, h: 1.75),
          ),
          const SizedBox(height: 12),
          for (final line in const [
            '① 手机端：先截取一段侧面 10–20 秒的视频',
            '② 分析在本机完成，不上传',
            '③ 结果挂在当天这一次训练下面，可对比历史',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(line, style: fs(12.5, color: C.ink)),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: C.card2,
                foregroundColor: C.muted,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: Text('知道了', style: fs(14, w: FontWeight.w600, color: C.muted)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _OnePerDayNote extends StatelessWidget {
  const _OnePerDayNote();

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const FmIcon(FmIcons.info, size: 13, color: C.dim),
      const SizedBox(width: 8),
      Expanded(
        child: Text('一天只记一次训练：练完这里就是当天的记录，明天再回来会重新问「今天想怎么练」。',
            style: fs(11.5, color: C.dim, h: 1.6)),
      ),
    ]);
  }
}

/// 过去的某一天没有任何训练记录。
class EmptyDayView extends StatelessWidget {
  const EmptyDayView({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    const wd = ['一', '二', '三', '四', '五', '六', '日'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        Text('周${wd[day.weekday - 1]} · ${day.month} 月 ${day.day} 日',
            style: caps(10, color: C.dim, ls: 2.0)),
        const SizedBox(height: 10),
        Text('这天没有训练', style: fs(26, w: FontWeight.w800, h: 1.1, ls: -0.5)),
        const SizedBox(height: 8),
        Text('没有记录就是没有练。回到今天，生成一次计划并完成，这里就会留下这一天的记录。',
            style: fs(12.5, color: C.muted, h: 1.7)),
        const SizedBox(height: 20),
        FmCard(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('为什么不能补录', style: fs(13, w: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('训练记录的价值在「当时的重量与感受」。事后补的数字只能记个大概，反而会污染下次的起始重量推断。',
                style: fs(12, color: C.muted, h: 1.7)),
          ]),
        ),
      ],
    );
  }
}
