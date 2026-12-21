import 'dart:io';

import 'package:flutter/material.dart';
import '../state.dart';
import 'ambient.dart';
import 'brand.dart';
import 'icons.dart';
import 'theme.dart';
import 'widgets/calendar_sheet.dart';
import 'widgets/settings_sheet.dart';
import 'pages/reward_page.dart';
import 'pages/today_page.dart';
import 'pages/plan_page.dart';
import 'pages/diet_page.dart';
import 'pages/mood_page.dart';
import 'pages/recover_page.dart';
import 'pages/train_page.dart';

const _labels = ['今日', '计划', '饮食', '心情', '恢复'];
const _icons = [
  FmIcons.home,
  FmIcons.plan,
  FmIcons.meal,
  FmIcons.mood,
  FmIcons.heart,
];
const _wk = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) app.syncRest();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final tab = app.tab;
        final wide = MediaQuery.of(context).size.width >= 720;
        final page = switch (tab) {
          // 传 variant 让 const 页在「换一个」后真正重建
          // 每帧新建实例：const 页在状态变化时会被 Flutter 判定为同一个 widget 而跳过 rebuild
          0 => TodayPage(variant: app.variant),
          1 => PlanPage(),
          2 => DietPage(),
          3 => MoodPage(),
          _ => RecoverPage(),
        };
        final body = Column(children: [
          _topBar(wide),
          if (app.restRunning) _restBar(),
          Expanded(
            child: AnimatedSwitcher(
              duration: M.dEnter,
              switchInCurve: M.ease,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0.02, 0), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: KeyedSubtree(key: ValueKey(tab), child: page),
                ),
              ),
            ),
          ),
        ]);
        return Scaffold(
          backgroundColor: C.bg,
          body: SafeArea(
            child: AmbientBackdrop(
              child: Stack(children: [
              wide
                  ? Row(children: [
                      _sidebar(),
                      const VerticalDivider(width: 1, color: C.line),
                      Expanded(child: body),
                    ])
                  : Column(children: [
                      Expanded(child: body),
                      _tabBar(),
                    ]),
              if (app.sessionActive)
                Positioned(left: 12, right: 12, bottom: wide ? 12 : 74, child: _trainPill()),
              ]),
            ),
          ),
        );
      },
    );
  }

  // ---------- 顶部 ----------
  Widget _topBar(bool wide) {
    final d = app.selected;
    final pill = GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: C.cardTop.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(C.rChip),
          border: Border.all(color: C.cardEdge),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${d.month} 月 ${d.day} 日 ${_wk[d.weekday - 1]}',
              style: fs(12.5, color: C.ink, w: FontWeight.w600, ls: 0.2)),
          const SizedBox(width: 5),
          const FmIcon(FmIcons.chevronDown, size: 14, color: C.dim),
        ]),
      ),
    );
    return Container(
      height: 56,
      padding: EdgeInsets.fromLTRB(wide ? 22 : 16, 0, wide ? 14 : 8, 0),
      child: Row(children: [
        if (!wide) ...[
          const GlowMark(size: 21),
          const SizedBox(width: 4),
        ],
        if (app.tab != 0) ...[
          Text(_labels[app.tab], style: fs(wide ? 20 : 18, w: FontWeight.w800, h: 1, ls: 0.5)),
          const SizedBox(width: 12),
        ],
        pill,
        const Spacer(),
        _ticketBadge(context),
        const SizedBox(width: 2),
        const Padding(
          padding: EdgeInsets.only(right: 4),
          child: StatusDot(color: C.ok, size: 5),
        ),
        IconButton(
          onPressed: () => showSettingsPanel(context),
          icon: const FmIcon(FmIcons.settings, size: 20, color: C.muted),
          tooltip: '设置',
        ),
      ]),
    );
  }

  /// 火花：数字是票，亮度是今天有没有入账；点进去是奖励页。
  Widget _ticketBadge(BuildContext context) {
    final earned = app.reward != null ? app.earnedTickets + app.lifeTickets : 0;
    final on = app.todayEarned;
    final color = on ? C.orange : C.dim;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RewardPage(st: app)),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? C.orange.withValues(alpha: 0.16) : const Color(0x0AFFFFFF),
          borderRadius: BorderRadius.circular(C.rChip),
          border: Border.all(
            color: on ? C.orange.withValues(alpha: 0.55) : C.line,
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FmIcon(FmIcons.fire, size: 14, color: color),
          const SizedBox(width: 5),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 260),
            style: num(13, color: color, w: FontWeight.w800),
            child: Text('$earned'),
          ),
        ]),
      ),
    );
  }

  Widget _restBar() => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.orange.withValues(alpha: 0.35)),
        ),
        child: Row(children: [
          const PulseDot(size: 7),
          const SizedBox(width: 4),
          Text('组间休息', style: fs(12.5, color: C.muted, w: FontWeight.w600, ls: 1)),
          const Spacer(),
          if (app.overlayDenied && Platform.isAndroid) ...[
            GestureDetector(
              onTap: () => app.notif.requestOverlay(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: C.orange.withValues(alpha: 0.5)),
                ),
                child: Text('开悬浮窗', style: fs(11, color: C.orange, w: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text('${app.restLeft}s', style: num(22, color: C.orange)),
          const SizedBox(width: 10),
          TextButton(
            onPressed: app.stopRest,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 30),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: Text('跳过', style: fs(12.5, color: C.orange, w: FontWeight.w600)),
          ),
        ]),
      );

  Widget _trainPill() {
    final sec = app.sessionElapsed.inSeconds;
    final t = '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrainPage())),
      child: FmCard(
        accent: true,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(children: [
          const PulseDot(size: 7),
          const SizedBox(width: 4),
          Text('训练进行中 · ${app.sessionDoneSets}/${app.sessionTotal} 组',
              style: fs(12.5, w: FontWeight.w600)),
          const SizedBox(width: 10),
          Text(t, style: num(13, color: C.muted)),
          const Spacer(),
          Text('返回训练', style: fs(12, color: C.orange, w: FontWeight.w700)),
          const FmIcon(FmIcons.back, size: 14, color: C.orange),
        ]),
      ),
    );
  }

  // ---------- 侧栏 / 底栏 ----------
  Widget _sidebar() => Container(
        width: 88,
        color: C.bg,
        child: Column(children: [
          const SizedBox(height: 14),
          const GlowMark(size: 29),
          const SizedBox(height: 10),
          for (var i = 0; i < _labels.length; i++) _navItem(i, vertical: true),
          const Spacer(),
          IconButton(
            onPressed: () => showSettingsPanel(context),
            icon: const FmIcon(FmIcons.settings, size: 20, color: C.dim),
          ),
          const SizedBox(height: 10),
        ]),
      );

  Widget _tabBar() => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: C.cardTop.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(C.rBar),
          border: Border.all(color: C.cardEdge),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.38), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Row(
          children: [for (var i = 0; i < _labels.length; i++) Expanded(child: _navItem(i))],
        ),
      );

  Widget _navItem(int i, {bool vertical = false}) {
    final on = app.tab == i;
    final color = on ? C.orange : C.muted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => app.goTab(i),
      child: AnimatedContainer(
        duration: M.dMicro,
        curve: M.ease,
        margin: vertical ? const EdgeInsets.symmetric(vertical: 3, horizontal: 10) : EdgeInsets.zero,
        padding: vertical ? const EdgeInsets.symmetric(vertical: 11) : const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: on ? C.orange.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(vertical ? 14 : 12),
          boxShadow: on
              ? [BoxShadow(color: C.orange.withValues(alpha: 0.10), blurRadius: 16)]
              : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          FmIcon(_icons[i], size: vertical ? 21 : 20, color: color),
          const SizedBox(height: 4),
          Text(_labels[i],
              style: fs(10, color: color, w: on ? FontWeight.w700 : FontWeight.w500, ls: 0.2)),
        ]),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showCalendarSheet(context);
    if (picked != null) app.setDate(picked);
  }
}
