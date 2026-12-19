import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';
import 'icons.dart';

/// 品牌标记：四根竖条，顶端严格共线（斜率 80/172 ≈ 24.9°），末格反白。
/// 依据《刻练-标志使用规范》1024 基准等比缩放。
class FmMark extends StatelessWidget {
  const FmMark({super.key, this.size = 28, this.animated = false, this.progress = 1, this.nowColor = C.ink});

  final double size;
  /// 为 true 时按 progress 从基线生长（0..1）
  final bool animated;
  final double progress;
  final Color nowColor;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _MarkPainter(animated ? progress : 1, nowColor)),
      );
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.p, this.nowColor);

  final double p;
  final Color nowColor;

  // 1024 基准
  static const _w = 106.0, _gap = 66.0, _x0 = 201.0, _top0 = 460.0, _drop = 80.0, _bottom = 780.0;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 1024.0;
    canvas.scale(s);
    for (var i = 0; i < 4; i++) {
      final x = _x0 + i * (_w + _gap);
      final top = _top0 - i * _drop;
      // 单根生长：每根起点错开
      final local = ((p - i * 0.14) / 0.58).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final h = (_bottom - top) * local;
      final path = Path()
        ..moveTo(x, _bottom - h)
        ..lineTo(x + _w, _bottom - h - _w * (_drop / 172.0))
        ..lineTo(x + _w, _bottom)
        ..lineTo(x, _bottom)
        ..close();
      final paint = Paint()..color = i == 3 ? nowColor : C.orange;
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.p != p || old.nowColor != nowColor;
}

/// 纸张质感卡片
class FmCard extends StatelessWidget {
  const FmCard({
    super.key,
    required this.child,
    this.padding,
    this.accent = false,
    this.color,
    this.onTap,
    this.elevated = false,
    this.tech = false,
    this.background,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  /// 左侧 3px 橙色条：当前 / 推荐
  final bool accent;
  final Color? color;
  final VoidCallback? onTap;
  /// 多层次深灰表面：上下渐变 + 顶部发丝高光 + 柔和投影
  final bool elevated;
  /// 局部技术装饰：四角定位线
  final bool tech;
  /// 卡片内的装饰层（不接收点击，低于内容）
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(C.rCard);
    final body = Container(
      decoration: BoxDecoration(
        color: elevated ? null : (color ?? C.card),
        gradient: elevated
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color ?? C.cardTop, C.cardBottom],
              )
            : null,
        borderRadius: radius,
        border: Border.all(color: elevated ? C.cardEdge : C.line),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.34),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (background != null) Positioned.fill(child: IgnorePointer(child: background!)),
        if (elevated)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: Container(
                height: 1,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, C.cardEdgeHi, Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        if (tech)
          Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: const CornerTicksPainter())),
          ),
        if (accent)
          Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 3, color: C.orange)),
        Padding(padding: padding ?? const EdgeInsets.all(16), child: child),
      ]),
    );
    if (onTap == null) return body;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: body);
  }
}

/// 四角定位线：只画 4 个 L 形短线，颜色很淡，不包围内容。
class CornerTicksPainter extends CustomPainter {
  const CornerTicksPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const inset = 7.0;
    const arm = 9.0;
    void corner(Offset o, double sx, double sy) {
      canvas.drawLine(o, o + Offset(arm * sx, 0), p);
      canvas.drawLine(o, o + Offset(0, arm * sy), p);
    }

    corner(const Offset(inset, inset), 1, 1);
    corner(Offset(s.width - inset, inset), -1, 1);
    corner(Offset(inset, s.height - inset), 1, -1);
    corner(Offset(s.width - inset, s.height - inset), -1, -1);
  }

  @override
  bool shouldRepaint(CornerTicksPainter oldDelegate) => false;
}

class FmChip extends StatelessWidget {
  const FmChip(this.label, {super.key, this.on = false, this.onTap, this.icon});

  final String label;
  final bool on;
  final VoidCallback? onTap;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final fg = on ? C.orange : C.muted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: M.dMicro,
        curve: M.ease,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? C.orange.withValues(alpha: 0.16) : C.card2,
          borderRadius: BorderRadius.circular(C.rChip),
          border: Border.all(color: on ? C.orange.withValues(alpha: 0.5) : Colors.transparent),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            FmIcon(icon!, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Text(label, style: fs(11.5, color: fg, w: on ? FontWeight.w700 : FontWeight.w500, ls: 0.3)),
        ]),
      ),
    );
  }
}

/// 状态标签：背景 14%，不实心
class FmTag extends StatelessWidget {
  const FmTag(this.label, {super.key, this.kind = FmTagKind.info});

  final String label;
  final FmTagKind kind;

  @override
  Widget build(BuildContext context) {
    final c = switch (kind) {
      FmTagKind.ok => C.ok,
      FmTagKind.warn => C.warn,
      FmTagKind.err => C.err,
      FmTagKind.accent => C.orange,
      FmTagKind.info => C.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: fs(11, color: c, w: FontWeight.w600, ls: 0.4)),
    );
  }
}

enum FmTagKind { info, ok, warn, err, accent }

/// 刻度条：品牌核心元素。高度按训练量，now 反白并呼吸。
class TicksBar extends StatelessWidget {
  const TicksBar({super.key, required this.values, this.nowIndex, this.height = 46, this.barWidth = 8, this.animate = true});

  final List<double> values; // 0..1
  final int? nowIndex;
  final double height;
  final double barWidth;
  final bool animate;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < values.length; i++)
              Padding(
                padding: EdgeInsets.only(right: i == values.length - 1 ? 0 : 5),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: animate ? 0 : values[i], end: values[i]),
                  duration: M.dEnter,
                  curve: Interval(i * 0.12 > 0.6 ? 0.6 : i * 0.12, 1, curve: M.ease),
                  builder: (_, v, __) {
                    final on = values[i] > 0;
                    final now = i == nowIndex;
                    return Container(
                      width: barWidth,
                      height: math.max(4, height * (on ? (0.35 + 0.65 * v) : 0.12)),
                      decoration: BoxDecoration(
                        color: now ? C.ink : (on ? C.orange : C.card2),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                        boxShadow: now ? [BoxShadow(color: C.ink.withValues(alpha: 0.35), blurRadius: 10)] : null,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
}

/// 12 格刻度环（本周打卡）
class TickRing extends StatelessWidget {
  const TickRing({super.key, required this.lit, this.total = 12, this.size = 120, this.center});

  final int lit;
  final int total;
  final double size;
  final Widget? center;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          CustomPaint(size: Size.square(size), painter: _TickRingPainter(lit, total)),
          if (center != null) center!,
        ]),
      );
}

class _TickRingPainter extends CustomPainter {
  _TickRingPainter(this.lit, this.total);
  final int lit, total;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 6;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = C.line;
    canvas.drawCircle(c, r - 12, ring);
    for (var i = 0; i < total; i++) {
      final a = i / total * 2 * math.pi - math.pi / 2;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 2);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 12);
      final p = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = i % 3 == 0 ? 4 : 3
        ..color = i < lit ? C.orange : C.line;
      canvas.drawLine(p1, p2, p);
    }
  }

  @override
  bool shouldRepaint(covariant _TickRingPainter old) => old.lit != lit;
}

/// 进度环：起点 12 点，顺时针，圆头
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 96, this.stroke = 8, this.center, this.color});

  final double value; // 0..1
  final double size;
  final double stroke;
  final Widget? center;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1)),
            duration: const Duration(milliseconds: 900),
            curve: M.ease,
            builder: (context, v, child) => CustomPaint(
              size: Size.square(size),
              painter: _RingPainter(v, stroke, color ?? C.orange),
            ),
          ),
          if (center != null) center!,
        ]),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.color);
  final double v, stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = C.line;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (v > 0) {
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, arc);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.v != v || old.color != color;
}

/// 数值滚动：700ms ease-out
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({super.key, required this.value, required this.style, this.suffix, this.decimals = 0, this.duration = const Duration(milliseconds: 700)});

  final double value;
  final TextStyle style;
  final String? suffix;
  final int decimals;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => Text(
          '${decimals == 0 ? v.round().toString() : v.toStringAsFixed(decimals)}${suffix ?? ''}',
          style: style,
        ),
      );
}

/// 勾选落款：描边从左到右画开
class CheckDraw extends StatefulWidget {
  const CheckDraw({super.key, this.size = 20, this.color = C.orange, this.replayKey});

  final double size;
  final Color color;
  final Object? replayKey;

  @override
  State<CheckDraw> createState() => _CheckDrawState();
}

class _CheckDrawState extends State<CheckDraw> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(covariant CheckDraw old) {
    super.didUpdateWidget(old);
    if (old.replayKey != widget.replayKey) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) => CustomPaint(
          size: Size.square(widget.size),
          painter: _CheckPainter(_c.value, widget.color),
        ),
      );
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.14, w * 0.52)
      ..lineTo(w * 0.42, w * 0.78)
      ..lineTo(w * 0.88, w * 0.24);
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * t);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.drawPath(drawn, p);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) => old.t != t;
}

/// 蓄力脉冲：训练中的呼吸点
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, this.size = 10, this.color = C.orange});
  final double size;
  final Color color;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size * 2.6,
        height: widget.size * 2.6,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => CustomPaint(painter: _PulsePainter(_c.value, widget.size, widget.color)),
        ),
      );
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t, this.size, this.color);
  final double t, size;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    canvas.drawCircle(c, size / 2, Paint()..color = color);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.withValues(alpha: (1 - t) * 0.8);
    canvas.drawCircle(c, size / 2 + t * size * 3.2, ring);
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) => old.t != t;
}

/// 45° 斜切装饰底纹（透明度压到 50% 以内，只做底纹）
class SlashBackdrop extends StatelessWidget {
  const SlashBackdrop({super.key, required this.child, this.opacity = 0.16, this.gap = 11, this.width = 2, this.radius = 14});

  final Widget child;
  final double opacity;
  final double gap;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(children: [
          Positioned.fill(
            child: CustomPaint(painter: _SlashPainter(opacity, gap, width)),
          ),
          child,
        ]),
      );
}

class _SlashPainter extends CustomPainter {
  _SlashPainter(this.opacity, this.gap, this.width);
  final double opacity, gap, width;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = C.orange.withValues(alpha: opacity)
      ..strokeWidth = width;
    for (var x = -size.height; x < size.width + size.height; x += gap) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(covariant _SlashPainter old) => old.opacity != opacity;
}

/// 2.7° 微斜分隔线（替代水平直线）
class SlantDivider extends StatelessWidget {
  const SlantDivider({super.key, this.height = 10, this.color, this.accent = false});

  final double height;
  final Color? color;
  final bool accent;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _SlantPainter(color ?? C.line, accent)),
      );
}

class _SlantPainter extends CustomPainter {
  _SlantPainter(this.color, this.accent);
  final Color color;
  final bool accent;

  @override
  void paint(Canvas canvas, Size size) {
    const dy = 6.0; // tan(2.7°)
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height * 0.5 + dy / 2), Offset(size.width, size.height * 0.5 - dy / 2), p);
    if (accent) {
      final a = Paint()
        ..color = C.orange
        ..strokeWidth = 2;
      canvas.drawLine(Offset(0, size.height * 0.8 + dy / 2),
          Offset(size.width * 0.45, size.height * 0.8 - dy * 0.45), a);
    }
  }

  @override
  bool shouldRepaint(covariant _SlantPainter old) => old.accent != accent || old.color != color;
}
