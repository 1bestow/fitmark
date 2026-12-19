import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../state.dart';
import '../../core/profile.dart' as pf;
import '../../core/plan.dart' as pe;
import '../theme.dart';
import '../brand.dart';
import '../icons.dart';

/// 训练体系：训练卡（Training Profile）的导入、切换、融合、自定义与规则查看。
class ProfilesPage extends StatelessWidget {
  const ProfilesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: AnimatedBuilder(
              animation: app,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, size: 20, color: C.muted),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    const SizedBox(width: 4),
                    Text('训练体系', style: fs(17, w: FontWeight.w700)),
                    const Spacer(),
                    const FmTag('当前使用', kind: FmTagKind.ok),
                  ]),
                  const SizedBox(height: 14),
                  _activeCard(context),
                  const SizedBox(height: 20),
                  Text('其他训练体系', style: fs(12, w: FontWeight.w700, color: C.muted)),
                  const SizedBox(height: 8),
                  ..._others(context),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(child: _actionBtn(Icons.upload, '导入训练卡', () => _importDialog(context))),
                    const SizedBox(width: 10),
                    Expanded(child: _actionBtn(Icons.share, '导出训练卡', () => _exportDialog(context))),
                  ]),
                  const SizedBox(height: 10),
                  Text('训练卡只决定「怎么练」（目标、部位轮换与规则），恢复、历史重量和可用时间决定今天具体怎么排。',
                      style: fs(10.5, color: C.dim, h: 1.6)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _activeBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: C.orange),
          const SizedBox(width: 5),
          Text(label, style: fs(12, color: C.orange, w: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.line),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: C.orange),
          const SizedBox(width: 6),
          Text(label, style: fs(13, w: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _activeCard(BuildContext context) {
    final c = app.activeCard;
    return FmCard(
      accent: true,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('ACTIVE PROFILE', style: caps(9.5, color: C.orange, ls: 1.6)),
          const Spacer(),
          Text('v${c.version}', style: fs(10, color: C.dim)),
        ]),
        const SizedBox(height: 6),
        Text(c.name, style: fs(24, w: FontWeight.w800, h: 1.1)),
        const SizedBox(height: 6),
        Text(c.description, style: fs(12, color: C.muted, h: 1.6)),
        const SizedBox(height: 14),
        Row(children: [
          _stat('训练频率', c.freqText),
          _stat('训练重点', pe.goalLabel[c.goal] ?? ''),
          _stat('进阶方式', c.progression.isEmpty ? '—' : c.progression),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _activeBtn(Icons.edit, '编辑训练卡', () => _editSheet(context, c)),
          const Spacer(),
          _activeBtn(Icons.info_outline, '查看规则', () => _rulesSheet(context, c)),
        ]),
      ]),
    );
  }

  Widget _stat(String label, String value) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: fs(10.5, color: C.dim)),
        const SizedBox(height: 3),
        Text(value, style: fs(13.5, w: FontWeight.w700)),
      ]),
    );
  }

  List<Widget> _others(BuildContext context) {
    final others = app.cards.where((c) => c.id != app.activeCardId).toList();
    if (others.isEmpty) {
      return [Text('还没有其他训练卡，可以导入或编辑一张。', style: fs(11, color: C.dim))];
    }
    return [
      for (final c in others)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FmCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            onTap: () => _cardSheet(context, c),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.name, style: fs(14.5, w: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(c.description.isEmpty ? c.rotationText : c.description,
                      style: fs(11, color: C.dim), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              const SizedBox(width: 8),
              FmTag(_sourceLabel(c), kind: c.isBuiltin ? FmTagKind.info : FmTagKind.accent),
            ]),
          ),
        ),
    ];
  }

  String _sourceLabel(pf.TrainingCard c) => switch (c.source) {
        'builtin' => '内置',
        'custom' => '自定义',
        'merged' => '融合',
        _ => '已导入',
      };

  void _cardSheet(BuildContext context, pf.TrainingCard c) {
    showModalBottomSheet(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.name, style: fs(17, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${c.freqText} · 重点 ${pe.goalLabel[c.goal]} · 轮换 ${c.rotationText}',
                style: fs(12, color: C.muted)),
            const SizedBox(height: 14),
            _sheetBtn('设为当前使用', FmIcons.check, () {
              app.setActiveCard(c.id);
              Navigator.pop(context);
            }),
            _sheetBtn('与当前训练卡融合', FmIcons.sparkle, () {
              app.mergeWithActive(c.id);
              Navigator.pop(context);
            }),
            _sheetBtn(c.description.isEmpty ? '查看规则' : '查看规则', FmIcons.info, () {
              Navigator.pop(context);
              _rulesSheet(context, c);
            }),
            if (!c.isBuiltin)
              _sheetBtn('删除', FmIcons.trash, () {
                app.deleteCard(c.id);
                Navigator.pop(context);
              }, danger: true),
          ]),
        ),
      ),
    );
  }

  Widget _sheetBtn(String label, String icon, VoidCallback onTap, {bool danger = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(children: [
          FmIcon(icon, size: 17, color: danger ? C.rose : C.orange),
          const SizedBox(width: 10),
          Text(label, style: fs(14, color: danger ? C.rose : C.ink, w: FontWeight.w600)),
        ]),
      ),
    );
  }

  void _rulesSheet(BuildContext context, pf.TrainingCard c) {
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 64, child: Text(k, style: fs(11, color: C.dim))),
            Expanded(child: Text(v, style: fs(12, color: C.ink, h: 1.6))),
          ]),
        );
    showModalBottomSheet(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${c.name} · 规则', style: fs(16, w: FontWeight.w700)),
            const SizedBox(height: 10),
            row('训练哲学', c.priorities.isEmpty ? '—' : c.priorities.join('、')),
            row('训练频率', c.freqText),
            row('部位轮换', c.rotationText),
            row('进阶方式', c.progression.isEmpty ? '—' : c.progression),
            row('恢复规则', c.recovery.isEmpty ? '—' : c.recovery.join('；')),
            row('限制规则', c.restrictions.isEmpty ? '—' : c.restrictions.join('；')),
            row('来源', '${c.author.isEmpty ? '未署名' : c.author} · ${_sourceLabel(c)} · v${c.version}'),
          ]),
        ),
      ),
    );
  }

  void _editSheet(BuildContext context, pf.TrainingCard base) {
    final nameCtl = TextEditingController(text: base.name);
    var goal = base.goal;
    var fMin = base.freqMin, fMax = base.freqMax;
    var rot = [...base.rotation];
    final goals = const [pe.Goal.strength, pe.Goal.power, pe.Goal.hypertrophy, pe.Goal.functional];
    final muscles = const [pe.Muscle.full, pe.Muscle.chest, pe.Muscle.back, pe.Muscle.legs, pe.Muscle.shoulders, pe.Muscle.arms];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        return Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('编辑训练卡（保存为新卡）', style: fs(16, w: FontWeight.w700)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtl,
                style: fs(14, color: C.ink),
                decoration: InputDecoration(
                  labelText: '卡片名称',
                  labelStyle: fs(11, color: C.dim),
                  filled: true,
                  fillColor: C.card2,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              Text('训练重点', style: fs(11, color: C.dim)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final g in goals)
                  _chip(pe.goalLabel[g] ?? g.name, goal == g, () => setS(() => goal = g)),
              ]),
              const SizedBox(height: 14),
              Text('训练频率（天/周）', style: fs(11, color: C.dim)),
              const SizedBox(height: 6),
              Row(children: [
                _chip('−', false, () => setS(() { if (fMin > 1) fMin--; if (fMax < fMin) fMax = fMin; })),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('$fMin–$fMax 天/周', style: fs(13, w: FontWeight.w600))),
                _chip('+', false, () => setS(() { if (fMax < 7) fMax++; })),
              ]),
              const SizedBox(height: 14),
              Text('部位轮换（选全身则单练全身；否则按部位轮换）', style: fs(11, color: C.dim)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in muscles)
                  _chip(pe.muscleLabel[m] ?? m.name, rot.contains(m), () {
                    setS(() {
                      if (m == pe.Muscle.full) {
                        rot = rot.contains(pe.Muscle.full) ? [] : [pe.Muscle.full];
                      } else {
                        rot.remove(pe.Muscle.full);
                        if (rot.contains(m)) {
                          rot.remove(m);
                        } else {
                          rot.add(m);
                        }
                      }
                    });
                  }),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: C.orange,
                    foregroundColor: C.onEmber,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (nameCtl.text.trim().isEmpty || rot.isEmpty) return;
                    app.saveCustomCard(
                      baseId: base.id,
                      name: nameCtl.text.trim(),
                      goal: goal,
                      freqMin: fMin,
                      freqMax: fMax,
                      rotation: rot,
                    );
                    Navigator.pop(ctx);
                  },
                  child: Text('保存为新卡并使用', style: fs(14, w: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? C.orange.withValues(alpha: 0.16) : C.card2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? C.orange : C.line),
        ),
        child: Text(label, style: fs(12.5, color: on ? C.orange : C.muted, w: FontWeight.w600)),
      ),
    );
  }

  void _importDialog(BuildContext context) {
    final ctl = TextEditingController();
    String? err;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(builder: (ctx, setS) {
        return Dialog(
          backgroundColor: C.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('导入训练卡', style: fs(16, w: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('粘贴训练卡 JSON。导入前会做 Schema 校验，未知字段会被拒绝。', style: fs(11, color: C.dim, h: 1.6)),
                const SizedBox(height: 10),
                TextField(
                  controller: ctl,
                  maxLines: 9,
                  style: fs(11.5, color: C.ink, h: 1.5),
                  decoration: InputDecoration(
                    hintText: '{ "id": "...", "name": "...", "goal": "...", "rotation": [...] }',
                    hintStyle: fs(11, color: C.dim),
                    filled: true,
                    fillColor: C.card2,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(err!, style: fs(11.5, color: C.rose, h: 1.5)),
                ],
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text('取消', style: fs(13, color: C.muted))),
                  const SizedBox(width: 6),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: C.orange,
                      foregroundColor: C.onEmber,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      final e = app.importCard(ctl.text);
                      if (e == null) {
                        Navigator.pop(ctx);
                      } else {
                        setS(() => err = e);
                      }
                    },
                    child: Text('导入', style: fs(13, w: FontWeight.w700)),
                  ),
                ]),
              ]),
            ),
          ),
        );
      }),
    );
  }

  void _exportDialog(BuildContext context) {
    final text = app.activeCard.toPretty();
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: C.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('导出当前训练卡', style: fs(16, w: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(app.activeCard.name, style: fs(12, color: C.muted)),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: SingleChildScrollView(
                  child: SelectableText(text, style: fs(11, color: C.ink, h: 1.5)),
                ),
              ),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text('关闭', style: fs(13, color: C.muted))),
                const SizedBox(width: 6),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: C.orange,
                    foregroundColor: C.onEmber,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('已复制到剪贴板', style: fs(12, color: C.ink))),
                    );
                  },
                  child: Text('复制 JSON', style: fs(13, w: FontWeight.w700)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}


/// 计划页/记录页顶部的一行训练体系入口。
class TrainingCardEntry extends StatelessWidget {
  const TrainingCardEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = app.activeCard;
        return InkWell(
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfilesPage())),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: C.card,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: C.line),
            ),
            child: Row(children: [
              Text('训练体系', style: fs(10.5, color: C.dim)),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${c.name} · ${c.freqText} · 轮换 ${c.rotationText}',
                    style: fs(12, color: C.ink, w: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              const FmIcon(FmIcons.chevronRight, size: 14, color: C.dim),
            ]),
          ),
        );
      },
    );
  }
}
