import 'package:flutter/material.dart';
import '../../state.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';
import '../../core/mood.dart';
import '../../core/logic.dart';
import 'week_page.dart';

const _moodColors = <Color>[C.ok, C.orange, C.muted, C.blue, C.err];

class MoodPage extends StatefulWidget {
  const MoodPage({super.key});
  @override
  State<MoodPage> createState() => _MoodPageState();
}

class _MoodPageState extends State<MoodPage> {
  final _note = TextEditingController();
  String _loadedKey = '';
  int? _picked;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// 跟随全局选中日期加载当天心情；用户切换日期时重置输入。
  void _sync(DateTime d) {
    final k = dateKey(d);
    if (_loadedKey == k) return;
    _loadedKey = k;
    final e = app.moodOn(d);
    _picked = e?.mood;
    _note.text = e?.note ?? '';
  }

  void _save(DateTime d) {
    final m = _picked;
    if (m == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('先选一个今天的心情')));
      return;
    }
    app.saveMood(d, m, _note.text);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已记下今天的心情')));
  }

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    _sync(d);
    final entry = app.moodOn(d);
    final days = app.moods.keys.toList()..sort((a, b) => b.compareTo(a));
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        Row(children: [
          Text('心情日记', style: fs(11.5, color: C.dim)),
          const Spacer(),
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WeekPage()),
            ),
            behavior: HitTestBehavior.opaque,
            child: Row(children: [
              Text('每周总结', style: fs(12.5, color: C.orange, w: FontWeight.w600)),
              const SizedBox(width: 2),
              const FmIcon(FmIcons.chevronRight, size: 14, color: C.orange),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        FmCard(
          elevated: true,
          accent: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const FmIcon(FmIcons.sparkle, size: 15, color: C.orange),
              const SizedBox(width: 7),
              Text('这一天过得怎么样', style: fs(14, w: FontWeight.w700)),
              const Spacer(),
              if (entry != null) const FmTag('已记录', kind: FmTagKind.ok),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < moodLabels.length; i++)
                _moodChip(i, _picked == i, () => setState(() => _picked = i)),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLines: 3,
              style: fs(13.5, h: 1.5),
              cursorColor: C.orange,
              decoration: InputDecoration(
                hintText: '一句话：今天发生了什么、为什么开心或难受……',
                hintStyle: fs(12, color: C.dim),
                filled: true,
                fillColor: C.card2,
                contentPadding: const EdgeInsets.all(12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(C.rBtn),
                  borderSide: const BorderSide(color: C.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(C.rBtn),
                  borderSide: const BorderSide(color: C.orange, width: 1.2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.orange,
                  foregroundColor: C.onEmber,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                ),
                onPressed: () => _save(d),
                child: Text(entry == null ? '记下来' : '更新这一天', style: fs(14, w: FontWeight.w700)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        Row(children: [
          Text('最近的心情', style: fs(14, w: FontWeight.w700, ls: 0.4)),
          const SizedBox(width: 8),
          FmTag('${app.moods.length} 天'),
          const Spacer(),
          Text('只存在本机', style: fs(10.5, color: C.dim)),
        ]),
        const SizedBox(height: 10),
        if (days.isEmpty)
          FmCard(
            child: Text('还没有日记。每天记一句，过一段时间翻回来，会看到自己的状态曲线。',
                style: fs(12, color: C.dim, h: 1.6)),
          )
        else
          FmCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: C.line),
                InkWell(
                  onTap: () => setState(() {
                    app.setDate(DateTime.tryParse(days[i]) ?? d);
                    _loadedKey = '';
                  }),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: _row(days[i]),
                  ),
                ),
              ],
            ]),
          ),
      ],
    );
  }

  Widget _row(String key) {
    final e = app.moods[key];
    if (e == null) return const SizedBox.shrink();
    final dt = DateTime.tryParse(key) ?? DateTime.now();
    final color = _moodColors[e.mood.clamp(0, _moodColors.length - 1)];
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('${dt.month} 月 ${dt.day} 日', style: fs(12, color: C.muted)),
            const SizedBox(width: 8),
            Text(moodLabels[e.mood.clamp(0, moodLabels.length - 1)],
                style: fs(12.5, w: FontWeight.w700, color: color)),
          ]),
          if (e.note.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(e.note, style: fs(12, color: C.muted, h: 1.45)),
          ],
        ]),
      ),
    ]);
  }

  Widget _moodChip(int i, bool on, VoidCallback onTap) {
    final color = _moodColors[i];
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: on ? color.withValues(alpha: 0.18) : C.card2,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: on ? color : C.line),
        ),
        child: Row(children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: on ? color : C.dim, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(moodLabels[i],
              style: fs(12.5, w: FontWeight.w600, color: on ? color : C.ink)),
        ]),
      ),
    );
  }
}
