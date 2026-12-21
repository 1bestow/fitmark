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

  /// 组间休息到点：用系统闹钟定时，后台/锁屏也能准点弹通知。
  Future<void> scheduleRest(int seconds, {String title = '休息结束', String body = '该下一组了'}) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('scheduleRest', {'sec': seconds, 't': title, 'b': body});
    } catch (_) {}
  }

  Future<void> cancelRest() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('cancelRest');
    } catch (_) {}
  }

  /// 悬浮小窗（Android）：显示/更新文本，返回是否有悬浮窗权限。
  Future<bool> overlayShow(String text) async {
    if (!supported) return false;
    try {
      return await _ch.invokeMethod<bool>('overlayShow', {'text': text}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> overlayHide() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('overlayHide');
    } catch (_) {}
  }

  Future<bool> hasOverlay() async {
    if (!supported) return false;
    try {
      return await _ch.invokeMethod<bool>('hasOverlay') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestOverlay() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('requestOverlay');
    } catch (_) {}
  }
  Future<void> cancelAll() async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('cancelAll');
    } catch (_) {}
  }

  void dispose() {}
}
