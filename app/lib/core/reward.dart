import 'dart:math' as math;

/// 奖励与票（票 = 天，一天最多一票）。
class RewardGoal {
  RewardGoal({
    required this.title,
    required this.imagePath,
    required this.valueYuan,
    required this.tickets,
    required this.createdAt,
    this.doneAt,
  });

  String title;
  String imagePath;
  int valueYuan;
  int tickets;
  /// 开始计票的日期（当天也算）。
  final DateTime createdAt;
  DateTime? doneAt;

  bool get done => doneAt != null;

  Map<String, dynamic> toJson() => {
        't': title,
        'img': imagePath,
        'v': valueYuan,
        'n': tickets,
        'c': createdAt.toIso8601String(),
        'd': doneAt?.toIso8601String(),
      };

  static RewardGoal fromJson(Map<String, dynamic> j) => RewardGoal(
        title: j['t'] as String? ?? '',
        imagePath: j['img'] as String? ?? '',
        valueYuan: (j['v'] as num?)?.round() ?? 0,
        tickets: (j['n'] as num?)?.round() ?? 12,
        createdAt: DateTime.tryParse(j['c'] as String? ?? '') ?? DateTime.now(),
        doneAt: DateTime.tryParse(j['d'] as String? ?? ''),
      );
}

/// 生活票：自律之外、值得记住的事。
class LifeEntry {
  LifeEntry({
    required this.title,
    required this.note,
    required this.tickets,
    required this.at,
  });

  String title;
  String note;
  int tickets;
  DateTime at;

  Map<String, dynamic> toJson() => {
        't': title,
        'no': note,
        'n': tickets,
        'at': at.toIso8601String(),
      };

  static LifeEntry fromJson(Map<String, dynamic> j) => LifeEntry(
        title: j['t'] as String? ?? '',
        note: j['no'] as String? ?? '',
        tickets: (j['n'] as num?)?.round() ?? 0,
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
      );
}

/// 兑现记录。
class Redemption {
  Redemption({required this.title, required this.tickets, required this.at});

  String title;
  int tickets;
  DateTime at;

  Map<String, dynamic> toJson() =>
      {'t': title, 'n': tickets, 'at': at.toIso8601String()};

  static Redemption fromJson(Map<String, dynamic> j) => Redemption(
        title: j['t'] as String? ?? '',
        tickets: (j['n'] as num?)?.round() ?? 0,
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
      );
}

/// 定价：票数 ≈ 值得忍的天数。
///
/// 锚点来自评审：月可支配 5000 的人，300 元的大餐约两周（15 天）。
/// 小额涨得快、大额涨得慢；收入越低同样金额要攒得越久。
/// 公式：ceil(3.2 * sqrt(价值/15) * (5000/可支配)^0.3)，夹在 [3, 120]。
int suggestedTickets(int valueYuan, int income) {
  final v = math.max(1, valueYuan).toDouble();
  final inc = math.max(1000, income).toDouble();
  final raw = 3.2 * math.sqrt(v / 15.0) * math.pow(5000 / inc, 0.3);
  final n = raw.ceil();
  return n.clamp(3, 120);
}

/// 生活票折算：与自律票同尺度，1 票 = 可支配收入/1000 元。
int lifeTicketsForAmount(int amountYuan, int income) {
  final inc = math.max(1000, income);
  final per = inc / 1000.0; // 每票多少元
  final n = (amountYuan / per).round();
  return n.clamp(0, 999);
}

/// 无金额事件的三档。
int lifeTicketsForLevel(int level) => switch (level) {
      0 => 3, // 小事
      1 => 8, // 值得记
      _ => 20, // 难得
    };

/// 生活票上限的软约束：一笔最多记到「剩余所需 − 1」。
int capLifeEntry(int wanted, int remaining) {
  if (remaining <= 1) return 0;
  return math.min(wanted, remaining - 1);
}

/// 里程碑节点（5 段），返回累计票数。
List<int> milestonesFor(int tickets) {
  final total = math.max(5, tickets);
  return [
    (total * 0.2).round(),
    (total * 0.4).round(),
    (total * 0.6).round(),
    (total * 0.8).round(),
    total,
  ];
}

/// 某天是否能得票：当天有饮食/训练/体重任一记录。
bool dayQualified({
  required int intake,
  required int burn,
  required bool hasWeight,
}) =>
    intake > 0 || burn > 0 || hasWeight;

/// 从 start 到今天（含）之间有多少个合格日，且每天最多 1 票。
int countQualifiedDays({
  required DateTime start,
  required DateTime today,
  required bool Function(DateTime day) qualified,
}) {
  var d = DateTime(start.year, start.month, start.day);
  final end = DateTime(today.year, today.month, today.day);
  var n = 0;
  while (!d.isAfter(end)) {
    if (qualified(d)) n++;
    d = d.add(const Duration(days: 1));
  }
  return n;
}
