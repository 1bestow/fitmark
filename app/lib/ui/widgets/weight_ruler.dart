import 'package:flutter/material.dart';

import '../theme.dart';

/// 相机式体重刻度条：手指每滑动 120px 调整 1kg（0.1kg 一格）。
const double kRulerPxPerKg = 120.0;

/// 首页体重卡长按后浮现的刻度条面板（仅用于体重）。
class WeightRulerOverlay extends StatelessWidget {
  final double value;
  const WeightRulerOverlay({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    // 卡片高度可能随内容变化；放不下时整体等比缩小一点，而不是溢出。
    return LayoutBuilder(builder: (context, cons) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: SizedBox(
          width: cons.maxWidth,
          child: Container(
            decoration: BoxDecoration(
              color: C.card,
              borderRadius: BorderRadius.circular(C.rCard),
              border: Border.all(color: C.accent.withValues(alpha: 0.65), width: 1.2),
              boxShadow: [
                BoxShadow(color: C.shadow, blurRadius: 18, offset: const Offset(0, 6)),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(children: [
                  Text('左右滑动调体重', style: fs(10, color: C.dim)),
                  const Spacer(),
                  Text('松开保存', style: fs(10, color: C.accent, w: FontWeight.w600)),
                ]),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(value.toStringAsFixed(1), style: num(28, w: FontWeight.w800)),
                    const SizedBox(width: 4),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text('kg', style: fs(11, color: C.muted)),
                    ),
                  ],
                ),
                SizedBox(
                  height: 34,
                  width: double.infinity,
                  child: CustomPaint(painter: _RulerPainter(value)),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _RulerPainter extends CustomPainter {
  final double value;
  _RulerPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.38;
    final cx = size.width / 2;
    final lo = (value - 2).floor() * 10;
    final hi = (value + 2).ceil() * 10;

    for (var i = lo; i <= hi; i++) {
      final x = cx + (i / 10 - value) * kRulerPxPerKg;
      if (x < -4 || x > size.width + 4) continue;
      final major = i % 10 == 0;
      final h = major ? 15.0 : 7.0;
      final paint = Paint()
        ..color = major ? C.muted : C.line
        ..strokeWidth = major ? 1.4 : 1.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, cy - h / 2), Offset(x, cy + h / 2), paint);
      if (major) {
        final tp = TextPainter(
          text: TextSpan(text: '${i ~/ 10}', style: fs(9, color: C.dim)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, cy + 11));
      }
    }

    // 中心指针
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 10), width: 2.6, height: 26),
        const Radius.circular(2),
      ),
      Paint()..color = C.accent,
    );
    canvas.drawCircle(Offset(cx, cy - 23), 3.0, Paint()..color = C.accent);
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.value != value;
}
