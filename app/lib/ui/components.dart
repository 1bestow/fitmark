import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'theme.dart';
import '../core/logic.dart' show MuscleState;

class FmCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final Color? color;
  final EdgeInsets margin;
  const FmCard({super.key, required this.child, this.pad = const EdgeInsets.all(18), this.color, this.margin = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: pad,
        decoration: BoxDecoration(
          color: color ?? C.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.line),
        ),
        child: child,
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? sub;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.sub, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(text, style: fs(14, w: FontWeight.w600, color: C.muted, ls: 0.4)),
          if (sub != null) ...[
            const SizedBox(width: 8),
            Text(sub!, style: fs(11.5, color: C.dim)),
          ],
          const Spacer(),
          ?trailing,
        ]),
      );
}

class Chip2 extends StatelessWidget {
  final String text;
  final bool on;
  final VoidCallback? onTap;
  final Color? accent;
  const Chip2(this.text, {super.key, this.on = false, this.onTap, this.accent});
  @override
  Widget build(BuildContext context) {
    final a = accent ?? C.amber;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: on ? a.withValues(alpha: 0.14) : C.card2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? a.withValues(alpha: 0.55) : C.line),
        ),
        child: Text(text, style: fs(12.5, w: on ? FontWeight.w600 : FontWeight.w500, color: on ? a : C.muted)),
      ),
    );
  }
}

/// 细横条：双段进度（已用 / 剩余）
class MiniBar extends StatelessWidget {
  final double pct; // 0..1
  final Color? color;
  final double h;
  const MiniBar(this.pct, {super.key, this.color, this.h = 4});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: h,
          child: Stack(fit: StackFit.expand, children: [
            Container(color: C.line),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: pct.clamp(0, 1),
              child: Container(color: color ?? C.amber),
            ),
          ]),
        ),
      );
}

/// 环形进度（macro ring / 圆环仪表）
class Ring extends StatelessWidget {
  final double pct; // 0..1
  final String center;
  final String sub;
  final Color? color;
  final double size;
  const Ring(this.pct, {super.key, required this.center, required this.sub, this.color, this.size = 116});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(pct.clamp(0, 1), color ?? C.amber),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(center, style: num(size * 0.22)),
              const SizedBox(height: 2),
              Text(sub, style: fs(size * 0.085, color: C.muted)),
            ]),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double pct;
  final Color color;
  _RingPainter(this.pct, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 6;
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..color = C.line;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawCircle(c, r, bg);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, 2 * math.pi * pct, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.pct != pct || old.color != color;
}

/// 均线 + 趋势带 + 当前点
class Spark extends StatelessWidget {
  final List<double> values;
  final double height;
  final Color? color;
  const Spark(this.values, {super.key, this.height = 120, this.color});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SparkPainter(values, color ?? C.amber)),
      );
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  _SparkPainter(this.v, this.color);
  @override
  void paint(Canvas canvas, Size s) {
    if (v.isEmpty) return;
    final lo = v.reduce(math.min), hi = v.reduce(math.max);
    final span = (hi - lo).abs() < 1e-6 ? 1.0 : hi - lo;
    double x(int i) => s.width * (i / (v.length - 1).clamp(1, 1 << 30));
    double y(double val) => s.height - 10 - (s.height - 20) * ((val - lo) / span);
    final grid = Paint()..color = C.line..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final yy = 10 + (s.height - 20) * i / 3;
      canvas.drawLine(Offset(0, yy), Offset(s.width, yy), grid);
    }
    // 趋势带：±1 个平均波动
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final p = Offset(x(i), y(v[i]));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    final last = Offset(x(v.length - 1), y(v.last));
    canvas.drawCircle(last, 4, Paint()..color = color);
    canvas.drawCircle(last, 8, Paint()..color = color.withValues(alpha: 0.18));
  }

  @override
  bool shouldRepaint(_SparkPainter old) => true;
}

/// 恢复人形：简化正面轮廓 + 10 个肌群区域
class MuscleBody extends StatelessWidget {
  final List<MuscleState> states;
  final double height;
  const MuscleBody(this.states, {super.key, this.height = 240});

  static const _pos = <String, List<double>>{
    '胸': [0.50, 0.20], '背': [0.28, 0.22], '肩': [0.50, 0.10], '肱二': [0.20, 0.30],
    '肱三': [0.80, 0.30], '核心': [0.50, 0.34], '臀': [0.50, 0.46], '股四': [0.38, 0.60],
    '腘绳': [0.62, 0.60], '小腿': [0.50, 0.82],
  };

  Color _c(String l) => l == 'red' ? C.rose : (l == 'amber' ? C.amberLight : C.green);

  @override
  Widget build(BuildContext context) {
    final m = {for (final s in states) s.name: s};
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth, h = height;
        return Stack(children: [
          Positioned.fill(
            child: CustomPaint(painter: _BodyPainter(w, h)),
          ),
          for (final e in _pos.entries)
            Positioned(
              left: e.value[0] * w - 18,
              top: e.value[1] * h - 12,
              child: Column(children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: _c(m[e.key]?.level ?? 'green'), shape: BoxShape.circle),
                ),
                const SizedBox(height: 2),
                Text(e.key, style: fs(9, color: C.muted)),
              ]),
            ),
        ]);
      }),
    );
  }
}

class _BodyPainter extends CustomPainter {
  final double w, h;
  _BodyPainter(this.w, this.h);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = C.card2
      ..style = PaintingStyle.fill;
    final o = Paint()
      ..color = C.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final cx = w / 2;
    void blob(List<Offset> pts) {
      final path = Path()..addPolygon(pts, true);
      canvas.drawPath(path, p);
      canvas.drawPath(path, o);
    }
    // 头
    canvas.drawCircle(Offset(cx, h * 0.05), h * 0.04, p);
    canvas.drawCircle(Offset(cx, h * 0.05), h * 0.04, o);
    // 躯干
    blob([Offset(cx - w * 0.16, h * 0.11), Offset(cx + w * 0.16, h * 0.11), Offset(cx + w * 0.12, h * 0.40), Offset(cx - w * 0.12, h * 0.40)]);
    // 手臂
    for (final s in [-1, 1]) {
      blob([
        Offset(cx + s * w * 0.18, h * 0.12),
        Offset(cx + s * w * 0.26, h * 0.14),
        Offset(cx + s * w * 0.24, h * 0.40),
        Offset(cx + s * w * 0.17, h * 0.38),
      ]);
    }
    // 腿
    for (final s in [-1, 1]) {
      blob([
        Offset(cx + s * w * 0.04, h * 0.40),
        Offset(cx + s * w * 0.13, h * 0.40),
        Offset(cx + s * w * 0.11, h * 0.92),
        Offset(cx + s * w * 0.03, h * 0.92),
      ]);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => false;
}


/// 体重微型趋势曲线：真实历史数据、平滑曲线、目标虚线、渐变面积、末端光点。
class WeightCurve extends StatelessWidget {
  final List<double> values;
  final double goal;
  final double height;
  final Color? color;
  const WeightCurve(this.values, {super.key, required this.goal, this.height = 46, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: M.dEnter,
          curve: M.ease,
          builder: (_, t, __) => CustomPaint(painter: _WeightCurvePainter(values, goal, color ?? C.orange, t)),
        ),
      );
}

class _WeightCurvePainter extends CustomPainter {
  final List<double> v;
  final double goal;
  final Color color;
  final double t;
  _WeightCurvePainter(this.v, this.goal, this.color, this.t);

  @override
  void paint(Canvas canvas, Size s) {
    if (v.length < 2) return;
    var lo = v.reduce(math.min), hi = v.reduce(math.max);
    lo = math.min(lo, goal);
    hi = math.max(hi, goal);
    final span = (hi - lo).abs() < 1e-6 ? 1.0 : hi - lo;
    const padY = 6.0;
    double x(int i) => 4 + (s.width - 8) * (i / (v.length - 1));
    double y(double val) => padY + (s.height - padY * 2) * (1 - (val - lo) / span);

    // 目标虚线
    final gy = y(goal);
    final dp = Paint()
      ..color = C.dim.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (double xx = 0; xx < s.width; xx += 7) {
      canvas.drawLine(Offset(xx, gy), Offset(math.min(xx + 3, s.width), gy), dp);
    }

    // 平滑曲线（Catmull-Rom → 三次贝塞尔）
    final pts = [for (var i = 0; i < v.length; i++) Offset(x(i), y(v[i]))];
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i == 0 ? i : i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = pts[i + 2 < pts.length ? i + 2 : i + 1];
      final c1 = Offset(p1.dx + (p2.dx - p0.dx) / 6, p1.dy + (p2.dy - p0.dy) / 6);
      final c2 = Offset(p2.dx - (p3.dx - p1.dx) / 6, p2.dy - (p3.dy - p1.dy) / 6);
      line.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }

    final area = Path.from(line)
      ..lineTo(pts.last.dx, s.height)
      ..lineTo(pts.first.dx, s.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.20 * t), color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(0, 0, s.width, s.height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.55), color],
        ).createShader(Rect.fromLTWH(0, 0, s.width, s.height)),
    );

    // 末端光点
    final tip = pts.last;
    canvas.drawCircle(tip, 8, Paint()..color = color.withValues(alpha: 0.18));
    canvas.drawCircle(tip, 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WeightCurvePainter old) => old.t != t || old.v != v || old.goal != goal;
}
