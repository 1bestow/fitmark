import 'package:fitmark_app/core/motion.dart';
import 'package:fitmark_app/core/motion_native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('示例轨迹能算出合理的行程、偏移与节奏', () {
    final r = demoMotionResult();
    expect(r.metrics.frames, greaterThan(20));
    expect(r.metrics.romCm, greaterThan(25));
    expect(r.metrics.romCm, lessThan(90));
    expect(r.metrics.lateralMaxCm, greaterThan(0));
    expect(r.metrics.lateralMaxCm, lessThan(15));
    expect(r.metrics.depthDeg, greaterThan(20));
    expect(r.metrics.depthDeg, lessThan(160));
    expect(r.metrics.upSec, greaterThan(0));
    expect(r.metrics.downSec, greaterThan(0));
    expect(r.findings, isNotEmpty);
    expect(r.fixes, isNotEmpty);
    expect(r.path.length, r.metrics.frames);
  });

  test('人形缺失时给出可执行的提示而不是崩', () {
    final r = analyzeMotion(const MotionInput(frames: [], width: 480, height: 850));
    expect(r.metrics.frames, 0);
    expect(r.findings, isNotEmpty);
    expect(r.path, isEmpty);
  });

  test('行程为正、倾角有限：一条纯竖直轨迹的倾角应接近 0', () {
    final frames = <PoseFrame>[];
    for (var i = 0; i < 30; i++) {
      final ph = i / 29.0;
      final down = ph <= 0.45 ? ph / 0.45 : (ph >= 0.55 ? 1 - (ph - 0.55) / 0.45 : 1.0);
      final x = 0.5;
      final y = 0.26 + 0.26 * down;
      final p = List<Pt>.generate(33, (k) => const Pt(0, 0, 0));
      void put(int k, double px, double py) => p[k] = Pt(px, py, 0.95);
      put(kLShoulder, x - 0.19, y);
      put(kRShoulder, x + 0.19, y);
      put(kLHip, x - 0.10, y + 0.15);
      put(kRHip, x + 0.10, y + 0.15);
      put(kLKnee, x - 0.11, y + 0.30);
      put(kRKnee, x + 0.11, y + 0.30);
      put(kLAnkle, x - 0.11, y + 0.46);
      put(kRAnkle, x + 0.11, y + 0.46);
      frames.add(PoseFrame(i / 6.0, p));
    }
    final r = analyzeMotion(MotionInput(frames: frames, width: 480, height: 850));
    expect(r.metrics.tiltDeg.abs(), lessThan(2));
    expect(r.metrics.lateralMaxCm, lessThan(1.5));
    expect(r.metrics.romCm, greaterThan(10));
  });
}
