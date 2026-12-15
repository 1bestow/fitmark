import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// 奖励照片：选图并拷到应用目录，只在本机。
class RewardImage {
  static Future<String?> pick() async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 88,
      );
      if (x == null) return null;
      final dir = await getApplicationSupportDirectory();
      final d = Directory('${dir.path}/rewards');
      if (!d.existsSync()) d.createSync(recursive: true);
      final dest = File('${d.path}/r${DateTime.now().millisecondsSinceEpoch}.jpg');
      await File(x.path).copy(dest.path);
      return dest.path;
    } catch (_) {
      return null;
    }
  }
}
