import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ambient.dart';
import '../theme.dart';

/// 能量仪表舱：一个容器内的视觉节奏——
/// 刻度环（剩余 kcal）+ FOOD INTAKE / ACTIVITY + 每日预算 + 三枚微型宏量仪表。
class EnergyDashboard extends StatelessWidget {
  final int intake;
  final double protein;
  final double carbs;
  final double fat;
  final double targetKcal;
  final int burn;
  final int budget;
  final double proteinT;
  final double carbsT;
  final double fatT;

  const EnergyDashboard({
    super.key,
    required this.intake,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.targetKcal,
    required this.burn,
    required this.budget,
    required this.proteinT,
    required this.carbsT,
    required this.fatT,
  });

  static const _carbC = Color(0xFFD9A15A);
  static const _proteinC = Color(0xFF5CB37E);
  static const _fatC = Color(0xFF6E9FC4);

  @override
  Widget build(BuildContext context) {
    final total = targetKcal + burn;
    final pct = total <= 0 ? 0.0 : (budget / total).clamp(0.0, 1.0).toDouble();
    final neg = budget < 0;

    final (statusText, statusColor) = intake <= 0
        ? ('待记录', C.dim)
        : neg
            ? ('超出 ${-budget}', C.err)
            : ('预算内', C.ok);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('01', style: caps(9, color: C.dim, ls: 1.2)),
            Container(
              width: 14,
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: C.line,
            ),
            Text('DAILY ENERGY', style: caps(9.5, ls: 1.9)),
            const Spacer(),
            _statusCapsule(statusText, statusColor),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 128,
              height: 128,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 128,
                    height: 128,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: pct),
                      duration: const Duration(milliseconds: 640),
                      curve: M.ease,
                      builder: (_, v, __) => CustomPaint(
                        painter: _GaugePainter(v, neg ? C.err : C.orange),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${budget.abs()}', style: num(29, color: neg ? C.err : C.orange)),
                      const SizedBox(height: 2),
                      Text(neg ? '超出 kcal' : '剩余 kcal', style: fs(10.5, color: C.dim)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _stat('FOOD INTAKE', '$intake', '摄入 kcal')),
                      Expanded(child: _stat('ACTIVITY', '$burn', '消耗 kcal')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [C.line, C.line.withValues(alpha: 0.0)]),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('每日预算', style: fs(10.5, color: C.dim)),
                      const Spacer(),
                      Text('${total.round()} kcal', style: num(12.5, w: FontWeight.w700, color: C.muted)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [C.line, C.line.withValues(alpha: 0.12), C.line],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text('MACROS / 宏量营养素', style: caps(9.5, ls: 1.6)),
            const Spacer(),
            Text('今日摄入', style: fs(10, color: C.dim)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _macro('碳水', carbs, carbsT, _carbC)),
            Expanded(child: _macro('蛋白质', protein, proteinT, _proteinC)),
            Expanded(child: _macro('脂肪', fat, fatT, _fatC)),
          ],
        ),
      ],
    );
  }

  Widget _statusCapsule(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(color: color, size: 5),
          const SizedBox(width: 5),
          Text(text, style: fs(10, color: color, w: FontWeight.w600, ls: 0.2)),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, String unit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: caps(9, ls: 1.6)),
        const SizedBox(height: 4),
        Text(value, style: num(25)),
        const SizedBox(height: 2),
        Text(unit, style: fs(10.5, color: C.dim)),
      ],
    );
  }

  Widget _macro(String name, double eaten, double target, Color color) {
    final pct = target <= 0 ? 0.0 : (eaten / target).clamp(0.0, 1.0).toDouble();
    return Row(
      children: [
        SizedBox(
          width: 38,
          height: 38,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 560),
            curve: M.ease,
            builder: (_, v, __) => CustomPaint(painter: _MiniGaugePainter(v, color)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: fs(11, color: C.muted)),
              const SizedBox(height: 2),
              Text('${eaten.toStringAsFixed(eaten % 1 == 0 ? 0 : 1)} g',
                  style: num(15, w: FontWeight.w700, color: C.ink)),
              const SizedBox(height: 1),
              Text('${(pct * 100).round()}% / 目标 ${target.toStringAsFixed(0)} g',
                  style: fs(9.5, color: C.dim)),
            ],
          ),
        ),
      ],
    );
  }
}

/// 刻度主仪表：外圈 60 格刻度（随进度点亮）、内圈粗进度环、细导引环、端头发光点。
class _GaugePainter extends CustomPainter {
  final double pct;
  final Color color;
  _GaugePainter(this.pct, this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;

    // 外圈刻度
    const ticks = 60;
    final line = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < ticks; i++) {
      final a = i / ticks * math.pi * 2 - math.pi / 2;
      final major = i % 5 == 0;
      final r1 = r - 1.5;
      final r2 = r - (major ? 6.5 : 3.6);
      final lit = i / ticks <= pct;
      line.strokeWidth = major ? 1.3 : 1.0;
      line.color = lit
          ? color.withValues(alpha: major ? 0.78 : 0.34)
          : C.line.withValues(alpha: major ? 0.95 : 0.62);
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * r1, c + dir * r2, line);
    }

    // 内圈轨道
    final ringR = r - 13;
    canvas.drawCircle(
      c,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..color = C.line,
    );
    // 细导引环
    canvas.drawCircle(
      c,
      ringR - 6.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = C.line.withValues(alpha: 0.55),
    );

    if (pct > 0.004) {
      final rect = Rect.fromCircle(center: c, radius: ringR);
      final sweep = math.pi * 2 * pct;
      final fg = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [
            color.withValues(alpha: 0.70),
            color,
            const Color(0xFFFF9A5C),
            color,
          ],
          stops: const [0, 0.35, 0.72, 1],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, fg);

      // 端头光点
      final a = -math.pi / 2 + sweep;
      final tip = c + Offset(math.cos(a), math.sin(a)) * ringR;
      canvas.drawCircle(tip, 9, Paint()..color = color.withValues(alpha: 0.22));
      canvas.drawCircle(tip, 3.0, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.pct != pct || old.color != color;
}

/// 宏量微型仪表：外圈 20 格刻度 + 进度环 + 中心点。
class _MiniGaugePainter extends CustomPainter {
  final double pct;
  final Color color;
  _MiniGaugePainter(this.pct, this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;

    const ticks = 20;
    final tp = Paint()
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < ticks; i++) {
      final a = i / ticks * math.pi * 2 - math.pi / 2;
      final lit = i / ticks <= pct;
      tp.color = lit ? color.withValues(alpha: 0.70) : C.line.withValues(alpha: 0.85);
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r - 0.8), c + dir * (r - 3.2), tp);
    }

    final ringR = r - 7;
    canvas.drawCircle(
      c,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = C.line,
    );
    if (pct > 0.004) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: ringR),
        -math.pi / 2,
        math.pi * 2 * pct,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
    canvas.drawCircle(c, 2.0, Paint()..color = color.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(_MiniGaugePainter old) => old.pct != pct || old.color != color;
}
