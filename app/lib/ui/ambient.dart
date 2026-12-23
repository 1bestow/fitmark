import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'brand.dart';
import 'theme.dart';

/// 环境背景（Ambient Intelligence）：
/// 深空黑 + 极轻噪点纹理 + 两处局部环境光 + 少量缓慢漂移的粒子。
/// 纯装饰、不接收点击，也不跟随页面滚动。
class AmbientBackdrop extends StatelessWidget {
  final Widget child;
  const AmbientBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final dark = p.isDark;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: p.bg)),
        if (p.noiseOpacity > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: p.noiseOpacity,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/img/noise.png'),
                      repeat: ImageRepeat.repeat,
                      scale: 1.4,
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: -160,
          right: -140,
          child: IgnorePointer(
            child: _Glow(size: 420, color: p.glowA, alpha: dark ? 0.085 : 0.055),
          ),
        ),
        Positioned(
          bottom: -200,
          left: -160,
          child: IgnorePointer(
            child: _Glow(size: 480, color: p.glowB, alpha: dark ? 0.05 : 0.035),
          ),
        ),
        if (dark) const Positioned.fill(child: IgnorePointer(child: _DustField())),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  final double alpha;
  const _Glow({required this.size, required this.color, required this.alpha});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0.0)],
        ),
      ),
    );
  }
}

/// 三颗极淡的漂浮微光点：42 秒一个循环，正弦漂移。
class _DustField extends StatefulWidget {
  const _DustField();

  @override
  State<_DustField> createState() => _DustFieldState();
}

class _DustFieldState extends State<_DustField> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 42),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _DustPainter(_c.value)),
      ),
    );
  }
}

class _DustPainter extends CustomPainter {
  final double t;
  _DustPainter(this.t);

  @override
  void paint(Canvas canvas, Size s) {
    const tau = math.pi * 2;
    final specs = [
      (0.14, 0.24, C.orange, 1.5),
      (0.76, 0.18, palette.dust, 1.2),
      (0.58, 0.72, C.orange, 1.1),
    ];
    for (var i = 0; i < specs.length; i++) {
      final (fx, fy, color, r) = specs[i];
      final ph = t * tau + i * 2.1;
      final dx = math.sin(ph) * (18 + i * 8);
      final dy = math.cos(ph * 0.8) * (26 + i * 6);
      final a = 0.05 + 0.07 * (0.5 + 0.5 * math.sin(ph * 1.3));
      final p = Offset(s.width * fx + dx, s.height * fy + dy);
      canvas.drawCircle(p, r * 3.2, Paint()..color = color.withValues(alpha: a * 0.35));
      canvas.drawCircle(p, r, Paint()..color = color.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) => old.t != t;
}

/// 品牌标 + 一层柔和的橙色光晕（顶栏/侧栏使用）。
class GlowMark extends StatelessWidget {
  final double size;
  const GlowMark({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 2.0,
      height: size * 2.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * 1.95,
            height: size * 1.95,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [C.orange.withValues(alpha: 0.20), C.orange.withValues(alpha: 0.0)],
              ),
            ),
          ),
          FmMark(size: size),
        ],
      ),
    );
  }
}

/// 带微弱外发光的状态点。
class StatusDot extends StatelessWidget {
  final Color? color;
  final double size;
  const StatusDot({super.key, this.color, this.size = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color ?? C.orange,
        boxShadow: [
          BoxShadow(color: (color ?? C.orange).withValues(alpha: 0.55), blurRadius: size * 2.4, spreadRadius: size * 0.25),
        ],
      ),
    );
  }
}
