import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../core/motion.dart';
import '../../core/motion_native.dart';
import '../../core/motion_overlay.dart';
import '../../core/plan.dart' show liftLabel;
import '../../state.dart' show app;
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';

class MotionPage extends StatefulWidget {
  const MotionPage({super.key, this.recordIndex, this.lifts = const []});

  /// 结果写回哪一条训练记录；为空则不写。
  final int? recordIndex;

  /// 当天训练里包含的三大项（bench/squat/deadlift）；为空时允许三项任选。
  final List<String> lifts;

  @override
  State<MotionPage> createState() => _MotionPageState();
}

class _MotionPageState extends State<MotionPage> {
  var _busy = false;
  var _progress = 0.0;
  var _error = '';
  MotionResult? _result;
  MotionRun? _run;
  var _demo = false;
  String _fileName = '';
  late String _lift = widget.lifts.isNotEmpty ? widget.lifts.first : 'squat';
  VideoPlayerController? _video;
  String _videoPath = '';
  var _genVideo = false;
  var _videoPct = 0.0;

  List<String> get _liftChoices =>
      widget.lifts.isNotEmpty ? widget.lifts : const ['bench', 'squat', 'deadlift'];

  void _dropVideo() {
    _video?.dispose();
    _video = null;
    _videoPath = '';
  }

  void _chooseLift(String l) {
    if (l == _lift) return;
    setState(() {
      _lift = l;
      _result = null;
      _run = null;
      _demo = false;
      _error = '';
      _dropVideo();
    });
  }

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = '';
      _progress = 0;
      _result = null;
      _run = null;
      _demo = false;
      _dropVideo();
    });
    try {
      final file = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
      if (file == null) {
        setState(() => _busy = false);
        return;
      }
      _fileName = file.name;
      final run = await MotionAnalyzer.analyze(
        file.path,
        lift: _lift,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p.value);
        },
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _run = run;
        _result = run?.result;
        _error = run == null ? '这一段没分析出来。换个角度、保证杠与人全程在画面里再试一次。' : '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '读取视频失败：$e';
      });
    }
  }

  void _runDemo() {
    final run = demoMotionRun(lift: _lift);
    setState(() {
      _demo = true;
      _error = '';
      _run = run;
      _result = run.result;
      _progress = 1;
      _dropVideo();
    });
  }

  Future<void> _makeVideo() async {
    final run = _run;
    if (run == null) return;
    setState(() {
      _genVideo = true;
      _videoPct = 0;
      _dropVideo();
    });
    try {
      final path = await makeOverlayVideo(
        run,
        liftKey: _lift,
        onProgress: (v) {
          if (mounted) setState(() => _videoPct = v);
        },
      );
      if (!mounted) return;
      if (path == null) {
        setState(() => _genVideo = false);
        _toast('叠加视频生成失败，可能这台设备的编码器不支持');
        return;
      }
      final c = VideoPlayerController.file(File(path));
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _genVideo = false;
        _videoPath = path;
        _video = c;
      });
      await c.play();
    } catch (e) {
      if (!mounted) return;
      setState(() => _genVideo = false);
      _toast('叠加视频生成失败：$e');
    }
  }

  Future<void> _saveVideo() async {
    if (_videoPath.isEmpty) return;
    try {
      final bytes = await File(_videoPath).readAsBytes();
      final uri = await FilePicker.saveFile(
        dialogTitle: '保存叠加视频',
        fileName: '动线-${liftLabel[_lift] ?? _lift}.mp4',
        mimeType: 'video/mp4',
        bytes: bytes,
      );
      if (uri == null) return;
      _toast('已保存视频');
    } catch (e) {
      _toast('保存失败：$e');
    }
  }

  void _save() {
    final r = _result;
    final idx = widget.recordIndex;
    if (r == null || idx == null || idx < 0 || idx >= app.workouts.length) {
      _toast('这条记录不在列表里，先回到当天记录再点一次');
      return;
    }
    final m = r.metrics;
    final line = '动线：行程 ${m.romCm.toStringAsFixed(0)} cm · 前后最大 ${m.lateralMaxCm.toStringAsFixed(1)} cm · '
        '节奏 ${m.tempoRatio.toStringAsFixed(1)} · 膝角 ${m.depthDeg.toStringAsFixed(0)}° — ${r.verdict}';
    final old = app.workouts[idx].note.trim();
    final note = old.isEmpty ? line : '$old\n$line';
    app.setFeedback(idx, note: note);
    _toast('已记到这次训练下');
  }

  void _toast(String s) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          _header(),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 840,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 4, wide ? 24 : 16, 24),
                  children: [
                    if (_busy) _analyzing(),
                    if (!_busy && _error.isNotEmpty) _errorCard(),
                    if (!_busy && _result != null) ..._resultCards(_result!),
                    if (!_busy && _result == null && _error.isEmpty) _intro(),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      child: Row(children: [
        SizedBox(
          width: 40,
          height: 40,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, shape: const CircleBorder()),
            child: const FmIcon(FmIcons.back, size: 18, color: C.ink),
          ),
        ),
        const SizedBox(width: 6),
        Text('动线分析', style: fs(16, w: FontWeight.w700)),
        const Spacer(),
        if (_result != null)
          Text(_demo ? '示例数据' : _fileName, style: fs(11.5, color: C.dim), overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  Widget _liftChips() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(spacing: 8, children: [
        for (final l in _liftChoices)
          FmChip(liftLabel[l] ?? l, onTap: () => _chooseLift(l), on: _lift == l),
      ]),
    );
  }

  Widget _intro() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _liftChips(),
      FmCard(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('把手机放好，拍一组侧面', style: fs(19, w: FontWeight.w800, h: 1.25)),
          const SizedBox(height: 8),
          Text(
            '选一段 10–20 秒的侧面视频，本机逐帧看 33 个关节点，把杠的轨迹画出来：'
            '走了多少厘米、前后飘多少、节奏与最低点膝角，最后给一句纠正。视频不出手机。',
            style: fs(12.5, color: C.muted, h: 1.75),
          ),
          const SizedBox(height: 14),
          for (final t in const [
            '① 手机横放、与髋同高，人离镜头 3 米、全身入镜',
            '② 侧面或侧前 30°，能同时看到杠和髋',
            '③ 只拍一组，从站直开始到站直结束',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(t, style: fs(12.5, color: C.ink)),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _pick,
              style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('选择训练视频', style: fs(15, w: FontWeight.w800)),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: _runDemo,
        child: Text('没有视频？先看一份示例分析', style: fs(12, color: C.muted)),
      ),
    ]);
  }

  Widget _analyzing() {
    return FmCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      child: Column(children: [
        ProgressRing(
          value: _progress,
          size: 92,
          stroke: 7,
          center: Text('${(_progress * 100).round()}%', style: fs(16, w: FontWeight.w800)),
        ),
        const SizedBox(height: 14),
        Text('正在逐帧识别人形与杠的位置', style: fs(13.5, color: C.ink)),
        const SizedBox(height: 6),
        Text('大约 2–6 秒，全部在本机算', style: fs(11.5, color: C.dim)),
      ]),
    );
  }

  Widget _errorCard() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FmCard(
        accent: true,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const FmIcon(FmIcons.warning, size: 16, color: C.rose),
            const SizedBox(width: 8),
            Text('没读出结果', style: fs(15, w: FontWeight.w800)),
          ]),
          const SizedBox(height: 8),
          Text(_error, style: fs(12.5, color: C.muted, h: 1.7)),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _ghost('重新选视频', _pick)),
        const SizedBox(width: 10),
        Expanded(child: _ghost('看示例', _runDemo)),
      ]),
    ]);
  }

  List<Widget> _resultCards(MotionResult r) {
    return [
      FmCard(
        accent: true,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            FmTag(_demo ? '示例' : '本机分析', kind: _demo ? FmTagKind.warn : FmTagKind.ok),
            const SizedBox(width: 8),
            Text('${r.metrics.frames} 帧 · 平均 ${r.metrics.fps.toStringAsFixed(1)} fps',
                style: caps(9.5, color: C.dim, ls: 1.6)),
          ]),
          const SizedBox(height: 10),
          Text(r.verdict, style: fs(19, w: FontWeight.w800, h: 1.3)),
        ]),
      ),
      const SizedBox(height: 10),
      FmCard(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 300,
            child: CustomPaint(
              painter: _MotionPainter(r, C.orange),
              size: Size.infinite,
              child: const SizedBox.expand(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: Row(children: [
              _legendDot(C.orange, '杠铃轨迹（${r.metrics.proxy}）'),
              const SizedBox(width: 14),
              _legendDot(C.muted, '起始点'),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      if (Platform.isAndroid) ...[
        _videoCard(),
        const SizedBox(height: 10),
      ],
      Wrap(spacing: 10, runSpacing: 10, children: [
        _metric('垂直行程', '${r.metrics.romCm.toStringAsFixed(0)} cm', '高度差'),
        _metric('前后最大偏移', '${r.metrics.lateralMaxCm.toStringAsFixed(1)} cm', '相对起点竖直线的最大距离'),
        _metric('轨迹倾角', '${r.metrics.tiltDeg.abs().toStringAsFixed(0)}°', '首尾连线偏离垂直'),
        _metric('下放 / 上举', '${r.metrics.downSec.toStringAsFixed(1)} / ${r.metrics.upSec.toStringAsFixed(1)} s', '节奏比 ${r.metrics.tempoRatio.toStringAsFixed(1)}'),
        _metric('最低点膝角', '${r.metrics.depthDeg.toStringAsFixed(0)}°', '越小蹲得越深'),
        _metric('粘滞点', '${r.metrics.stickingPct.toStringAsFixed(0)}%', '上升最慢处占行程'),
      ]),
      const SizedBox(height: 12),
      FmCard(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('这次看到的问题', style: fs(14, w: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final f in r.findings)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(margin: const EdgeInsets.only(top: 6), width: 4, height: 4, decoration: const BoxDecoration(color: C.orange, shape: BoxShape.circle)),
                const SizedBox(width: 9),
                Expanded(child: Text(f, style: fs(12.5, color: C.ink, h: 1.65))),
              ]),
            ),
          const SizedBox(height: 10),
          Divider(color: C.line, height: 1),
          const SizedBox(height: 12),
          Text('下次这么改', style: fs(14, w: FontWeight.w700)),
          const SizedBox(height: 8),
          for (var i = 0; i < r.fixes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i + 1}', style: fs(11.5, w: FontWeight.w800, color: C.orange)),
                const SizedBox(width: 9),
                Expanded(child: Text(r.fixes[i], style: fs(12.5, color: C.muted, h: 1.7))),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _ghost('再分析一段', _pick)),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: widget.recordIndex == null ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                disabledBackgroundColor: C.card2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(widget.recordIndex == null ? '回到当天记录里保存' : '记到这次训练',
                  style: fs(14, w: FontWeight.w800)),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 14),
      Text(
        '测量口径：肩宽按 42 cm 估标尺；行程与偏移是这一组的相对值，横向比较同一个人同一动作有意义，跨人不可比。'
        '${_demo ? ' 当前是示例数据，不是你的视频。' : ''}',
        style: fs(10.5, color: C.dim, h: 1.7),
      ),
    ];
  }

  Widget _videoCard() {
    final c = _video;
    return FmCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const FmIcon(FmIcons.play, size: 15, color: C.ink),
          const SizedBox(width: 8),
          Text('叠加回放视频', style: fs(14, w: FontWeight.w700)),
          const Spacer(),
          Text('骨架 + 轨迹', style: caps(9.5, color: C.dim, ls: 1.4)),
        ]),
        const SizedBox(height: 6),
        Text('把这一组的骨架和杠铃轨迹直接烧进画面，生成后可以保存回手机。',
            style: fs(12, color: C.muted, h: 1.65)),
        const SizedBox(height: 12),
        if (_videoPath.isNotEmpty && c != null && c.value.isInitialized) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio == 0 ? 0.56 : c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _ghost(c.value.isPlaying ? '暂停' : '播放', () {
                if (c.value.isPlaying) {
                  c.pause();
                } else {
                  c.play();
                }
                setState(() {});
              }),
            ),
            const SizedBox(width: 10),
            Expanded(child: _ghost('保存视频', _saveVideo)),
          ]),
        ] else if (_genVideo) ...[
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _videoPct,
                  minHeight: 6,
                  backgroundColor: C.card2,
                  color: C.orange,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text('${(_videoPct * 100).round()}%', style: fs(12, color: C.muted)),
          ]),
        ] else ...[
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: _makeVideo,
              style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('生成叠加视频', style: fs(14, w: FontWeight.w800)),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _ghost(String label, VoidCallback onTap) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: C.ink,
          side: BorderSide(color: C.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Text(label, style: fs(14, w: FontWeight.w700)),
      ),
    );
  }

  Widget _metric(String title, String value, String hint) {
    return SizedBox(
      width: 250,
      child: FmCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: caps(9.5, color: C.dim, ls: 1.6)),
          const SizedBox(height: 6),
          Text(value, style: num(22, color: C.ink)),
          const SizedBox(height: 4),
          Text(hint, style: fs(10.5, color: C.muted)),
        ]),
      ),
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: fs(10.5, color: C.dim)),
    ]);
  }
}

class _MotionPainter extends CustomPainter {
  _MotionPainter(this.r, this.accent);
  final MotionResult r;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final pad = 14.0;
    final w = size.width - pad * 2, h = size.height - pad * 2;
    Offset map(double x, double y) => Offset(pad + x * w, pad + y * h);

    // 背景网格
    final grid = Paint()..color = C.line.withValues(alpha: 0.55)..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = pad + h * i / 4;
      canvas.drawLine(Offset(pad, y), Offset(pad + w, y), grid);
    }

    // 骨架
    final bone = Paint()..color = C.ink.withValues(alpha: 0.55)..strokeWidth = 1.6..strokeCap = StrokeCap.round;
    final sk = r.skeleton;
    Pt? at(int i) => i < sk.length && sk[i].v > 0.3 ? sk[i] : null;
    for (final e in const [
      [kLShoulder, kRShoulder], [kLShoulder, kLElbow], [kLElbow, kLWrist],
      [kRShoulder, kRElbow], [kRElbow, kRWrist],
      [kLShoulder, kLHip], [kRShoulder, kRHip], [kLHip, kRHip],
      [kLHip, kLKnee], [kLKnee, kLAnkle], [kRHip, kRKnee], [kRKnee, kRAnkle],
    ]) {
      final a = at(e[0]), b = at(e[1]);
      if (a == null || b == null) continue;
      canvas.drawLine(map(a.x, a.y), map(b.x, b.y), bone);
    }

    // 竖直参考线（起点）
    if (r.path.isNotEmpty) {
      final first = r.path.first;
      canvas.drawLine(
        map(first.x, 0.06),
        map(first.x, 0.96),
        Paint()..color = C.muted.withValues(alpha: 0.35)..strokeWidth = 1,
      );
    }

    // 轨迹
    if (r.path.length > 1) {
      final path = Path()..moveTo(map(r.path.first.x, r.path.first.y).dx, map(r.path.first.x, r.path.first.y).dy);
      for (final p in r.path.skip(1)) {
        final o = map(p.x, p.y);
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      final start = map(r.path.first.x, r.path.first.y);
      final end = map(r.path.last.x, r.path.last.y);
      canvas.drawCircle(start, 4, Paint()..color = C.muted);
      canvas.drawCircle(end, 4.5, Paint()..color = accent);
      canvas.drawCircle(end, 9, Paint()..color = accent.withValues(alpha: 0.25));
    }
  }

  @override
  bool shouldRepaint(_MotionPainter oldDelegate) => oldDelegate.r != r;
}
