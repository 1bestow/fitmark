import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'motion.dart';
import 'motion_native.dart';

const _stream = MethodChannel('fitmark/motion');

const _bones = <List<int>>[
  [kLShoulder, kRShoulder],
  [kLShoulder, kLElbow], [kLElbow, kLWrist],
  [kRShoulder, kRElbow], [kRElbow, kRWrist],
  [kLShoulder, kLHip], [kRShoulder, kRHip], [kLHip, kRHip],
  [kLHip, kLKnee], [kLKnee, kLAnkle],
  [kRHip, kRKnee], [kRKnee, kRAnkle],
];

/// 把一帧帧「原画面 + 骨架 + 轨迹」画成 PNG，再交给 Android 的 MediaCodec 编码成 mp4。
/// 只在 Android 可用；失败或非 Android 返回 null。
Future<String?> makeOverlayVideo(
  MotionRun run, {
  required String liftKey,
  void Function(double)? onProgress,
}) async {
  if (!Platform.isAndroid) return null;
  final poses = run.poses;
  if (poses.isEmpty) return null;
  final tmp = await getTemporaryDirectory();
  final dir = Directory('${tmp.path}/fitmark_overlay');
  if (dir.existsSync()) {
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  }
  dir.createSync(recursive: true);

  const targetW = 480;
  final srcW = run.width > 0 ? run.width : 480;
  final srcH = run.height > 0 ? run.height : 850;
  var targetH = (targetW * srcH / srcW).round();
  targetH = (targetH ~/ 2) * 2;
  if (targetH < 2) targetH = 2;
  final size = Size(targetW.toDouble(), targetH.toDouble());
  final r = run.result;

  Offset map(double nx, double ny) => Offset(nx * targetW, ny * targetH);

  final paths = <String>[];
  for (var i = 0; i < poses.length; i++) {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, Offset.zero & size);

    // 底：原帧（cover 铺满）或深色渐变 + 网格（示例/无原图时）
    var drew = false;
    if (i < run.framePaths.length && run.framePaths[i].isNotEmpty) {
      try {
        final bytes = File(run.framePaths[i]).readAsBytesSync();
        final codec = await ui.instantiateImageCodec(bytes);
        final fr = await codec.getNextFrame();
        final img = fr.image;
        final iw = img.width.toDouble(), ih = img.height.toDouble();
        final s = (targetW / iw) > (targetH / ih) ? targetW / iw : targetH / ih;
        final dw = iw * s, dh = ih * s;
        final dst = Rect.fromLTWH((targetW - dw) / 2, (targetH - dh) / 2, dw, dh);
        canvas.drawImageRect(img, Rect.fromLTWH(0, 0, iw, ih), dst, Paint());
        img.dispose();
        drew = true;
      } catch (_) {}
    }
    if (!drew) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, targetH.toDouble()),
            const [Color(0xFF0E1116), Color(0xFF191E26)],
          ),
      );
      final grid = Paint()
        ..color = const Color(0x22F2EDE4)
        ..strokeWidth = 1;
      for (var k = 1; k < 8; k++) {
        final y = targetH * k / 8;
        canvas.drawLine(Offset(0, y), Offset(targetW.toDouble(), y), grid);
      }
      for (var k = 1; k < 5; k++) {
        final x = targetW * k / 5;
        canvas.drawLine(Offset(x, 0), Offset(x, targetH.toDouble()), grid);
      }
    }

    // 骨架
    final p = poses[i].p;
    Pt? at(int k) => k < p.length && p[k].v > 0.3 ? p[k] : null;
    final bone = Paint()
      ..color = const Color(0xCCF2EDE4)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (final e in _bones) {
      final a = at(e[0]), b = at(e[1]);
      if (a == null || b == null) continue;
      canvas.drawLine(map(a.x, a.y), map(b.x, b.y), bone);
    }
    for (final k in const [kLShoulder, kRShoulder, kLHip, kRHip, kLKnee, kRKnee, kLAnkle, kRAnkle]) {
      final a = at(k);
      if (a == null) continue;
      canvas.drawCircle(map(a.x, a.y), 3.2, Paint()..color = const Color(0xFFF2EDE4));
    }

    // 起始竖线 + 轨迹 + 起终点
    if (r.path.isNotEmpty) {
      final first = r.path.first;
      canvas.drawLine(
        map(first.x, 0.05),
        map(first.x, 0.97),
        Paint()
          ..color = const Color(0x66B8B8B8)
          ..strokeWidth = 1.2,
      );
      if (r.path.length > 1) {
        final pa = Path()..moveTo(map(r.path.first.x, r.path.first.y).dx, map(r.path.first.x, r.path.first.y).dy);
        for (final q in r.path.skip(1)) {
          final o = map(q.x, q.y);
          pa.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(
          pa,
          Paint()
            ..color = const Color(0xFFFF5A1F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        canvas.drawCircle(map(r.path.first.x, r.path.first.y), 5, Paint()..color = const Color(0xFFF2EDE4));
        canvas.drawCircle(map(r.path.last.x, r.path.last.y), 6.5, Paint()..color = const Color(0xFFFF5A1F));
      }
    }

    // 角标
    final tp = TextPainter(
      text: TextSpan(
        text: '刻练 FitMark · 动线回放',
        style: const TextStyle(color: Color(0xCCF2EDE4), fontSize: 15, fontWeight: FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(14, 12));

    final pic = rec.endRecording();
    final out = await pic.toImage(targetW, targetH);
    final bd = await out.toByteData(format: ui.ImageByteFormat.png);
    out.dispose();
    if (bd == null) continue;
    final file = File('${dir.path}/f_${i.toString().padLeft(3, '0')}.png');
    file.writeAsBytesSync(Uint8List.view(bd.buffer));
    paths.add(file.path);
    onProgress?.call((i + 1) / poses.length);
  }
  if (paths.isEmpty) return null;

  final outPath = '${tmp.path}/fitmark_motion_${DateTime.now().millisecondsSinceEpoch}.mp4';
  try {
    final ok = await _stream.invokeMethod<bool>('encodeFrames', {
      'frames': paths,
      'fps': run.fps.round().clamp(4, 12),
      'outPath': outPath,
    });
    if (ok != true) return null;
    final f = File(outPath);
    if (!f.existsSync() || f.lengthSync() <= 0) return null;
    return outPath;
  } catch (_) {
    return null;
  }
}
