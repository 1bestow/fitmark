/**
 * 刻练 FitMark 计划引擎
 *
 * 设计口径（与 docs/产品设计方案.md 6.12 / 7.10 对应）：
 *   1. 目标决定剂量模板：周组数区间、单组次数、强度、组间休息、每组耗时；
 *   2. 器械决定动作替换：无器械用自重变式，哑铃用哑铃变式；
 *   3. 时长反算出实际组数：先降组，仍超则砍动作，最后按总量复算；
 *   4. 重量读历史记录：无记录才用体重比例估算，并标记「估算」；
 *   5. 进阶/减载只有一张决策表：建议值可浮动，硬上限只拦异常。
 *
 * 纯函数、无依赖、可在 Node 与浏览器中直接复用。
 */

/** 每肌群周组数区间（组/周），来自 7.10 剂量表 */
export const WEEKLY_SETS = {
  strength: [12, 18],
  hyper: [10, 20],
  maintain: [6, 10],
  timebox: [8, 12],
};

/** 目标模板：单组次数、强度%、组间休息秒、每组耗时分钟 */
export const DOSAGE = {
  strength: { name: '追力量', sets: 4, reps: [3, 5], pct: [82, 90], rest: 180, perSet: 0.9, note: 'RIR 1–2' },
  hyper: { name: '传统增肌', sets: 4, reps: [8, 12], pct: [60, 75], rest: 90, perSet: 0.6, note: '固定次数区间，达标进阶' },
  maintain: { name: '保持状态', sets: 3, reps: [8, 12], pct: [60, 70], rest: 90, perSet: 0.6, note: '不主动进阶' },
  timebox: { name: '时间少', sets: 3, reps: [10, 15], pct: [55, 65], rest: 45, perSet: 0.8, note: '循环/超级组' },
};

/** 同一动作的重量进阶幅度：上肢 +2.5 kg，下肢 +5 kg */
export const STEP = { upper: 2.5, lower: 5 };

/** 候选动作（最小可用库，真实产品由 600+ 动作库替换） */
export const EXERCISES = {
  背: [
    { n: '高位下拉', ratio: 0.55, alt: '弹力带下拉', limb: 'upper' },
    { n: '坐姿划船', ratio: 0.5, alt: '弹力带划船', limb: 'upper' },
    { n: '引体向上', ratio: 0.9, bw: true, limb: 'upper' },
    { n: '哑铃单臂划船', ratio: 0.3, dumb: '哑铃单臂划船', limb: 'upper' },
  ],
  胸: [
    { n: '卧推', ratio: 0.6, alt: '俯卧撑', limb: 'upper' },
    { n: '上斜哑铃推', ratio: 0.25, dumb: '上斜哑铃推', limb: 'upper' },
    { n: '双杠臂屈伸', ratio: 0.5, bw: true, limb: 'upper' },
    { n: '哑铃飞鸟', ratio: 0.15, dumb: '哑铃飞鸟', limb: 'upper' },
  ],
  腿: [
    { n: '深蹲', ratio: 0.75, alt: '箭步蹲', limb: 'lower' },
    { n: '腿举', ratio: 1.6, limb: 'lower' },
    { n: '罗马尼亚硬拉', ratio: 0.7, alt: '臀桥', limb: 'lower' },
    { n: '哑铃箭步蹲', ratio: 0.2, dumb: '哑铃箭步蹲', limb: 'lower' },
  ],
  肩: [
    { n: '哑铃侧平举', ratio: 0.1, dumb: '哑铃侧平举', limb: 'upper' },
    { n: '站姿推举', ratio: 0.35, alt: '俯身撑体推举', limb: 'upper' },
    { n: '面拉', ratio: 0.25, alt: '弹力带面拉', limb: 'upper' },
    { n: '哑铃前平举', ratio: 0.1, dumb: '哑铃前平举', limb: 'upper' },
  ],
};

export const EQUIP_LABEL = { none: '无器械', dumb: '哑铃', bar: '杠铃', gym: '健身房' };

const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
const round2 = (v) => Math.round(v * 2) / 2;

/**
 * 单个动作的预计分钟：组数 × 每组耗时 + 组间休息 + 换动作/装片 2 分钟。
 * 反算时必须把全部耗时项算进去，否则「时间够」只是错觉。
 */
export function estimateBlock(block, goal) {
  const g = DOSAGE[goal];
  return block.sets * g.perSet + (block.sets - 1) * (g.rest / 60) + 2;
}

/** 整份计划的预计分钟（含 6 分钟热身） */
export function estimateMinutes(plan) {
  const g = DOSAGE[plan.goal];
  const work = plan.blocks.reduce((a, b) => a + estimateBlock(b, plan.goal), 0);
  return Math.round(6 + work);
}

/**
 * 按历史定重量。
 * @param {{goal:string, limb:'upper'|'lower', last?:number, best?:number, status?:'good'|'normal'|'bad', pain?:boolean}} ctx
 */
export function nextWeight(ctx) {
  const { goal, limb = 'upper', last = 0, best = 0, status = 'normal', pain = false } = ctx;
  if (!last) {
    // 无记录 → 体重比例估算（由调用方给 base），这里只标记来源
    return { src: 'estimate', delta: 0 };
  }
  if (pain) {
    // 决策表第 1 条：疼痛优先，−20%，无论目标
    const w = round2(last * 0.8);
    return { src: 'history', weight: w, delta: w - last, reason: '上次该动作疼痛，降 20%' };
  }
  let w = last;
  if (goal === 'strength') w = round2(last * 1.025);
  if (status === 'good') w = round2(w * 1.025);
  if (status === 'bad') w = round2(w * 0.9);
  // 硬上限：不得超过历史最佳 105%（拦异常记录，不是常规叠乘）
  if (best > 0 && w > round2(best * 1.05)) {
    w = round2(best * 1.05);
    return { src: 'history', weight: w, delta: w - last, capped: true, reason: '超过历史最佳 105%，退回并提示核对' };
  }
  return { src: 'history', weight: w, delta: w - last, reason: status === 'bad' ? '今日状态差，降 10%' : '按历史记录' };
}

/**
 * 生成一份计划。
 * @param {{focus:string, goal:string, equip:'none'|'dumb'|'bar'|'gym', dur:number, status?:string}} cfg
 * @param {{history?:Record<string,{last?:number,best?:number}>, bodyWeight?:number}} [hist]
 */
export function buildPlan(cfg, hist = {}) {
  const g = DOSAGE[cfg.goal];
  const bodyWeight = hist.bodyWeight ?? 70;
  const history = hist.history ?? {};
  const pool = cfg.focus === '全身'
    ? [...EXERCISES.腿, ...EXERCISES.胸].slice(0, 4)
    : EXERCISES[cfg.focus] ?? EXERCISES.背;
  const take = cfg.goal === 'strength' ? 3 : cfg.goal === 'maintain' ? 2 : 4;
  const budget = cfg.dur - 6; // 去掉热身

  const blocks = [];
  let used = 0;

  for (const ex of pool.slice(0, take)) {
    let sets = g.sets;
    let per = sets * g.perSet + (sets - 1) * (g.rest / 60) + 2;
    while (used + per > budget && sets > 2) {
      sets -= 1;
      per = sets * g.perSet + (sets - 1) * (g.rest / 60) + 2;
    }
    if (used + per > budget && blocks.length >= 1) continue; // 时间不够就砍掉这个动作
    used += per;

    let name = ex.n;
    if (cfg.equip === 'none' && !ex.bw && ex.alt) name = ex.alt;
    if (cfg.equip === 'dumb' && ex.dumb) name = ex.dumb;

    const rec = history[name] ?? history[ex.n] ?? {};
    const { src, weight } = resolveWeight(ex, cfg, rec, bodyWeight, g);

    blocks.push({
      name,
      base: ex.n,
      sets,
      reps: `${g.reps[0]}–${g.reps[1]}`,
      weight,
      weightSrc: src,
      last: rec.last ?? null,
      rest: g.rest,
      limb: ex.limb,
      opt: false,
    });
  }

  const plan = {
    focus: cfg.focus,
    goal: cfg.goal,
    equip: cfg.equip,
    dur: cfg.dur,
    status: cfg.status ?? 'normal',
    blocks,
  };
  plan.est = estimateMinutes(plan);
  plan.sets = blocks.reduce((a, b) => a + b.sets, 0);

  // 反算到底仍超时：砍动作直到装得下（至少留 2 个动作）
  while (plan.est > cfg.dur && blocks.length > 2) {
    blocks.pop();
    plan.est = estimateMinutes(plan);
    plan.sets = blocks.reduce((a, b) => a + b.sets, 0);
  }
  return plan;
}

function resolveWeight(ex, cfg, rec, bodyWeight, g) {
  if (ex.bw) return { src: 'bodyweight', weight: 0 };
  const base = rec.last || round2(bodyWeight * ex.ratio);
  const w = nextWeight({ goal: cfg.goal, limb: ex.limb, last: base, best: rec.best ?? 0, status: cfg.status });
  return { src: rec.last ? 'history' : 'estimate', weight: w.weight ?? base };
}

/**
 * 训练完成后的进阶/减载判定（6.12 决策表），返回单条建议。
 * @param {{completedRatio:number, rpe?:number, pain?:boolean, deviated?:boolean,
 *          weeksOverVolume?:boolean, daysSinceLast?:number}} r
 */
export function progressDecision(r) {
  const { completedRatio = 1, rpe = 7, pain = false, deviated = false, weeksOverVolume = false, daysSinceLast = 0 } = r;
  if (pain) return { id: 1, action: 'deload', weightDeltaPct: -20, note: '因上次疼痛降载，连续 2 次则换动作并提示就医' };
  if (daysSinceLast > 14) return { id: 8, action: 'deload', weightDeltaPct: -10, note: '久未训练，回测起点降 10%' };
  if (weeksOverVolume) return { id: 7, action: 'hint', note: '某肌群周容量连续 2 周 >20 组，提示减量，不自动改计划' };
  if (completedRatio >= 1 && !deviated && rpe <= 6) return { id: 5, action: 'add_set', setDelta: 1, note: '努力度偏低，意图组数 +1（周容量上限 20 组）' };
  if (rpe >= 9 || completedRatio <= 0.5) return { id: 6, action: 'decrease_set', setDeltaPct: -20, note: '努力度偏高，下次组数 −20%（只减一次）' };
  if (completedRatio >= 1 && !deviated) return { id: 2, action: 'add_weight', weightStep: 'next', note: '达到次数上限，按上肢 +2.5 / 下肢 +5 kg 进阶' };
  return { id: 3, action: 'hold', note: '未达上限但达下限，维持原重量' };
}

/**
 * 日预算与缺口（5.1 口径）：
 *   B = T + E − G    预算 = 消耗 + 训练 − 目标缺口
 *   gap = (T + E) − I  吃练缺口
 *   remaining = B − I  还可吃
 */
export function dailyBudget({ tdee, exercise = 0, deficit = 500, intake = 0 }) {
  const budget = tdee + exercise - deficit;
  const gap = tdee + exercise - intake;
  return { budget, gap, remaining: budget - intake };
}

/** 滚动窗口内某动作/肌群的已记录组数（默认 14 天，含自重与补录） */
export function weeklySets(records, { today, windowDays = 14 } = {}) {
  const end = today ? new Date(today) : new Date();
  const start = new Date(end.getTime() - windowDays * 86400000);
  return records
    .filter((r) => new Date(r.date) >= start && new Date(r.date) <= end)
    .reduce((a, r) => a + (Number(r.sets) || 0), 0);
}

/** 计划自检：返回不变量错误列表，空数组表示可用 */
export function validatePlan(plan) {
  const errors = [];
  if (!plan.blocks?.length) errors.push('计划没有动作');
  if ((plan.sets ?? 0) < 2) errors.push('总组数少于 2');
  if (plan.est > plan.dur) errors.push(`预计 ${plan.est} 分钟超过所选 ${plan.dur} 分钟`);
  for (const b of plan.blocks ?? []) {
    if (!b.name) errors.push('动作缺名称');
    if (b.sets < 2) errors.push(`${b.name} 组数少于 2`);
    if (b.weight < 0) errors.push(`${b.name} 重量为负`);
    if (b.weight > 0 && b.weight > 400) errors.push(`${b.name} 重量异常（>400kg）`);
  }
  return errors;
}

/** 周组数是否落在目标区间内 */
export function withinWeeklySets(goal, sets) {
  const [lo, hi] = WEEKLY_SETS[goal];
  return sets >= lo && sets <= clamp(hi, lo, 20);
}

export { clamp, round2 };
