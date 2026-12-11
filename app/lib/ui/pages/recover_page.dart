import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../../core/logic.dart';
import '../components.dart';
import '../widgets/anatomy_body.dart';
import 'history_page.dart';

class RecoverPage extends StatelessWidget {
  const RecoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    final states = app.muscleStates();
    final red = states.where((s) => s.level == 'red').length;
    final amber = states.where((s) => s.level == 'amber').length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        Row(children: [
          const Spacer(),
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryPage())),
            child: Text('训练记录', style: fs(12.5, color: C.amber)),
          ),
        ]),
        const SizedBox(height: 4),
        Text('最晚一次训练距今小时数 → 颜色；同肌群 48h 内再练要降量', style: fs(12, color: C.muted)),
        const SizedBox(height: 14),
        FmCard(
          child: Column(children: [
            Row(children: [
              _dot(C.rose, '红 · 训练中 $red'),
              const SizedBox(width: 14),
              _dot(C.amberLight, '黄 · 恢复中 $amber'),
              const Spacer(),
              _dot(C.green, '绿 · 可练'),
            ]),
            const SizedBox(height: 4),
            AnatomyBody(states),
            const SizedBox(height: 6),
            Row(children: [
              Text('背面', style: fs(10.5, color: C.dim)),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final n in AnatomyBody.backNames())
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _levelColor(states, n),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(n, style: fs(10.5, color: C.muted)),
                    ]),
                ]),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          child: Column(children: [
            for (final s in states)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Container(
                    width: 9, height: 9,
                    decoration: BoxDecoration(
                      color: s.level == 'red' ? C.rose : (s.level == 'amber' ? C.amberLight : C.green),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(s.name, style: fs(13, w: FontWeight.w600)),
                  const Spacer(),
                  Text(s.hours > 900 ? '无记录' : '${s.hours.toStringAsFixed(0)} 小时前', style: fs(11.5, color: C.muted)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 52,
                    child: Text(s.label, textAlign: TextAlign.right,
                        style: fs(11.5, color: s.hours < 48 ? C.rose : C.muted)),
                  ),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('规则基线（L1）', style: fs(13, w: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final t in const [
              '力量日后 72 小时内不安排同主项大重量',
              '增肌日 48 小时内不再练同一肌群',
              '红区再练：重量 −30% 或换动作，不做力竭',
              '疼痛 ≥4/10 或肿胀：本次停止该动作，记录疼痛',
              '酸胀（DOMS）不是疼痛，可低强度活动',
            ])
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('· $t', style: fs(11.5, color: C.muted)),
              ),
          ]),
        ),
      ],
    );
  }

  Widget _dot(Color c, String t) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(t, style: fs(10.5, color: C.muted)),
      ]);

  Color _levelColor(List<MuscleState> states, String name) {
    final s = states.where((e) => e.name == name);
    final l = s.isEmpty ? 'green' : s.first.level;
    return l == 'red' ? C.rose : (l == 'amber' ? C.amberLight : C.green);
  }
}
