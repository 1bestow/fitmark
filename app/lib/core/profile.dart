// 训练卡（Training Profile）：一套训练方法与规则的声明式配置。
//
// 训练卡只决定「怎么练」（目标、部位轮换、规则），用户数据（恢复、历史重量、
// 可用时间）决定「今天具体怎么排」。导入必须走 Schema 校验，未知字段一律拒绝。
import 'plan.dart';

const _cardKeys = <String>{
  'id', 'name', 'author', 'version', 'description', 'tags', 'goal',
  'priorities', 'frequency', 'rotation', 'progression', 'recovery',
  'restrictions', 'source',
};

const _muscleNames = <String, Muscle>{
  'full': Muscle.full, 'chest': Muscle.chest, 'back': Muscle.back,
  'legs': Muscle.legs, 'shoulders': Muscle.shoulders, 'arms': Muscle.arms,
  'core': Muscle.core,
};

final _idPattern = RegExp(r'^[a-z0-9][a-z0-9\-_.]{1,40}$');

class TrainingCard {
  final String id;
  final String name;
  final String author;
  final String version;
  final String description;
  final List<String> tags;
  final Goal goal;
  final List<String> priorities;
  final int freqMin;
  final int freqMax;
  final List<Muscle> rotation;
  final String progression;
  final List<String> recovery;
  final List<String> restrictions;
  final String source; // builtin / custom / merged / imported

  const TrainingCard({
    required this.id,
    required this.name,
    required this.version,
    required this.goal,
    required this.rotation,
    this.author = '',
    this.description = '',
    this.tags = const [],
    this.priorities = const [],
    this.freqMin = 3,
    this.freqMax = 5,
    this.progression = '',
    this.recovery = const [],
    this.restrictions = const [],
    this.source = 'imported',
  });

  bool get isBuiltin => source == 'builtin';
  bool get isFullBody => rotation.contains(Muscle.full);

  String get rotationText => isFullBody
      ? '全身'
      : rotation.map((m) => muscleLabel[m] ?? m.name).join(' · ');

  String get freqText => freqMin == freqMax ? '$freqMin 天/周' : '$freqMin–$freqMax 天/周';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (author.isNotEmpty) 'author': author,
        'version': version,
        if (description.isNotEmpty) 'description': description,
        if (tags.isNotEmpty) 'tags': tags,
        'goal': goal.name,
        'priorities': priorities,
        'frequency': {'min': freqMin, 'max': freqMax},
        'rotation': [for (final m in rotation) m.name],
        'progression': progression,
        'recovery': recovery,
        'restrictions': restrictions,
        'source': source,
      };

  String toPretty() {
    final j = toJson();
    _sortMap(j);
    return _pretty(j, 0);
  }

  static void _sortMap(Map<String, dynamic> m) {
    final keys = m.keys.toList()..sort();
    final copy = {for (final k in keys) k: m[k]};
    m..clear()..addAll(copy);
  }

  static String _pretty(Object? v, int depth) {
    final pad = ' ' * (depth * 2);
    if (v is Map) {
      final sb = StringBuffer('{\n');
      final entries = v.entries.toList();
      for (var i = 0; i < entries.length; i++) {
        final e = entries[i];
        sb.writeln('$pad  ${_jstr(e.key.toString())}: ${_pretty(e.value, depth + 1)}${i < entries.length - 1 ? ',' : ''}');
      }
      sb.write('$pad}');
      return sb.toString();
    }
    if (v is List) {
      if (v.isEmpty) return '[]';
      final items = v.map((e) => _pretty(e, depth + 1)).join(', ');
      return '[$items]';
    }
    if (v is String) return _jstr(v);
    if (v is bool) return v ? 'true' : 'false';
    return v?.toString() ?? 'null';
  }

  static String _jstr(String s) =>
      '"${s.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll('\n', r'\n')}"';

  /// Schema 校验后构造；不通过抛 [FormatException]，消息可直接展示给用户。
  static TrainingCard fromJson(Object? raw) {
    if (raw is! Map) throw const FormatException('训练卡必须是一个 JSON 对象');
    final m = raw is Map<String, dynamic> ? raw : Map<String, dynamic>.from(raw);
    final unknown = m.keys.where((k) => !_cardKeys.contains(k)).toList();
    if (unknown.isNotEmpty) {
      throw FormatException('未知字段：${unknown.join('、')}（训练卡只接受已约定的字段）');
    }
    String reqStr(String k) {
      final v = m[k];
      if (v is! String || v.trim().isEmpty) throw FormatException('缺少必填文本字段「$k」');
      return v.trim();
    }

    final id = reqStr('id');
    if (!_idPattern.hasMatch(id)) {
      throw const FormatException('id 只能是小写字母、数字、- _ .，长度 2–41');
    }
    final name = reqStr('name');
    final version = reqStr('version');
    final goalName = reqStr('goal');
    Goal? goal;
    for (final g in Goal.values) {
      if (g.name == goalName) goal = g;
    }
    if (goal == null) {
      throw FormatException('goal 只能是 ${Goal.values.map((g) => g.name).join(' / ')}');
    }

    final rotRaw = m['rotation'];
    if (rotRaw is! List || rotRaw.isEmpty) throw const FormatException('rotation 不能为空');
    final rot = <Muscle>[];
    for (final e in rotRaw) {
      final mu = e is String ? _muscleNames[e] : null;
      if (mu == null) throw FormatException('rotation 含未知部位「$e」');
      if (!rot.contains(mu)) rot.add(mu);
    }
    if (rot.contains(Muscle.full) && rot.length > 1) {
      throw const FormatException('rotation 里 full（全身）不能和其他部位混用');
    }

    final freq = m['frequency'];
    var fMin = 3, fMax = 5;
    if (freq != null) {
      if (freq is! Map) throw const FormatException('frequency 必须是 {min,max}');
      final fm = Map<String, dynamic>.from(freq);
      final bad = fm.keys.where((k) => k != 'min' && k != 'max').toList();
      if (bad.isNotEmpty) throw FormatException('frequency 含未知字段：${bad.join('、')}');
      fMin = (fm['min'] as num?)?.toInt() ?? fMin;
      fMax = (fm['max'] as num?)?.toInt() ?? fMax;
      if (fMin < 1 || fMax > 7 || fMin > fMax) {
        throw const FormatException('frequency 需满足 1 ≤ min ≤ max ≤ 7');
      }
    }

    List<String> strList(String k) {
      final v = m[k];
      if (v == null) return const [];
      if (v is! List) throw FormatException('$k 必须是字符串数组');
      return [for (final e in v) if (e is String) e];
    }

    final prog = m['progression'];
    return TrainingCard(
      id: id,
      name: name,
      version: version,
      author: (m['author'] as String?)?.trim() ?? '',
      description: (m['description'] as String?)?.trim() ?? '',
      tags: strList('tags'),
      goal: goal,
      priorities: strList('priorities'),
      freqMin: fMin,
      freqMax: fMax,
      rotation: rot,
      progression: prog is String ? prog.trim() : '',
      recovery: strList('recovery'),
      restrictions: strList('restrictions'),
      source: (m['source'] as String?)?.trim().isNotEmpty == true
          ? (m['source'] as String).trim()
          : 'imported',
    );
  }
}

/// 内置训练卡：只参考公开的通用训练原则，不代表任何真实教练的体系。
final builtinTrainingCards = <TrainingCard>[
  const TrainingCard(
    id: 'strength-progression',
    name: '力量进阶体系',
    author: '刻练内置',
    version: '1.0',
    description: '以渐进超负荷为核心，主项低次数大重量，两次训练之间加一点',
    tags: ['力量', '渐进超负荷'],
    goal: Goal.strength,
    priorities: ['动作质量', '渐进超负荷', '充分恢复'],
    freqMin: 3,
    freqMax: 5,
    rotation: [Muscle.legs, Muscle.chest, Muscle.back, Muscle.shoulders],
    progression: '双重进阶',
    recovery: ['同一部位 48 小时内不重复', '状态差时整体降 10% 重量'],
    restrictions: ['先动作规范再加重量', '首组必须热身'],
    source: 'builtin',
  ),
  const TrainingCard(
    id: 'hypertrophy-volume',
    name: '增肌体系',
    author: '刻练内置',
    version: '1.0',
    description: '中等重量、充足组数，按部位轮换保证每周每个部位练到',
    tags: ['增肌', '容量'],
    goal: Goal.hypertrophy,
    priorities: ['总容量', '动作变式', '渐进超负荷'],
    freqMin: 4,
    freqMax: 5,
    rotation: [Muscle.chest, Muscle.back, Muscle.legs, Muscle.shoulders, Muscle.arms],
    progression: '容量周期化',
    recovery: ['同一部位 48 小时内不重复', '连续两次表现下滑就减一组'],
    restrictions: ['不做力竭组超过两组', '关节疼痛立即降低重量或换动作'],
    source: 'builtin',
  ),
  const TrainingCard(
    id: 'functional-keep',
    name: '灵活保持体系',
    author: '刻练内置',
    version: '1.0',
    description: '全身训练为主，强调动作控制与活动度，适合状态一般时候练',
    tags: ['灵活功能', '保持'],
    goal: Goal.functional,
    priorities: ['动作控制', '关节活动', '可持续'],
    freqMin: 2,
    freqMax: 4,
    rotation: [Muscle.full],
    progression: '保持当前重量',
    recovery: ['动作变形就停', '酸痛未消不做同一部位'],
    restrictions: ['避免力竭', '先活动再负重'],
    source: 'builtin',
  ),
];
