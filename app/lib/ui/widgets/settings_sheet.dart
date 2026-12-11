import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import '../components.dart';
import '../theme.dart';
import '../../services/store.dart';
import '../../state.dart';
import 'ruler_field.dart';

/// 右侧抽屉式设置：宽屏约半屏、手机满宽减去边距，不整屏覆盖。
Future<void> showSettingsPanel(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '设置',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) {
      final w = MediaQuery.of(context).size.width;
      final panelW = w >= 900
          ? (w * 0.46).clamp(360.0, 560.0)
          : (w - 24).clamp(300.0, 560.0);
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: C.bg,
          child: SizedBox(
            width: panelW,
            height: double.infinity,
            child: const SettingsPanel(),
          ),
        ),
      );
    },
    transitionBuilder: (_, anim, _, child) {
      final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(t),
        child: child,
      );
    },
  );
}

class SettingsPanel extends StatefulWidget {
  const SettingsPanel({super.key});
  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  late double _tk = app.targetKcal;
  late double _bw = app.bodyweight;
  late double _gw = app.goalWeight;
  bool reminder = true;

  void _apply() {
    if (_tk > 800) app.targetKcal = _tk;
    if (_bw > 20) app.bodyweight = _bw;
    if (_gw > 20) app.goalWeight = _gw;
    app.persist();
    final msg = '已保存 · 落盘：${Store.activePath ?? Store.mode}';
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      left: false,
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 16, right: 6),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: C.line)),
            ),
            child: Row(children: [
              Text('设置', style: fs(15, w: FontWeight.w700)),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, size: 20, color: C.muted),
              ),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              children: [
                Text('每日目标', style: fs(11.5, color: C.muted, ls: 1.2)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(children: [
                    RulerField(
                      label: '目标热量',
                      value: _tk,
                      min: 1000,
                      max: 4000,
                      step: 10,
                      unit: 'kcal',
                      decimals: 0,
                      onChanged: (v) => setState(() => _tk = v),
                    ),
                    const SizedBox(height: 12),
                    RulerField(
                      label: '当前体重',
                      value: _bw,
                      min: 40,
                      max: 160,
                      step: 0.1,
                      unit: 'kg',
                      decimals: 1,
                      onChanged: (v) => setState(() => _bw = v),
                    ),
                    const SizedBox(height: 12),
                    RulerField(
                      label: '目标体重',
                      value: _gw,
                      min: 40,
                      max: 120,
                      step: 0.5,
                      unit: 'kg',
                      decimals: 1,
                      onChanged: (v) => setState(() => _gw = v),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                Text('界面样式', style: fs(11.5, color: C.muted, ls: 1.2)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      _chip('卡片', !app.compactHome, () => setState(() => app.setCompactHome(false))),
                      const SizedBox(width: 8),
                      _chip('极简三线', app.compactHome, () => setState(() => app.setCompactHome(true))),
                    ]),
                    const SizedBox(height: 8),
                    Text('卡片：大块分区；极简三线：细分隔线 + 大数字。切换即时生效。',
                        style: fs(11, color: C.dim, h: 1.5)),
                  ]),
                ),
                const SizedBox(height: 14),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text('本地提醒', style: fs(12.5, w: FontWeight.w600)),
                      const Spacer(),
                      Switch(
                        value: reminder,
                        activeThumbColor: C.ember,
                        onChanged: (v) async {
                          setState(() => reminder = v);
                          if (v) {
                            await app.notif.scheduleDaily(21, 0, '今天的三线还没收口');
                          }
                        },
                      ),
                    ]),
                    Text('每日 21:00 提醒；组间休息结束单独通知。本机调度，不需要网络。',
                        style: fs(11, color: C.dim, h: 1.5)),
                    const SizedBox(height: 6),
                    Text(
                        Platform.isWindows
                            ? 'Windows 端：系统通知在手机生效，桌面仅保留开关'
                            : (app.notifReady ? '通知已就绪' : '通知未就绪（首次启动会请求权限）'),
                        style: fs(10.5, color: Platform.isWindows ? C.dim : (app.notifReady ? C.jade : C.dim))),
                  ]),
                ),
                const SizedBox(height: 14),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('关于', style: fs(12.5, w: FontWeight.w600)),
                    const SizedBox(height: 8),
                    for (final t in [
                      '刻练 FitMark · v0.3.0 · 定稿版',
                      '计划引擎、三线口径、恢复规则为离线纯函数',
                      '动线分析在 fitmark-motion（导入视频）',
                      '数据只存在本机；开源 MIT',
                      '存储：${Store.mode}${Store.lastError == null ? '' : ' · 最近错误 ${Store.lastError}'}',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('· $t', style: fs(10.5, color: C.dim, h: 1.4)),
                      ),
                  ]),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: C.line)),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.ember,
                  foregroundColor: const Color(0xFF1A0F07),
                ),
                onPressed: _apply,
                child: Text('保存', style: fs(14, w: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: on ? C.ember : C.card2,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? C.ember : C.line),
          ),
          child: Text(label,
              style: fs(12,
                  w: FontWeight.w600,
                  color: on ? const Color(0xFF1A0F07) : C.ink)),
        ),
      );
}
