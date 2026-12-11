import 'package:flutter/material.dart';
import '../../core/logic.dart';
import '../theme.dart';

/// 人体恢复图：用户提供的解剖图为底（白底已抠除），
/// 正面可见肌群叠色 + 引导线连到右侧标签；背面肌群另列状态。
class AnatomyBody extends StatelessWidget {
  final List<MuscleState> states;
  final double height;
  const AnatomyBody(this.states, {super.key, this.height = 330});

  /// 归一化坐标（相对 500×707 原图），双侧肌群给两个点，引导线取第一个
  static const _front = <String, List<List<double>>>{
    '胸': [[0.43, 0.283], [0.57, 0.283]],
    '肩': [[0.38, 0.233], [0.62, 0.226]],
    '肱二': [[0.344, 0.368], [0.654, 0.354]],
    '核心': [[0.50, 0.368]],
    '股四': [[0.434, 0.566], [0.564, 0.559]],
    '小腿': [[0.424, 0.721], [0.570, 0.714]],
  };

  static const _back = ['背', '臀', '腘绳', '肱三'];

  Color _c(String l) => l == 'red' ? C.rose : (l == 'amber' ? C.amberLight : C.green);

  @override
  Widget build(BuildContext context) {
    final m = {for (final s in states) s.name: s};
    final order = _front.keys.toList();
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(builder: (ctx, box) {
        final w = box.maxWidth;
        final imgH = height - 6;
        var imgW = imgH * 500 / 707;
        final maxImgW = w * 0.54;
        if (imgW > maxImgW) imgW = maxImgW;
        final realH = imgW * 707 / 500;
        final left = (w * 0.55 - imgW) / 2;
        final top = (height - realH) / 2;
        final labelX = w * 0.615;

        Offset pt(List<double> n) => Offset(left + imgW * n[0], top + realH * n[1]);
        final labelY = [for (var i = 0; i < order.length; i++) height * (i + 0.95) / (order.length + 0.9)];

        return Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: left,
            top: top,
            width: imgW,
            height: realH,
            child: Opacity(
              opacity: 0.95,
              child: Image.asset('assets/img/anatomy_figure.png', fit: BoxFit.fill),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: _AnatomyPainter(
              groups: [
                for (final n in order)
                  [for (final p in _front[n]!) pt(p)],
              ],
              colors: [for (final n in order) _c(m[n]?.level ?? 'green')],
              labelY: labelY,
              labelX: labelX,
              glow: imgW * 0.085,
            )),
          ),
          for (var i = 0; i < order.length; i++)
            Positioned(
              left: labelX,
              top: labelY[i] - 8,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: _c(m[order[i]]?.level ?? 'green'), shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(order[i], style: fs(12, w: FontWeight.w600)),
                const SizedBox(width: 6),
                Text(m[order[i]]?.label ?? '', style: fs(10, color: C.dim)),
              ]),
            ),
        ]);
      }),
    );
  }

  static List<String> backNames() => _back;
}

class _AnatomyPainter extends CustomPainter {
  final List<List<Offset>> groups;
  final List<Color> colors;
  final List<double> labelY;
  final double labelX;
  final double glow;
  _AnatomyPainter({
    required this.groups,
    required this.colors,
    required this.labelY,
    required this.labelX,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < groups.length; i++) {
      final c = colors[i];
      for (final p in groups[i]) {
        canvas.drawCircle(
          p,
          glow,
          Paint()
            ..shader = RadialGradient(
              colors: [c.withValues(alpha: 0.55), c.withValues(alpha: 0.0)],
            ).createShader(Rect.fromCircle(center: p, radius: glow)),
        );
        canvas.drawCircle(p, 2.6, Paint()..color = c);
      }
      // 引导线只从第一个（左侧）点引出
      final p = groups[i].first;
      final ly = labelY[i];
      final sx = p.dx + glow * 0.6;
      final path = Path()
        ..moveTo(sx, p.dy)
        ..lineTo(labelX - 26, ly)
        ..lineTo(labelX - 7, ly);
      canvas.drawPath(
        path,
        Paint()
          ..color = c.withValues(alpha: 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
  }

  @override
  bool shouldRepaint(_AnatomyPainter old) =>
      old.colors != colors || old.groups != groups || old.labelY != labelY;
}
