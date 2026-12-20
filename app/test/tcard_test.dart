import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/profile.dart';
import 'package:fitmark_app/core/tcard.dart';

void main() {
  test('tcard 打包可往返：四段内容、模板与封面', () {
    final c = builtinTrainingCards.first;
    final cover = Uint8List.fromList(List<int>.filled(64, 7));
    final bytes = buildTcard(c, coverPng: cover);
    final z = ZipDecoder().decodeBytes(bytes);
    final names = z.files.map((f) => f.name).toSet();
    expect(
      names,
      containsAll(['manifest.json', 'philosophy.md', 'decision_rules.md', 'templates.json', 'cover.png']),
    );
    final back = parseTcard(bytes);
    expect(back.id, c.id);
    expect(back.name, c.name);
    expect(back.philosophy, c.philosophy);
    expect(back.decisionRules, c.decisionRules);
    expect(back.templates, c.templates);
    expect(back.cover, isNotEmpty);
  });

  test('缺少 manifest.json 时给出可读错误', () {
    final a = Archive()..addFile(ArchiveFile.bytes('philosophy.md', [1, 2, 3]));
    final bytes = Uint8List.fromList(ZipEncoder().encode(a));
    expect(
      () => parseTcard(bytes),
      throwsA(isA<TcardException>().having((e) => e.message, 'msg', contains('manifest'))),
    );
  });

  test('parseCardBytes 兼容纯 JSON 文本', () {
    final json = utf8.encode(jsonEncode({
      'id': 'txt-1',
      'name': '文本卡',
      'version': '1',
      'goal': 'power',
      'rotation': ['full'],
      'philosophy': '# 理念\n- 简洁',
    }));
    final c = parseCardBytes(Uint8List.fromList(json));
    expect(c.id, 'txt-1');
    expect(c.philosophy, contains('简洁'));
  });

  test('非法 goal / 未知字段 被拒绝', () {
    expect(
      () => TrainingCard.fromJson({
        'id': 'a1',
        'name': 'x',
        'version': '1',
        'goal': 'speed',
        'rotation': ['full'],
      }),
      throwsFormatException,
    );
    expect(
      () => TrainingCard.fromJson({
        'id': 'a1',
        'name': 'x',
        'version': '1',
        'goal': 'power',
        'rotation': ['full'],
        'unknown_x': 1,
      }),
      throwsFormatException,
    );
  });
}
