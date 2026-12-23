import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/services/store.dart';
import 'package:fitmark_app/ui/pages/today_page.dart';
import 'package:fitmark_app/ui/pages/weight_detail_page.dart';
import 'package:fitmark_app/ui/theme.dart';

Future<void> _boot(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final tmp = Directory.systemTemp.createTempSync('fitmark_v13_');
  Store.rootOverride = tmp.path;
  await tester.runAsync(() async {
    await app.init();
  });
  app.setWeight(70.0);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    home: Scaffold(body: TodayPage()),
  ));
  await tester.pump(const Duration(milliseconds: 400));
}

double _rulerOpacity(WidgetTester tester) {
  final fade = tester.widget<AnimatedOpacity>(find.ancestor(
    of: find.text('左右滑动调体重'),
    matching: find.byType(AnimatedOpacity),
  ));
  return fade.opacity;
}

void main() {
  testWidgets('首页体重卡：长按出现刻度条，滑动 0.1kg，松手保留', (tester) async {
    await _boot(tester);
    expect(_rulerOpacity(tester), 0);

    final card = find.text('体重');
    final g = await tester.startGesture(tester.getCenter(card));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_rulerOpacity(tester), 1);

    await g.moveBy(const Offset(60, 0));
    await tester.pump();
    await g.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.bodyweight, 70.5);

    Store.rootOverride = null;
  });

  testWidgets('首页体重卡：点按进入体重与饮食详情页', (tester) async {
    await _boot(tester);
    await tester.tap(find.text('体重'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(WeightDetailPage), findsOneWidget);
    expect(find.text('体重与饮食'), findsOneWidget);
    expect(find.text('摄入热量'), findsOneWidget);
    expect(find.text('热量缺口'), findsOneWidget);
    expect(find.text('5 周前'), findsOneWidget);

    Store.rootOverride = null;
  });
}
