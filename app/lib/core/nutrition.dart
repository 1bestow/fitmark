/// 每日目标推算：Mifflin-St Jeor BMR × 活动水平 − 减脂缺口。
///
/// 口径与产品设计方案 5.6 节一致：
/// - 男 BMR = 10×体重 + 6.25×身高 − 5×年龄 + 5；女 = 同式 − 161
/// - 目标 T = BMR × PAL（不含训练消耗 E，E 在三线里单列）
/// - 缺口 = 每周减重 kg × 7700 / 7
/// - 安全下限：不低于 BMR，且女 ≥ 1200、男 ≥ 1500；不够时自动降档速度（0.75→0.5→0.25→维持）
class TargetPlan {
  final bool ready;
  final String? reason;

  /// 四舍五入后的整数（界面直接用）。
  final int bmr;
  final double pal;
  final int tdee;
  final int deficit;
  final int target;

  /// 实际采用的速度（kg/周），可能因安全下限被降档。
  final double speedKg;
  final bool adjusted;
  final int protein;
  final int carbs;
  final int fat;
  final double bmi;
  final String formula;

  const TargetPlan({
    required this.ready,
    this.reason,
    this.bmr = 0,
    this.pal = 0,
    this.tdee = 0,
    this.deficit = 0,
    this.target = 0,
    this.speedKg = 0,
    this.adjusted = false,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.bmi = 0,
    this.formula = '',
  });

  static const notReady = TargetPlan(ready: false, reason: '先补全身体资料');
}

const activityNames = ['久坐', '轻活动', '中等活动', '高活动', '极高活动'];
const activityHints = ['几乎不运动', '每周 1–3 次', '每周 3–5 次', '每周 6–7 次', '体力劳动或一天两练'];
const activityPals = [1.2, 1.375, 1.55, 1.725, 1.9];

/// 可选的每周减重速度（kg/周）。0 表示维持。
const speedOptions = [0.0, 0.25, 0.5, 0.75];

TargetPlan computeTargetPlan({
  required bool female,
  required double weightKg,
  required double heightCm,
  required int age,
  required int activity,
  required double speedKg,
  required double goalWeight,
}) {
  if (weightKg <= 0 || heightCm <= 0 || age <= 0) {
    return TargetPlan.notReady;
  }
  final a = activity.clamp(0, activityPals.length - 1);
  final pal = activityPals[a];
  final bmrRaw = 10 * weightKg + 6.25 * heightCm - 5 * age + (female ? -161 : 5);
  final bmr = bmrRaw.round();
  final tdee = (bmr * pal).round();
  final floor = bmr > (female ? 1200 : 1500) ? bmr : (female ? 1200 : 1500);

  // 只有目标体重低于当前体重且选了减重速度时才有缺口。
  final wantsLose = goalWeight > 0 && goalWeight < weightKg && speedKg > 0;
  double applied = wantsLose ? speedKg : 0;

  List<double> candidates() {
    if (!wantsLose) return const [0];
    final out = <double>[applied];
    for (final s in const [0.75, 0.5, 0.25, 0.0]) {
      if (s < applied - 1e-9) out.add(s);
    }
    return out;
  }

  int deficit = 0;
  int target = tdee;
  var adjusted = false;
  var floored = false;
  final wantSpeed = applied;
  for (final s in candidates()) {
    final g = (s * 7700 / 7).round();
    final t = tdee - g;
    if (t >= floor) {
      deficit = g;
      target = t;
      if (s < wantSpeed - 1e-9) adjusted = true;
      applied = s;
      break;
    }
    if (s == 0.0) {
      // 连维持都低于安全下限，才用下限兜底。
      deficit = 0;
      target = floor;
      adjusted = true;
      floored = true;
      applied = 0;
      break;
    }
  }
  if (target < floor) target = floor;

  final bmi = weightKg / ((heightCm / 100) * (heightCm / 100));
  // 蛋白质 1.8 g/kg（BMI≥30 用调整体重 = 理想体重 + 0.25×超重），脂肪 0.8 g/kg，其余给碳水。
  final double refWeight;
  if (bmi >= 30) {
    final ideal = (heightCm - 100) * (female ? 0.9 : 1.0);
    refWeight = ideal > 0 ? ideal + (weightKg - ideal) * 0.25 : weightKg;
  } else {
    refWeight = weightKg;
  }
  final protein = (refWeight * 1.8).round();
  final fat = (refWeight * 0.8).round();
  final carbKcal = target - protein * 4 - fat * 9;
  final carbs = carbKcal > 0 ? (carbKcal / 4).round() : 0;

  final notes = <String>[];
  if (wantSpeed > applied + 1e-9) {
    notes.add(applied <= 0
        ? '已自动降到维持'
        : '速度已自动降到 ${applied.toStringAsFixed(2)} kg/周');
  }
  if (floored) notes.add('已按安全下限 $floor kcal 兜底');
  final formula =
      'BMR $bmr × 活动 ${pal.toStringAsFixed(pal == 1.2 ? 1 : 3)} = $tdee；'
      '${deficit > 0 ? '缺口 −$deficit（${applied.toStringAsFixed(2)} kg/周）' : '维持'}；'
      '目标 $target kcal${notes.isEmpty ? '' : '（${notes.join('，')}）'}';

  return TargetPlan(
    ready: true,
    bmr: bmr,
    pal: pal,
    tdee: tdee,
    deficit: deficit,
    target: target,
    speedKg: applied,
    adjusted: adjusted,
    protein: protein,
    carbs: carbs,
    fat: fat,
    bmi: bmi,
    formula: formula,
  );
}
