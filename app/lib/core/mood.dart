/// 心情日记：一天一条，心情 + 一句话，只存在本机。
class MoodEntry {
  final int mood; // 0..4，对应 moodLabels
  final String note;
  final String savedAt; // ISO 时间

  const MoodEntry({required this.mood, required this.note, required this.savedAt});

  Map<String, dynamic> toJson() => {'m': mood, 'n': note, 'at': savedAt};

  static MoodEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final m = (raw['m'] as num?)?.toInt() ?? -1;
    if (m < 0 || m >= moodLabels.length) return null;
    return MoodEntry(
      mood: m,
      note: (raw['n'] as String? ?? '').trim(),
      savedAt: raw['at'] as String? ?? '',
    );
  }
}

const moodLabels = ['很棒', '不错', '一般', '低落', '糟糕'];
const moodHints = ['状态在线', '挺顺的', '平平常常', '有点累', '很不好受'];
