import test from 'node:test';
import assert from 'node:assert/strict';
import {
  DOSAGE,
  WEEKLY_SETS,
  buildPlan,
  validatePlan,
  estimateMinutes,
  nextWeight,
  progressDecision,
  dailyBudget,
  weeklySets,
  withinWeeklySets,
} from '../index.js';

test('剂量表自洽：强度、休息、每组耗时都落在合理区间', () => {
  for (const [goal, g] of Object.entries(DOSAGE)) {
    assert.ok(g.reps[0] > 0 && g.reps[1] >= g.reps[0], `${goal} 次数区间`);
    assert.ok(g.pct[0] > 30 && g.pct[1] <= 95, `${goal} 强度区间`);
    assert.ok(g.rest >= 30 && g.rest <= 300, `${goal} 休息`);
    assert.ok(g.perSet > 0, `${goal} 每组耗时`);
  }
  assert.deepEqual(WEEKLY_SETS.hyper, [10, 20]);
  assert.deepEqual(WEEKLY_SETS.strength, [12, 18]);
});

test('计划引擎矩阵：任意 部位×目标×器械×时长 都能装进时间预算', () => {
  const focus = ['背', '胸', '腿', '肩', '全身'];
  const goals = Object.keys(DOSAGE);
  const equips = ['none', 'dumb', 'bar', 'gym'];
  const durs = [30, 40, 60, 90];
  let n = 0;
  for (const f of focus)
    for (const g of goals)
      for (const e of equips)
        for (const d of durs) {
          const plan = buildPlan({ focus: f, goal: g, equip: e, dur: d });
          const errors = validatePlan(plan);
          assert.deepEqual(errors, [], `${f}/${g}/${e}/${d} → ${errors.join('；')}`);
          assert.ok(plan.blocks.length >= 2, `${f}/${g}/${e}/${d} 至少 2 个动作`);
          assert.ok(plan.est <= d, `${f}/${g}/${e}/${d} 预计 ${plan.est} 分钟`);
          n += 1;
        }
  assert.equal(n, 5 * 4 * 4 * 4);
});

test('时长越长组数不减：同一目标下 90 分钟不会比 40 分钟少', () => {
  const a = buildPlan({ focus: '背', goal: 'hyper', equip: 'gym', dur: 40 });
  const b = buildPlan({ focus: '背', goal: 'hyper', equip: 'gym', dur: 90 });
  assert.ok(b.sets >= a.sets);
  assert.ok(b.est >= a.est);
});

test('器械替换：无器械时杠铃动作换成自重变式，重量归零', () => {
  const plan = buildPlan({ focus: '背', goal: 'hyper', equip: 'none', dur: 60 });
  assert.ok(plan.blocks.length > 0);
  assert.ok(plan.blocks.every((b) => b.weight >= 0));
  const bw = plan.blocks.find((b) => b.weightSrc === 'bodyweight');
  assert.ok(bw, '无器械计划里应至少有自重动作');
  assert.equal(bw.weight, 0);
});

test('无历史记录 → 按体重比例估算且标记 estimate', () => {
  const plan = buildPlan({ focus: '腿', goal: 'hyper', equip: 'gym', dur: 60 }, { bodyWeight: 80 });
  const back = plan.blocks.find((b) => b.weightSrc === 'estimate');
  assert.ok(back, '应出现估算重量');
  assert.ok(back.weight > 0);
});

test('有历史记录 → 沿用上次重量并标记 history', () => {
  const plan = buildPlan(
    { focus: '背', goal: 'hyper', equip: 'gym', dur: 60 },
    { history: { 高位下拉: { last: 60, best: 62.5 } } },
  );
  const row = plan.blocks.find((b) => b.name === '高位下拉');
  assert.equal(row.weightSrc, 'history');
  assert.equal(row.weight, 60);
  assert.equal(row.last, 60);
});

test('重量规则：疼痛 −20% 优先于一切', () => {
  const r = nextWeight({ goal: 'strength', last: 100, best: 110, status: 'good', pain: true });
  assert.equal(r.src, 'history');
  assert.equal(r.weight, 80);
  assert.equal(r.delta, -20);
});

test('重量规则：硬上限拦在历史最佳 105%', () => {
  const r = nextWeight({ goal: 'strength', last: 100, best: 90, status: 'good' });
  assert.equal(r.capped, true);
  assert.equal(r.weight, 94.5); // 90 × 1.05
  assert.ok(r.reason.includes('105%'));
});

test('重量规则：状态差降 10%，力量日按 2.5% 递增', () => {
  assert.equal(nextWeight({ goal: 'hyper', last: 40, status: 'bad' }).weight, 36);
  assert.equal(nextWeight({ goal: 'strength', last: 80, best: 200 }).weight, 82);
  assert.equal(nextWeight({ goal: 'hyper', last: 40, best: 200 }).weight, 40);
});

test('无记录时 nextWeight 要求调用方给比例估算', () => {
  assert.equal(nextWeight({ goal: 'hyper', last: 0 }).src, 'estimate');
});

test('日预算与缺口：B=T+E−G，gap=(T+E)−I，remaining=B−I', () => {
  const r = dailyBudget({ tdee: 1900, exercise: 310, deficit: 500, intake: 300 });
  assert.equal(r.budget, 1710);
  assert.equal(r.gap, 1910);
  assert.equal(r.remaining, 1410);
});

test('滚动周组数只统计窗口内的记录', () => {
  const today = '2026-12-10';
  const records = [
    { date: '2026-12-09', sets: 4 },
    { date: '2026-12-01', sets: 3 },
    { date: '2026-11-20', sets: 9 }, // 20 天前，出窗
  ];
  assert.equal(weeklySets(records, { today, windowDays: 14 }), 7);
});

test('周组数区间判定', () => {
  assert.equal(withinWeeklySets('hyper', 12), true);
  assert.equal(withinWeeklySets('hyper', 21), false);
  assert.equal(withinWeeklySets('maintain', 5), false);
});

test('进阶决策：疼痛最高优先级', () => {
  const d = progressDecision({ pain: true, completedRatio: 1, rpe: 9 });
  assert.equal(d.id, 1);
  assert.equal(d.action, 'deload');
  assert.equal(d.weightDeltaPct, -20);
});

test('进阶决策：久未训练降 10%', () => {
  const d = progressDecision({ daysSinceLast: 20 });
  assert.equal(d.id, 8);
  assert.equal(d.weightDeltaPct, -10);
});

test('进阶决策：全部完成且努力度偏低加一组', () => {
  const d = progressDecision({ completedRatio: 1, rpe: 6 });
  assert.equal(d.id, 5);
  assert.equal(d.setDelta, 1);
});

test('进阶决策：全部完成按次数上限进阶', () => {
  const d = progressDecision({ completedRatio: 1, rpe: 8 });
  assert.equal(d.id, 2);
  assert.equal(d.action, 'add_weight');
});

test('进阶决策：努力度过高或完成率过低减组', () => {
  assert.equal(progressDecision({ completedRatio: 1, rpe: 9 }).id, 6);
  assert.equal(progressDecision({ completedRatio: 0.4, rpe: 8 }).id, 6);
});

test('进阶决策：未达上限但达下限维持', () => {
  const d = progressDecision({ completedRatio: 0.8, rpe: 7 });
  assert.equal(d.id, 3);
  assert.equal(d.action, 'hold');
});

test('预计分钟含 6 分钟热身', () => {
  const plan = buildPlan({ focus: '肩', goal: 'timebox', equip: 'gym', dur: 40 });
  const work = plan.blocks.reduce(
    (a, b) => a + b.sets * DOSAGE.timebox.perSet + (b.sets - 1) * (DOSAGE.timebox.rest / 60) + 2,
    0,
  );
  assert.equal(estimateMinutes(plan), Math.round(6 + work));
});

test('validatePlan 能抓出明显坏数据', () => {
  const bad = { dur: 40, est: 55, sets: 1, blocks: [{ name: '深蹲', sets: 1, weight: -5 }] };
  const errors = validatePlan(bad);
  assert.ok(errors.some((e) => e.includes('超过所选')));
  assert.ok(errors.some((e) => e.includes('少于 2')));
  assert.ok(errors.some((e) => e.includes('重量为负')));
});
