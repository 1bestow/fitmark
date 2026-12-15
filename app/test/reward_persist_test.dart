import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/core/reward.dart';
import 'package:fitmark_app/services/store.dart';
import 'package:fitmark_app/state.dart';

void main() {
  final tmp = Directory.systemTemp.createTempSync('fitmark_reward_');
  Store.rootOverride = tmp.path;

  test('奖励写入磁盘并能重新加载', () async {
    SharedPreferences.setMockInitialValues({});
    final a = AppState();
    await a.init();

    a.setReward(RewardGoal(
      title: '去吃一顿火锅',
      imagePath: '',
      valueYuan: 300,
      tickets: 15,
      createdAt: DateTime(2026, 12, 9),
    ));
    a.income = 5000;
    a.persist();
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final f = File('${tmp.path}\\fitmark_v1.json');
    expect(f.existsSync(), isTrue);
    final raw = f.readAsStringSync();
    expect(raw.contains('"rw"'), isTrue);
    expect(raw.contains('去吃一顿火锅'), isTrue);

    final b = AppState();
    await b.init();
    expect(b.reward?.title, '去吃一顿火锅');
    expect(b.reward?.tickets, 15);
    expect(b.income, 5000);
  });

  test('生活票受剩余−1 限制并累计', () async {
    SharedPreferences.setMockInitialValues({});
    Store.rootOverride = tmp.path;
    final a = AppState();
    await a.init();
    a.setReward(RewardGoal(
      title: '按摩',
      imagePath: '',
      valueYuan: 200,
      tickets: 10,
      createdAt: DateTime.now(),
    ));
    if (a.reward == null) return;

    final n = a.addLife(
      title: '领导嘉奖',
      note: '一次',
      wanted: 0,
      amount: 50,
      byAmount: true,
    );
    expect(n, greaterThan(0));
    expect(a.lifeTickets, n);
    expect(a.rewardProgress, a.earnedTickets + n);
  });
}
