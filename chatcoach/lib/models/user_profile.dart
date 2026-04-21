class UserProfile {
  final String name;
  final String vibe;           // Funny & Witty | Deep & Thoughtful | Confident & Bold | Chill & Easy-going
  final List<String> weaknesses; // Overthinking | Needy texter | Too available | Dry replies | Moving too fast
  final String goal;           // Casual dating | Serious relationship | Friendship | Just exploring
  final String commStyle;      // Flirty | Direct | Deep & emotional | Playful | Mysterious
  final DateTime createdAt;

  const UserProfile({
    required this.name,
    required this.vibe,
    required this.weaknesses,
    required this.goal,
    required this.commStyle,
    required this.createdAt,
  });

  /// Short 1-line context injected into every AI prompt (~20 tokens)
  String get aiContext =>
      'User: $name. Vibe: $vibe. Goal: $goal. Comm style: $commStyle. '
      'Known weaknesses: ${weaknesses.isEmpty ? "none" : weaknesses.join(", ")}.';

  Map<String, dynamic> toJson() => {
        'name': name,
        'vibe': vibe,
        'weaknesses': weaknesses,
        'goal': goal,
        'commStyle': commStyle,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? '',
        vibe: j['vibe'] as String? ?? '',
        weaknesses: (j['weaknesses'] as List?)?.cast<String>() ?? [],
        goal: j['goal'] as String? ?? '',
        commStyle: j['commStyle'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['createdAt'] as int? ?? 0),
      );
}

/// One recorded event from any AI feature — used for local behavior insights
class BehaviorLog {
  final String type;        // 'health' | 'mind_reader'
  final int score;          // health overall_score or interest_score
  final List<String> mistakes;
  final String? youSeem;    // from health: you_seem
  final DateTime date;

  const BehaviorLog({
    required this.type,
    required this.score,
    required this.mistakes,
    this.youSeem,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'score': score,
        'mistakes': mistakes,
        'youSeem': youSeem,
        'date': date.millisecondsSinceEpoch,
      };

  factory BehaviorLog.fromJson(Map<String, dynamic> j) => BehaviorLog(
        type: j['type'] as String? ?? 'health',
        score: (j['score'] as num?)?.toInt() ?? 0,
        mistakes: (j['mistakes'] as List?)?.cast<String>() ?? [],
        youSeem: j['youSeem'] as String?,
        date: DateTime.fromMillisecondsSinceEpoch(j['date'] as int? ?? 0),
      );
}
