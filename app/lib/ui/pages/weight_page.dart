import 'package:flutter/material.dart';

import '../../state.dart';
import '../icons.dart';
import '../theme.dart';
import 'trend_page.dart';

/// 体重趋势独立页：从首页体重方卡进入，复用 TrendPage 的曲线与记录。
class WeightTrendPage extends StatelessWidget {
  const WeightTrendPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: FmIcon(FmIcons.back, size: 20, color: C.ink),
                ),
              ),
              const SizedBox(width: 2),
              Text('体重趋势', style: fs(16, w: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: () => showWeightDialog(context),
                child: Text('记录', style: fs(13, color: C.amber, w: FontWeight.w600)),
              ),
              const SizedBox(width: 4),
            ]),
          ),
          Container(height: 1, color: C.line),
          const Expanded(
            child: Center(
              child: SizedBox(
                width: 840,
                child: TrendPage(),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// 记录体重弹窗（首页体重卡与体重趋势页共用）。
Future<void> showWeightDialog(BuildContext context) async {
  final tc = TextEditingController(text: app.bodyweight.toStringAsFixed(1));
  final v = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.card,
      title: const Text('记录体重（公斤）'),
      content: TextField(
        controller: tc,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(hintText: '例如 76.8'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: C.orange,
              foregroundColor: C.onEmber,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(C.rBtn))),
          onPressed: () => Navigator.pop(ctx, tc.text),
          child: const Text('保存'),
        ),
      ],
    ),
  );
  if (v != null) {
    final kg = double.tryParse(v);
    if (kg != null && kg > 20 && kg < 300) app.setWeight(kg);
  }
}
