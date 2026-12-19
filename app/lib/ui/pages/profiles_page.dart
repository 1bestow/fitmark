// 训练体系（训练角色卡）：卡面、角色卡内容、档案、切换/导入/导出/衍生/融合/版本回退。
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/plan.dart' as pe;
import '../../core/profile.dart';
import '../../state.dart';
import '../brand.dart';
import '../icons.dart';
import '../theme.dart';

/// 计划页 / 记录页顶部的「训练体系」入口行。
class TrainingCardEntry extends StatelessWidget {
  const TrainingCardEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final c = app.activeCard;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FmCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ProfilesPage()),
            ),
            child: Row(children: [
              const FmIcon(FmIcons.rank, size: 18, color: C.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '训练体系  ${c.name} · ${c.freqText} · 轮换 ${c.rotationText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: fs(12.5, w: FontWeight.w600),
                ),
              ),
              const FmIcon(FmIcons.chevronRight, size: 16, color: C.dim),
            ]),
          ),
        );
      },
    );
  }
}

class ProfilesPage extends StatefulWidget {
  const ProfilesPage({super.key});

  @override
  State<ProfilesPage> createState() => _ProfilesPageState();
}

class _ProfilesPageState extends State<ProfilesPage> {
  String? _msg;

  void _show(String text) {
    if (!mounted) return;
    setState(() => _msg = text);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text, style: fs(13)),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _importFromFile() async {
    try {
      final f = await FilePicker.pickFile(
        dialogTitle: '选择训练角色卡（.tcard 或 .json）',
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      final err = app.importCardBytes(bytes);
      if (!mounted) return;
      if (err != null) {
        _show(err);
      } else {
        _show('已导入：${f.name}');
      }
    } catch (e) {
      _show('导入失败：$e');
    }
  }

  Future<void> _exportCard(TrainingCard card) async {
    try {
      final bytes = await app.exportTcardOf(card);
      final safe = card.id.replaceAll(RegExp(r'[^a-z0-9\-_.]'), '_');
      final uri = await FilePicker.saveFile(
        dialogTitle: '导出训练角色卡',
        fileName: '$safe.tcard',
        mimeType: 'application/octet-stream',
        bytes: bytes,
      );
      if (uri == null) return;
      final where = uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
      _show('已导出：$where');
    } catch (e) {
      _show('导出失败：$e');
    }
  }

  Future<T?> _openSheet<T>(Widget child) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _SheetBody(child: child),
      ),
    );
  }

  Future<void> _showTextSheet(String title, String body) async {
    await _openSheet(Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: Text(title, style: fs(16, w: FontWeight.w700))),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: FmIcon(FmIcons.close, size: 20, color: C.muted),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Flexible(
          child: SingleChildScrollView(
            child: _MarkdownLite(body.trim().isEmpty ? '（这张训练卡没有填写这一部分。）' : body),
          ),
        ),
        const SizedBox(height: 12),
      ],
    ));
  }

  Future<void> _cardActions(TrainingCard card) async {
    final active = card.id == app.activeCardId;
    await _openSheet(Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(card.name, style: fs(17, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('${card.roleLabel} · ${card.goalHint} · 轮换 ${card.rotationText}',
            style: fs(12, color: C.muted)),
        const SizedBox(height: 8),
        if (!active)
          _ActionRow(
            icon: FmIcons.check,
            label: '设为当前使用',
            onTap: () {
              app.setActiveCard(card.id);
              Navigator.of(context).pop();
            },
          ),
        _ActionRow(
          icon: FmIcons.plan,
          label: card.isBuiltin ? '创建我的衍生版本' : '编辑训练卡',
          onTap: () {
            Navigator.of(context).pop();
            _editCard(card, fork: card.isBuiltin);
          },
        ),
        if (!card.isBuiltin && card.previous != null)
          _ActionRow(
            icon: FmIcons.back,
            label: '回退上一版（${card.previous!['version'] ?? '?'}）',
            onTap: () {
              app.rollbackCard(card.id);
              Navigator.of(context).pop();
            },
          ),
        if (!active)
          _ActionRow(
            icon: FmIcons.sparkle,
            label: '与当前训练卡融合',
            onTap: () {
              app.mergeWithActive(card.id);
              Navigator.of(context).pop();
            },
          ),
        _ActionRow(
          icon: FmIcons.info,
          label: '查看规则',
          onTap: () {
            Navigator.of(context).pop();
            _showTextSheet('${card.name} · 规则', _rulesText(card));
          },
        ),
        if (!card.isBuiltin && !active)
          _ActionRow(
            icon: FmIcons.trash,
            label: '删除这张训练卡',
            danger: true,
            onTap: () {
              app.deleteCard(card.id);
              Navigator.of(context).pop();
            },
          ),
        const SizedBox(height: 8),
      ],
    ));
  }

  String _rulesText(TrainingCard c) {
    final sb = StringBuffer();
    if (c.philosophy.trim().isNotEmpty) sb.writeln(c.philosophy.trim());
    if (c.decisionRules.trim().isNotEmpty) {
      sb.writeln('\n${c.decisionRules.trim()}');
    }
    final struct = <String>[];
    if (c.priorities.isNotEmpty) struct.add('- 优先次序：${c.priorities.join(' > ')}');
    if (c.progression.isNotEmpty) struct.add('- 进阶方式：${c.progression}');
    for (final r in c.recovery) {
      struct.add('- 恢复规则：$r');
    }
    for (final r in c.restrictions) {
      struct.add('- 限制约束：$r');
    }
    if (struct.isNotEmpty) {
      sb.writeln('\n# 结构化规则');
      sb.writeln(struct.join('\n'));
    }
    if (c.templatesText.isNotEmpty) {
      sb.writeln('\n# 动作模板');
      sb.writeln(c.templatesText);
    }
    return sb.toString();
  }

  Future<void> _editCard(TrainingCard base, {bool fork = false}) async {
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditCardSheet(base: base, fork: fork),
    );
    if (result == null || !mounted) return;
    if (fork) {
      app.saveCustomCard(
        baseId: base.id,
        name: result.name,
        goal: result.goal,
        freqMin: result.freqMin,
        freqMax: result.freqMax,
        rotation: result.rotation,
        description: result.description,
        progression: result.progression,
        version: result.version,
        cover: result.cover ?? base.cover,
        category: result.category,
      );
      _show('已创建衍生版本并设为当前');
    } else {
      final updated = base.copyWith(
        name: result.name,
        description: result.description,
        goal: result.goal,
        freqMin: result.freqMin,
        freqMax: result.freqMax,
        rotation: result.rotation,
        progression: result.progression,
        version: result.version,
        cover: result.cover ?? base.cover,
        category: result.category,
      );
      final err = app.updateCustomCard(updated);
      if (err != null) {
        _show(err);
      } else {
        _show('已保存（上一版已保留，可回退）');
      }
    }
  }

  Future<void> _pasteImport() async {
    final ctrl = TextEditingController();
    String? err;
    final ok = await _openSheet(StatefulBuilder(builder: (ctx, setSheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('粘贴训练卡 JSON', style: fs(16, w: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('与 v0.7.6 相同的 JSON 训练卡。导入前会做 Schema 校验，未知字段会被拒绝。',
              style: fs(11.5, color: C.muted)),
          const SizedBox(height: 10),
          TextField(
            controller: ctrl,
            maxLines: 7,
            style: fs(12),
            decoration: InputDecoration(
              hintText: '{ "id": "...", "name": "...", "goal": "...", "rotation": [...] }',
              hintStyle: fs(12, color: C.dim),
            ),
          ),
          if (err != null) ...[
            const SizedBox(height: 6),
            Text(err!, style: fs(12, color: C.err)),
          ],
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('取消', style: fs(14, color: C.muted)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.orange,
                  foregroundColor: C.onEmber,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                ),
                onPressed: () {
                  final e = app.importCard(ctrl.text);
                  if (e != null) {
                    setSheet(() => err = e);
                  } else {
                    Navigator.of(ctx).pop(true);
                  }
                },
                child: Text('导入', style: fs(14, w: FontWeight.w700)),
              ),
            ),
          ]),
        ],
      );
    }));
    if (ok == true) _show('已导入训练卡');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final active = app.activeCard;
        final others = app.cards.where((c) => c.id != active.id).toList();
        return Scaffold(
          backgroundColor: C.bg,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                child: Row(children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const FmIcon(FmIcons.back, size: 20, color: C.ink),
                  ),
                  Text('训练体系', style: fs(19, w: FontWeight.w700)),
                  const Spacer(),
                  const FmChip('当前使用', on: true),
                ]),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: [
                        _PersonaCard(
                          card: active,
                          stats: app.cardStats(active.id),
                          cover: app.coverBytesOf(active),
                          onEdit: () => _editCard(active, fork: active.isBuiltin),
                          onRules: () => _showTextSheet('${active.name} · 规则', _rulesText(active)),
                          onRating: (n) => app.rateCard(active.id, n),
                          onSection: (title, body) => _showTextSheet(title, body),
                        ),
                        if (others.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text('其他训练体系', style: fs(13, color: C.muted)),
                          const SizedBox(height: 8),
                          for (final c in others)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _OtherCard(
                                card: c,
                                cover: app.coverBytesOf(c),
                                onTap: () => _cardActions(c),
                              ),
                            ),
                        ],
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(
                            child: FmCard(
                              onTap: _importFromFile,
                              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const FmIcon(FmIcons.upload, size: 18, color: C.orange),
                                const SizedBox(width: 8),
                                Text('导入训练卡', style: fs(13.5, w: FontWeight.w600)),
                              ]),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FmCard(
                              onTap: () => _exportCard(active),
                              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const FmIcon(FmIcons.share, size: 18, color: C.orange),
                                const SizedBox(width: 8),
                                Text('导出训练卡', style: fs(13.5, w: FontWeight.w600)),
                              ]),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: _pasteImport,
                            child: Text('粘贴 JSON 导入', style: fs(12, color: C.muted)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '下载训练卡 → 导入并启用 → 换一种训练方法只需换一张卡。\n'
                          '训练卡只决定「怎么练」（目标、部位轮换与规则），恢复、历史重量和可用时间决定今天具体怎么排。',
                          style: fs(11.5, color: C.dim, h: 1.55),
                        ),
                        if (_msg != null) ...[
                          const SizedBox(height: 8),
                          Text(_msg!, style: fs(12, color: C.warn)),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _SheetBody extends StatelessWidget {
  final Widget child;
  const _SheetBody({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
      decoration: const BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(18, 10, 18, 16 + MediaQuery.of(context).padding.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36,
          height: 4,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: C.line,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(child: child),
      ]),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  const _ActionRow({required this.icon, required this.label, required this.onTap, this.danger = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(children: [
          FmIcon(icon, size: 18, color: danger ? C.err : C.orange),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: fs(14.5, color: danger ? C.err : C.ink))),
          const FmIcon(FmIcons.chevronRight, size: 15, color: C.dim),
        ]),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final TrainingCard card;
  final Uint8List? bytes;
  const _Cover({required this.card, required this.bytes});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final h = (constraints.maxWidth * 9 / 16).clamp(150.0, 260.0);
      final fallback = Container(
        height: h,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF15191F), Color(0xFF20252E)],
          ),
        ),
        child: Center(child: FmMark(size: h * 0.42)),
      );
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(C.rCard)),
        child: Stack(children: [
          SizedBox(
            height: h,
            width: double.infinity,
            child: bytes == null
                ? fallback
                : Image.memory(
                    bytes!,
                    height: h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomLeft,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => fallback,
                  ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('v${card.version}', style: fs(11, color: C.ink.withValues(alpha: 0.85))),
            ),
          ),
        ]),
      );
    });
  }
}

class _PersonaCard extends StatelessWidget {
  final TrainingCard card;
  final Map<String, dynamic> stats;
  final Uint8List? cover;
  final VoidCallback onEdit;
  final VoidCallback onRules;
  final ValueChanged<int> onRating;
  final void Function(String title, String body) onSection;

  const _PersonaCard({
    required this.card,
    required this.stats,
    required this.cover,
    required this.onEdit,
    required this.onRules,
    required this.onRating,
    required this.onSection,
  });

  String _pct(dynamic v) {
    final d = toD(v);
    return d == null ? '—' : '${(d * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    final since = stats['since'];
    final days = stats['days'];
    final completion = stats['completion'];
    final delta = stats['volumeDelta'];
    final deltaD = toD(delta);
    final rating = (stats['rating'] as int?) ?? 0;
    final workouts = stats['workouts'] as int? ?? 0;

    Widget section(String title, String body, String icon) => InkWell(
          onTap: () => onSection(title, body),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(9)),
                child: Center(child: FmIcon(icon, size: 16, color: C.orange)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: fs(14, w: FontWeight.w600))),
              const FmIcon(FmIcons.chevronRight, size: 15, color: C.dim),
            ]),
          ),
        );

    final decisionBody = [
      card.decisionRules.trim(),
      if (card.recovery.isNotEmpty || card.restrictions.isNotEmpty)
        [
          if (card.recovery.isNotEmpty) '# 恢复\n${card.recovery.map((e) => '- $e').join('\n')}',
          if (card.restrictions.isNotEmpty) '# 限制\n${card.restrictions.map((e) => '- $e').join('\n')}',
        ].join('\n\n'),
    ].where((s) => s.isNotEmpty).join('\n\n');

    final templateBody = [
      if (card.templatesText.isNotEmpty) '# 动作库与训练模板\n${card.templatesText}',
      '# 部位轮换\n${card.rotationText}（${card.freqText}）',
      '# 优先次序\n${card.priorities.isEmpty ? '未指定' : card.priorities.join(' > ')}',
      '# 进阶方式\n${card.progression.isEmpty ? '未指定' : card.progression}',
    ].join('\n\n');

    final safetyBody = [
      if (card.safety.trim().isNotEmpty) card.safety.trim(),
      if (card.restrictions.isNotEmpty) '# 限制\n${card.restrictions.map((e) => '- $e').join('\n')}',
    ].join('\n\n');

    return FmCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Cover(card: card, bytes: cover),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('ACTIVE PROFILE', style: fs(10.5, color: C.orange, ls: 0.6)),
              const Spacer(),
              if (card.origin.isNotEmpty)
                Flexible(
                  child: Text('衍生自 ${card.origin}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: fs(11, color: C.dim)),
                ),
            ]),
            const SizedBox(height: 6),
            Text(card.name, style: fs(22, w: FontWeight.w800)),
            if (card.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(card.description, style: fs(12.5, color: C.muted, h: 1.5)),
            ],
            const SizedBox(height: 4),
            Text('${card.author.isEmpty ? '刻练' : card.author} · ${card.roleLabel}', style: fs(12, color: C.dim)),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _stat('核心训练目标', card.goalHint)),
              Expanded(child: _stat('进阶方式', card.progression.isEmpty ? '未指定' : card.progression)),
              Expanded(child: _stat('训练频率', '${card.freqText}\n${card.rotationText}', sub2: true)),
            ]),
            const SizedBox(height: 12),
            const Divider(height: 1, color: C.line),
            const SizedBox(height: 6),
            Text('角色卡内容', style: fs(12, color: C.muted)),
            section('训练理念与方法论', card.philosophy, FmIcons.info),
            section('训练决策与调整规则', decisionBody, FmIcons.bolt),
            section('动作库与训练模板', templateBody, FmIcons.dumbbell),
            section('安全约束与适用条件', safetyBody, FmIcons.heart),
            const SizedBox(height: 2),
            const Divider(height: 1, color: C.line),
            const SizedBox(height: 10),
            Row(children: [
              GestureDetector(
                onTap: onEdit,
                child: Row(children: [
                  const FmIcon(FmIcons.edit, size: 15, color: C.orange),
                  const SizedBox(width: 6),
                  Text(card.isBuiltin ? '创建我的衍生版本' : '编辑训练卡',
                      style: fs(13, w: FontWeight.w600, color: C.orange)),
                ]),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onRules,
                child: Row(children: [
                  const FmIcon(FmIcons.info, size: 15, color: C.orange),
                  const SizedBox(width: 6),
                  Text('查看规则', style: fs(13, w: FontWeight.w600, color: C.orange)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            const Divider(height: 1, color: C.line),
            const SizedBox(height: 10),
            Text('档案', style: fs(12, color: C.muted)),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _stat('使用天数', days == null ? '—' : '$days 天')),
              Expanded(child: _stat('训练完成率', _pct(completion))),
              Expanded(
                child: _stat(
                  '容量变化',
                  deltaD == null ? '—' : '${deltaD >= 0 ? '+' : ''}${(deltaD * 100).round()}%',
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Text(
                  since == null
                      ? '档案从本卡首次启用起统计；训练记录独立保存。'
                      : '自 $since 启用，按本体系完成 $workouts 次训练；训练记录独立保存。',
                  style: fs(11, color: C.dim, h: 1.5),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Text('体系评价', style: fs(12, color: C.muted)),
              const SizedBox(width: 10),
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: () => onRating(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FmIcon(FmIcons.star, size: 18, color: i <= rating ? C.warn : C.line),
                  ),
                ),
              if (workouts == 0) ...[
                const SizedBox(width: 8),
                Flexible(child: Text('还没有按这套体系训练过', style: fs(11, color: C.dim))),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String label, String value, {bool sub2 = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: fs(11, color: C.dim)),
          const SizedBox(height: 3),
          Text(value, style: fs(sub2 ? 12 : 15, w: FontWeight.w700, h: 1.3)),
        ],
      );
}

class _OtherCard extends StatelessWidget {
  final TrainingCard card;
  final Uint8List? cover;
  final VoidCallback onTap;
  const _OtherCard({required this.card, required this.cover, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = card.id == app.activeCardId;
    return FmCard(
      onTap: onTap,
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 54,
            height: 54,
            child: cover != null
                ? Image.memory(cover!, fit: BoxFit.cover, gaplessPlayback: true)
                : Container(
                    color: C.card2,
                    child: const Center(child: FmMark(size: 26)),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(card.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: fs(15, w: FontWeight.w700)),
              ),
              if (active) ...[
                const SizedBox(width: 6),
                Text('当前', style: fs(11, color: C.orange)),
              ],
            ]),
            const SizedBox(height: 3),
            Text(card.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: fs(12, color: C.muted, h: 1.4)),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(999)),
          child: Text(card.sourceLabel, style: fs(11, color: C.muted)),
        ),
      ]),
    );
  }
}

class _MarkdownLite extends StatelessWidget {
  final String text;
  const _MarkdownLite(this.text);

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    final out = <Widget>[];
    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        out.add(const SizedBox(height: 6));
      } else if (line.startsWith('# ')) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: Text(line.substring(2).trim(), style: fs(16, w: FontWeight.w700)),
        ));
      } else if (line.startsWith('## ')) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 3),
          child: Text(line.substring(3).trim(), style: fs(14, w: FontWeight.w700)),
        ));
      } else if (line.startsWith('- ')) {
        out.add(Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 7, right: 8),
              child: Container(width: 4, height: 4, decoration: const BoxDecoration(color: C.orange, shape: BoxShape.circle)),
            ),
            Expanded(child: Text(line.substring(2).trim(), style: fs(13, h: 1.55))),
          ]),
        ));
      } else {
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(line.trim(), style: fs(13, h: 1.55)),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: out);
  }
}

class _EditResult {
  final String name;
  final String description;
  final String category;
  final String version;
  final String progression;
  final pe.Goal goal;
  final int freqMin;
  final int freqMax;
  final List<pe.Muscle> rotation;
  final String? cover;
  const _EditResult({
    required this.name,
    required this.description,
    required this.category,
    required this.version,
    required this.progression,
    required this.goal,
    required this.freqMin,
    required this.freqMax,
    required this.rotation,
    this.cover,
  });
}

class _EditCardSheet extends StatefulWidget {
  final TrainingCard base;
  final bool fork;
  const _EditCardSheet({required this.base, required this.fork});

  @override
  State<_EditCardSheet> createState() => _EditCardSheetState();
}

class _EditCardSheetState extends State<_EditCardSheet> {
  late final TextEditingController _name;
  late final TextEditingController _desc;
  late final TextEditingController _cat;
  late final TextEditingController _ver;
  late final TextEditingController _prog;
  late pe.Goal _goal;
  late int _fmin;
  late int _fmax;
  late List<pe.Muscle> _rot;
  String? _cover;
  String? _err;

  @override
  void initState() {
    super.initState();
    final b = widget.base;
    _name = TextEditingController(text: widget.fork ? '我的${b.name}' : b.name);
    _desc = TextEditingController(text: b.description);
    _cat = TextEditingController(text: b.roleLabel);
    _ver = TextEditingController(text: b.version);
    _prog = TextEditingController(text: b.progression);
    _goal = b.goal;
    _fmin = b.freqMin;
    _fmax = b.freqMax;
    _rot = [...b.rotation];
    _cover = b.cover.isEmpty ? null : b.cover;
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _cat.dispose();
    _ver.dispose();
    _prog.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 80);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > 680 * 1024) {
        setState(() => _err = '封面图过大（压缩后仍需小于 680KB），换一张小一点的图');
        return;
      }
      setState(() {
        _cover = base64Encode(bytes);
        _err = null;
      });
    } catch (e) {
      setState(() => _err = '选择封面失败：$e');
    }
  }

  void _toggleRot(pe.Muscle m) {
    setState(() {
      if (m == pe.Muscle.full) {
        _rot = [pe.Muscle.full];
      } else {
        _rot.remove(pe.Muscle.full);
        if (_rot.contains(m)) {
          _rot.remove(m);
        } else {
          _rot.add(m);
        }
        if (_rot.isEmpty) _rot = [pe.Muscle.full];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final muscles = [pe.Muscle.full, pe.Muscle.chest, pe.Muscle.back, pe.Muscle.legs, pe.Muscle.shoulders, pe.Muscle.arms, pe.Muscle.core];
    return _SheetBody(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(widget.fork ? '创建衍生版本' : '编辑训练卡',
                style: fs(17, w: FontWeight.w700)),
          ),
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: const Padding(padding: EdgeInsets.all(4), child: FmIcon(FmIcons.close, size: 20, color: C.muted)),
          ),
        ]),
        const SizedBox(height: 6),
        Flexible(
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (widget.fork)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('原卡「${widget.base.name}」保持不变；衍生版会复制它的理念、规则与模板。',
                      style: fs(11.5, color: C.muted)),
                ),
              _field('名称', _name),
              _field('一句话描述', _desc, maxLines: 2),
              Row(children: [
                Expanded(child: _field('角色定位', _cat)),
                const SizedBox(width: 10),
                SizedBox(width: 90, child: _field('版本', _ver)),
              ]),
              const SizedBox(height: 10),
              Text('训练目标', style: fs(12, color: C.muted)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final g in [pe.Goal.strength, pe.Goal.hypertrophy, pe.Goal.power, pe.Goal.functional])
                  _chip(pe.goalLabel[g]!, _goal == g, () => setState(() => _goal = g)),
              ]),
              const SizedBox(height: 12),
              Text('每周频率', style: fs(12, color: C.muted)),
              const SizedBox(height: 6),
              Row(children: [
                for (var n = 1; n <= 7; n++) ...[
                  _smallChip('$n', _fmin == n || _fmax == n, () {
                    setState(() {
                      if (n <= _fmin) {
                        _fmax = _fmin;
                        _fmin = n;
                      } else {
                        _fmax = n;
                      }
                      if (_fmax < _fmin) _fmax = _fmin;
                    });
                  }),
                  const SizedBox(width: 4),
                ],
              ]),
              const SizedBox(height: 2),
              Text('先点最小天数，再点最大天数', style: fs(10.5, color: C.dim)),
              const SizedBox(height: 12),
              Text('部位轮换', style: fs(12, color: C.muted)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in muscles) _chip(pe.muscleLabel[m]!, _rot.contains(m), () => _toggleRot(m)),
              ]),
              const SizedBox(height: 12),
              _field('进阶方式', _prog, hint: '如：双重进阶 / 容量周期化'),
              const SizedBox(height: 4),
              Row(children: [
                OutlinedButton.icon(
                  onPressed: _pickCover,
                  icon: const FmIcon(FmIcons.camera, size: 16, color: C.orange),
                  label: Text(_cover == null ? '选择封面图' : '更换封面图', style: fs(12.5, color: C.orange)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: C.line),
                    minimumSize: const Size(0, 42),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                if (_cover != null) ...[
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => setState(() => _cover = null),
                    child: Text('移除', style: fs(12, color: C.dim)),
                  ),
                ],
              ]),
              if (_err != null) ...[
                const SizedBox(height: 6),
                Text(_err!, style: fs(12, color: C.err)),
              ],
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: C.orange,
                  foregroundColor: C.onEmber,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                ),
                onPressed: () {
                  final name = _name.text.trim();
                  if (name.isEmpty) {
                    setState(() => _err = '名称不能为空');
                    return;
                  }
                  if (_rot.isEmpty) {
                    setState(() => _err = '至少选择一个部位');
                    return;
                  }
                  Navigator.of(context).pop(_EditResult(
                    name: name,
                    description: _desc.text.trim(),
                    category: _cat.text.trim(),
                    version: _ver.text.trim().isEmpty ? '1.0' : _ver.text.trim(),
                    progression: _prog.text.trim(),
                    goal: _goal,
                    freqMin: _fmin,
                    freqMax: _fmax,
                    rotation: _rot,
                    cover: _cover,
                  ));
                },
                child: Text(widget.fork ? '创建衍生版本' : '保存', style: fs(15, w: FontWeight.w700)),
              ),
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _field(String label, TextEditingController c, {String? hint, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: fs(11, color: C.muted)),
        const SizedBox(height: 4),
        TextField(
          controller: c,
          maxLines: maxLines,
          style: fs(13.5),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: fs(13, color: C.dim),
            filled: true,
            fillColor: C.card2,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
        ),
      ]),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) {
    return GestureDetector(
      onTap: tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? C.orangeA12 : C.card2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: on ? C.orange : Colors.transparent),
        ),
        child: Text(label, style: fs(12.5, w: on ? FontWeight.w700 : FontWeight.w500, color: on ? C.orange : C.ink)),
      ),
    );
  }

  Widget _smallChip(String label, bool on, VoidCallback tap) {
    return GestureDetector(
      onTap: tap,
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? C.orangeA12 : C.card2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: on ? C.orange : Colors.transparent),
        ),
        child: Text(label, style: fs(12.5, w: on ? FontWeight.w700 : FontWeight.w500, color: on ? C.orange : C.ink)),
      ),
    );
  }
}

extension on TrainingCard {
  String get goalHint => pe.goalLabel[goal] ?? goal.name;
}


double? toD(dynamic v) {
  if (v == null) return null;
  if (v is int) return v.toDouble();
  if (v is double) return v;
  return null;
}
