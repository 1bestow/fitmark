import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// 本地存储：Windows 桌面端写 JSON 文件；移动端用 SharedPreferences。
///
/// Windows 上按「APPDATA → LOCALAPPDATA → exe 同目录」依次尝试，
/// 首次写成功的位置被记住（activePath），便于在「关于」里核对。
class Store {
  static const _key = 'fitmark_v1';
  static const _fileName = 'fitmark_v1.json';
  static String? lastError;
  static String? activePath;

  /// 仅测试用：把存储根目录指到临时目录。
  static String? rootOverride;

  static bool get isDesktop => Platform.isWindows;

  static String get mode =>
      isDesktop ? '文件 · ${activePath ?? '%APPDATA%\\FitMark'}' : 'SharedPreferences';

  static List<String> get _candidates {
    final env = Platform.environment;
    final out = <String>[];
    if (rootOverride != null) return [rootOverride!];
    for (final k in ['APPDATA', 'LOCALAPPDATA']) {
      final v = env[k];
      if (v != null && v.isNotEmpty) out.add('$v\\FitMark');
    }
    try {
      out.add('${File(Platform.resolvedExecutable).parent.path}\\fitmark_data');
    } catch (_) {}
    return out;
  }

  static Future<String?> read() async {
    try {
      if (isDesktop) {
        // 多个候选目录可能都存有数据（例如某个目录写入失败后回退到别处）。
        // 取最近修改的那份，避免下次启动读到旧副本、设置"丢档"。
        String? bestDir;
        DateTime? bestAt;
        for (final dir in _candidates) {
          final f = File('$dir\\$_fileName');
          if (!await f.exists()) continue;
          final at = (await f.lastModified()).toUtc();
          if (bestAt == null || at.isAfter(bestAt)) {
            bestAt = at;
            bestDir = dir;
          }
        }
        if (bestDir == null) return null;
        activePath = bestDir;
        return await File('$bestDir\\$_fileName').readAsString();
      }
      final sp = await SharedPreferences.getInstance();
      return sp.getString(_key);
    } catch (e) {
      lastError = 'read: $e';
      return null;
    }
  }

  static Future<bool> write(String data) async {
    if (isDesktop) {
      final ordered = <String>[
        if (activePath != null) activePath!,
        ..._candidates.where((d) => d != activePath),
      ];
      for (final dir in ordered) {
        try {
          final d = Directory(dir);
          await d.create(recursive: true);
          final f = File('$dir\\$_fileName');
          await f.writeAsString(data, flush: true);
          activePath = dir;
          lastError = null;
          return true;
        } catch (e) {
          lastError = 'write: $e';
        }
      }
      return false;
    }
    try {
      final sp = await SharedPreferences.getInstance();
      final ok = await sp.setString(_key, data);
      if (!ok) lastError = 'setString 返回 false';
      return ok;
    } catch (e) {
      lastError = 'write: $e';
      return false;
    }
  }
}
