import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/services/store.dart';

void main() {
  final tmp = Directory.systemTemp.createTempSync('fitmark_store_');
  Store.rootOverride = tmp.path;

  test('store write', () async {
    // ignore: avoid_print
    print('APPDATA=${Platform.environment['APPDATA']}');
    // ignore: avoid_print
    print('mode=${Store.mode}');
    final ok = await Store.write('{"probe":1}');
    // ignore: avoid_print
    print('write=$ok err=${Store.lastError}');
    final back = await Store.read();
    // ignore: avoid_print
    print('read=${back?.substring(0, back.length > 40 ? 40 : back.length)}');
    expect(ok, isTrue);
  });
}
