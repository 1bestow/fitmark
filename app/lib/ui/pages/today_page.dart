import 'package:flutter/material.dart';
import '../../state.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';
import '../components.dart' show MiniBar;
import '../../core/plan.dart';
import '../../core/logic.dart';
import 'train_page.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key, this.variant = 0});
  final int variant;

  String _recReason() {
    final p = app.recChoice;
    if (p.level == 'new') return '${p.group}还没练过，先记一次基线';
    final days = (p.hours / 24).floor();
    final ago = days <= 0 ? '今天' : '$days 天前';
    return p.level == 'green'
        ? '${p.group}上次 $ago，已恢复'
        : p.level == 'amber'
            ? '${p.group}上次 $ago，仍在恢复，重量已按状态下调'
            : '${p.group}上次 $ago，仍在恢复，建议轻量';
  }

  void _startRecommended(BuildContext context, PlanResult plan) {
    app.startSession(plan);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrainPage()));
  }

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    final l = app.linesOn(d);
    final plan = app.recommendedPlan();
    const carbsT = 197.0, proteinT = 99.0, fatT = 44.0;

    if (app.compactHome) {
      return _compact(context, d, l, plan, carbsT, proteinT, fatT);
    }
    return _cards(context, d, l, plan, carbsT, proteinT, fatT);
  }

  /// 极简版：细分隔线 + 大数字，不用卡片底（与演示页同构）
  Widget _compact(BuildContext context, DateTime d, Lines l, PlanResult plan,
      double carbsT, double proteinT, double fatT) {
    final p = app.proteinOn(d), c = app.carbsOn(d), f = app.fatOn(d);
    Widget section(String t, Widget child, {String? tail}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(t, style: caps(10.5, color: C.dim, ls: 2.2)),
              const Spacer(),
              if (tail != null) Text(tail, style: fs(11, color: C.dim)),
            ]),
            const SizedBox(height: 11),
            child,
          ]),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('今天', style: fs(24, w: FontWeight.w800, h: 1.0, ls: 0.5)),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('目标 + 运动 − 摄入 = 预算', style: fs(10.5, color: C.dim, ls: 0.2)),
            ),
          ),
        ]),
        const SizedBox(height: 20),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          _col('食物', '${l.intake}', C.ink),
          _col('锻炼', '${l.burn}', C.ink),
          _col('剩余', '${l.budget}', l.budget < 0 ? C.err : C.orange, big: true),
        ]),
        const SizedBox(height: 14),
        _weekly(d),
        SlantDivider(height: 12),
        section('宏量', Row(children: [
          _macro('碳水', c, carbsT, C.orange),
          _macro('蛋白质', p, proteinT, C.ink),
          _macro('脂肪', f, fatT, C.muted),
        ])),
        SlantDivider(height: 12),
        section(
          '今天的主任务',
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(plan.title, style: fs(22, w: FontWeight.w700, ls: 0.3)),
            const SizedBox(height: 5),
            Text(
                '${plan.totalSets} 组 · 约 ${plan.est} 分钟 · ${plan.blocks.take(3).map((b) => b.name).join(' / ')}',
                style: fs(12, color: C.muted)),
            const SizedBox(height: 4),
            Text(_recReason(), style: fs(11.5, color: C.dim)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: C.orange,
                      foregroundColor: C.onEmber,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                      minimumSize: const Size.fromHeight(48),
                      textStyle: fs(13.5, w: FontWeight.w700, ls: 1.2)),
                  onPressed: () => _startRecommended(context, plan),
                  child: const Text('开始训练'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: C.line),
                    foregroundColor: C.ink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                    minimumSize: const Size(0, 48)),
                onPressed: app.nextVariant,
                child: const Text('换一个'),
              ),
            ]),
          ]),
          tail: '按恢复推荐',
        ),
        SlantDivider(height: 12),
        section(
          '体重',
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            AnimatedCount(value: app.bodyweight, decimals: 1, style: num(32)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('kg · 目标 ${app.goalWeight.toStringAsFixed(0)}',
                  style: fs(11.5, color: C.muted)),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _editWeight(context),
              behavior: HitTestBehavior.opaque,
              child: Row(children: [
                const FmIcon(FmIcons.edit, size: 14, color: C.orange),
                const SizedBox(width: 4),
                Text('记录', style: fs(12, color: C.orange, w: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _cards(BuildContext context, DateTime d, Lines l, PlanResult plan,
      double carbsT, double proteinT, double fatT) {
    final p = app.proteinOn(d), c = app.carbsOn(d), f = app.fatOn(d);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('今天', style: fs(25, w: FontWeight.w800, h: 1.0, ls: 0.5)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text('目标 + 运动 − 摄入 = 预算', style: fs(11, color: C.dim)),
          ),
        ]),
        const SizedBox(height: 14),
        FmCard(
          accent: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const FmIcon(FmIcons.fire, size: 17, color: C.orange),
              const SizedBox(width: 7),
              Text('卡路里', style: fs(14, w: FontWeight.w700, ls: 0.5)),
              const Spacer(),
              FmTag('目标 ${app.targetKcal.round()}', kind: FmTagKind.info),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _col('食物', '${l.intake}', C.ink),
              _col('锻炼', '${l.burn}', C.ink),
              _col('剩余', '${l.budget}', l.budget < 0 ? C.err : C.orange, big: true),
            ]),
            const SizedBox(height: 14),
            MiniBar((app.targetKcal - l.budget) / app.targetKcal, color: l.budget < 0 ? C.err : C.orange),
            const SizedBox(height: 9),
            Text(
              '预算 = ${app.targetKcal.round()} + ${l.burn} − ${l.intake} = ${l.budget}'
              '${l.budget < 0 ? '（超 ${-l.budget}，今天不加餐）' : ''}',
              style: fs(11, color: C.dim),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const FmIcon(FmIcons.meal, size: 17, color: C.muted),
              const SizedBox(width: 7),
              Text('宏量营养素', style: fs(14, w: FontWeight.w700, ls: 0.5)),
              const Spacer(),
              Text('蛋白质优先', style: fs(10.5, color: C.dim)),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _macro('碳水', c, carbsT, C.orange),
              _macro('蛋白质', p, proteinT, C.ink),
              _macro('脂肪', f, fatT, C.muted),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          accent: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const PulseDot(size: 6),
              const SizedBox(width: 2),
              Text('今天的主任务', style: fs(14, w: FontWeight.w700, ls: 0.5)),
              const Spacer(),
              Text('按恢复推荐', style: fs(11, color: C.dim)),
            ]),
            const SizedBox(height: 12),
            Text(plan.title, style: fs(21, w: FontWeight.w800, ls: 0.4)),
            const SizedBox(height: 6),
            Text('${plan.totalSets} 组 · 约 ${plan.est} 分钟 · ${plan.blocks.map((b) => b.name).join(' / ')}',
                style: fs(12.5, color: C.muted)),
            const SizedBox(height: 4),
            Text(_recReason(), style: fs(11.5, color: C.dim)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: C.orange,
                      foregroundColor: C.onEmber,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                      minimumSize: const Size.fromHeight(48),
                      textStyle: fs(13.5, w: FontWeight.w700, ls: 1.2)),
                  onPressed: () => _startRecommended(context, plan),
                  child: const Text('开始训练'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: C.line),
                    foregroundColor: C.ink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                    minimumSize: const Size(0, 48)),
                onPressed: app.nextVariant,
                child: const Text('换一个'),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const FmIcon(FmIcons.scale, size: 17, color: C.muted),
              const SizedBox(width: 7),
              Text('体重', style: fs(14, w: FontWeight.w700, ls: 0.5)),
              const Spacer(),
              GestureDetector(
                onTap: () => _editWeight(context),
                behavior: HitTestBehavior.opaque,
                child: Text('记录', style: fs(12, color: C.orange, w: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              AnimatedCount(value: app.bodyweight, decimals: 1, style: num(36)),
              const SizedBox(width: 7),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('公斤 · 目标 ${app.goalWeight.toStringAsFixed(0)}',
                    style: fs(12, color: C.muted)),
              ),
              const Spacer(),
              FmTag('−${(app.bodyweight - app.goalWeight).toStringAsFixed(1)} kg',
                  kind: FmTagKind.ok),
            ]),
            const SizedBox(height: 12),
            _ruler(app.bodyweight, app.goalWeight),
          ]),
        ),
      ],
    );
  }

  /// 本周训练刻度：断档不消失、只变灰（品牌元素）
  Widget _weekly(DateTime d) {
    final days = List.generate(7, (i) => d.subtract(Duration(days: 6 - i)));
    final vals = <double>[];
    for (final day in days) {
      final kcal = app.burnOn(day).toDouble();
      vals.add((kcal / 320).clamp(0.0, 1.0));
    }
    final labels = ['一', '二', '三', '四', '五', '六', '日'];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('本周刻度', style: caps(10.5, color: C.dim, ls: 2.2)),
        const Spacer(),
        Text('${vals.where((v) => v > 0).length} / 7 天有训练', style: fs(10.5, color: C.dim)),
      ]),
      const SizedBox(height: 10),
      SizedBox(
        width: 7 * 21.0,
        child: Column(children: [
          TicksBar(values: vals, nowIndex: 6, height: 42, barWidth: 13),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                SizedBox(
                  width: 13,
                  child: Center(
                    child: Text(labels[days[i].weekday - 1],
                        style: fs(9.5, color: i == 6 ? C.ink : C.dim)),
                  ),
                ),
            ],
          ),
        ]),
      ),
    ]);
  }

  Widget _col(String label, String value, Color color, {bool big = false}) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: fs(11.5, color: C.muted, ls: 1)),
          const SizedBox(height: 5),
          AnimatedCount(
            value: double.tryParse(value) ?? 0,
            style: num(big ? 38 : 25, color: big ? color : C.ink),
          ),
        ]),
      );

  Widget _macro(String label, double v, double target, Color color) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: fs(11.5, color: C.muted, ls: 1)),
          const SizedBox(height: 7),
          MiniBar(v / target, color: color),
          const SizedBox(height: 7),
          Text('${v.toStringAsFixed(0)} / ${target.toStringAsFixed(0)}',
              style: num(13, color: C.muted, w: FontWeight.w600)),
        ]),
      );

  Widget _ruler(double current, double goal) {
    final ticks = List.generate(5, (i) => current + (goal - current) * i / 4);
    return SizedBox(
      height: 44,
      child: LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        return Stack(children: [
          Positioned(left: 0, right: 0, top: 20, child: Container(height: 1, color: C.line)),
          for (var i = 0; i < ticks.length; i++)
            Positioned(
              left: w * i / 4 - 24,
              top: 10,
              child: SizedBox(
                width: 48,
                child: Column(children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: i == 0 ? C.orange : C.bg,
                      border: Border.all(color: i == 0 ? C.orange : C.line, width: 2),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(ticks[i].toStringAsFixed(1), style: fs(9.5, color: C.dim)),
                ]),
              ),
            ),
        ]);
      }),
    );
  }

  Future<void> _editWeight(BuildContext context) async {
    final tc = TextEditingController(text: app.bodyweight.toStringAsFixed(1));
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.card,
        title: const Text('记录体重（公斤）'),
        content: TextField(
          controller: tc,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: '例如 76.8'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn))),
            onPressed: () => Navigator.pop(ctx, tc.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (v != null) {
      final kg = double.tryParse(v);
      if (kg != null && kg > 20 && kg < 300) app.setWeight(kg);
    }
  }
}
