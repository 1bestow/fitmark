// 本地提醒：Android 原生 MethodChannel（无第三方插件，Windows 端自动降级为静默）
import 'dart:io';
import 'package:flutter/services.dart';

class NotifService {
  static const _ch = MethodChannel('fitmark/notif');
  final bool supported = Platform.isAndroid;

  Future<bool> init() async {
    if (!supported) return false;
    try {
      await _ch.invokeMethod<bool>('requestPermission');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> show(String title, String body) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('show', {'t': title, 'b': body});
    } catch (_) {}
  }

  Future<void> scheduleDaily(int hour, int minute, String body) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('daily', {'h': hour, 'm': minute, 'b': body});
    } catch (_) {}
  }

  Future<void> restDone() => show('休息结束', '该下一组了');
  Future<void> cancelAll() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('cancelAll');
    } catch (_) {}
  }

  void dispose() {}
}
