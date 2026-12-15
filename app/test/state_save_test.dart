import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitmark_app/state.dart';
import 'package:fitmark_app/services/store.dart';

void main() {
  final tmp = Directory.systemTemp.createTempSync('fitmark_test_');
  Store.rootOverride = tmp.path;

  test('app state save path', () async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    app.persist();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    // ignore: avoid_print
    print('lastError=${Store.lastError}');
    final f = File('${tmp.path}\\fitmark_v1.json');
    // ignore: avoid_print
    print('exists=${await f.exists()}');
    if (await f.exists()) {
      final s = await f.readAsString();
      // ignore: avoid_print
      print('head=${s.substring(0, s.length > 60 ? 60 : s.length)}');
    }
  });
}
