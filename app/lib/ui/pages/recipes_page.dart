import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../state.dart';
import '../theme.dart';
import '../brand.dart';
import '../icons.dart';
import '../../core/logic.dart';
import '../../core/food_db.dart';
import '../../core/recipes.dart';

/// 食谱推荐 / 我的食谱包 / 导入 / AI 提示词 / SOP。
class RecipesPage extends StatefulWidget {
  final String presetMeal;
  const RecipesPage({super.key, this.presetMeal = ''});
  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> {
  late String _meal = widget.presetMeal;
  final Set<String> _tags = {};
  int? _budgetCents;
  int _batch = 0;
  static const _tagList = ['减脂', '增肌', '高蛋白', '控糖', '清淡', '家常', '加餐'];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final all = app.recRecipes(meal: _meal.isEmpty ? null : _meal, tags: _tags, budgetCents: _budgetCents);
        final total = all.length;
        final pages = total == 0 ? 1 : ((total + 3) ~/ 4);
        final b = _batch % pages;
        final shown = all.skip(b * 4).take(4).toList();
        return Scaffold(
          backgroundColor: C.bg,
          appBar: AppBar(
            backgroundColor: C.bg,
            title: Text('食谱推荐', style: fs(17, w: FontWeight.w700)),
            actions: [
              IconButton(
                tooltip: '量词标准',
                onPressed: _unitsSheet,
                icon: FmIcon(FmIcons.edit, size: 20, color: C.muted),
              ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
            Text('推荐只帮你决定吃什么，点「填入输入栏」后仍需自己确认记一笔，不会自动入账。',
                style: fs(12, color: C.muted)),
            const SizedBox(height: 10),
            _filterCard(),
            const SizedBox(height: 14),
            Row(children: [
              Text('推荐', style: fs(15, w: FontWeight.w700)),
              const SizedBox(width: 8),
              Text('$total 条', style: fs(12, color: C.muted)),
              const Spacer(),
              TextButton(
                onPressed: total == 0 ? null : () => setState(() => _batch++),
                child: Text('换一批', style: fs(13, color: C.orange, w: FontWeight.w600)),
              ),
            ]),
            if (shown.isEmpty)
              FmCard(child: Text('这个筛选下暂时没有食谱，放宽标签或餐次试试。', style: fs(13, color: C.muted)))
            else
              for (final r in shown) Padding(padding: const EdgeInsets.only(bottom: 10), child: _recipeCard(r)),
            const SizedBox(height: 8),
            _actionRow(),
            const SizedBox(height: 14),
            Row(children: [
              Text('我的食谱包', style: fs(15, w: FontWeight.w700)),
              const Spacer(),
              Text('内置 5 个参考包', style: fs(11.5, color: C.muted)),
            ]),
            const SizedBox(height: 8),
            for (final p in app.allRecipePacks()) _packTile(p),
            const SizedBox(height: 10),
            _sopCard(),
          ]),
        );
      },
    );
  }

  Widget _filterCard() {
    return FmCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('餐次', style: fs(12, color: C.muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FmChip('不限', on: _meal.isEmpty, onTap: () => setState(() => _meal = '')),
          for (final m in mealKeys) FmChip(mealNames[m]!, on: _meal == m, onTap: () => setState(() => _meal = m)),
        ]),
        const SizedBox(height: 10),
        Text('标签', style: fs(12, color: C.muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in _tagList)
            FmChip(t, on: _tags.contains(t), onTap: () => setState(() => _tags.contains(t) ? _tags.remove(t) : _tags.add(t))),
        ]),
        const SizedBox(height: 10),
        Text('餐费预算（只筛选，不改记账）', style: fs(12, color: C.muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          FmChip('不限', on: _budgetCents == null, onTap: () => setState(() => _budgetCents = null)),
          for (final v in [1500, 2500, 4000, 6000])
            FmChip('¥${(v / 100).toStringAsFixed(0)}', on: _budgetCents == v, onTap: () => setState(() => _budgetCents = v)),
        ]),
      ]),
    );
  }

  Widget _recipeCard(RecipeLine r) {
    final fav = app.recipeFavorites.contains(r.title);
    final meal = r.meal.isEmpty ? '' : (mealNames[r.meal] ?? r.meal);
    return FmCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(r.title, style: fs(15.5, w: FontWeight.w700))),
          if (r.kcal == null && !r.ings.any((e) => e.matched))
            FmTag('营养未知', kind: FmTagKind.info)
          else
            Text('${r.kcalEff} kcal', style: fs(14, w: FontWeight.w700, color: C.orange)),
        ]),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 4, children: [
          if (meal.isNotEmpty) FmTag(meal, kind: FmTagKind.info),
          for (final t in r.tags) FmTag(t, kind: FmTagKind.accent),
          FmTag(r.priceCents == null ? '未标价' : '¥${(r.priceCents! / 100).toStringAsFixed(2)}',
              kind: r.priceCents == null ? FmTagKind.info : FmTagKind.ok),
        ]),
        const SizedBox(height: 6),
        Text('${r.ingredients}', style: fs(13, color: C.ink)),
        const SizedBox(height: 2),
        Text('蛋白 ${r.pEff.toStringAsFixed(0)} · 碳水 ${r.cEff.toStringAsFixed(0)} · 脂肪 ${r.fEff.toStringAsFixed(0)}'
            '${r.matchedAll ? '' : '（部分食材未匹配，按已匹配计算）'}',
            style: fs(11.5, color: C.muted)),
        if (r.note.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(r.note, style: fs(11.5, color: C.muted)),
        ],
        if (r.tags.any((t) => t == '控糖' || t == '病号' || t == '清淡'))
          Padding(padding: const EdgeInsets.only(top: 4), child: Text('日常饮食参考，请遵医嘱', style: fs(11, color: C.warn))),
        const SizedBox(height: 6),
        Row(children: [
          TextButton(
            onPressed: () => setState(() => app.toggleRecipeFavorite(r.title)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              FmIcon(FmIcons.heart, size: 15, color: fav ? C.orange : C.muted),
              const SizedBox(width: 4),
              Text(fav ? '已收藏' : '收藏', style: fs(12.5, color: fav ? C.orange : C.muted)),
            ]),
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(r.ingredients),
            child: Text('填入输入栏', style: fs(12.5, color: C.orange)),
          ),
        ]),
      ]),
    );
  }

  Widget _actionRow() => Row(children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _importSheet,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FmIcon(FmIcons.plus, size: 16, color: C.ink),
              const SizedBox(width: 6),
              const Text('导入食谱'),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
            onPressed: _aiPromptSheet,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FmIcon(FmIcons.sparkle, size: 16, color: C.onEmber),
              const SizedBox(width: 6),
              const Text('AI 制作食谱'),
            ]),
          ),
        ),
      ]);

  Widget _packTile(RecipePack p) {
    final custom = !p.builtin;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FmCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(p.name, style: fs(14, w: FontWeight.w600)),
                const SizedBox(width: 6),
                FmTag(p.builtin ? '内置' : '已导入', kind: p.builtin ? FmTagKind.info : FmTagKind.ok),
                if (p.favorite) Padding(padding: const EdgeInsets.only(left: 6), child: FmIcon(FmIcons.heart, size: 13, color: C.orange)),
              ]),
              const SizedBox(height: 2),
              Text('${p.lines.length} 条${p.goalTag.isEmpty ? '' : ' · ${p.goalTag}'}', style: fs(11.5, color: C.muted)),
              if (p.note.isNotEmpty) Text(p.note, style: fs(11, color: C.dim)),
            ]),
          ),
          Switch(
            value: p.enabled,
            activeColor: C.orange,
            onChanged: (v) => setState(() => app.setRecipeEnabled(p, v)),
          ),
          if (custom)
            IconButton(
              tooltip: '删除',
              onPressed: () => setState(() {
                app.deleteRecipePack(p);
              }),
              icon: FmIcon(FmIcons.close, size: 17, color: C.muted),
            ),
        ]),
      ),
    );
  }

  Widget _sopCard() => FmCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            FmIcon(FmIcons.check, size: 16, color: C.ok),
            const SizedBox(width: 6),
            Text('食谱制作与导入 SOP', style: fs(14, w: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          Text(
              '1 设目标/天数/餐次/预算 → 2 点「AI 制作食谱」复制提示词 → 3 粘贴给外部 AI 生成 → '
              '4 把结果整段粘回「导入食谱」→ 5 预览确认（未匹配食材可新建或忽略）→ 6 保存为食谱包 → '
              '7 在「推荐」筛选并填入输入栏，自己确认记一笔。\n营养以 App 食物库计算为准，外部 AI 给的热量只作参考；未匹配的食材不会伪造数据。',
              style: fs(12, color: C.muted, h: 1.5)),
        ]),
      );

  // ---------- 导入 ----------
  Future<void> _importSheet() async {
    final ctl = TextEditingController();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final text = ctl.text;
        final res = text.trim().isEmpty ? null : parseRecipePack(text, unitGrams: (f, u) => app.unitGramsFor(f, u));
        final pack = res == null ? null : res[0] as RecipePack?;
        final errs = res == null ? <String>[] : res[1] as List<String>;
        return Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('导入食谱包', style: fs(17, w: FontWeight.w700)),
              const Spacer(),
              GestureDetector(onTap: () => Navigator.pop(ctx), child: FmIcon(FmIcons.close, size: 20, color: C.muted)),
            ]),
            const SizedBox(height: 4),
            Text('按标准文本格式粘贴：# 食谱包：名称 开头，每行「餐次 | 名称 | 食材分量 | 热量 | 蛋白 碳水 脂肪 | 金额 | 标签 | 备注」。',
                style: fs(11.5, color: C.muted)),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: TextField(
                controller: ctl,
                maxLines: null,
                style: fs(12.5, h: 1.4),
                onChanged: (_) => setS(() {}),
                decoration: const InputDecoration(
                    hintText: '# 食谱包：我的减脂餐\n# 目标/标签：减脂,高蛋白\n早餐 | 鸡蛋牛奶 | 鸡蛋2个 牛奶250ml | 300 | 20 12 15 | 6 | 高蛋白 |'),
              ),
            ),
            if (res != null) ...[
              const SizedBox(height: 8),
              if (pack != null) ...[
                Text('预览：${pack.name}', style: fs(13.5, w: FontWeight.w700)),
                Text('共 ${pack.lines.length} 行，其中 ${pack.lines.where((l) => !l.matchedAll).length} 行含未匹配食材',
                    style: fs(12, color: pack.lines.where((l) => !l.matchedAll).isNotEmpty ? C.warn : C.muted)),
                if (pack.lines.where((l) => !l.matchedAll).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                        '未匹配：${pack.lines.expand((l) => l.ings).where((e) => !e.matched).map((e) => e.raw).toSet().take(6).join('、')}',
                        style: fs(11.5, color: C.warn)),
                  ),
              ],
              for (final e in errs) Text('· $e', style: fs(11.5, color: C.warn)),
            ],
            const SizedBox(height: 8),
            Row(children: [
              TextButton(
                onPressed: () {
                  ctl.text = _samplePack();
                  setS(() {});
                },
                child: Text('填入示例', style: fs(12.5, color: C.muted)),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
                onPressed: pack == null
                    ? null
                    : () {
                        final r = app.importRecipePack(text, overwrite: true);
                        final p = r[0] as RecipePack?;
                        if (p != null) {
                          Navigator.pop(ctx);
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已导入食谱包「${p.name}」')));
                        }
                      },
                child: const Text('确认导入'),
              ),
            ]),
          ]),
        );
      }),
    );
    ctl.dispose();
  }

  String _samplePack() => '# 食谱包：我的减脂餐\n'
      '# 目标/标签：减脂,高蛋白\n'
      '# 说明：日常参考，非医疗建议\n'
      '早餐 | 鸡蛋牛奶 | 鸡蛋2个 纯牛奶1盒 | 300 | 20 12 15 | 6 | 减脂,高蛋白 | 简单\n'
      '午餐 | 鸡胸肉饭 | 鸡胸肉120g 米饭1碗 西兰花200g | 450 | 40 45 8 | 15 | 减脂,高蛋白 | \n'
      '晚餐 | 清蒸鱼青菜 | 清蒸鱼1份 炒青菜1份 | 350 | 30 12 18 | 20 | 减脂 | ';

  // ---------- AI 提示词 ----------
  Future<void> _aiPromptSheet() async {
    final goalCtl = TextEditingController(text: '减脂');
    final daysCtl = TextEditingController(text: '3');
    final budgetCtl = TextEditingController(text: '20');
    final kcalCtl = TextEditingController(text: '');
    final avoidCtl = TextEditingController(text: '');
    final extraCtl = TextEditingController(text: '');
    final meals = <String>{'breakfast', 'lunch', 'dinner'};
    var prompt = '';
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        prompt = buildRecipePrompt(
          goal: goalCtl.text.trim(),
          days: int.tryParse(daysCtl.text.trim()) ?? 3,
          meals: meals,
          budgetPerMeal: double.tryParse(budgetCtl.text.trim()),
          kcalNote: kcalCtl.text.trim(),
          avoid: avoidCtl.text.trim(),
          extra: extraCtl.text.trim(),
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('AI 制作食谱', style: fs(17, w: FontWeight.w700)),
              const Spacer(),
              GestureDetector(onTap: () => Navigator.pop(ctx), child: FmIcon(FmIcons.close, size: 20, color: C.muted)),
            ]),
            const SizedBox(height: 4),
            Text('填参数 → 复制提示词 → 给外部 AI 生成 → 把结果粘回「导入食谱」。', style: fs(11.5, color: C.muted)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _f('目标/标签', goalCtl, '减脂')),
              const SizedBox(width: 8),
              Expanded(child: _f('天数', daysCtl, '3', num: true)),
            ]),
            Row(children: [
              Expanded(child: _f('每餐预算 ¥（可空）', budgetCtl, '20', num: true)),
              const SizedBox(width: 8),
              Expanded(child: _f('营养参考（可空）', kcalCtl, '如 500kcal/餐')),
            ]),
            _f('忌口（可空）', avoidCtl, '不吃香菜'),
            _f('其他要求（可空）', extraCtl, '快手、微波炉'),
            const SizedBox(height: 4),
            Wrap(spacing: 8, children: [
              for (final m in mealKeys)
                FmChip(mealNames[m]!, on: meals.contains(m), onTap: () => setS(() => meals.contains(m) ? meals.remove(m) : meals.add(m))),
            ]),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 150),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: C.card2, borderRadius: BorderRadius.circular(12)),
                child: SingleChildScrollView(
                  child: Text(prompt, style: fs(11.5, color: C.muted, h: 1.45)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              OutlinedButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: prompt));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('提示词已复制')));
                },
                child: const Text('复制提示词'),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.orange, foregroundColor: C.onEmber),
                onPressed: () {
                  Navigator.pop(ctx);
                  _importSheet();
                },
                child: const Text('去导入'),
              ),
            ]),
          ]),
        );
      }),
    );
    goalCtl.dispose();
    daysCtl.dispose();
    budgetCtl.dispose();
    kcalCtl.dispose();
    avoidCtl.dispose();
    extraCtl.dispose();
  }

  Widget _f(String label, TextEditingController ctl, String hint, {bool num = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: TextField(
          controller: ctl,
          keyboardType: num ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          style: fs(13.5),
          decoration: InputDecoration(labelText: label, hintText: hint, isDense: true),
        ),
      );

  // ---------- 量词标准 ----------
  Future<void> _unitsSheet() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('量词标准', style: fs(17, w: FontWeight.w700)),
                const Spacer(),
                GestureDetector(onTap: () => Navigator.pop(ctx), child: FmIcon(FmIcons.close, size: 20, color: C.muted)),
              ]),
              const SizedBox(height: 4),
              Text('1 个 / 1 碗算多少克。优先顺序：按食物单独设置 > 食物自带 > 这里 > 内置默认。', style: fs(11.5, color: C.muted)),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(children: [
                    for (final u in commonUnits)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(children: [
                          SizedBox(width: 48, child: Text(u, style: fs(14.5, w: FontWeight.w600))),
                          Text('1$u =', style: fs(12.5, color: C.muted)),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 72,
                            child: TextField(
                              controller: TextEditingController(
                                  text: '${app.unitOverrides[u] ?? builtinUnitGrams[u] ?? 100}'),
                              style: fs(13.5),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(suffixText: 'g', isDense: true),
                              onSubmitted: (v) {
                                final g = int.tryParse(v.trim());
                                if (g != null && g > 0) app.setUnitOverride(unit: u, grams: g);
                                setS(() {});
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (app.unitOverrides.containsKey(u))
                            GestureDetector(
                              onTap: () {
                                app.clearUnitOverride(unit: u);
                                setS(() {});
                              },
                              child: Text('恢复默认', style: fs(12, color: C.orange)),
                            ),
                        ]),
                      ),
                  ]),
                ),
              ),
            ]),
          )),
    );
  }
}
