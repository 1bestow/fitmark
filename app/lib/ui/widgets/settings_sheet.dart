import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components.dart';
import '../brand.dart' show FmTag, FmTagKind;
import '../theme.dart';
import '../../services/store.dart';
import '../../state.dart';
import '../../core/nutrition.dart';

/// 右侧抽屉式设置：宽屏约半屏、手机满宽减去边距，不整屏覆盖。
Future<void> showSettingsPanel(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '设置',
    barrierColor: C.scrim,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      final w = MediaQuery.sizeOf(dialogContext).width;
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
  late bool _female = app.female;
  late double _age = app.age > 0 ? app.age.toDouble() : 25;
  late double _ht = app.heightCm > 0 ? app.heightCm : 170;
  late double _bw = app.bodyweight > 0 ? app.bodyweight : 70;
  late double _gw = app.goalWeight > 0 ? app.goalWeight : _bw;
  late int _act = app.activity.clamp(0, activityPals.length - 1);
  late double _loss = app.lossRate;
  late bool _hadBw = app.bodyweight > 0;

  bool reminder = true;

  late final TextEditingController _ageC = TextEditingController(text: '${_age.round()}');
  late final TextEditingController _htC = TextEditingController(text: '${_ht.round()}');
  late final TextEditingController _bwC = TextEditingController(text: _bw.toStringAsFixed(1));
  late final TextEditingController _gwC = TextEditingController(text: _gw.toStringAsFixed(1));

  @override
  void dispose() {
    _ageC.dispose();
    _htC.dispose();
    _bwC.dispose();
    _gwC.dispose();
    super.dispose();
  }

  String _fmtKg(double v) => v.toStringAsFixed(1);

  void _apply() {
    final before = app.bodyweight;
    app.female = _female;
    app.age = _age.round();
    app.heightCm = _ht;
    app.goalWeight = _gw;
    app.activity = _act;
    app.lossRate = _loss;
    if (!_hadBw || (before - _bw).abs() > 0.001) {
      app.setWeight(_bw); // 不只在设置里改数，也进体重记录
    } else {
      app.bodyweight = _bw;
    }
    app.persist();
    final msg = '已保存 · 落盘：${Store.activePath ?? Store.mode}';
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.card,
        title: const Text('清空本机数据？'),
        content: const Text(
            '会删除所有饮食、训练、体重、心情、奖励和自建食物，回到全新安装的状态。此操作不能撤销。',
            style: TextStyle(height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.err, foregroundColor: C.onAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    app.resetAll();
    if (!mounted) return;
    setState(() {
      _female = false;
      _age = 25;
      _ht = 170;
      _bw = 70;
      _gw = 70;
      _act = 1;
      _loss = 0.5;
      _hadBw = false;
      _ageC.text = '${_age.round()}';
      _htC.text = '${_ht.round()}';
      _bwC.text = _fmtKg(_bw);
      _gwC.text = _fmtKg(_gw);
    });
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已清空，回到新用户状态')));
  }

  @override
  Widget build(BuildContext context) {
    final plan = computeTargetPlan(
      female: _female,
      weightKg: _bw,
      heightCm: _ht,
      age: _age.round(),
      activity: _act,
      speedKg: _loss,
      goalWeight: _gw,
    );
    return SafeArea(
      left: false,
      child: Column(
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 16, right: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: C.line)),
            ),
            child: Row(children: [
              Text('设置', style: fs(15, w: FontWeight.w700)),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, size: 20, color: C.muted),
              ),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              children: [
                Text('身体资料', style: fs(11.5, color: C.muted, ls: 1.2)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text('性别', style: fs(11, color: C.dim)),
                      const SizedBox(width: 10),
                      _chip('男', !_female, () => setState(() => _female = false)),
                      const SizedBox(width: 8),
                      _chip('女', _female, () => setState(() => _female = true)),
                    ]),
                    const SizedBox(height: 10),
                    if (!_hadBw) ...[
                      Text('还没填过体重：按实际填写即可；保存后会记一条体重。',
                          style: fs(10.5, color: C.dim, h: 1.4)),
                      const SizedBox(height: 8),
                    ],
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: _numField(
                          label: '年龄',
                          unit: '岁',
                          controller: _ageC,
                          onChanged: (v) => setState(() => _age = v.clamp(14, 85)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numField(
                          label: '身高',
                          unit: 'cm',
                          controller: _htC,
                          onChanged: (v) => setState(() => _ht = v.clamp(140, 210)),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: _numField(
                          label: '当前体重',
                          unit: 'kg',
                          controller: _bwC,
                          decimal: true,
                          onChanged: (v) {
                            final old = _bw;
                            setState(() {
                              _bw = v.clamp(40, 160);
                              if ((_gw - old).abs() < 0.001) {
                                _gw = _bw;
                                _gwC.text = _fmtKg(_gw);
                              }
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numField(
                          label: '目标体重',
                          unit: 'kg',
                          controller: _gwC,
                          decimal: true,
                          onChanged: (v) => setState(() => _gw = v.clamp(40, 120)),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 14),
                Text('活动水平', style: fs(11.5, color: C.muted, ls: 1.2)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (var i = 0; i < activityNames.length; i++)
                        _chip(activityNames[i], _act == i, () => setState(() => _act = i)),
                    ]),
                    const SizedBox(height: 8),
                    Text('${activityHints[_act]} · PAL ${activityPals[_act]}（不含训练消耗，训练在三线里单列）',
                        style: fs(10.5, color: C.dim, h: 1.4)),
                    const SizedBox(height: 12),
                    Text('每周减重速度', style: fs(11, color: C.dim)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final s in speedOptions)
                        _chip(s == 0 ? '维持' : '${s.toStringAsFixed(2)} kg/周', (_loss - s).abs() < 0.001,
                            () => setState(() => _loss = s)),
                    ]),
                    const SizedBox(height: 6),
                    Text('只有目标体重低于当前体重时才生效；不够安全下限会自动降档。',
                        style: fs(10.5, color: C.dim, h: 1.4)),
                  ]),
                ),
                const SizedBox(height: 14),
                Text('推算出的每日目标', style: fs(11.5, color: C.muted, ls: 1.2)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${plan.target}', style: num(32, w: FontWeight.w800)),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('kcal / 天', style: fs(11, color: C.dim)),
                      ),
                      const Spacer(),
                      FmTag(plan.adjusted ? '已按下限' : '公式推算',
                          kind: plan.adjusted ? FmTagKind.warn : FmTagKind.info),
                    ]),
                    const SizedBox(height: 6),
                    Text(plan.formula, style: fs(10.5, color: C.dim, h: 1.5)),
                    const SizedBox(height: 6),
                    Text(
                        '蛋白 ${plan.protein} g · 碳水 ${plan.carbs} g · 脂肪 ${plan.fat} g（BMI ${plan.bmi.toStringAsFixed(1)}）',
                        style: fs(11, color: C.muted, h: 1.4)),
                    const SizedBox(height: 6),
                    Text('口径：Mifflin-St Jeor BMR × 活动水平 − 减脂缺口；不低于 BMR，且女 ≥1200 / 男 ≥1500 kcal。',
                        style: fs(10, color: C.dim, h: 1.45)),
                  ]),
                ),
                const SizedBox(height: 14),
                Text('主题', style: fs(11.5, color: C.muted, ls: 1.2)),
                const SizedBox(height: 8),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final p in palettes.values) _themeChip(p),
                    ]),
                    const SizedBox(height: 8),
                    Text('切换即时生效并保存。白橙为默认主题。',
                        style: fs(11, color: C.dim, h: 1.5)),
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
                        activeThumbColor: C.accent,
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
                        style: fs(10.5, color: Platform.isWindows ? C.dim : (app.notifReady ? C.ok : C.dim))),
                  ]),
                ),
                const SizedBox(height: 14),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('数据', style: fs(12.5, w: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text('所有数据只存本机。想重新开始或测完归零，可以清空一次。',
                        style: fs(11, color: C.dim, h: 1.45)),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: C.err,
                          side: BorderSide(color: C.err.withValues(alpha: 0.5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                        ),
                        onPressed: _confirmReset,
                        child: Text('清空本机数据', style: fs(13, w: FontWeight.w600)),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                FmCard(
                  pad: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('关于', style: fs(12.5, w: FontWeight.w600)),
                    const SizedBox(height: 8),
                    for (final t in [
                      '刻练 FitMark · v0.13.0',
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
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: C.line)),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.accent,
                  foregroundColor: C.onAccent,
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
            color: on ? C.accent : C.card2,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: on ? C.accent : C.line),
          ),
          child: Text(label,
              style: fs(12,
                  w: FontWeight.w600,
                  color: on ? C.onAccent : C.ink)),
        ),
      );

  Widget _themeChip(AppPalette p) {
    final on = palette.id == p.id;
    return GestureDetector(
      onTap: () {
        app.setTheme(p.id);
        setState(() {});
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: on ? C.accent.withValues(alpha: 0.14) : C.card2,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: on ? C.accent : C.line, width: on ? 1.4 : 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: p.bg,
              shape: BoxShape.circle,
              border: Border.all(color: p.line),
            ),
            child: Center(
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(p.name,
              style: fs(12, w: FontWeight.w600, color: on ? C.accent : C.ink)),
        ]),
      ),
    );
  }

  Widget _numField({
    required String label,
    required String unit,
    required TextEditingController controller,
    required ValueChanged<double> onChanged,
    bool decimal = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: fs(11, color: C.dim)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.]' : r'[0-9]')),
          ],
          textAlign: TextAlign.right,
          style: fs(17, w: FontWeight.w700),
          cursorColor: C.accent,
          onChanged: (t) {
            final v = double.tryParse(t.trim());
            if (v != null) onChanged(v);
          },
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            filled: true,
            fillColor: C.card2,
            suffixText: unit,
            suffixStyle: fs(11, color: C.dim),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: C.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: C.accent, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}
