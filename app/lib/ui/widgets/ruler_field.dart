import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// 按住出现数轴、左右滑动选值。用于体重这类「波动不大、细调麻烦」的数值。
class RulerField extends StatefulWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final double step;
  final String unit;
  final int decimals;
  final ValueChanged<double> onChanged;

  const RulerField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.unit,
    required this.onChanged,
    this.decimals = 1,
  });

  @override
  State<RulerField> createState() => _RulerFieldState();
}

class _RulerFieldState extends State<RulerField> {
  late double _v = widget.value.clamp(widget.min, widget.max);
  bool _open = false;

  static const _tick = 11.0; // 每格像素

  int get _n => ((widget.max - widget.min) / widget.step).round();

  void _apply(double v) {
    final clamped = v.clamp(widget.min, widget.max);
    final snapped = (clamped / widget.step).round() * widget.step;
    if ((snapped - _v).abs() < 1e-9) return;
    setState(() => _v = snapped);
    widget.onChanged(snapped);
  }

  @override
  Widget build(BuildContext context) {
    final big = fs(26, w: FontWeight.w600, h: 1.0);
    return GestureDetector(
      onLongPressStart: (_) => setState(() => _open = true),
      onTap: () => setState(() => _open = !_open),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: C.card2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _open ? C.amber.withValues(alpha: 0.6) : C.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.label, style: fs(11.5, color: C.muted)),
                      const SizedBox(height: 4),
                      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                        Text(_v.toStringAsFixed(widget.decimals), style: big),
                        const SizedBox(width: 4),
                        Text(widget.unit, style: fs(11.5, color: C.muted)),
                      ]),
                    ],
                  ),
                ),
                Text(_open ? '点一下收起 · 左右滑' : '按住调节',
                    style: fs(10.5, color: _open ? C.amber : C.dim)),
              ],
            ),
            if (_open) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    _apply(_v + d.delta.dx / _tick * widget.step);
                  },
                  child: CustomPaint(
                    painter: _RulerPainter(v: _v, min: widget.min, step: widget.step, n: _n, tick: _tick),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  final double v, min, step;
  final int n;
  final double tick;
  _RulerPainter({required this.v, required this.min, required this.step, required this.n, required this.tick});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.62;
    final idx = (v - min) / step;

    final tickPaint = Paint()..color = C.line..strokeWidth = 1;
    final majorPaint = Paint()..color = C.muted.withValues(alpha: 0.55)..strokeWidth = 1.2;

    for (var i = -20; i <= n + 20; i++) {
      final dx = cx + (i - idx) * tick;
      if (dx < -tick || dx > size.width + tick) continue;
      final major = i % 5 == 0;
      final h = major ? 18.0 : 9.0;
      canvas.drawLine(Offset(dx, cy - h), Offset(dx, cy + h), major ? majorPaint : tickPaint);
      if (major && i >= 0 && i <= n) {
        final label = (min + i * step);
        final tp = TextPainter(
          text: TextSpan(text: label.toStringAsFixed(step < 1 ? 1 : 0), style: fs(8.5, color: C.dim)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(dx - tp.width / 2, cy + 20));
      }
    }

    // 中心指示
    final ind = Paint()
      ..color = C.amber
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy - 26), Offset(cx, cy + 22), ind);
    canvas.drawCircle(Offset(cx, cy - 26), 3, Paint()..color = C.amber);

    // 数值气泡
    final tp = TextPainter(
      text: TextSpan(text: v.toStringAsFixed(step < 1 ? 1 : 0), style: fs(13, w: FontWeight.w700, color: C.bg)),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy - 40), width: math.max(34, tp.width + 16), height: 20),
      const Radius.circular(6),
    );
    canvas.drawRRect(box, Paint()..color = C.amber);
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - 40 - tp.height / 2));
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.v != v;
}
