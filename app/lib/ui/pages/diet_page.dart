import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../brand.dart';
import '../icons.dart';
import '../../core/logic.dart';
import '../../core/food_db.dart';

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
      if (has) setState(() {}); // 刷新联想列表
    });
    FoodDb.ensure().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  /// 从输入里猜食物名：去掉数量与单位（200g / 2个 / 一碗…），用于新建条目预填。
  String _guessName(String q) {
    var t = q.trim();
    t = t.replaceAll(
        RegExp(r'[0-9０-９]+(\.[0-9]+)?\s*(g|G|克|kg|千克|ml|ML|毫升|升|个|碗|份|只|片|根|块|杯|勺|两|斤|袋|包|盒|瓶|听)'),
        '');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.isEmpty ? q.trim() : t;
  }

  void _add(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    final e = parseFoodText(q) ?? parseFood(q);
    if (e == null) {
      setState(() => _hint = FoodDb.ready
          ? '没认出「${_guessName(q)}」：换个常见叫法，或在下面「新建食物条目」里填一次'
          : '食物库还在加载，稍等一下再试');
      return;
    }
    app.addFood(e);
    _ctl.clear();
    setState(() => _hint = null);
  }

  /// 点搜索结果：先定份量再记。
  Future<void> _pickPortion(FoodItem f) async {
    var grams = f.unitGrams.toDouble();
    final res = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(C.rCard))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(f.name, style: fs(16, w: FontWeight.w700))),
                FmTag(f.sourceLabel, kind: f.custom ? FmTagKind.info : (f.estimated ? FmTagKind.warn : FmTagKind.info)),
              ]),
              const SizedBox(height: 4),
              Text('每 100g ${f.kcal} kcal · 蛋白 ${f.protein} 碳水 ${f.carbs} 脂肪 ${f.fat}',
                  style: fs(11, color: C.dim)),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _stepBtn('-50', () => setSheet(() => grams = (grams - 50).clamp(1, 2000))),
                const SizedBox(width: 10),
                _stepBtn('-10', () => setSheet(() => grams = (grams - 10).clamp(1, 2000))),
                const SizedBox(width: 18),
                Column(children: [
                  Text('${grams.toStringAsFixed(0)} g', style: num(26, w: FontWeight.w800)),
                  Text('约 ${(f.kcal * grams / 100).round()} kcal',
                      style: num(12, color: C.orange, w: FontWeight.w700)),
                ]),
                const SizedBox(width: 18),
                _stepBtn('+10', () => setSheet(() => grams = (grams + 10).clamp(1, 2000))),
                const SizedBox(width: 10),
                _stepBtn('+50', () => setSheet(() => grams = (grams + 50).clamp(1, 2000))),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: C.orange,
                    foregroundColor: C.onEmber,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                  ),
                  onPressed: () => Navigator.pop(ctx, grams),
                  child: Text('记这一份', style: fs(15, w: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
    if (res == null) return;
    app.addFood(f.toEntry(res));
    _ctl.clear();
    setState(() => _hint = null);
  }

  /// 新建食物条目：每 100g 营养值 + 一「份」克数；保存后直接进份量选择。
  Future<void> _newFoodSheet({String name = ''}) async {
    final nCtl = TextEditingController(text: name);
    final kCtl = TextEditingController();
    final pCtl = TextEditingController();
    final cCtl = TextEditingController();
    final fCtl = TextEditingController();
    final uCtl = TextEditingController(text: '100');
    String? err;
    final nav = Navigator.of(context);
    final res = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(C.rCard))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('新建食物条目', style: fs(16, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('内置库里没有的食物，自己填一次就能用；会一直保存在本机。',
                    style: fs(11, color: C.dim, h: 1.45)),
                const SizedBox(height: 12),
                _field('名称', nCtl, '例如：张姐家的肉夹馍'),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: _field('热量 kcal /100g', kCtl, '例如 240', number: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _field('一份克数', uCtl, '例如 150', number: true)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: _field('蛋白 g /100g', pCtl, '例如 12', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('碳水 g /100g', cCtl, '例如 30', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('脂肪 g /100g', fCtl, '例如 8', number: true)),
                ]),
                if (err != null) ...[
                  const SizedBox(height: 8),
                  Text(err!, style: fs(11, color: C.err)),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  height: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: C.orange,
                      foregroundColor: C.onEmber,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
                    ),
                    onPressed: () {
                      final name = nCtl.text.trim();
                      final k = int.tryParse(kCtl.text.trim());
                      final p = double.tryParse(pCtl.text.trim());
                      final c = double.tryParse(cCtl.text.trim());
                      final ff = double.tryParse(fCtl.text.trim());
                      final u = int.tryParse(uCtl.text.trim());
                      if (name.isEmpty) {
                        setSheet(() => err = '名称不能为空');
                        return;
                      }
                      if (k == null || k < 0 || k > 2000) {
                        setSheet(() => err = '热量请填 0–2000 的数字（每 100g）');
                        return;
                      }
                      if ((p ?? 0) < 0 || (c ?? 0) < 0 || (ff ?? 0) < 0) {
                        setSheet(() => err = '营养值不能为负数');
                        return;
                      }
                      final item = FoodItem(
                        name: name,
                        alias: '',
                        group: '自建',
                        kcal: k,
                        protein: p ?? 0,
                        carbs: c ?? 0,
                        fat: ff ?? 0,
                        unitGrams: (u == null || u <= 0) ? 100 : u,
                        estimated: false,
                        custom: true,
                      );
                      app.addCustomFood(item);
                      Navigator.pop(ctx, true);
                    },
                    child: Text('保存并选份量', style: fs(15, w: FontWeight.w700)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    if (res == true) {
      final f = FoodDb.byName(nCtl.text.trim());
      if (mounted && f != null) {
        await _pickPortion(f);
      }
    }
    nCtl.dispose();
    kCtl.dispose();
    pCtl.dispose();
    cCtl.dispose();
    fCtl.dispose();
    uCtl.dispose();
    // 抑制未使用警告
    nav.hashCode;
  }

  Widget _field(String label, TextEditingController ctl, String hint, {bool number = false}) => TextField(
        controller: ctl,
        style: fs(13),
        keyboardType: number ? TextInputType.number : TextInputType.text,
        cursorColor: C.orange,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: fs(11.5, color: C.dim),
          hintText: hint,
          hintStyle: fs(11.5, color: C.dim),
          isDense: true,
          filled: true,
          fillColor: C.card2,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(C.rBtn),
            borderSide: const BorderSide(color: C.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(C.rBtn),
            borderSide: const BorderSide(color: C.orange, width: 1.2),
          ),
        ),
      );

  Widget _stepBtn(String label, VoidCallback onTap) => SizedBox(
        width: 46,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: C.card2,
            foregroundColor: C.ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: EdgeInsets.zero,
          ),
          child: Text(label, style: fs(12, w: FontWeight.w700)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final d = app.selected;
    final l = app.linesOn(d);
    final list = app.foodsOn(d);
    final p = app.proteinOn(d), c = app.carbsOn(d), f = app.fatOn(d);
    final ready = app.profileReady;
    final carbsT = app.carbsTarget, proteinT = app.proteinTarget, fatT = app.fatTarget;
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
              value: total <= 0 ? 0 : (l.intake / total).clamp(0.0, 1.0),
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
                  Text(ready ? '${l.budget} kcal' : '--',
                      style: num(17, color: l.budget < 0 ? C.err : C.orange, w: FontWeight.w800)),
                ]),
                const SizedBox(height: 10),
                if (ready) ...[
                  _macroRow('蛋白', p, proteinT, C.ink),
                  const SizedBox(height: 7),
                  _macroRow('碳水', c, carbsT, C.orange),
                  const SizedBox(height: 7),
                  _macroRow('脂肪', f, fatT, C.muted),
                ] else
                  Text('补全身体资料后，这里按公式给出每日目标与宏量。',
                      style: fs(11, color: C.dim, h: 1.5)),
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
                    for (final f in (FoodDb.ready ? FoodDb.popular(limit: 5) : const <FoodItem>[]))
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: FmChip('${f.name} ${f.unitGrams}g', onTap: () => _add('${f.name} ${f.unitGrams}g')),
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
        if (FoodDb.ready && _ctl.text.trim().isNotEmpty) ...[
          _suggestions(),
          const SizedBox(height: 18),
        ],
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

  Widget _suggestions() {
    final q = _ctl.text.trim();
    final hits = FoodDb.search(q, limit: 8);
    if (hits.isEmpty) {
      return FmCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const FmIcon(FmIcons.search, size: 15, color: C.dim),
            const SizedBox(width: 8),
            Expanded(
              child: Text('食物库里没有「${_guessName(q)}」。可以自己新建一条，每 100g 填一次，以后一直能用。',
                  style: fs(11.5, color: C.dim, h: 1.5)),
            ),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.orange,
                side: BorderSide(color: C.orange.withValues(alpha: 0.55)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn)),
              ),
              onPressed: () => _newFoodSheet(name: _guessName(q)),
              icon: const FmIcon(FmIcons.plus, size: 15, color: C.orange),
              label: Text('新建食物条目「${_guessName(q)}」', style: fs(12.5, w: FontWeight.w600)),
            ),
          ),
        ]),
      );
    }
    return FmCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(children: [
        for (var i = 0; i < hits.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: C.line),
          InkWell(
            onTap: () => _pickPortion(hits[i]),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                          child: Text(hits[i].name,
                              style: fs(13.5, w: FontWeight.w600), overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 6),
                      if (hits[i].custom)
                        const FmTag('自建', kind: FmTagKind.info)
                      else if (hits[i].estimated)
                        const FmTag('估', kind: FmTagKind.warn),
                    ]),
                    const SizedBox(height: 2),
                    Text('${hits[i].group} · 每 100g ${hits[i].kcal.toStringAsFixed(0)} kcal · 蛋白 ${hits[i].protein.toStringAsFixed(1)} g',
                        style: fs(10.5, color: C.dim)),
                  ]),
                ),
                Text('${hits[i].unitGrams}g', style: fs(11.5, color: C.muted)),
                const SizedBox(width: 6),
                const FmIcon(FmIcons.chevronRight, size: 14, color: C.dim),
              ]),
            ),
          ),
        ],
        const Divider(height: 1, color: C.line),
        InkWell(
          onTap: () => _newFoodSheet(name: _guessName(q)),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(children: [
              const FmIcon(FmIcons.plus, size: 15, color: C.orange),
              const SizedBox(width: 8),
              Text('没有合适的？新建一条', style: fs(12.5, color: C.orange, w: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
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
            value: target <= 0 ? 0 : (v / target).clamp(0.0, 1.0),
            minHeight: 3,
            backgroundColor: C.line,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ]);
}
