import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/reward.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';
import 'reward_image.dart';

class RewardPage extends StatelessWidget {
  const RewardPage({super.key, required this.st});

  final dynamic st; // AppState

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: st,
          builder: (context, _) {
            final RewardGoal? g = st.reward as RewardGoal?;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(context, g),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      if (g == null)
                        _empty(context)
                      else ...[
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: _FlipCard(state: st, goal: g),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _milestones(g),
                        const SizedBox(height: 18),
                        _history(st),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, RewardGoal? g) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: FmIcon(FmIcons.back, size: 20, color: C.ink),
            ),
          ),
          const SizedBox(width: 4),
          Text('奖励', style: fs(17, w: FontWeight.w700)),
          const Spacer(),
          if (g != null)
            TextButton(
              onPressed: () => _openEdit(context),
              child: Text('改一改', style: fs(13, color: C.orange)),
            ),
        ]),
      );

  Widget _empty(BuildContext context) => FmCard(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('还没有当期奖励', style: fs(19, w: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('设一个你最想做的事，把自律换成它。\n只能有一张，达成之后再设下一个。',
              style: fs(13, color: C.muted, h: 1.5)),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: C.orange,
                foregroundColor: C.onEmber,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(C.rBtn)),
              ),
              onPressed: () => _openEdit(context),
              child: Text('设一个奖励', style: fs(15, w: FontWeight.w700, color: C.onEmber)),
            ),
          ),
        ]),
      );

  void _openEdit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RewardEditPage(st: st)),
    );
  }

  Widget _milestones(RewardGoal g) {
    final ms = milestonesFor(g.tickets);
    final prog = st.rewardProgress;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('向目标前进', style: fs(15, w: FontWeight.w700)),
      const SizedBox(height: 12),
      Row(
        children: [
          for (var i = 0; i < ms.length; i++)
            Expanded(
              child: Column(children: [
                Container(
                  height: 2,
                  margin: EdgeInsets.only(right: i == ms.length - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: prog >= ms[i] ? C.orange : C.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ms[i] >= g.tickets ? '终点' : (i == 0 || i == 3 ? '宝箱' : '小奖'),
                  style: fs(11, color: prog >= ms[i] ? C.orange : C.dim),
                ),
                const SizedBox(height: 2),
                Text('${ms[i]} 天',
                    style: fs(11, color: C.dim, w: FontWeight.w600)),
              ]),
            ),
        ],
      ),
    ]);
  }

  Widget _history(dynamic st) {
    final List<dynamic> rows = [
      ...(st.life as List).map((e) => e),
      ...(st.redemptions as List).map((e) => e),
    ];
    rows.sort((a, b) => (b.at as DateTime).compareTo(a.at as DateTime));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('记录', style: fs(15, w: FontWeight.w700)),
      const SizedBox(height: 10),
      if (rows.isEmpty)
        Text('还没有记录。', style: fs(13, color: C.dim))
      else
        ...rows.take(8).map((e) {
          final LifeEntry? life = e is LifeEntry ? e : null;
          final isLife = life != null;
          final sub = life != null
              ? '生活 · ${life.note.isEmpty ? '值得记住' : life.note}'
              : '兑现';
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.title as String, style: fs(14, w: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(sub, style: fs(12, color: C.dim)),
                ]),
              ),
              Text('+${e.tickets} 票',
                  style: fs(13, color: isLife ? C.ok : C.orange, w: FontWeight.w700)),
            ]),
          );
        }),
    ]);
  }
}

/// 可翻转的收藏卡。
class _FlipCard extends StatefulWidget {
  const _FlipCard({required this.state, required this.goal});

  final dynamic state;
  final RewardGoal goal;

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard> with TickerProviderStateMixin {
  late final AnimationController _flip =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final AnimationController _shine =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));

  bool get back => _flip.value > 0.5;

  @override
  void initState() {
    super.initState();
    _shine.repeat();
  }

  @override
  void dispose() {
    _flip.dispose();
    _shine.dispose();
    super.dispose();
  }

  void _toggle() {
    if (back) {
      _flip.reverse();
    } else {
      _flip.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flip,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_flip.value);
        final angle = t * math.pi;
        final shownBack = t > 0.5;
        return LayoutBuilder(builder: (context, c) {
          final h = math.min(c.maxWidth * 1.16, 560.0);
          return GestureDetector(
            onTap: _toggle,
            child: SizedBox(
              height: h,
              child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: shownBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _back(),
                  )
                : _front(),
              ),
            ),
          );
        });
      },
    );
  }

  Widget _frame({required Widget child, required bool glossy}) => Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFF7A3D), Color(0xFF3A2E28), Color(0xFF8B92A0)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x33FF5A1F), blurRadius: 28, offset: Offset(0, 12)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1B2029), Color(0xFF12161C)],
                ),
              ),
              child: child,
            ),
            if (glossy)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _shine,
                    builder: (context, _) => CustomPaint(
                      painter: _ShinePainter(_shine.value),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );

  Widget _front() {
    final g = widget.goal;
    final remaining = widget.state.rewardRemaining;
    final prog = widget.state.rewardProgress / math.max(1, g.tickets);
    return _frame(
      glossy: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const FmMark(size: 20),
            const Spacer(),
            Text('连续 ${widget.state.streakDays} 天', style: fs(11, color: C.dim)),
          ]),
          const SizedBox(height: 14),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(fit: StackFit.expand, children: [
                if (g.imagePath.isNotEmpty && File(g.imagePath).existsSync())
                  Image.file(File(g.imagePath), fit: BoxFit.cover)
                else
                  Container(
                    color: C.card2,
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const FmIcon(FmIcons.camera, size: 26, color: C.dim),
                        const SizedBox(height: 8),
                        Text('放一张照片', style: fs(12, color: C.dim)),
                      ]),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 26, 14, 12),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x0012161C), Color(0xE612161C)],
                      ),
                    ),
                    child: Text(g.title, style: fs(20, w: FontWeight.w800)),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            ProgressRing(value: prog.clamp(0.0, 1.0), size: 54, stroke: 5),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(remaining == 0 ? '已经达成' : '距离你的目标还有',
                    style: fs(12, color: C.muted)),
                const SizedBox(height: 2),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$remaining', style: num(30, color: C.orange)),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text('天', style: fs(13, color: C.muted)),
                  ),
                ]),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${widget.state.rewardProgress} / ${g.tickets}',
                  style: fs(13, color: C.muted, w: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('¥${g.valueYuan}', style: fs(12, color: C.dim)),
            ]),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            const FmIcon(FmIcons.camera, size: 13, color: C.dim),
            const SizedBox(width: 6),
            Text('翻到背面 · 记一件好事', style: fs(12, color: C.dim)),
            const Spacer(),
            const FmIcon(FmIcons.chevronRight, size: 14, color: C.dim),
          ]),
        ]),
      ),
    );
  }

  Widget _back() {
    final g = widget.goal;
    final lives = (widget.state.life as List).cast<LifeEntry>();
    return _frame(
      glossy: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('值得记住的事', style: fs(16, w: FontWeight.w700)),
            const Spacer(),
            Text('+${widget.state.lifeTickets} 票', style: fs(12, color: C.ok)),
          ]),
          const SizedBox(height: 14),
          Expanded(
            child: lives.isEmpty
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const FmIcon(FmIcons.star, size: 24, color: C.dim),
                      const SizedBox(height: 10),
                      Text('还没有，等一件值得的', style: fs(12, color: C.dim)),
                    ]),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in lives.reversed.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(children: [
                            Expanded(
                              child: Text(e.title, style: fs(14, w: FontWeight.w600)),
                            ),
                            Text('+${e.tickets} 票',
                                style: fs(13, color: C.ok, w: FontWeight.w700)),
                          ]),
                        ),
                    ],
                  ),
          ),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: C.line),
                foregroundColor: C.ink,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(C.rBtn)),
              ),
              onPressed: () => _addLife(context, g),
              child: Text('记一笔', style: fs(14, w: FontWeight.w600, color: C.ink)),
            ),
          ),
        ]),
      ),
    );
  }

  void _addLife(BuildContext context, RewardGoal g) {
    final title = TextEditingController();
    final note = TextEditingController();
    var byAmount = true;
    final amount = TextEditingController();
    var level = 1;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text('记一件好事', style: fs(16, w: FontWeight.w700)),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const FmIcon(FmIcons.close, size: 18, color: C.muted),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
              controller: title,
              decoration: InputDecoration(
                labelText: '什么事',
                hintText: '例如：领导嘉奖',
                filled: true,
                fillColor: C.card2,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              decoration: InputDecoration(
                labelText: '一句说明（可空）',
                filled: true,
                fillColor: C.card2,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              FmChip('按金额', on: byAmount, onTap: () => setSheet(() => byAmount = true)),
              const SizedBox(width: 8),
              FmChip('按档位', on: !byAmount, onTap: () => setSheet(() => byAmount = false)),
            ]),
            const SizedBox(height: 10),
            if (byAmount)
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '金额（元）',
                  helperText: '按可支配收入折算成票，一笔最多记到剩余前 1 票',
                  filled: true,
                  fillColor: C.card2,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                ),
              )
            else
              Row(children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FmChip(
                      ['小事 3', '值得记 8', '难得 20'][i],
                      on: level == i,
                      onTap: () => setSheet(() => level = i),
                    ),
                  ),
              ]),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.orange,
                  foregroundColor: C.onEmber,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(C.rBtn)),
                ),
                onPressed: () {
                  final t = title.text.trim();
                  if (t.isEmpty) return;
                  final amt = int.tryParse(amount.text.trim()) ?? 0;
                  final n = widget.state.addLife(
                    title: t,
                    note: note.text.trim(),
                    wanted: lifeTicketsForLevel(level),
                    amount: amt,
                    byAmount: byAmount,
                  ) as int;
                  Navigator.pop(context);
                  if (n == 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('这一笔记不进去：至少留 1 票给自律')),
                    );
                  }
                },
                child: Text('记下', style: fs(15, w: FontWeight.w700, color: C.onEmber)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ShinePainter extends CustomPainter {
  _ShinePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final x = (-0.6 + t * 1.8) * size.width;
    final w = size.width * 0.42;
    final rect = Rect.fromLTWH(x, -size.height, w, size.height * 3);
    final grad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: const [Color(0x00FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
    ).createShader(rect);
    canvas.drawRect(Offset.zero & size, Paint()..shader = grad);
  }

  @override
  bool shouldRepaint(_ShinePainter old) => old.t != t;
}

/// 添加 / 修改奖励。
class RewardEditPage extends StatefulWidget {
  const RewardEditPage({super.key, required this.st});

  final dynamic st;

  @override
  State<RewardEditPage> createState() => _RewardEditPageState();
}

class _RewardEditPageState extends State<RewardEditPage> {
  late final TextEditingController _title =
      TextEditingController(text: (widget.st.reward as RewardGoal?)?.title ?? '');
  late final TextEditingController _value = TextEditingController(
      text: ((widget.st.reward as RewardGoal?)?.valueYuan ?? 300).toString());
  late final TextEditingController _income =
      TextEditingController(text: (widget.st.income as int).toString());
  late final TextEditingController _tickets = TextEditingController(
      text: ((widget.st.reward as RewardGoal?)?.tickets ?? 0).toString());
  String _imagePath = '';
  bool _touchedTickets = false;

  int get _incomeValue => int.tryParse(_income.text.trim()) ?? 5000;
  int get _valueValue => int.tryParse(_value.text.trim()) ?? 0;

  int get _suggested => suggestedTickets(_valueValue, _incomeValue);

  @override
  void initState() {
    super.initState();
    _imagePath = (widget.st.reward as RewardGoal?)?.imagePath ?? '';
    if (_tickets.text == '0' || _tickets.text.isEmpty) {
      _tickets.text = _suggested.toString();
    }
    _value.addListener(() {
      if (!_touchedTickets) {
        setState(() => _tickets.text = _suggested.toString());
      }
    });
    _income.addListener(() {
      if (!_touchedTickets) {
        setState(() => _tickets.text = _suggested.toString());
      }
    });
  }

  Future<void> _pick() async {
    final path = await pickRewardImage();
    if (path == null) return;
    setState(() => _imagePath = path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: FmIcon(FmIcons.back, size: 20, color: C.ink),
                ),
              ),
              const SizedBox(width: 4),
              Text('奖励设置', style: fs(17, w: FontWeight.w700)),
              const Spacer(),
              if (widget.st.reward != null)
                TextButton(
                  onPressed: () {
                    widget.st.removeReward();
                    Navigator.pop(context);
                  },
                  child: Text('删掉', style: fs(13, color: C.dim)),
                ),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                GestureDetector(
                  onTap: _pick,
                  child: SizedBox(
                    height: 190,
                    child: Container(
                      decoration: BoxDecoration(
                        color: C.card2,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: C.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _imagePath.isNotEmpty && File(_imagePath).existsSync()
                          ? Stack(fit: StackFit.expand, children: [
                              Image.file(File(_imagePath), fit: BoxFit.cover),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xCC0B0D10),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text('换一张', style: fs(12, color: C.ink)),
                                ),
                              ),
                            ])
                          : Center(
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                const FmIcon(FmIcons.camera, size: 26, color: C.dim),
                                const SizedBox(height: 8),
                                Text('选一张照片', style: fs(13, color: C.muted)),
                              ]),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _title,
                  decoration: _dec('奖品', '例如：去吃一顿火锅'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _value,
                  keyboardType: TextInputType.number,
                  decoration: _dec('价值（元）', '你愿意为这件事花多少钱'),
                ),
                const SizedBox(height: 14),
                Text('可支配月收入', style: fs(13, color: C.muted)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final v in [3000, 5000, 8000, 12000])
                    FmChip('$v', on: _incomeValue == v, onTap: () {
                      _income.text = '$v';
                      setState(() {});
                    }),
                  SizedBox(
                    width: 96,
                    child: TextField(
                      controller: _income,
                      keyboardType: TextInputType.number,
                      decoration: _dec('自定义', ''),
                      style: fs(13),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Row(children: [
                  Text('建议 $_suggested 票', style: fs(13, color: C.muted)),
                  const Spacer(),
                  Text('按 ¥$_incomeValue / 月', style: fs(12, color: C.dim)),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(
                    child: Slider(
                      value: (int.tryParse(_tickets.text) ?? _suggested)
                          .clamp(3, 120)
                          .toDouble(),
                      min: 3,
                      max: 120,
                      divisions: 117,
                      activeColor: C.orange,
                      inactiveColor: C.line,
                      label: '${int.tryParse(_tickets.text) ?? _suggested} 天',
                      onChanged: (v) {
                        _touchedTickets = true;
                        setState(() => _tickets.text = v.round().toString());
                      },
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text('${int.tryParse(_tickets.text) ?? 0} 天',
                        textAlign: TextAlign.right,
                        style: fs(14, w: FontWeight.w700)),
                  ),
                ]),
                Text('票 = 天，一天最多一票。偏离建议太多也可以在下面直接改。',
                    style: fs(11, color: C.dim, h: 1.5)),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: C.orange,
                      foregroundColor: C.onEmber,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(C.rBtn)),
                    ),
                    onPressed: _save,
                    child: Text('保存',
                        style: fs(15, w: FontWeight.w700, color: C.onEmber)),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  InputDecoration _dec(String label, String hint) => InputDecoration(
        labelText: label,
        hintText: hint.isEmpty ? null : hint,
        hintStyle: fs(12, color: C.dim),
        filled: true,
        fillColor: C.card2,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      );

  void _save() {
    final t = _title.text.trim();
    if (t.isEmpty) return;
    final n = (int.tryParse(_tickets.text.trim()) ?? _suggested).clamp(3, 120);
    final old = widget.st.reward as RewardGoal?;
    widget.st.income = _incomeValue;
    widget.st.setReward(RewardGoal(
      title: t,
      imagePath: _imagePath,
      valueYuan: _valueValue,
      tickets: n,
      createdAt: old?.createdAt ?? DateTime.now(),
      doneAt: old?.doneAt,
    ));
    Navigator.pop(context);
  }
}

/// 选图并拷到应用目录（长边压到 1080 由系统解码负责）。
Future<String?> pickRewardImage() async {
  return RewardImage.pick();
}
