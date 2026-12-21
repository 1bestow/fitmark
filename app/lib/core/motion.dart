import 'dart:math' as math;

/// 单帧的 33 点姿态（归一化坐标，原点左上；v 为可见度）。
class Pt {
  const Pt(this.x, this.y, this.v);
  final double x, y, v;
}

class PoseFrame {
  const PoseFrame(this.t, this.p);
  final double t; // 秒
  final List<Pt> p;
}

class MotionInput {
  const MotionInput({
    required this.frames,
    required this.width,
    required this.height,
    this.heightCm = 175,
  });
  final List<PoseFrame> frames;
  final int width, height;
  final double heightCm;
}

class MotionMetrics {
  const MotionMetrics({
    required this.frames,
    required this.fps,
    required this.proxy,
    required this.romCm,
    required this.lateralMaxCm,
    required this.lateralMeanCm,
    required this.tiltDeg,
    required this.downSec,
    required this.upSec,
    required this.pauseSec,
    required this.symmetryCm,
    required this.depthDeg,
    required this.stickingPct,
  });

  final int frames;
  final double fps;
  final String proxy;
  final double romCm, lateralMaxCm, lateralMeanCm, tiltDeg;
  final double downSec, upSec, pauseSec;
  final double symmetryCm, depthDeg, stickingPct;

  double get tempoRatio => downSec <= 0.01 ? 0 : upSec / downSec;
}

class MotionResult {
  const MotionResult({
    required this.metrics,
    required this.path,
    required this.skeleton,
    required this.verdict,
    required this.findings,
    required this.fixes,
  });

  final MotionMetrics metrics;
  /// 归一化坐标的杠铃/哑铃轨迹（时间顺序）。
  final List<Offset2> path;
  /// 代表帧骨架，便于在图上画出人形。
  final List<Pt> skeleton;
  final String verdict;
  final List<String> findings;
  final List<String> fixes;
}

class Offset2 {
  const Offset2(this.x, this.y);
  final double x, y;
}

// —— MediaPipe / ML Kit 33 点编号 ——
const int kLShoulder = 11, kRShoulder = 12;
const int kLElbow = 13, kRElbow = 14;
const int kLWrist = 15, kRWrist = 16;
const int kLHip = 23, kRHip = 24;
const int kLKnee = 25, kRKnee = 26;
const int kLAnkle = 27, kRAnkle = 28;

Pt? _at(PoseFrame f, int i) => i < f.p.length ? f.p[i] : null;

bool _ok(Pt? p) => p != null && p.v > 0.35;

Offset2? _mid(Pt? a, Pt? b) {
  if (!_ok(a) || !_ok(b)) return null;
  return Offset2((a!.x + b!.x) / 2, (a.y + b.y) / 2);
}

/// 分析一段侧面训练视频的逐帧姿态，输出轨迹与指标。
/// 纯函数：不依赖平台，便于单测。
MotionResult analyzeMotion(MotionInput input, {String? lift}) {
  final frames = input.frames
      .where((f) => _ok(_at(f, kLShoulder)) && _ok(_at(f, kRHip)))
      .toList();
  if (frames.length < 6) {
    return const MotionResult(
      metrics: MotionMetrics(
        frames: 0, fps: 0, proxy: '—', romCm: 0, lateralMaxCm: 0, lateralMeanCm: 0,
        tiltDeg: 0, downSec: 0, upSec: 0, pauseSec: 0, symmetryCm: 0, depthDeg: 0, stickingPct: 0,
      ),
      path: [],
      skeleton: [],
      verdict: '没有可用的人形',
      findings: ['这一段里没有稳定识别出人形，换一段侧面、全身入镜的视频再试。'],
      fixes: ['把手机横放在与髋部同高的位置，人站在画面中间、离镜头 3 米左右。'],
    );
  }

  // 肩宽定标：肩宽按 42 cm 估（成人平均），用来把像素换成厘米。
  final shoulderPx = frames
      .map((f) {
        final a = _at(f, kLShoulder), b = _at(f, kRShoulder);
        if (!_ok(a) || !_ok(b)) return 0.0;
        return (a!.x - b!.x).abs() * input.width;
      })
      .where((d) => d > 8)
      .toList()
    ..sort();
  final swPx = shoulderPx.isEmpty ? input.width * 0.18 : shoulderPx[shoulderPx.length ~/ 2];
  final cmPerPx = 42.0 / math.max(swPx, 1);

  // 杠铃代理点：深蹲看肩点，硬拉/卧推看两腕中点（手腕在杠上）。
  final shoulderLine = <Offset2?>[];
  final wristLine = <Offset2?>[];
  for (final f in frames) {
    shoulderLine.add(_mid(_at(f, kLShoulder), _at(f, kRShoulder)));
    wristLine.add(_mid(_at(f, kLWrist), _at(f, kRWrist)));
  }

  double span(List<Offset2?> l) {
    final v = l.whereType<Offset2>().toList();
    if (v.length < 3) return 0;
    final ys = v.map((e) => e.y).toList();
    return (ys.reduce(math.max) - ys.reduce(math.min)) * input.height;
  }

  final sSpan = span(shoulderLine), wSpan = span(wristLine);
  final autoWrist = wSpan > sSpan * 1.4 && wristLine.whereType<Offset2>().length > frames.length * 0.6;
  final useWrist = lift == 'bench' || lift == 'deadlift'
      ? true
      : (lift == 'squat' ? false : autoWrist);
  final proxyLabel = useWrist ? '手腕中点（杠铃）' : '肩点（杠铃）';
  final raw = (useWrist ? wristLine : shoulderLine);

  // 只保留连续可用的一段
  final pts = <Offset2>[];
  final ts = <double>[];
  var lastIdx = -1;
  for (var i = 0; i < raw.length; i++) {
    final p = raw[i];
    if (p == null) {
      if (lastIdx >= 0) break;
      continue;
    }
    pts.add(p);
    ts.add(frames[i].t);
    lastIdx = i;
  }
  if (pts.length < 6) {
    return MotionResult(
      metrics: MotionMetrics(
        frames: pts.length, fps: 0, proxy: proxyLabel, romCm: 0, lateralMaxCm: 0, lateralMeanCm: 0,
        tiltDeg: 0, downSec: 0, upSec: 0, pauseSec: 0, symmetryCm: 0, depthDeg: 0, stickingPct: 0,
      ),
      path: pts,
      skeleton: frames[frames.length ~/ 2].p,
      verdict: '轨迹太短',
      findings: ['只抓到 ${pts.length} 帧杠铃位置，可能是出框或被身体挡住。'],
      fixes: ['让杠片全程留在画面里；深蹲时把手机放在略微前侧 30°，能同时看到髋和杠。'],
    );
  }

  // 平滑（3 点滑动平均），压掉地标抖动
  final sm = <Offset2>[];
  for (var i = 0; i < pts.length; i++) {
    final a = pts[math.max(0, i - 1)], b = pts[i], c = pts[math.min(pts.length - 1, i + 1)];
    sm.add(Offset2((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3));
  }

  final ys = sm.map((e) => e.y).toList();
  final topIdx = _argMin(ys), bottomIdx = _argMax(ys);
  final totPx = (ys[bottomIdx] - ys[topIdx]).abs() * input.height;
  final romCm = totPx * cmPerPx;

  final x0 = sm.take(math.max(1, sm.length ~/ 5)).map((e) => e.x).reduce((a, b) => a + b) /
      math.max(1, sm.length ~/ 5);
  final lateralMeanCm = sm
          .map((e) => (e.x - x0).abs() * input.width)
          .reduce((a, b) => a + b) /
      sm.length *
      cmPerPx;
  final lateralMaxCm = sm
          .map((e) => (e.x - x0).abs() * input.width)
          .reduce((a, b) => a > b ? a : b) *
      cmPerPx;

  final dxPx = (sm.last.x - sm.first.x) * input.width;
  final tiltDeg = math.atan2(dxPx, math.max(totPx, 1)) * 180 / math.pi;

  // 节奏：下放到最低点、再回到最高点
  final downSec = ts[bottomIdx] - ts[topIdx];
  final upSec = ts[ts.length - 1] - ts[bottomIdx];
  // 底部停顿：距离最低点 8% 行程以内的累计时间
  final bandPx = totPx * 0.08;
  double pauseSec = 0;
  for (var i = 0; i < sm.length; i++) {
    if ((ys[i] - ys[bottomIdx]).abs() * input.height <= bandPx && i + 1 < sm.length) {
      pauseSec += ts[i + 1] - ts[i];
    }
  }

  // 左右对称：两侧膝盖高度差的中位数
  final knees = <double>[];
  for (final f in frames) {
    final l = _at(f, kLKnee), r = _at(f, kRKnee);
    if (!_ok(l) || !_ok(r)) continue;
    final ll = l!, rr = r!;
    knees.add((ll.y - rr.y).abs() * input.height * cmPerPx);
  }
  knees.sort();
  final symmetryCm = knees.isEmpty ? 0.0 : knees[knees.length ~/ 2];

  // 最低点髋角（髋—膝—踝，取两腿平均）
  var depthDeg = 0.0;
  var depthN = 0;
  for (final f in frames) {
    for (final leg in const [
      [kLHip, kLKnee, kLAnkle],
      [kRHip, kRKnee, kRAnkle],
    ]) {
      final ra = _at(f, leg[0]), rb = _at(f, leg[1]), rc = _at(f, leg[2]);
      if (!_ok(ra) || !_ok(rb) || !_ok(rc)) continue;
      final a = ra!, b = rb!, c = rc!;
      final v1 = math.atan2(a.y - b.y, a.x - b.x);
      final v2 = math.atan2(c.y - b.y, c.x - b.x);
      var d = (v1 - v2).abs() * 180 / math.pi;
      if (d > 180) d = 360 - d;
      depthDeg += d;
      depthN++;
    }
  }
  depthDeg = depthN == 0 ? 0 : depthDeg / depthN;

  // 粘滞点：上升段里竖直速度最慢处的行程百分比
  var stickingPct = 0.0;
  if (bottomIdx < sm.length - 1) {
    var slowest = double.infinity;
    var slowIdx = bottomIdx;
    for (var i = bottomIdx; i < sm.length - 1; i++) {
      final dt = math.max(ts[i + 1] - ts[i], 1e-3);
      final v = (ys[i + 1] - ys[i]).abs() * input.height / dt;
      if (v < slowest) {
        slowest = v;
        slowIdx = i;
      }
    }
    final rise = (ys[slowIdx] - ys[bottomIdx]).abs();
    stickingPct = totPx <= 1 ? 0 : (rise / totPx * 100).clamp(0.0, 100.0);
  }

  final m = MotionMetrics(
    frames: frames.length,
    fps: frames.length < 2 ? 0 : (frames.length - 1) / math.max(ts.last - ts.first, 1e-3),
    proxy: proxyLabel,
    romCm: romCm,
    lateralMaxCm: lateralMaxCm,
    lateralMeanCm: lateralMeanCm,
    tiltDeg: tiltDeg,
    downSec: downSec,
    upSec: upSec,
    pauseSec: pauseSec,
    symmetryCm: symmetryCm,
    depthDeg: depthDeg,
    stickingPct: stickingPct,
  );

  final verdict = _verdict(m);
  return MotionResult(
    metrics: m,
    path: sm,
    skeleton: frames[bottomIdx].p,
    verdict: verdict,
    findings: _findings(m),
    fixes: _fixes(m),
  );
}

int _argMin(List<double> a) {
  var k = 0;
  for (var i = 1; i < a.length; i++) {
    if (a[i] < a[k]) k = i;
  }
  return k;
}

int _argMax(List<double> a) {
  var k = 0;
  for (var i = 1; i < a.length; i++) {
    if (a[i] > a[k]) k = i;
  }
  return k;
}

String _verdict(MotionMetrics m) {
  final warn = _findings(m).where((s) => !s.startsWith('这段')).length;
  if (warn == 0) return '这一组轨迹挺正，可以按这个重量继续加';
  if (warn <= 2) return '有一次明显偏离，下一组留意一下就够';
  return '这一组的轨迹有系统性偏差，先降 10% 重量把路径找回来';
}

List<String> _findings(MotionMetrics m) {
  final out = <String>[];
  if (m.romCm > 0 && m.romCm < 25) {
    out.add('垂直行程只有 ${m.romCm.toStringAsFixed(0)} cm，幅度没有做满');
  }
  if (m.lateralMaxCm > 8) {
    out.add('前后最大飘移 ${m.lateralMaxCm.toStringAsFixed(1)} cm，力量是斜着出去的');
  } else if (m.lateralMeanCm > 3.5) {
    out.add('平均前后偏移 ${m.lateralMeanCm.toStringAsFixed(1)} cm，轨迹整体不垂直');
  }
  if (m.tiltDeg.abs() > 12) {
    out.add('起止点的连线偏了 ${m.tiltDeg.abs().toStringAsFixed(0)}°，收尾没有回到同一竖直线上');
  }
  if (m.depthDeg > 105) {
    out.add('最低点膝角 ${m.depthDeg.toStringAsFixed(0)}°，蹲得偏浅');
  }
  if (m.tempoRatio > 1.6 && m.tempoRatio > 0) {
    out.add('上举比下放慢了 ${m.tempoRatio.toStringAsFixed(1)} 倍，粘滞段偏长');
  }
  if (m.pauseSec < 0.08) {
    out.add('底部几乎没有停顿，靠反弹起来了');
  }
  if (m.symmetryCm > 3) {
    out.add('左右膝盖高度差 ${m.symmetryCm.toStringAsFixed(1)} cm，站距或发力不对称');
  }
  if (out.isEmpty) out.add('这段没有明显偏差');
  return out;
}

List<String> _fixes(MotionMetrics m) {
  final out = <String>[];
  if (m.lateralMaxCm > 8 || m.tiltDeg.abs() > 12) {
    out.add('起始位把杠拉到脚掌中点正上方，下放时想着“沿着小腿往下滑”，别让杠去找脚踝前面。');
  }
  if (m.romCm > 0 && m.romCm < 25) {
    out.add('先把重量降 10%，用一档更深的箱式深蹲把行程找回来，再谈重量。');
  }
  if (m.depthDeg > 105) {
    out.add('下蹲时想“坐向两脚之间”，膝盖主动往两侧打开；踝背屈受限就先垫一片 2.5 kg 杠片。');
  }
  if (m.tempoRatio > 1.6) {
    out.add('下放控制在 2 秒，底部停半秒再起；粘滞点慢说明启动段靠背而不是靠腿。');
  }
  if (m.pauseSec < 0.08) {
    out.add('每组最后 1–2 次刻意在底部停 1 秒，去掉牵张反射，练的是控制力。');
  }
  if (m.symmetryCm > 3) {
    out.add('对镜看站距，两侧脚掌外旋角度一致；必要时先做单侧臀中肌激活。');
  }
  if (out.isEmpty) {
    out.add('保持现在的动作，下次只加 2.5 kg，看轨迹能不能复现。');
  }
  return out;
}
