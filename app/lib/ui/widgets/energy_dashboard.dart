import 'package:flutter/material.dart';
import '../icons.dart';
import '../theme.dart';

/// 能量仪表舱（按设计稿 v2）：一个容器装下 剩余热量圆环 / 摄入 / 消耗 / 每日预算 / 三条宏量。
/// 替代原来「卡路里」+「宏量营养素」两张宽长条。
class EnergyDashboard extends StatelessWidget {
  final int intake;
  final int burn;
  final int budget;
  final double targetKcal;
  final double carbs;
  final double carbsT;
  final double protein;
  final double proteinT;
  final double fat;
  final double fatT;

  const EnergyDashboard({
    super.key,
    required this.intake,
    required this.burn,
    required this.budget,
    required this.targetKcal,
    required this.carbs,
    required this.carbsT,
    required this.protein,
    required this.proteinT,
    required this.fat,
    required this.fatT,
  });

  // 三条宏量的低饱和辅助色
  static const _carbC = Color(0xFFD9A15A);
  static const _proteinC = Color(0xFF5CB37E);
  static const _fatC = Color(0xFF6E9FC4);

  @override
  Widget build(BuildContext context) {
    final total = targetKcal + burn;
    final ringPct = total <= 0 ? 0.0 : (budget / total).clamp(0.0, 1.0);
    final neg = budget < 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text('DAILY ENERGY', style: caps(9.5, color: C.dim, ls: 2.0)),
        const Spacer(),
        const FmIcon(FmIcons.fire, size: 14, color: C.dim),
      ]),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        _ring(ringPct, budget, neg),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _bigStat('FOOD INTAKE', '$intake', '摄入 kcal'),
              const SizedBox(width: 10),
              _bigStat('ACTIVITY', '$burn', '消耗 kcal'),
            ]),
            const SizedBox(height: 10),
            Container(height: 0.5, color: C.line),
            const SizedBox(height: 8),
            Text('每日预算 ${total.round()} kcal', style: fs(10.5, color: C.dim)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      Container(height: 0.5, color: C.line),
      const SizedBox(height: 10),
      Row(children: [
        Text('MACROS / 宏量营养素', style: caps(9.5, color: C.dim, ls: 1.6)),
        const Spacer(),
        Text('今日摄入', style: fs(9.5, color: C.dim)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _macroMini('碳水', carbs, carbsT, _carbC),
        _macroMini('蛋白质', protein, proteinT, _proteinC),
        _macroMini('脂肪', fat, fatT, _fatC),
      ]),
    ]);
  }

  Widget _ring(double pct, int budget, bool neg) {
    const size = 104.0;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EnergyRingPainter(pct, neg ? C.err : C.ember),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$budget', style: num(26, color: neg ? C.err : C.ember, w: FontWeight.w700)),
            Text('剩余 kcal', style: fs(9.5, color: C.dim)),
          ]),
        ),
      ),
    );
  }

  Widget _bigStat(String label, String value, String sub) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: caps(8.5, color: C.dim, ls: 1.2)),
          const SizedBox(height: 4),
          Text(value, style: num(22, w: FontWeight.w700)),
          const SizedBox(height: 1),
          Text(sub, style: fs(9.5, color: C.dim)),
        ]),
      );

  Widget _macroMini(String label, double v, double target, Color color) {
    final pct = target <= 0 ? 0.0 : (v / target).clamp(0.0, 1.0);
    return Expanded(
      child: Row(children: [
        SizedBox(
          width: 36,
          height: 36,
          child: CustomPaint(painter: _MiniRingPainter(pct, color)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: fs(10.5, color: C.muted)),
            const SizedBox(height: 2),
            Text('${v.toStringAsFixed(0)} g',
                style: num(15, color: C.ink, w: FontWeight.w700)),
            const SizedBox(height: 1),
            Text('${(pct * 100).round()}% / 目标 ${target.toStringAsFixed(0)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: fs(9, color: C.dim)),
          ]),
        ),
      ]),
    );
  }
}

class _EnergyRingPainter extends CustomPainter {
  final double pct;
  final Color color;
  _EnergyRingPainter(this.pct, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 5;
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = C.line;
    canvas.drawCircle(c, r, bg);
    if (pct > 0.001) {
      final fg = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.5708, 6.2832 * pct, false, fg);
    }
  }

  @override
  bool shouldRepaint(_EnergyRingPainter old) => old.pct != pct || old.color != color;
}

class _MiniRingPainter extends CustomPainter {
  final double pct;
  final Color color;
  _MiniRingPainter(this.pct, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 3;
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = C.line;
    canvas.drawCircle(c, r, bg);
    if (pct > 0.001) {
      final fg = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.5708, 6.2832 * pct, false, fg);
    }
    canvas.drawCircle(c, 2.2, Paint()..color = color.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(_MiniRingPainter old) => old.pct != pct || old.color != color;
}
