// 训练角色卡（Training Persona）：一套带人格、方法论与执行规则的训练知识。
//
// 文件格式 .tcard 是一个 ZIP 容器：manifest.json（结构化字段，Schema 校验）
// + philosophy.md（训练理念与方法论）+ decision_rules.md（训练决策与调整规则）
// + templates.json（结构化训练模板）+ cover.png（角色卡封面，可选）。
// 训练卡只决定「怎么练」，用户数据（恢复、历史重量、可用时间）决定「今天怎么排」。

import 'plan.dart';

const _cardKeys = <String>{
  'id', 'name', 'author', 'version', 'description', 'tags', 'goal',
  'priorities', 'frequency', 'rotation', 'progression', 'recovery',
  'restrictions', 'source', 'category', 'philosophy', 'decision_rules',
  'safety', 'templates', 'cover', 'origin',
};

const _localKeys = <String>{'previous'};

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

  // 训练角色卡扩展：人格层（category）+ 方法论层 + 知识层（markdown / 模板）
  final String category; // 如「力量教练」
  final String philosophy; // 训练理念与方法论（markdown）
  final String decisionRules; // 训练决策与调整规则（markdown）
  final String safety; // 安全约束与适用条件（markdown）
  final Map<String, List<String>> templates; // 部位 → 动作池（动作键或名称）
  final String cover; // 封面 PNG 的 base64（自定义/导入卡）
  final String origin; // 衍生来源的卡片名（分支/融合/导入时记录）
  final String coverAsset; // 内置卡封面资源路径（不入库、不导出）

  // 上一版快照（仅本地保存，用于回退）
  final Map<String, dynamic>? previous;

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
    this.category = '',
    this.philosophy = '',
    this.decisionRules = '',
    this.safety = '',
    this.templates = const {},
    this.cover = '',
    this.origin = '',
    this.coverAsset = '',
    this.previous,
  });

  bool get isBuiltin => source == 'builtin';
  bool get isFullBody => rotation.contains(Muscle.full);

  String get rotationText => isFullBody
      ? '全身'
      : rotation.map((m) => muscleLabel[m] ?? m.name).join(' · ');

  String get freqText => freqMin == freqMax ? '$freqMin 天/周' : '$freqMin–$freqMax 天/周';

  String get sourceLabel => switch (source) {
        'builtin' => '内置',
        'custom' => '自定义',
        'merged' => '融合',
        'imported' => '已导入',
        _ => source,
      };

  String get roleLabel => category.isNotEmpty
      ? category
      : switch (goal) {
          Goal.strength => '力量教练',
          Goal.hypertrophy => '增肌教练',
          Goal.functional => '功能教练',
          Goal.power => '爆发教练',
          Goal.maintain => '保持教练',
          Goal.quick => '时间精简',
        };

  /// 动作库摘要（用于「动作库与训练模板」一栏的展示，不含则回落为轮换部位）。
  String get templatesText {
    if (templates.isEmpty) return '';
    final sb = StringBuffer();
    templates.forEach((k, v) {
      final m = _muscleNames[k];
      sb.writeln('${m == null ? k : (muscleLabel[m] ?? k)}：${v.join(' / ')}');
    });
    return sb.toString().trim();
  }

  TrainingCard copyWith({
    String? id,
    String? name,
    String? author,
    String? version,
    String? description,
    List<String>? tags,
    Goal? goal,
    List<String>? priorities,
    int? freqMin,
    int? freqMax,
    List<Muscle>? rotation,
    String? progression,
    List<String>? recovery,
    List<String>? restrictions,
    String? source,
    String? category,
    String? philosophy,
    String? decisionRules,
    String? safety,
    Map<String, List<String>>? templates,
    String? cover,
    String? origin,
    String? coverAsset,
    Map<String, dynamic>? previous,
  }) =>
      TrainingCard(
        id: id ?? this.id,
        name: name ?? this.name,
        author: author ?? this.author,
        version: version ?? this.version,
        description: description ?? this.description,
        tags: tags ?? this.tags,
        goal: goal ?? this.goal,
        priorities: priorities ?? this.priorities,
        freqMin: freqMin ?? this.freqMin,
        freqMax: freqMax ?? this.freqMax,
        rotation: rotation ?? this.rotation,
        progression: progression ?? this.progression,
        recovery: recovery ?? this.recovery,
        restrictions: restrictions ?? this.restrictions,
        source: source ?? this.source,
        category: category ?? this.category,
        philosophy: philosophy ?? this.philosophy,
        decisionRules: decisionRules ?? this.decisionRules,
        safety: safety ?? this.safety,
        templates: templates ?? this.templates,
        cover: cover ?? this.cover,
        origin: origin ?? this.origin,
        coverAsset: coverAsset ?? this.coverAsset,
        previous: previous ?? this.previous,
      );

  /// 结构化字段（manifest.json / JSON 文本导出）。
  Map<String, dynamic> toJson({bool includeCover = true}) => {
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
        if (category.isNotEmpty) 'category': category,
        if (philosophy.isNotEmpty) 'philosophy': philosophy,
        if (decisionRules.isNotEmpty) 'decision_rules': decisionRules,
        if (safety.isNotEmpty) 'safety': safety,
        if (templates.isNotEmpty) 'templates': templates,
        if (includeCover && cover.isNotEmpty) 'cover': cover,
        if (origin.isNotEmpty) 'origin': origin,
      };

  /// 本地持久化（含封面与上一版快照）。
  Map<String, dynamic> toStoreJson() => {
        ...toJson(),
        if (previous != null) 'previous': previous,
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
  /// [local] 为 true 时允许本地字段（previous）。
  static TrainingCard fromJson(Object? raw, {bool local = false}) {
    if (raw is! Map) throw const FormatException('训练卡必须是一个 JSON 对象');
    final m = raw is Map<String, dynamic> ? raw : Map<String, dynamic>.from(raw);
    final allowed = local ? {..._cardKeys, ..._localKeys} : _cardKeys;
    final unknown = m.keys.where((k) => !allowed.contains(k)).toList();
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

    String optStr(String k) => (m[k] as String?)?.trim() ?? '';

    // templates: { 部位: [动作名/键] }
    final tpl = <String, List<String>>{};
    final tplRaw = m['templates'];
    if (tplRaw != null) {
      if (tplRaw is! Map) throw const FormatException('templates 必须是 {部位: [动作]} 对象');
      for (final e in tplRaw.entries) {
        final k = e.key.toString();
        if (!_muscleNames.containsKey(k)) {
          throw FormatException('templates 含未知部位「$k」');
        }
        final v = e.value;
        if (v is! List) throw FormatException('templates.$k 必须是字符串数组');
        tpl[k] = [for (final x in v) if (x is String) x.trim()].where((x) => x.isNotEmpty).toList();
      }
    }

    final cover = optStr('cover');
    if (cover.length > 900000) {
      throw const FormatException('封面图过大（base64 需小于 900KB），请压缩后再导入');
    }

    final prog = m['progression'];
    Map<String, dynamic>? prev;
    if (local && m['previous'] != null) {
      if (m['previous'] is! Map) throw const FormatException('previous 必须是对象');
      prev = Map<String, dynamic>.from(m['previous'] as Map);
    }

    return TrainingCard(
      id: id,
      name: name,
      version: version,
      author: optStr('author'),
      description: optStr('description'),
      tags: strList('tags'),
      goal: goal,
      priorities: strList('priorities'),
      freqMin: fMin,
      freqMax: fMax,
      rotation: rot,
      progression: prog is String ? prog.trim() : '',
      recovery: strList('recovery'),
      restrictions: strList('restrictions'),
      source: optStr('source').isNotEmpty ? optStr('source') : 'imported',
      category: optStr('category'),
      philosophy: optStr('philosophy'),
      decisionRules: optStr('decision_rules'),
      safety: optStr('safety'),
      templates: tpl,
      cover: cover,
      origin: optStr('origin'),
      previous: prev,
    );
  }
}

String _md(String title, String body) => '$body'.trim();

/// 内置训练卡：只参考公开的通用训练原则，不代表任何真实教练的体系。
final builtinTrainingCards = <TrainingCard>[
  TrainingCard(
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
    category: '力量教练',
    philosophy: _md('力量理念', '''# 训练理念

以「动作质量优先、渐进超负荷」为核心：先让深蹲、卧推、划船、推举这类复合动作做得稳、做得标准，再谈加重量。

- 力量不是一次练出来的，是在足够恢复的前提下一点点加上去的。
- 主项低次数、大重量；辅助动作中等次数，用来补弱项。
- 每周 3–5 练，同一部位间隔至少 48 小时。'''),
    decisionRules: _md('力量决策', '''# 训练决策与调整规则

- **加重量**：某个动作全部组都做到次数上限且最后一组还能多 1–2 次，下次同动作 +2.5 kg（深蹲/硬拉 +5 kg）。
- **保重量**：未做满次数区间则维持当前重量，下一次先做满。
- **掉重量**：连续两次同一动作下降，回到上一档重量，并检查睡眠与恢复。
- **状态差**：当天精力差时整体降 10% 重量，不做力竭组。
- **恢复**：同一部位 48 小时内不重复；疼痛 ≥4/10 时停下并记录。'''),
    safety: _md('力量安全', '''# 安全约束与适用条件

- 你先确认动作模式正确，再逐周加重；不追求单次极限。
- 首组必须热身，训练前 5 分钟做活动度与轻重量热身组。
- 有伤病史、心血管问题或长期未训练者，先从较轻重量开始并咨询专业人士。
- 训练中出现关节刺痛、头晕、动作变形时立即停止该动作。'''),
    templates: const {
      'legs': ['squat', 'rdl', 'legpress', 'legcurl'],
      'chest': ['bench', 'incline', 'fly'],
      'back': ['row', 'pulldown', 'seated_row'],
      'shoulders': ['ohp', 'lateral', 'facepull_sh'],
    },
    coverAsset: 'assets/img/cards/strength.png',
  ),
  TrainingCard(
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
    category: '增肌教练',
    philosophy: _md('增肌理念', '''# 训练理念

增肌的动力来自「足够的训练容量 + 渐进超负荷 + 足够恢复」。

- 每个部位每周练到 10–20 个有效组，用重量与次数中等区间（8–12 次）积累容量。
- 动作变式避免长期同一角度，但主项保留，方便追踪进步。
- 不追求每组力竭，保留 1–2 次余力。'''),
    decisionRules: _md('增肌决策', '''# 训练决策与调整规则

- **加重量**：某动作所有组做到 12 次且还有余力，下次 +2.5 kg 并把次数降回 8–10。
- **加组数**：连续两周做满上限次数才考虑给该部位增加 1 组，优先加在辅助动作上。
- **保重量**：次数在下限到上限之间维持当前重量。
- **减量**：连续两次表现下滑就减 1 组；状态差时整体降 10% 重量。
- **恢复**：同一部位 48 小时内不重复；关节疼痛立即降重或换动作。'''),
    safety: _md('增肌安全', '''# 安全约束与适用条件

- 力竭组不做超过两组；主项留 1–2 次余力。
- 关节疼痛、拉伸感刺痛时立即降低重量或换动作。
- 每周至少留 1 天完全休息；睡眠不足 6 小时当天降量。
- 增肌期体重变化宜平缓（每周 ±0.3% 体重），极端饮食方案请咨询专业人士。'''),
    templates: const {
      'chest': ['bench', 'incline', 'fly', 'peck'],
      'back': ['row', 'pulldown', 'seated_row', 'straight_arm'],
      'legs': ['squat', 'rdl', 'legpress', 'lunge', 'legcurl'],
      'shoulders': ['ohp', 'lateral', 'reardelt'],
      'arms': ['curl', 'pushdown', 'hammer', 'skull'],
    },
    coverAsset: 'assets/img/cards/hypertrophy.png',
  ),
  TrainingCard(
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
    category: '功能教练',
    philosophy: _md('功能理念', '''# 训练理念

训练的目标不是每次都把自己练废，而是让身体在日常生活里更好用、更愿意动。

- 全身训练为主，注重动作控制、活动度与核心稳定。
- 重量与次数够用就好，优先把动作做顺、做稳。
- 适合状态一般、休息日或恢复期。'''),
    decisionRules: _md('功能决策', '''# 训练决策与调整规则

- **保持**：重量保持不变，用组数与动作难度微调；动作变形就停。
- **恢复**：酸痛未消不做同一部位；同部位 48 小时内不重复。
- **降量**：状态差时减少 1–2 组，或改成徒手版本。
- **优先**：先完成活动度与核心动作，再练力量动作。
- **进阶**：动作控制稳定后再增加次数或难度，不急于加重量。'''),
    safety: _md('功能安全', '''# 安全约束与适用条件

- 避免力竭组，动作变形即停。
- 先活动再负重，训练前做 5 分钟关节活动与呼吸练习。
- 疼痛或不适时停止并记录；有旧伤请先咨询专业人士。
- 适合维持与恢复，不作为大重量力量或肌肥大的主训练方案。'''),
    templates: const {
      'full': ['squat', 'pushup', 'row', 'plank', 'deadbug'],
      'core': ['plank', 'side_plank', 'deadbug', 'pallof'],
    },
    coverAsset: 'assets/img/cards/functional.png',
  ),
];
