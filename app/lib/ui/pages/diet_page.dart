import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../brand.dart';
import '../icons.dart';
import '../../core/logic.dart';

class DietPage extends StatefulWidget {
  const DietPage({super.key});
  @override
  State<DietPage> createState() => _DietPageState();
}

class _DietPageState extends State<DietPage> {
  final _ctl = TextEditingController();
  String? _hint;
  bool _focus = false;

  @override
  void initState() {
    super.initState();
    _ctl.addListener(() {
      final has = _ctl.text.isNotEmpty;
      if (has != _focus) setState(() => _focus = has);
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _add(String text) {
    final e = parseFood(text);
    if (e == null) {
      setState(() => _hint = '没识别出食物，用「食物名 + 克数」或从下方快捷添加');
      return;
    }
    app.addFood(e);
    _ctl.clear();
    setState(() => _hint = null);
  }

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    final l = app.linesOn(d);
    final list = app.foodsOn(d);
    final p = app.proteinOn(d), c = app.carbsOn(d), f = app.fatOn(d);
    const carbsT = 197.0, proteinT = 99.0, fatT = 44.0;
    final total = app.targetKcal + l.burn;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        Text('记一笔 → 剩余与宏量实时重算', style: fs(11.5, color: C.dim)),
        const SizedBox(height: 16),
        FmCard(
          accent: true,
          child: Row(children: [
            ProgressRing(
              value: (l.intake / total).clamp(0.0, 1.0),
              size: 104,
              stroke: 10,
              center: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedCount(value: l.intake.toDouble(), style: num(26, w: FontWeight.w800)),
                Text('摄入 kcal', style: fs(9.5, color: C.dim, ls: 0.8)),
              ]),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('剩余预算', style: fs(12, color: C.muted)),
                  const Spacer(),
                  Text('${l.budget} kcal',
                      style: num(17, color: l.budget < 0 ? C.err : C.orange, w: FontWeight.w800)),
                ]),
                const SizedBox(height: 10),
                _macroRow('蛋白', p, proteinT, C.ink),
                const SizedBox(height: 7),
                _macroRow('碳水', c, carbsT, C.orange),
                const SizedBox(height: 7),
                _macroRow('脂肪', f, fatT, C.muted),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        FmCard(
          child: Column(children: [
            TextField(
              controller: _ctl,
              style: fs(14),
              onSubmitted: _add,
              cursorColor: C.orange,
              decoration: InputDecoration(
                hintText: '例如：鸡胸肉 200g / 米饭 150g / 鸡蛋 2个',
                hintStyle: fs(12.5, color: C.dim),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 12, right: 8),
                  child: FmIcon(FmIcons.search, size: 18, color: C.dim),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0),
                isDense: true,
                filled: true,
                fillColor: C.card2,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(C.rBtn),
                  borderSide: BorderSide(color: _focus ? C.orange : C.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(C.rBtn),
                  borderSide: const BorderSide(color: C.orange, width: 1.2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final q in ['鸡胸肉 200g', '米饭 150g', '鸡蛋 2个', '牛奶 250g', '燕麦 60g'])
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: FmChip(q, onTap: () => _add(q)),
                      ),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 40,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: C.orange,
                    foregroundColor: C.onEmber,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                    textStyle: fs(13, w: FontWeight.w700, ls: 1.0),
                  ),
                  onPressed: () => _add(_ctl.text),
                  child: const Text('记一笔'),
                ),
              ),
            ]),
            if (_hint != null) ...[
              const SizedBox(height: 8),
              Row(children: [
                const FmIcon(FmIcons.warning, size: 14, color: C.err),
                const SizedBox(width: 6),
                Expanded(child: Text(_hint!, style: fs(11, color: C.err))),
              ]),
            ],
          ]),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Text('今天吃了什么', style: fs(14, w: FontWeight.w700, ls: 0.4)),
          const SizedBox(width: 8),
          FmTag('${list.length} 条'),
          const Spacer(),
          Text('蛋白优先', style: fs(10.5, color: C.dim)),
        ]),
        const SizedBox(height: 10),
        if (list.isEmpty)
          FmCard(
            child: Text('还没有记录。记一条 → 剩余预算与宏量会实时重算。',
                style: fs(12, color: C.dim, h: 1.6)),
          )
        else
          FmCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: C.line),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: C.orangeA12, borderRadius: BorderRadius.circular(8)),
                      child: const Center(child: FmIcon(FmIcons.meal, size: 15, color: C.orange)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${list[i].name} ${list[i].grams.toStringAsFixed(0)}g',
                            style: fs(13.5, w: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                            '蛋白 ${list[i].protein.toStringAsFixed(1)} · 碳水 ${list[i].carbs.toStringAsFixed(1)} · 脂肪 ${list[i].fat.toStringAsFixed(1)} g',
                            style: fs(10.5, color: C.dim)),
                      ]),
                    ),
                    Text('${list[i].kcal}', style: num(13, color: C.muted, w: FontWeight.w600)),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => setState(() => app.removeFood(i)),
                      borderRadius: BorderRadius.circular(6),
                      child: const Padding(
                        padding: EdgeInsets.all(5),
                        child: FmIcon(FmIcons.close, size: 14, color: C.dim),
                      ),
                    ),
                  ]),
                ),
              ],
            ]),
          ),
      ],
    );
  }

  Widget _macroRow(String label, double v, double target, Color color) => Column(children: [
        Row(children: [
          Text(label, style: fs(10.5, color: C.dim, ls: 0.6)),
          const Spacer(),
          Text('${v.toStringAsFixed(0)} / ${target.toStringAsFixed(0)} g',
              style: num(10.5, color: C.muted, w: FontWeight.w600)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: (v / target).clamp(0.0, 1.0),
            minHeight: 3,
            backgroundColor: C.line,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ]);
}
