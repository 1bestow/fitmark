import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'theme.dart';

/// 刻练图标库：24×24 网格、1.75 描边、单色线性（依据《刻练-设计系统-图标库》）。
/// 直接内置 SVG path 数据，自绘渲染，零依赖、任意尺寸清晰。
class FmIcons {
  static const barbell = 'M2 10v4M5 8v8M19 8v8M22 10v4M5 12h14';
  static const dumbbell = 'M6 10v4M9 6v12M15 6v12M18 10v4M9 12h6';
  static const plank = 'M3 15h18M6 15v-3M18 15v-3';
  static const run = 'M14 5.5a1.5 1.5 0 1 0 .01 0M14 9l-3 3.5 3 2.5-1.5 5M14 9l3.5 2.5 3 .5M11 12.5l-4 .5';
  static const timer = 'M12 5a8 8 0 1 0 0 16 8 8 0 1 0 0-16M12 13V9M9 2h6';
  static const rest = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M10 9v6M14 9v6';
  static const fire = 'M12 2.5c2 3 5.5 5.5 5.5 9.5A5.5 5.5 0 0 1 6.5 12c0-1.5.6-2.6 1.5-3.8.3 1.6 1.2 2.4 2.2 2.6C9.6 8 11 5 12 2.5z';
  static const bolt = 'M13 2L5 13h6l-1 9 8-11h-6l1-9z';
  static const target = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M12 17a5 5 0 1 0 0-10 5 5 0 0 0 0 10M12 12h.01';
  static const trophy = 'M8 3h8v6a4 4 0 0 1-8 0V3zM8 4.5H5v2a3 3 0 0 0 3 3M16 4.5h3v2a3 3 0 0 1-3 3M10.5 13h3v4h-3zM7.5 21h9';
  static const calendar = 'M4 6h16v15H4zM4 10h16M8 3v4M16 3v4';
  static const checkIn = 'M4 6h16v15H4zM4 10h16M9 15l2 2 4-4';
  static const scale = 'M5 19a7 7 0 0 1 14 0M12 12l2.5-3M4 19h16';
  static const bodyFat = 'M12 4.5a1.6 1.6 0 1 0 .01 0M12 7.5v6M8 10l4 2 4-2M9.5 20l2.5-4 2.5 4';
  static const measure = 'M2 14L14 2l8 8L10 22zM6 10l2 2M9 7l2 2M12 4l2 2';
  static const rank = 'M4 20V13M12 20V6M20 20V10M3 20h18';
  static const medal = 'M12 15a5 5 0 1 0 0-10 5 5 0 0 0 0 10M8.5 13.5L6 21l6-2.5M15.5 13.5L18 21l-6-2.5';
  static const trend = 'M3 17l6-6 4 4 8-8M15 7h6v6';
  static const water = 'M12 2.5s6 6.5 6 10.5a6 6 0 0 1-12 0c0-4 6-10.5 6-10.5z';
  static const sleep = 'M20 14.5A8.5 8.5 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z';
  static const meal = 'M4 12h16a8 8 0 0 1-16 0zM9 8c0-2 1-3 3-3s3 1 3 3';
  static const steps = 'M8 7a2 2 0 1 0 .01 0M8 11c-2 0-3 2-3 4s1 4 3 4 3-2 3-4-1-4-3-4zM16 5a2 2 0 1 0 .01 0M16 9c-2 0-3 2-3 4s1 4 3 4 3-2 3-4-1-4-3-4z';
  static const outdoor = 'M3 19l6-7 4 4 3-3 5 6M17.5 5a2 2 0 1 0 .01 0';
  static const home = 'M3 11l9-8 9 8M5.5 9.5V21h13V9.5';
  static const train = 'M6 10v4M9 6v12M15 6v12M18 10v4M9 12h6';
  static const plan = 'M4 6h16v15H4zM8 11h8M8 15h5';
  static const discover = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M15.5 8.5l-2 5-5 2 2-5 5-2';
  static const mine = 'M12 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8M4 21a8 8 0 0 1 16 0';
  static const play = 'M7 4l13 8-13 8V4z';
  static const pause = 'M9 4v16M15 4v16';
  static const stop = 'M6 6h12v12H6z';
  static const nextSet = 'M5 4l9 8-9 8V4zM18 4v16';
  static const plus = 'M12 5v14M5 12h14';
  static const minus = 'M5 12h14';
  static const close = 'M6 6l12 12M18 6L6 18';
  static const back = 'M15 5l-7 7 7 7';
  static const more = 'M6 12h.01M12 12h.01M18 12h.01';
  static const edit = 'M4 20h4L20 8l-4-4L4 16v4zM13 7l4 4';
  static const trash = 'M4 7h16M9 7V4h6v3M6.5 7l1 14h9l1-14';
  static const share = 'M12 3v12M8 7l4-4 4 4M4 15v5h16v-5';
  static const star = 'M6 3h12v18l-6-5-6 5V3z';
  static const search = 'M10.5 18a7.5 7.5 0 1 0 0-15 7.5 7.5 0 0 0 0 15M16 16l5 5';
  static const filter = 'M3 6h18M6.5 12h11M10 18h4';
  static const settings = 'M12 15.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M19 5l-2 2M7 17l-2 2';
  static const bell = 'M18 16H6l2-4V9a4 4 0 0 1 8 0v3l2 4zM10.5 19a1.5 1.5 0 0 0 3 0';
  static const circle = 'M12 3a9 9 0 1 0 0 18 9 9 0 1 0 0-18z';
  static const chevronDown = 'M4 9l8 8 8-8';
  static const chevronRight = 'M9 4l8 8-8 8';
  static const check = 'M5 13l4 4 10-10';
  static const upload = 'M12 20V8M7 12l5-5 5 5M4 20h16';
  static const camera = 'M3 8h4l2-3h6l2 3h4v12H3zM12 17.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7';
  static const lock = 'M6 11h12v10H6zM9 11V8a3 3 0 0 1 6 0v3';
  static const info = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M12 11v6M12 8h.01';
  static const success = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M8 12l3 3 5-6';
  static const warning = 'M12 3l9 17H3L12 3zM12 10v4M12 17h.01';
  static const error = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M9 9l6 6M15 9l-6 6';
  static const sparkle = 'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8L12 3z';
  static const mood = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M8.5 9.8v.01M15.5 9.8v.01M8.4 14c.9 1.4 2.1 2.1 3.6 2.1s2.7-.7 3.6-2.1';
  static const heart = 'M12 20.5s-8-4.8-8-10.2A4.3 4.3 0 0 1 12 7.5a4.3 4.3 0 0 1 8 2.8c0 5.4-8 10.2-8 10.2zM4 12.5h3l1.5-3 2.5 6 2-4h4.5';
  static const stretch = 'M12 4.5a1.6 1.6 0 1 0 .01 0M12 7.5v5M12 12.5l5 4M12 12.5l-4 3M17 16.5v3';
  static const playCircle = 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18M10 8.5l6 3.5-6 3.5z';
}

/// 线性图标：24 网格 + 描边缩放，颜色取 color，无填充。
class FmIcon extends StatelessWidget {
  const FmIcon(this.path, {super.key, this.size = 22, this.color, this.stroke = 1.75});

  final String path;
  final double size;
  final Color? color;
  final double stroke;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _FmIconPainter(path, color ?? C.ink, stroke)),
      );
}

class _FmIconPainter extends CustomPainter {
  _FmIconPainter(this.data, this.color, this.stroke);

  final String data;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final path = parseSvgPath(data);
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FmIconPainter old) =>
      old.data != data || old.color != color || old.stroke != stroke;
}

/// 极简 SVG path 解析：M/L/H/V/C/Q/A/Z（大小写皆可）。
/// 覆盖图标库全部指令；弧线转三次贝塞尔，最多按 90° 分段。
Path parseSvgPath(String d) {
  final path = Path();
  final tokens = _lex(d);
  var i = 0;
  double cx = 0, cy = 0; // 当前点
  double sx = 0, sy = 0; // 子路径起点
  String cmd = '';
  double n() => tokens[i++] as double;

  while (i < tokens.length) {
    if (tokens[i] is String) cmd = tokens[i++] as String;
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        final x = n(), y = n();
        cx = rel ? cx + x : x;
        cy = rel ? cy + y : y;
        sx = cx;
        sy = cy;
        path.moveTo(cx, cy);
        cmd = rel ? 'l' : 'L';
        break;
      case 'L':
        final x = n(), y = n();
        cx = rel ? cx + x : x;
        cy = rel ? cy + y : y;
        path.lineTo(cx, cy);
        break;
      case 'H':
        final x = n();
        cx = rel ? cx + x : x;
        path.lineTo(cx, cy);
        break;
      case 'V':
        final y = n();
        cy = rel ? cy + y : y;
        path.lineTo(cx, cy);
        break;
      case 'C':
        final x1 = n(), y1 = n(), x2 = n(), y2 = n(), x = n(), y = n();
        final c1x = rel ? cx + x1 : x1, c1y = rel ? cy + y1 : y1;
        final c2x = rel ? cx + x2 : x2, c2y = rel ? cy + y2 : y2;
        final ex = rel ? cx + x : x, ey = rel ? cy + y : y;
        path.cubicTo(c1x, c1y, c2x, c2y, ex, ey);
        cx = ex;
        cy = ey;
        break;
      case 'Q':
        final x1 = n(), y1 = n(), x = n(), y = n();
        final qx = rel ? cx + x1 : x1, qy = rel ? cy + y1 : y1;
        final ex = rel ? cx + x : x, ey = rel ? cy + y : y;
        path.quadraticBezierTo(qx, qy, ex, ey);
        cx = ex;
        cy = ey;
        break;
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n(), sweep = n(), x = n(), y = n();
        final ex = rel ? cx + x : x, ey = rel ? cy + y : y;
        _arcTo(path, cx, cy, rx, ry, rot, large != 0, sweep != 0, ex, ey);
        cx = ex;
        cy = ey;
        break;
      case 'Z':
        path.close();
        cx = sx;
        cy = sy;
        break;
      default:
        i++;
    }
  }
  return path;
}

List<Object> _lex(String d) {
  final out = <Object>[];
  final re = RegExp(
      r'[MmLlHhVvCcQqAaSsZz]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
  for (final m in re.allMatches(d)) {
    final t = m.group(0)!;
    final c = t.codeUnitAt(0);
    if ((c >= 65 && c <= 90) || (c >= 97 && c <= 122)) {
      out.add(t);
    } else {
      out.add(double.parse(t));
    }
  }
  return out;
}

/// 端点式圆弧 → 三次贝塞尔
void _arcTo(Path path, double x1, double y1, double rx, double ry, double phi,
    bool largeArc, bool sweep, double x2, double y2) {
  if (rx == 0 || ry == 0) {
    path.lineTo(x2, y2);
    return;
  }
  rx = rx.abs();
  ry = ry.abs();
  final rad = phi * math.pi / 180.0;
  final cosPhi = math.cos(rad), sinPhi = math.sin(rad);
  final dx2 = (x1 - x2) / 2, dy2 = (y1 - y2) / 2;
  final x1p = cosPhi * dx2 + sinPhi * dy2;
  final y1p = -sinPhi * dx2 + cosPhi * dy2;
  var lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
  if (lambda > 1) {
    final s = math.sqrt(lambda);
    rx *= s;
    ry *= s;
  }
  final sign = largeArc == sweep ? -1.0 : 1.0;
  final num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p;
  final den = rx * rx * y1p * y1p + ry * ry * x1p * x1p;
  final co = sign * math.sqrt(math.max(0, num / den));
  final cxp = co * rx * y1p / ry;
  final cyp = -co * ry * x1p / rx;
  final cx = cosPhi * cxp - sinPhi * cyp + (x1 + x2) / 2;
  final cy = sinPhi * cxp + cosPhi * cyp + (y1 + y2) / 2;

  double angle(double ux, double uy, double vx, double vy) {
    final dot = ux * vx + uy * vy;
    final len = math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy);
    var a = math.acos((dot / len).clamp(-1.0, 1.0));
    if (ux * vy - uy * vx < 0) a = -a;
    return a;
  }

  final theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
  var dtheta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry);
  if (!sweep && dtheta > 0) dtheta -= 2 * math.pi;
  if (sweep && dtheta < 0) dtheta += 2 * math.pi;

  final segs = (dtheta.abs() / (math.pi / 2)).ceil().clamp(1, 4);
  final delta = dtheta / segs;
  final t = 4.0 / 3.0 * math.tan(delta / 4);
  var th = theta1;
  for (var i = 0; i < segs; i++) {
    final cos1 = math.cos(th), sin1 = math.sin(th);
    final th2 = th + delta;
    final cos2 = math.cos(th2), sin2 = math.sin(th2);
    double mapX(double x, double y) => cosPhi * x - sinPhi * y + cx;
    double mapY(double x, double y) => sinPhi * x + cosPhi * y + cy;
    final p1x = mapX(rx * (cos1 - t * sin1), ry * (sin1 + t * cos1));
    final p1y = mapY(rx * (cos1 - t * sin1), ry * (sin1 + t * cos1));
    final p2x = mapX(rx * (cos2 + t * sin2), ry * (sin2 - t * cos2));
    final p2y = mapY(rx * (cos2 + t * sin2), ry * (sin2 - t * cos2));
    final p3x = mapX(rx * cos2, ry * sin2);
    final p3y = mapY(rx * cos2, ry * sin2);
    path.cubicTo(p1x, p1y, p2x, p2y, p3x, p3y);
    th = th2;
  }
}
