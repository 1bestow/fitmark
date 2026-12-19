// .tcard 训练角色卡包：ZIP 容器
//   manifest.json        结构化字段（走 Schema 校验）
//   philosophy.md        训练理念与方法论
//   decision_rules.md    训练决策与调整规则
//   templates.json       结构化训练模板（部位 → 动作池）
//   cover.png            角色卡封面（可选）
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'profile.dart';

class TcardException implements Exception {
  final String message;
  const TcardException(this.message);
  @override
  String toString() => message;
}

const tcardManifest = 'manifest.json';
const tcardPhilosophy = 'philosophy.md';
const tcardRules = 'decision_rules.md';
const tcardTemplates = 'templates.json';
const tcardCover = 'cover.png';

bool _looksLikeZip(List<int> b) =>
    b.length > 4 && b[0] == 0x50 && b[1] == 0x4B && (b[2] == 3 || b[2] == 5 || b[2] == 7);

/// 打包为 .tcard（ZIP）。
Uint8List buildTcard(TrainingCard card, {Uint8List? coverPng}) {
  final archive = Archive();
  final manifest = card.toJson(includeCover: false);
  manifest.remove('cover');
  archive.addFile(ArchiveFile.string(
      tcardManifest, const JsonEncoder.withIndent('  ').convert(manifest)));
  archive.addFile(ArchiveFile.string(
      tcardPhilosophy,
      card.philosophy.trim().isEmpty
          ? '# 训练理念与方法论\n\n（这张角色卡没有填写训练理念。）'
          : card.philosophy));
  archive.addFile(ArchiveFile.string(
      tcardRules,
      card.decisionRules.trim().isEmpty
          ? '# 训练决策与调整规则\n\n（这张角色卡没有填写决策规则。）'
          : card.decisionRules));
  archive.addFile(ArchiveFile.string(
      tcardTemplates,
      const JsonEncoder.withIndent('  ').convert(card.templates)));
  final cov = coverPng ?? (card.cover.isNotEmpty ? base64Decode(card.cover) : null);
  if (cov != null && cov.isNotEmpty) {
    archive.addFile(ArchiveFile.bytes(tcardCover, cov));
  }
  final bytes = ZipEncoder().encode(archive);
  return Uint8List.fromList(bytes);
}

ArchiveFile? _find(Archive arc, String name) {
  for (final f in arc.files) {
    if (f.name == name || f.name.endsWith('/$name')) return f;
  }
  return null;
}

String _text(Archive arc, String name) {
  final f = _find(arc, name);
  if (f == null) return '';
  final b = f.readBytes();
  if (b == null) return '';
  return utf8.decode(b, allowMalformed: true).trim();
}

Map<String, dynamic>? _jsonMap(String text, String label) {
  if (text.trim().isEmpty) return null;
  try {
    final v = jsonDecode(text);
    if (v is Map) return Map<String, dynamic>.from(v);
    throw FormatException('$label 必须是 JSON 对象');
  } on FormatException catch (e) {
    throw TcardException('$label 不是合法 JSON：${e.message}');
  } catch (_) {
    throw TcardException('$label 不是合法 JSON');
  }
}

/// 解析 .tcard（ZIP）；失败抛 [TcardException]/[FormatException]。
TrainingCard parseTcard(Uint8List bytes) {
  Archive arc;
  try {
    arc = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const TcardException('不是有效的 .tcard 文件（无法解压）');
  }
  final manifestFile = _find(arc, tcardManifest);
  if (manifestFile == null) {
    throw const TcardException('缺少 manifest.json（不是训练角色卡包）');
  }
  final manifest = _jsonMap(_text(arc, tcardManifest), 'manifest.json');
  if (manifest == null) throw const TcardException('manifest.json 为空');

  // manifest 里若带 cover 也不应重复；这里统一以 cover.png 为准。
  manifest.remove('cover');

  // 结构化字段先过 Schema 校验；markdown / 模板在下面覆盖。
  final base = TrainingCard.fromJson(manifest);

  final philosophy = _text(arc, tcardPhilosophy);
  final rules = _text(arc, tcardRules);
  final tplText = _text(arc, tcardTemplates);

  Map<String, List<String>> tpl = base.templates;
  if (tplText.isNotEmpty) {
    final t = _jsonMap(tplText, 'templates.json');
    if (t == null) throw const TcardException('templates.json 为空');
    final parsed = <String, List<String>>{};
    for (final e in t.entries) {
      final v = e.value;
      if (v is! List) throw TcardException('templates.json 的「${e.key}」必须是数组');
      parsed[e.key] = [for (final x in v) if (x is String) x.trim()].where((x) => x.isNotEmpty).toList();
    }
    // 复用 Schema 校验（未知部位/类型）
    tpl = TrainingCard.fromJson({
      ...manifest,
      'templates': parsed,
    }).templates;
  }

  String cover = base.cover;
  final cf = _find(arc, tcardCover);
  if (cf != null) {
    final b = cf.readBytes();
    if (b != null && b.isNotEmpty) {
      if (b.length > 700 * 1024) {
        throw const TcardException('cover.png 过大（需小于 700KB），请压缩后再打包');
      }
      cover = base64Encode(b);
    }
  }

  return base.copyWith(
    philosophy: philosophy.isNotEmpty ? philosophy : base.philosophy,
    decisionRules: rules.isNotEmpty ? rules : base.decisionRules,
    templates: tpl,
    cover: cover,
  );
}

/// 支持两种导入：.tcard 包（ZIP）或旧的 JSON 文本（.json / 粘贴）。
TrainingCard parseCardBytes(Uint8List bytes) {
  if (_looksLikeZip(bytes)) return parseTcard(bytes);
  String text;
  try {
    text = utf8.decode(bytes).trim();
  } catch (_) {
    throw const TcardException('无法识别的文件：既不是 .tcard 包，也不是 UTF-8 JSON');
  }
  if (text.isEmpty) throw const TcardException('文件内容为空');
  final t = text.startsWith('{') ? text : text.substring(text.indexOf('{') >= 0 ? text.indexOf('{') : 0);
  try {
    return TrainingCard.fromJson(jsonDecode(t));
  } on FormatException catch (e) {
    throw TcardException(e.message);
  } catch (_) {
    throw const TcardException('不是合法的训练卡 JSON');
  }
}
