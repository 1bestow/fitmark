import 'package:flutter/material.dart';
import 'brand.dart';
import 'theme.dart';

/// 启动动画：四根条依次生长 → 末格反白呼吸 → 字标上浮 → 橙色下划线画开。
/// 总时长 2.0s（设计稿 2.0s，可压到 1.4s），结束后回调进入主界面。
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: C.bg,
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = _c.value;
            // 竖条：0.05 → 0.62 依次生长
            final grow = ((t - 0.05) / 0.57).clamp(0.0, 1.0);
            // 字标：0.62 起上浮淡入
            final word = ((t - 0.60) / 0.22).clamp(0.0, 1.0);
            // 下划线：0.74 起自左向右画开
            final line = ((t - 0.74) / 0.14).clamp(0.0, 1.0);
            // 拼音：0.82 起淡入
            final sub = ((t - 0.82) / 0.14).clamp(0.0, 1.0);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FmMark(
                  size: 116,
                  animated: true,
                  progress: grow,
                ),
                const SizedBox(height: 30),
                Opacity(
                  opacity: word,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - word)),
                    child: Column(children: [
                      Text('刻 练',
                          style: fs(46, w: FontWeight.w800, ls: 14, color: C.ink, h: 1.0)),
                      const SizedBox(height: 12),
                      // 橙色下划线：从左向右画开
                      SizedBox(
                        width: 132,
                        height: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(width: 132 * line, height: 2, color: C.orange),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: sub,
                  child: Text('K E L I A N   ·   T R A I N   &   R E C O R D',
                      style: caps(9.5, color: C.dim, ls: 2.2)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
