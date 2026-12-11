import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../../core/logic.dart';
import '../../core/plan.dart' as pe;
import '../components.dart';
import '../widgets/anatomy_body.dart';
import 'history_page.dart';

/// 恢复页：先给结论（今天练什么），再给证据（哪几块还没缓过来），
/// 人形图降为配角，规则基线默认收起。
class RecoverPage extends StatefulWidget {
  const RecoverPage({super.key});

  @override
  State<RecoverPage> createState() => _RecoverPageState();
}

class _Group {
  final String name;
  final pe.Muscle muscle;
  final List<String> parts;
  const _Group(this.name, this.muscle, this.parts);
}

const _groups = <_Group>[
  _Group('胸', pe.Muscle.chest, ['胸', '肱三']),
  _Group('背', pe.Muscle.back, ['背', '肱二']),
  _Group('腿', pe.Muscle.legs, ['股四', '臀', '腘绳', '小腿']),
  _Group('肩', pe.Muscle.shoulders, ['肩']),
  _Group('臂', pe.Muscle.arms, ['肱二', '肱三']),
  _Group('核心', pe.Muscle.core, ['核心']),
];

class _RecoverPageState extends State<RecoverPage> {
  bool _rules = false;

  @override
  Widget build(BuildContext context) {
    final states = app.muscleStates();
    final byName = {for (final s in states) s.name: s};

    final rows = [
      for (final g in _groups)
        _GroupRow(
          g,
          hours: g.parts.map((p) => byName[p]?.hours ?? 999).reduce((a, b) => a < b ? a : b),
          parts: [for (final p in g.parts) byName[p]].whereType<MuscleState>().toList(),
        ),
    ]..sort((a, b) => _rank(a).compareTo(_rank(b)).sign == 0 ? a.hours.compareTo(b.hours) : _rank(a).compareTo(_rank(b)));

    final known = rows.where((r) => r.hours < 900).toList();
    final greens = rows.where((r) => r.level == 'green' && r.hours < 900).toList();
    final ambers = rows.where((r) => r.level == 'amber').toList();
    final top = greens.isNotEmpty
        ? greens.first
        : (ambers.isNotEmpty
            ? ambers.first
            : (known.isNotEmpty ? known.first : null));

    final headline = known.isEmpty
        ? '还没有训练记录，随便挑一个部位开始'
        : greens.length >= 3
            ? '大部分部位都缓过来了，按计划练没问题'
            : greens.isNotEmpty
                ? '今天建议练${greens.take(2).map((r) => r.group.name).join('、')}，其余还在恢复'
                : ambers.isNotEmpty
                    ? '都在恢复期，今天建议轻量或换有氧'
                    : '还没缓过来，今天休息更划算';

    final advice = top == null
        ? '第一次练，重量按体重估着来，先记一次基线'
        : top.level == 'green'
            ? '${top.group.name}上一次是${_ago(top.hours)}，今天可以正常上强度'
            : '${top.group.name}${_ago(top.hours)}练过，还在恢复，练的话重量降三成、不做力竭';

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('今天能练什么', style: fs(24, w: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const HistoryPage())),
                child: Text('训练记录', style: fs(12.5, color: C.ember)),
              ),
            ]),
            const SizedBox(height: 2),
            Text('按最近一次同肌群训练的间隔算，48 小时内算「训练中」，72 小时才算恢复', style: fs(11.5, color: C.muted)),
            const SizedBox(height: 12),

            // —— 结论卡 ——
            FmCard(
              color: C.card,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 7, height: 7,
                    decoration: BoxDecoration(
                      color: greens.isEmpty ? C.warn : C.ok,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(greens.isEmpty ? '恢复中' : '可练', style: fs(11, color: C.muted, ls: 0.6)),
                ]),
                const SizedBox(height: 8),
                Text(headline, style: fs(19, w: FontWeight.w600, h: 1.35)),
                const SizedBox(height: 6),
                Text(advice, style: fs(12.5, color: C.muted, h: 1.6)),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final r in rows.take(6))
                    Chip2(
                      '${r.group.name} · ${_ago(r.hours)}',
                      on: true,
                      accent: r.hours > 900 ? C.dim : (r.level == 'red' ? C.rose : (r.level == 'amber' ? C.warn : C.ok)),
                      onTap: () {
                        app.muscle = r.group.muscle;
                        app.persist();
                        app.goTab(1);
                      },
                    ),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: _bigButton(
                      top == null ? '自己挑一天' : '按建议练${greens.isNotEmpty ? top.group.name : ''}',
                      primary: true,
                      onTap: () {
                        app.muscle = top?.group.muscle ?? pe.Muscle.full;
                        app.persist();
                        app.goTab(1);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 96,
                    child: _bigButton('自己选', primary: false, onTap: () => app.goTab(1)),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),

            // —— 分组状态 ——
            Text('各部位状态', style: fs(13, w: FontWeight.w600)),
            const SizedBox(height: 2),
            Text('灰条 = 距离恢复满 72 小时还差多少', style: fs(11, color: C.dim)),
            const SizedBox(height: 8),
            FmCard(
              child: Column(children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Container(height: 1, color: C.line),
                  ),
                  _row(rows[i]),
                ],
              ]),
            ),
            const SizedBox(height: 14),

            // —— 人形图（配角） ——
            Text('哪几块还没缓过来', style: fs(13, w: FontWeight.w600)),
            const SizedBox(height: 2),
            Text('红 = 48 小时内练过，黄 = 48–72 小时，绿 = 已恢复', style: fs(11, color: C.dim)),
            const SizedBox(height: 8),
            FmCard(
              pad: const EdgeInsets.fromLTRB(6, 10, 12, 6),
              child: AnatomyBody(states, height: 236),
            ),
            const SizedBox(height: 10),
            Row(children: [
              for (final n in AnatomyBody.backNames())
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(children: [
                    Container(
                      width: 6, height: 6,
                      decoration: BoxDecoration(
                        color: _levelColor(byName[n]?.level ?? 'green'),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(n, style: fs(10.5, color: C.muted)),
                  ]),
                ),
              const Spacer(),
              Text('前视图看不到背面，用点示意', style: fs(10, color: C.dim)),
            ]),
            const SizedBox(height: 16),

            // —— 规则（默认收起） ——
            GestureDetector(
              onTap: () => setState(() => _rules = !_rules),
              child: Row(children: [
                Text('为什么这么算', style: fs(12.5, w: FontWeight.w600, color: C.muted)),
                const SizedBox(width: 6),
                Icon(_rules ? Icons.expand_less : Icons.expand_more, size: 16, color: C.dim),
              ]),
            ),
            if (_rules)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final t in const [
                    '力量日后 72 小时内不安排同主项大重量',
                    '增肌日 48 小时内不再练同一肌群',
                    '红区再练：重量 −30% 或换动作，不做力竭',
                    '疼痛 ≥4/10 或肿胀：本次停止该动作，记录疼痛',
                    '酸胀（DOMS）不是疼痛，可低强度活动',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('· $t', style: fs(11.5, color: C.muted, h: 1.6)),
                    ),
                ]),
              ),
          ]),
        ),
      ],
    );
  }

  Widget _row(_GroupRow r) {
    final unknown = r.hours > 900;
    final level = unknown ? 'none' : r.level;
    final remaining = unknown ? 72.0 : (72 - r.hours).clamp(0.0, 72.0);
    return Row(children: [
      SizedBox(
        width: 44,
        child: Text(r.group.name, style: fs(14, w: FontWeight.w600)),
      ),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 6,
              child: Row(children: [
                Expanded(
                  flex: (72 - remaining).round().clamp(1, 72),
                  child: Container(color: _levelColor(level)),
                ),
                Expanded(
                  flex: remaining.round().clamp(1, 72),
                  child: Container(color: C.line),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            r.parts.map((p) => '${p.name} ${_ago(p.hours)}').join(' · '),
            style: fs(10.5, color: C.dim, h: 1.4),
          ),
        ]),
      ),
      const SizedBox(width: 12),
      SizedBox(
        width: 72,
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_levelText(level), style: fs(11.5, w: FontWeight.w600, color: _levelColor(level))),
          const SizedBox(height: 2),
          Text(
            unknown ? '没练过' : (r.level == 'green' ? '可正常练' : (r.level == 'red' ? '再练降 30%' : '可轻量')),
            style: fs(10, color: C.dim),
          ),
        ]),
      ),
    ]);
  }

  int _rank(_GroupRow r) {
    if (r.hours > 900) return 3;
    if (r.level == 'red') return 0;
    if (r.level == 'amber') return 1;
    return 2;
  }

  String _levelText(String l) => l == 'red' ? '训练中' : (l == 'amber' ? '恢复中' : (l == 'none' ? '未记录' : '已恢复'));

  Color _levelColor(String l) => l == 'red' ? C.rose : (l == 'amber' ? C.warn : (l == 'none' ? C.dim : C.ok));

  String _ago(double h) {
    if (h > 900) return '未记录';
    if (h < 1) return '刚练完';
    if (h < 24) return '${h.toStringAsFixed(0)} 小时前';
    return '${(h / 24).toStringAsFixed(0)} 天前';
  }

  Widget _bigButton(String label, {required bool primary, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? C.ember : C.card2,
          borderRadius: BorderRadius.circular(12),
          border: primary ? null : Border.all(color: C.line),
        ),
        child: Text(label, style: fs(14, w: FontWeight.w600, color: primary ? C.onEmber : C.ink)),
      ),
    );
  }
}

class _GroupRow {
  final _Group group;
  final double hours;
  final List<MuscleState> parts;
  _GroupRow(this.group, {required this.hours, required this.parts});
  String get level => hours < 48 ? 'red' : (hours < 72 ? 'amber' : 'green');
}
