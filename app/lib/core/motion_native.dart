import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'motion.dart';

class _FrameFile {
  const _FrameFile(this.path, this.tMs, this.w, this.h);
  final String path;
  final int tMs;
  final int w;
  final int h;
}

class MotionProgress {
  const MotionProgress(this.done, this.total);
  final int done, total;
  double get value => total == 0 ? 0 : done / total;
}

class MotionVideoInfo {
  const MotionVideoInfo(this.durationMs, this.width, this.height);
  final int durationMs, width, height;
}

/// 一次完整分析的结果：指标 + 逐帧姿态 + 抽帧路径（供叠加视频渲染）。
class MotionRun {
  const MotionRun(this.result, this.poses, this.framePaths, this.width, this.height, this.fps);
  final MotionResult result;
  final List<PoseFrame> poses;
  final List<String> framePaths;
  final int width, height;
  final double fps;
}

/// 走平台通道抽帧 + ML Kit 姿态，最后交给纯 Dart 的 [analyzeMotion] 出指标。
/// 只在 Android 可用；其它平台返回 null，由界面显示说明。
class MotionAnalyzer {
  static const MethodChannel _ch = MethodChannel('fitmark/motion');

  /// 抽帧数量：3–20 秒取 5 帧/秒，上限 54 帧（约 2 秒出结果）。
  static List<int> _times(int durationMs) {
    final dur = durationMs.clamp(1000, 60000);
    final n = (dur / 1000 * 5).round().clamp(18, 54);
    final start = dur * 0.04, end = dur * 0.96;
    return List<int>.generate(n, (i) => (start + (end - start) * i / (n - 1)).round());
  }

  static Future<MotionVideoInfo?> probe(String path) async {
    if (!Platform.isAndroid) return null;
    final m = await _ch.invokeMethod<Map>('probe', {'path': path});
    if (m == null) return null;
    return MotionVideoInfo(
      (m['durationMs'] as num?)?.toInt() ?? 0,
      (m['width'] as num?)?.toInt() ?? 0,
      (m['height'] as num?)?.toInt() ?? 0,
    );
  }

  static Future<MotionRun?> analyze(
    String path, {
    double heightCm = 175,
    String? lift,
    void Function(MotionProgress)? onProgress,
  }) async {
    if (!Platform.isAndroid) return null;
    final info = await probe(path);
    if (info == null || info.durationMs <= 0) return null;

    final frames = await _ch.invokeMethod<List>('frames', {
      'path': path,
      'times': _times(info.durationMs),
      'maxW': 480,
    });
    if (frames == null || frames.isEmpty) return null;

    final poses = <PoseFrame>[];
    final framePaths = <String>[];
    final detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.single,
        model: PoseDetectionModel.base,
      ),
    );
    try {
      var w = 0, h = 0;
      for (var i = 0; i < frames.length; i++) {
        final m = (frames[i] as Map).cast<String, dynamic>();
        final p = _FrameFile(
          m['path'] as String,
          (m['tMs'] as num).toInt(),
          (m['w'] as num).toInt(),
          (m['h'] as num).toInt(),
        );
        w = p.w;
        h = p.h;
        framePaths.add(p.path);
        final result = await detector.processImage(InputImage.fromFilePath(p.path));
        if (result.isNotEmpty) {
          final pts = List<Pt>.generate(33, (k) => const Pt(0, 0, 0));
          for (final e in result.first.landmarks.entries) {
            final idx = e.key.index;
            if (idx < 0 || idx > 32) continue;
            final lm = e.value;
            // 插件在不同平台给出像素或归一化坐标，这里统一成归一化。
            final x = lm.x > 1.5 ? lm.x / p.w : lm.x;
            final y = lm.y > 1.5 ? lm.y / p.h : lm.y;
            pts[idx] = Pt(x, y, lm.likelihood);
          }
          poses.add(PoseFrame(p.tMs / 1000, pts));
        }
        onProgress?.call(MotionProgress(i + 1, frames.length));
      }
      if (poses.length < 6) return null;
      return MotionRun(
        analyzeMotion(MotionInput(
          frames: poses,
          width: w > 0 ? w : 480,
          height: h > 0 ? h : 850,
          heightCm: heightCm,
        ), lift: lift),
        poses,
        framePaths,
        w > 0 ? w : 480,
        h > 0 ? h : 850,
        5.0,
      );
    } finally {
      await detector.close();
    }
  }
}

/// 没有真机时用的示例结果：一条略带前移的深蹲轨迹。
MotionResult demoMotionResult() => demoMotionRun().result;

MotionRun demoMotionRun({String lift = 'squat'}) {
  final frames = <PoseFrame>[];
  const n = 44;
  for (var i = 0; i < n; i++) {
    final t = i / 6.0;
    final ph = i / (n - 1); // 0→1
    // 下放 0→0.45，底停，上举 0.55→1
    final down = ph <= 0.45 ? ph / 0.45 : (ph >= 0.55 ? 1 - (ph - 0.55) / 0.45 : 1.0);
    final y = 0.26 + 0.26 * down;
    final x = 0.48 + 0.02 * down * down; // 深蹲时杠稍向前
    final pts = List<Pt>.generate(33, (k) => const Pt(0, 0, 0));
    void put(int k, double px, double py) => pts[k] = Pt(px, py, 0.96);
    put(kLShoulder, x - 0.19, y);
    put(kRShoulder, x + 0.19, y);
    put(kLWrist, x - 0.26, y - 0.01);
    put(kRWrist, x + 0.26, y - 0.01);
    // 侧视：蹲到底时髋后移、膝前移，膝角自然收小
    put(kLHip, x - 0.10 - 0.03 * down, y + 0.15 + 0.11 * down);
    put(kRHip, x + 0.10 - 0.03 * down, y + 0.15 + 0.11 * down);
    put(kLKnee, x - 0.11 + 0.10 * down, y + 0.30 + 0.05 * down);
    put(kRKnee, x + 0.11 + 0.10 * down, y + 0.30 + 0.05 * down);
    put(kLAnkle, x - 0.11, y + 0.46);
    put(kRAnkle, x + 0.11, y + 0.46);
    frames.add(PoseFrame(t, pts));
  }
  return MotionRun(
    analyzeMotion(MotionInput(frames: frames, width: 480, height: 850), lift: lift),
    frames,
    const [],
    480,
    850,
    6.0,
  );
}
