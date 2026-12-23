import 'dart:io';

import 'package:fitmark_app/core/logic.dart';
import 'package:fitmark_app/services/store.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/ui/pages/motion_page.dart';
import 'package:fitmark_app/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 这个用例会把动线结论写回训练记录并落盘，必须指向临时目录，别碰真实 store。
  Store.rootOverride = Directory.systemTemp.createTempSync('fitmark_motion_').path;
  setUp(() {
    app.workouts.clear();
    app.workouts.add(WorkoutRecord('肩臂日', 25, 120, ['三角', '肱三'], DateTime.now()));
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const MotionPage(recordIndex: 0),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('示例分析能渲染出指标、问题与改法', (tester) async {
    await pumpPage(tester);
    expect(find.text('动线分析'), findsOneWidget);
    expect(find.text('选择训练视频'), findsOneWidget);

    await tester.tap(find.text('没有视频？先看一份示例分析'));
    await tester.pumpAndSettle();

    expect(find.text('垂直行程'), findsOneWidget);
    expect(find.text('前后最大偏移'), findsOneWidget);
    expect(find.text('这次看到的问题'), findsOneWidget);
    expect(find.text('下次这么改'), findsOneWidget);
    expect(find.text('示例数据'), findsOneWidget);
  });

  testWidgets('把结果写回训练记录', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('没有视频？先看一份示例分析'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('记到这次训练'));
    await tester.pumpAndSettle();
    expect(app.workouts[0].note, contains('动线：'));
    expect(app.workouts[0].note, contains('cm'));
  });
}
