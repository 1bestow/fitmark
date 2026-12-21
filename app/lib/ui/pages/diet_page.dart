import 'package:flutter/material.dart';
import '../../state.dart';
import '../theme.dart';
import '../brand.dart';
import '../icons.dart';
import '../../core/logic.dart';
import '../../core/food_db.dart';
import '../../core/diet_parser.dart';
import 'recipes_page.dart';

class DietPage extends StatefulWidget {
  const DietPage({super.key});
  @override
  State<DietPage> createState() => _DietPageState();
}

class _DietPageState extends State<DietPage> {
  final _ctl = TextEditingController();
  String? _hint;

  @override
  void initState() {
    super.initState();
    FoodDb.ensure().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  DateTime get _d => app.selected;
  int get _nowMin => DateTime.now().hour * 60 + DateTime.now().minute;

  // ---------- 输入 → 解析 → 预览 ----------
  void _onInput() {
    final q = _ctl.text.trim();
    if (q.isEmpty) return;
    final res = app.parseDiet(q);
    if (res.items.isEmpty) {
      if (res.unmatched.isNotEmpty) {
        if (res.unmatched.length == 1) {
          // 只有一个没认出的名字：直接打开新建条目
          _newFoodSheet(name: res.unmatched.first);
        } else {
          setState(() => _hint = '没认出：${res.unmatched.join('、')}。可以逐条新建，或换个常见叫法');
        }
      } else {
        setState(() => _hint = '没读出食物，写清「食材+数量」试试，例如：鸡蛋2个 馒头100g');
      }
      return;
    }
    setState(() => _hint = null);
    _previewSheet(res);
  }

  String _mealOf(FoodEntry e) => e.meal.isEmpty ? 'snack' : e.meal;

  Future<void> _previewSheet(DietParseResult res) async {
    final items = List<ParsedFood>.from(res.items);
    final ctrls = [
      for (var i = 0; i < items.length; i++)
        TextEditingController(text: items[i].grams.toStringAsFixed(items[i].grams == items[i].grams.roundToDouble() ? 0 : 1))
    ];
    final meals = [for (var i = 0; i < items.length; i++) (res.meal ?? defaultMealFor(DateTime.now()))];
    var unmatched = List<String>.from(res.unmatched);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        double gramsOf(int i) => double.tryParse(ctrls[i].text) ?? 0;
        double kcalOf(int i) {
          final f = items[i].food;
          if (f == null) return 0;
          return f.kcal * gramsOf(i) / 100.0;
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('识别结果', style: fs(18, w: FontWeight.w700)),
              const SizedBox(width: 8),
              Text('确认后才入账，可改份量和餐次', style: fs(11.5, color: C.muted)),
              const Spacer(),
              FmIcon(FmIcons.close, size: 20, color: C.muted),
            ]),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [
                  for (var i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(items[i].food!.name, style: fs(14.5, w: FontWeight.w600)),
                            Text('${items[i].unit.isEmpty ? '1份' : '${items[i].qty == items[i].qty.roundToDouble() ? items[i].qty.toInt() : items[i].qty}${items[i].unit}'} · 约 ${kcalOf(i).round()} kcal',
                                style: fs(11, color: C.muted)),
                          ]),
                        ),
                        SizedBox(
                          width: 74,
                          child: TextField(
                            controller: ctrls[i],
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            style: fs(14),
                            decoration: InputDecoration(suffixText: 'g', isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8)),
                            onChanged: (_) => setS(() {}),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => setS(() {
                            final k = mealKeys.indexOf(meals[i]);
                            meals[i] = mealKeys[(k + 1) % mealKeys.length];
                          }),
                          child: FmTag(mealNames[meals[i]]!, kind: FmTagKind.accent),
                        ),
                      ]),
                    ),
                  for (final u in unmatched)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        FmIcon(FmIcons.warning, size: 16, color: C.warn),
                        const SizedBox(width: 6),
                        Expanded(child: Text('没认出「$u」', style: fs(13, color: C.warn))),
                        TextButton(
                          onPressed: () async {
                            final f = await _newFoodSheet(name: u, andReturn: true);
                            if (f != null) {
                              final g = await _pickPortion(f, andReturn: true) ?? 0.0;
                              if (g > 0) {
                                setS(() => unmatched.remove(u));
                                final e = f.toEntry(g);
                                app.addFood(FoodEntry(e.name, e.grams, e.kcal, e.protein, e.carbs, e.fat,
                                    meal: res.meal ?? defaultMealFor(DateTime.now()), time: _nowMin));
                                app.touchFoodRecent(e.name);
                                setState(() {});
                              }
                            }
                          },
                          child: Text('新建食物', style: fs(12.5, color: C.orange, w: FontWeight.w600)),
                        ),
                      ]),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
                onPressed: () {
                  for (var i = 0; i < items.length; i++) {
                    final f = items[i].food!;
                    final g = gramsOf(i);
                    if (g <= 0) continue;
                    final r = g / 100.0;
                    app.addFood(FoodEntry(f.name, g, (f.kcal * r).round(), f.protein * r, f.carbs * r, f.fat * r,
                        meal: meals[i], time: _nowMin));
                    app.touchFoodRecent(f.name);
                  }
                  Navigator.pop(ctx);
                  _ctl.clear();
                  setState(() {});
                },
                child: const Text('确认入账'),
              ),
            ),
          ]),
        );
      }),
    );
    for (final c in ctrls) {
      c.dispose();
    }
  }

  // ---------- 份量选择 ----------
  Future<double?> _pickPortion(FoodItem f, {bool andReturn = false}) async {
    var grams = f.unitGrams.toDouble();
    var qty = 1.0;
    final unit = (f.units.isNotEmpty ? f.units.keys.first : '');
    if (unit.isNotEmpty) grams = app.unitGramsFor(f, unit).toDouble();
    final g = await showModalBottomSheet<double>(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final per = f.units[f.units.isNotEmpty ? f.units.keys.first : ''] ?? f.unitGrams;
        final total = unit.isNotEmpty ? per * qty : grams;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(f.name, style: fs(17, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('每 100g ${f.kcal} kcal · 蛋白 ${f.protein} 碳水 ${f.carbs} 脂肪 ${f.fat}',
                style: fs(11.5, color: C.muted)),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _stepBtn('-', () => setS(() {
                    if (unit.isNotEmpty) {
                      qty = (qty - 0.5).clamp(0.5, 20);
                    } else {
                      grams = (grams - 25).clamp(10, 3000);
                    }
                  })),
              const SizedBox(width: 18),
              Column(children: [
                Text(unit.isNotEmpty ? '${qty == qty.roundToDouble() ? qty.toInt() : qty} $unit' : '${grams.round()} g',
                    style: fs(26, w: FontWeight.w700)),
                Text('约 ${(f.kcal * total / 100).round()} kcal', style: fs(11.5, color: C.orange)),
              ]),
              const SizedBox(width: 18),
              _stepBtn('+', () => setS(() {
                    if (unit.isNotEmpty) {
                      qty = (qty + 0.5).clamp(0.5, 20);
                    } else {
                      grams = (grams + 25).clamp(10, 3000);
                    }
                  })),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
                onPressed: () => Navigator.pop(ctx, total),
                child: const Text('记这一份'),
              ),
            ),
          ]),
        );
      }),
    );
    return g;
  }

  Widget _stepBtn(String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
          child: Text(label, style: fs(20, w: FontWeight.w600)),
        ),
      );

  // ---------- 新建食物（含量词与分类） ----------
  Future<FoodItem?> _newFoodSheet({String name = '', bool andReturn = false}) async {
    final nCtl = TextEditingController(text: name);
    final kCtl = TextEditingController();
    final pCtl = TextEditingController();
    final cCtl = TextEditingController();
    final fCtl = TextEditingController();
    final uCtl = TextEditingController(text: '100');
    final aCtl = TextEditingController();
    var group = '其他';
    final units = <String, int>{};
    if (!mounted) return null;
    final res = await showModalBottomSheet<FoodItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('新建食物条目', style: fs(18, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('内置库里没有的，自己填一次以后一直能用；营养按每 100g 填。', style: fs(11.5, color: C.muted)),
                const SizedBox(height: 10),
                _field('名称', nCtl, '比如 红烧排骨'),
                Row(children: [
                  Expanded(child: _field('热量 kcal/100g', kCtl, '260', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('一份克数', uCtl, '100', number: true)),
                ]),
                Row(children: [
                  Expanded(child: _field('蛋白 g/100g', pCtl, '18', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('碳水 g/100g', cCtl, '8', number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _field('脂肪 g/100g', fCtl, '16', number: true)),
                ]),
                _field('别名（分号分隔，可空）', aCtl, '排骨;红烧排骨'),
                const SizedBox(height: 6),
                Text('分类', style: fs(12, color: C.muted)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final g in FoodDb.categories.where((e) => e != '全部'))
                    FmChip(g, on: group == g, onTap: () => setS(() => group = g)),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Text('量词克数（可选）', style: fs(12, color: C.muted)),
                  const Spacer(),
                  for (final u in ['个', '碗', '份', '杯'])
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: GestureDetector(
                        onTap: () => setS(() => units[u] = units[u] == null ? 50 : units[u]! + 50),
                        child: FmTag(units.containsKey(u) ? '$u ${units[u]}g' : '+ $u', kind: units.containsKey(u) ? FmTagKind.accent : FmTagKind.info),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
                    onPressed: () {
                      final n = nCtl.text.trim();
                      final k = int.tryParse(kCtl.text.trim());
                      if (n.isEmpty || k == null) return;
                      final f = FoodItem(
                        name: n,
                        alias: aCtl.text.trim(),
                        group: group,
                        kcal: k,
                        protein: double.tryParse(pCtl.text.trim()) ?? 0,
                        carbs: double.tryParse(cCtl.text.trim()) ?? 0,
                        fat: double.tryParse(fCtl.text.trim()) ?? 0,
                        unitGrams: int.tryParse(uCtl.text.trim()) ?? 100,
                        estimated: true,
                        custom: true,
                        units: Map<String, int>.from(units),
                      );
                      app.saveCustomFood(f);
                      Navigator.pop(ctx, f);
                    },
                    child: const Text('保存'),
                  ),
                ),
              ]),
            ),
          )),
    );
    nCtl.dispose();
    kCtl.dispose();
    pCtl.dispose();
    cCtl.dispose();
    fCtl.dispose();
    uCtl.dispose();
    aCtl.dispose();
    if (res != null && mounted && !andReturn) {
      final g = await _pickPortion(res);
      if (g != null && g > 0) {
        final e = res.toEntry(g);
        app.addFood(FoodEntry(e.name, e.grams, e.kcal, e.protein, e.carbs, e.fat,
            meal: defaultMealFor(DateTime.now()), time: _nowMin));
        app.touchFoodRecent(e.name);
        setState(() {});
      }
    }
    return res;
  }

  Widget _field(String label, TextEditingController ctl, String hint, {bool number = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: ctl,
          keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          style: fs(14),
          decoration: InputDecoration(labelText: label, hintText: hint, isDense: true),
        ),
      );

  // ---------- 编辑一条：餐次 / 时间 / 份量 ----------
  Future<void> _editEntry(int index, FoodEntry e) async {
    var meal = _mealOf(e);
    final gCtl = TextEditingController(text: e.grams.toStringAsFixed(e.grams == e.grams.roundToDouble() ? 0 : 1));
    final tCtl = TextEditingController(text: e.timeText.isEmpty ? '' : e.timeText);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: fs(17, w: FontWeight.w700)),
              const SizedBox(height: 10),
              Text('餐次', style: fs(12, color: C.muted)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final m in mealKeys)
                  FmChip(mealNames[m]!, on: meal == m, onTap: () => setS(() => meal = m)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _field('份量 g', gCtl, '100', number: true)),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: tCtl,
                    keyboardType: TextInputType.datetime,
                    style: fs(14),
                    decoration: const InputDecoration(labelText: '时间 HH:MM（可空）', isDense: true),
                  ),
                ),
              ]),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      app.removeFood(index);
                      Navigator.pop(ctx);
                      setState(() {});
                    },
                    child: Text('删除', style: TextStyle(color: C.err)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
                    onPressed: () {
                      final g = double.tryParse(gCtl.text.trim()) ?? e.grams;
                      final f = FoodDb.byName(e.name);
                      int t = -1;
                      final m = RegExp(r'^(\d{1,2})[:：](\d{2})$').firstMatch(tCtl.text.trim());
                      if (m != null) {
                        final hh = int.parse(m.group(1)!), mm = int.parse(m.group(2)!);
                        if (hh < 24 && mm < 60) t = hh * 60 + mm;
                      }
                      FoodEntry ne;
                      if (f != null && g != e.grams) {
                        final x = f.toEntry(g);
                        ne = FoodEntry(x.name, x.grams, x.kcal, x.protein, x.carbs, x.fat, meal: meal, time: t);
                      } else {
                        final r = g / (e.grams == 0 ? 1 : e.grams);
                        ne = FoodEntry(e.name, g, (e.kcal * r).round(), e.protein * r, e.carbs * r, e.fat * r, meal: meal, time: t);
                      }
                      app.updateFood(index, ne);
                      Navigator.pop(ctx);
                      setState(() {});
                    },
                    child: const Text('保存'),
                  ),
                ),
              ]),
            ]),
          )),
    );
    gCtl.dispose();
    tCtl.dispose();
  }

  // ---------- 餐费 ----------
  Future<void> _editCost(String meal) async {
    final cur = app.mealCostOn(_d, meal);
    final ctl = TextEditingController(text: cur == 0 ? '' : (cur / 100).toStringAsFixed(2));
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.card,
        title: Text('${mealNames[meal]}开销', style: fs(16, w: FontWeight.w700)),
        content: TextField(
          controller: ctl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: '¥ ', hintText: '例如 25.50，留空清零'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('取消', style: TextStyle(color: C.muted))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
            onPressed: () {
              final t = ctl.text.trim();
              final d = double.tryParse(t);
              Navigator.pop(ctx, t.isEmpty ? 0 : ((d ?? 0) * 100).round());
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (v != null) {
      app.setMealCost(_d, meal, v);
      setState(() {});
    }
  }

  // ---------- 界面 ----------
  Widget _macroRow(String label, double v, double target, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          SizedBox(width: 30, child: Text(label, style: fs(12, color: C.muted))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: Container(
                height: 4,
                color: C.line,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: target == 0 ? 0 : (v / target).clamp(0, 1).toDouble(),
                  child: Container(color: color),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('${v.round()} / ${target.round()} g', style: fs(12, color: C.muted)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final d = _d;
        final l = app.linesOn(d);
        final foods = app.foodsOn(d);
        final pT = app.proteinTarget, cT = app.carbsTarget, fT = app.fatTarget;
        final canShow = app.profileReady;

        return ListView(padding: const EdgeInsets.fromLTRB(18, 6, 18, 28), children: [
          Text('记一笔 → 剩余与宏量实时重算', style: fs(12, color: C.muted)),
          const SizedBox(height: 10),
          // 预算卡
          FmCard(
            child: Row(children: [
              ProgressRing(
                value: l.budget <= 0 ? 1 : (l.budget / l.target).clamp(0, 1).toDouble(),
                size: 92,
                stroke: 9,
                color: C.orange,
                center: Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedCount(value: l.budget.toDouble(), style: fs(24, w: FontWeight.w700)),
                  Text('摄入 kcal', style: fs(10.5, color: C.muted)),
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('剩余预算', style: fs(12.5, color: C.muted)),
                    const Spacer(),
                    Text('今日开销 ¥${(app.dayCostOn(d) / 100).toStringAsFixed(2)}',
                        style: fs(12.5, color: C.orange, w: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 4),
                  if (canShow) ...[
                    _macroRow('蛋白', app.proteinOn(d), pT, C.ok),
                    _macroRow('碳水', app.carbsOn(d), cT, C.orange),
                    _macroRow('脂肪', app.fatOn(d), fT, C.blue),
                  ] else
                    Text('补全身体资料后，这里按公式给出每日目标与宏量。', style: fs(12.5, color: C.muted)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          // 输入卡
          FmCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                FmIcon(FmIcons.search, size: 18, color: C.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _ctl,
                    style: fs(14.5),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _onInput(),
                    decoration: InputDecoration(
                      hintText: '整句也行：一碗酥肉一个馒头一碟咸菜 / 馒头100g',
                      hintStyle: fs(13.5, color: C.dim),
                      isDense: true,
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 42,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber, padding: const EdgeInsets.symmetric(horizontal: 16)),
                    onPressed: _onInput,
                    child: const Text('识别'),
                  ),
                ),
              ]),
              if (_hint != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  FmIcon(FmIcons.warning, size: 15, color: C.warn),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_hint!, style: fs(12, color: C.warn))),
                ]),
              ],
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final r in app.foodRecents.take(5))
                  FmChip('$r ${FoodDb.byName(r)?.unitGrams ?? 100}g', onTap: () => _quickAdd(r)),
                for (final f in app.foodFavorites.take(4))
                  if (!app.foodRecents.take(5).contains(f)) FmChip('$f ${FoodDb.byName(f)?.unitGrams ?? 100}g', onTap: () => _quickAdd(f)),
                FmChip('食谱推荐', icon: FmIcons.meal, onTap: _openRecipes),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          if (foods.isEmpty)
            FmCard(
              child: Text('还没有记录。上面整句输入或点快捷食物，记一笔 → 剩余预算与宏量会实时重算。',
                  style: fs(13, color: C.muted)),
            )
          else
            for (final m in mealKeys) _mealSection(m, foods),
        ]);
      },
    );
  }

  Future<void> _quickAdd(String name) async {
    final f = FoodDb.byName(name);
    if (f == null) return;
    final g = await _pickPortion(f);
    if (g == null || g <= 0) return;
    final e = f.toEntry(g);
    app.addFood(FoodEntry(e.name, e.grams, e.kcal, e.protein, e.carbs, e.fat, meal: defaultMealFor(DateTime.now()), time: _nowMin));
    app.touchFoodRecent(name);
    setState(() {});
  }

  Future<void> _openRecipes() async {
    final t = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => RecipesPage(presetMeal: defaultMealFor(DateTime.now()))));
    if (t != null && t.isNotEmpty) {
      _ctl.text = t;
      if (mounted) setState(() {});
    }
  }

  Widget _mealSection(String meal, List<FoodEntry> all) {
    final idxs = <int>[for (var i = 0; i < all.length; i++) if (_mealOf(all[i]) == meal) i];
    if (idxs.isEmpty) return const SizedBox.shrink();
    final items = [for (final i in idxs) all[i]];
    final kcal = items.fold(0, (a, b) => a + b.kcal);
    final cost = app.mealCostOn(_d, meal);
    final times = items.map((e) => e.time).where((t) => t >= 0).toList()..sort();
    final first = times.isEmpty ? '' : items.firstWhere((e) => e.time == times.first).timeText;
    final last = times.isEmpty ? '' : items.firstWhere((e) => e.time == times.last).timeText;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
          child: Row(children: [
            Text(mealNames[meal]!, style: fs(15, w: FontWeight.w700)),
            const SizedBox(width: 8),
            if (first.isNotEmpty)
              Text(first == last ? first : '$first–$last', style: fs(11.5, color: C.muted)),
            const Spacer(),
            Text('$kcal kcal', style: fs(12.5, color: C.ink)),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => _editCost(meal),
              child: FmTag(cost == 0 ? '+ 记开销' : '¥${(cost / 100).toStringAsFixed(2)}', kind: cost == 0 ? FmTagKind.info : FmTagKind.accent),
            ),
          ]),
        ),
        FmCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            for (final i in idxs)
              InkWell(
                onTap: () => _editEntry(i, all[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    _mealIcon(meal),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(all[i].name, style: fs(14.5, w: FontWeight.w500)),
                        Text(
                            '${all[i].grams.round()} g${all[i].timeText.isEmpty ? '' : ' · ${all[i].timeText}'} · 蛋白 ${all[i].protein.round()} 碳水 ${all[i].carbs.round()} 脂肪 ${all[i].fat.round()}',
                            style: fs(11, color: C.muted)),
                      ]),
                    ),
                    Text('${all[i].kcal} kcal', style: fs(13, color: C.muted)),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        app.removeFood(i);
                        setState(() {});
                      },
                      child: FmIcon(FmIcons.close, size: 16, color: C.dim),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _mealIcon(String m) {
    final icon = switch (m) {
      'breakfast' => FmIcons.sparkle,
      'lunch' => FmIcons.meal,
      'dinner' => FmIcons.sleep,
      _ => FmIcons.heart,
    };
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(10)),
      child: FmIcon(icon, size: 16, color: C.muted),
    );
  }
}
