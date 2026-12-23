import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/main.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/services/store.dart';
import 'package:fitmark_app/ui/shell.dart';
import 'package:fitmark_app/ui/theme.dart';
import 'package:fitmark_app/ui/widgets/settings_sheet.dart';

void main() {
  testWidgets('theme switch keeps settings panel open', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tmp = Directory.systemTemp.createTempSync('fitmark_theme_');
    Store.rootOverride = tmp.path;
    await tester.runAsync(() async {
      await app.init();
    });
    await tester.pumpWidget(const FitApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(Shell), findsOneWidget);

    final ctx = tester.element(find.byType(Shell));
    showSettingsPanel(ctx);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SettingsPanel), findsOneWidget);

    final scroll = find.byType(Scrollable).last;
    await tester.drag(scroll, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('黑橙'), findsOneWidget);

    await tester.tap(find.text('黑橙'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    final ex = tester.takeException();
    // ignore: avoid_print
    print('EXCEPTION: $ex');
    // ignore: avoid_print
    print('themeId=${app.themeId} notifier=${themeNotifier.value}');
    expect(find.byType(SettingsPanel), findsOneWidget);
    expect(app.themeId, 'blackOrange');

    Store.rootOverride = null;
  });
}
