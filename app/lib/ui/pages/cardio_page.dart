import 'package:flutter/material.dart';

import '../../core/logic.dart';
import '../../state.dart';
import '../brand.dart';
import '../components.dart' show Chip2;
import '../icons.dart';
import '../theme.dart';

/// 有氧运动：选类型 + 填分钟 → 按体重与 MET 估算消耗，记到当天。
class CardioPage extends StatefulWidget {
  const CardioPage({super.key});

  @override
  State<CardioPage> createState() => _CardioPageState();
}

const _cardioMet = <String, double>{
  '跑步': 8.3,
  '羽毛球': 5.5,
  '爬楼梯': 8.8,
  '爬坡': 6.0,
};

class _CardioPageState extends State<CardioPage> {
  String _type = '跑步';
  final _min = TextEditingController(text: '30');

  @override
  void dispose() {
    _min.dispose();
    super.dispose();
  }

  int get _kcal {
    final m = int.tryParse(_min.text.trim()) ?? 0;
    final w = app.bodyweight > 0 ? app.bodyweight : 70.0;
    return (_cardioMet[_type]! * w * m / 60).round();
  }

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    final today = app.cardioOn(d);
    final week = _weekBars();

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: FmIcon(FmIcons.back, size: 20, color: C.ink),
                ),
              ),
              const SizedBox(width: 2),
              Text('有氧运动', style: fs(16, w: FontWeight.w700)),
              const Spacer(),
            ]),
          ),
          Container(height: 1, color: C.line),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
                  children: [
                    Text('没去健身房也能记', style: fs(13, color: C.muted, h: 1.6)),
                    const SizedBox(height: 10),
                    FmCard(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('类型', style: caps(10, color: C.dim, ls: 2)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final t in _cardioMet.keys)
                            Chip2(t, on: _type == t, onTap: () => setState(() => _type = t)),
                        ]),
                        const SizedBox(height: 14),
                        Text('时长（分钟）', style: caps(10, color: C.dim, ls: 2)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _min,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              style: num(20, w: FontWeight.w700),
                              cursorColor: C.ember,
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: '30',
                                hintStyle: num(20, color: C.dim),
                                filled: true,
                                fillColor: C.card2,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: C.line),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: C.line),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: C.ember),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text('预计消耗', style: caps(9.5, color: C.dim, ls: 1.6)),
                            const SizedBox(height: 2),
                            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text('$_kcal', style: num(24, w: FontWeight.w700, color: C.ember)),
                              const SizedBox(width: 3),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('kcal', style: fs(10.5, color: C.muted)),
                              ),
                            ]),
                          ]),
                        ]),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: FilledButton(
                            onPressed: () {
                              final m = int.tryParse(_min.text.trim()) ?? 0;
                              if (m < 1 || m > 300) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('时长填 1–300 分钟')),
                                );
                                return;
                              }
                              setState(() => app.addCardio(CardioEntry(_type, m, _kcal, DateTime.now())));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('已记：$_type $m 分钟 · $_kcal kcal')),
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: C.ember,
                              foregroundColor: C.onEmber,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                            ),
                            child: Text('记一笔', style: fs(15, w: FontWeight.w700, color: C.onEmber)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('按体重 ${app.bodyweight > 0 ? app.bodyweight.toStringAsFixed(1) : '70.0'} kg 与 MET 估算（跑步 8.3 / 羽毛球 5.5 / 爬楼梯 8.8 / 爬坡 6.0），并计入当天的「锻炼」消耗。',
                            style: fs(10, color: C.dim, h: 1.5)),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    FmCard(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('近 7 天有氧（千卡）', style: caps(10, color: C.dim, ls: 2)),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 74,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < 7; i++) ...[
                                Expanded(
                                  child: Builder(builder: (_) {
                                    final k = week[i];
                                    final maxK = week.reduce((a, b) => a > b ? a : b);
                                    final h = maxK == 0 ? 4.0 : (k / maxK * 54).clamp(4.0, 54.0);
                                    final day = DateTime.now().subtract(Duration(days: 6 - i));
                                    final isToday = i == 6;
                                    return Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                                      Container(
                                        width: 14,
                                        height: h,
                                        decoration: BoxDecoration(
                                          color: k > 0 ? (isToday ? C.ember : C.ember.withValues(alpha: 0.55)) : C.line,
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text('${day.day}', style: fs(9.5, color: isToday ? C.ink : C.dim)),
                                    ]);
                                  }),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      Text('这一天的有氧', style: fs(14, w: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Text('${today.length} 条', style: fs(11, color: C.dim)),
                    ]),
                    const SizedBox(height: 8),
                    if (today.isEmpty)
                      FmCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Text('还没有记录。上面选类型、填时长，记一笔就会出现在这里。',
                            style: fs(12, color: C.dim, h: 1.6)),
                      )
                    else
                      FmCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Column(children: [
                          for (final e in today)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Row(children: [
                                const FmIcon(FmIcons.run, size: 16, color: C.muted),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(e.type, style: fs(13.5, w: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')} · ${e.minutes} 分钟',
                                      style: fs(11, color: C.dim),
                                    ),
                                  ]),
                                ),
                                Text('${e.kcal}', style: num(15, w: FontWeight.w600)),
                                const SizedBox(width: 3),
                                Text('kcal', style: fs(10, color: C.dim)),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => setState(() => app.removeCardio(e)),
                                  child: const FmIcon(FmIcons.close, size: 15, color: C.dim),
                                ),
                              ]),
                            ),
                        ]),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  /// 近 7 天（含今天）每天的有氧 kcal。
  List<int> _weekBars() {
    final now = DateTime.now();
    final out = <int>[];
    for (var i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      out.add(app.cardioOn(day).fold<int>(0, (a, b) => a + b.kcal));
    }
    return out;
  }
}
