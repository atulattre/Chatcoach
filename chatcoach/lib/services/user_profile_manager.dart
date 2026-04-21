import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class UserProfileManager {
  static const _kProfile = 'user_profile_v1';
  static const _kLogs    = 'behavior_logs_v1';
  static const _maxLogs  = 20;

  static SharedPreferences? _prefs;
  static UserProfile? _profile;
  static final List<BehaviorLog> _logs = [];
  static final List<void Function()> _listeners = [];

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadProfile();
    _loadLogs();
  }

  static SharedPreferences get _p {
    assert(_prefs != null, 'Call UserProfileManager.init() first');
    return _prefs!;
  }

  // ── Profile ──────────────────────────────────────────────────────────────

  static UserProfile? get profile => _profile;
  static bool get isOnboarded => _profile != null;

  static void _loadProfile() {
    final raw = _p.getString(_kProfile);
    if (raw == null) return;
    try {
      _profile = UserProfile.fromJson(jsonDecode(raw));
    } catch (_) {}
  }

  static Future<void> saveProfile(UserProfile p) async {
    _profile = p;
    await _p.setString(_kProfile, jsonEncode(p.toJson()));
    _notify();
  }

  static Future<void> clearProfile() async {
    _profile = null;
    await _p.remove(_kProfile);
    _notify();
  }

  // ── Behavior Logs ─────────────────────────────────────────────────────────

  static List<BehaviorLog> get logs => List.unmodifiable(_logs);

  static void _loadLogs() {
    _logs.clear();
    final raw = _p.getString(_kLogs);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      _logs.addAll(list.map((e) => BehaviorLog.fromJson(e as Map<String, dynamic>)));
    } catch (_) {}
  }

  static Future<void> addLog(BehaviorLog log) async {
    _logs.add(log);
    // Keep only last N logs
    if (_logs.length > _maxLogs) {
      _logs.removeRange(0, _logs.length - _maxLogs);
    }
    await _p.setString(_kLogs, jsonEncode(_logs.map((l) => l.toJson()).toList()));
    _notify();
  }

  // ── Local Insights (no API needed) ────────────────────────────────────────

  /// Computes 2-3 behavior patterns purely from stored logs.
  /// Zero tokens used.
  static List<_LocalInsight> computeLocalInsights() {
    if (_logs.isEmpty) return [];

    final insights = <_LocalInsight>[];

    // 1. Recurring mistakes across logs
    final mistakeCounts = <String, int>{};
    for (final log in _logs) {
      for (final m in log.mistakes) {
        mistakeCounts[m] = (mistakeCounts[m] ?? 0) + 1;
      }
    }
    final topMistake = mistakeCounts.entries.isEmpty
        ? null
        : mistakeCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
    if (topMistake != null && topMistake.value >= 2) {
      insights.add(_LocalInsight(
        emoji: '⚠️',
        title: 'Recurring pattern',
        body: '"${topMistake.key}" has shown up in ${topMistake.value} of your conversations. This is your #1 habit to fix.',
        color: 0xFFE8445A,
      ));
    }

    // 2. Average health score trend
    final healthLogs = _logs.where((l) => l.type == 'health').toList();
    if (healthLogs.length >= 2) {
      final recent = healthLogs.last.score;
      final prev = healthLogs[healthLogs.length - 2].score;
      final diff = recent - prev;
      if (diff > 5) {
        insights.add(_LocalInsight(
          emoji: '📈',
          title: 'Improving!',
          body: 'Your conversation health went up by $diff points. Keep doing what changed.',
          color: 0xFF00B894,
        ));
      } else if (diff < -5) {
        insights.add(_LocalInsight(
          emoji: '📉',
          title: 'Slipping',
          body: 'Health score dropped by ${diff.abs()} points recently. Something shifted — check your last audit.',
          color: 0xFFFDCB6E,
        ));
      }
    }

    // 3. "You seem" pattern from health logs
    final seemCounts = <String, int>{};
    for (final log in healthLogs) {
      if (log.youSeem != null) {
        seemCounts[log.youSeem!] = (seemCounts[log.youSeem!] ?? 0) + 1;
      }
    }
    final topSeem = seemCounts.entries.isEmpty
        ? null
        : seemCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
    if (topSeem != null) {
      insights.add(_LocalInsight(
        emoji: '🪞',
        title: 'How you come across',
        body: 'In most of your chats, you\'re coming across as "${topSeem.key}". Is that how you want to show up?',
        color: 0xFF7C5CBF,
      ));
    }

    // 4. Mind reader average
    final mrLogs = _logs.where((l) => l.type == 'mind_reader').toList();
    if (mrLogs.isNotEmpty) {
      final avg = mrLogs.map((l) => l.score).reduce((a, b) => a + b) ~/ mrLogs.length;
      if (avg < 40) {
        insights.add(_LocalInsight(
          emoji: '❄️',
          title: 'Cold responses',
          body: 'Average interest score across your targets is $avg/100. You may be targeting people who are not invested.',
          color: 0xFFFF8C42,
        ));
      } else if (avg >= 70) {
        insights.add(_LocalInsight(
          emoji: '🔥',
          title: 'Strong connections',
          body: 'Average interest score is $avg/100. People are genuinely interested in you.',
          color: 0xFF00B894,
        ));
      }
    }

    return insights.take(3).toList();
  }

  /// Returns a compact summary string for the AI deep analysis prompt
  static String buildAnalysisContext() {
    if (_logs.isEmpty) return 'No conversation data yet.';

    final mistakeCounts = <String, int>{};
    for (final log in _logs) {
      for (final m in log.mistakes) {
        mistakeCounts[m] = (mistakeCounts[m] ?? 0) + 1;
      }
    }
    final topMistakes = (mistakeCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(3)
        .map((e) => e.key)
        .join(', ');

    final healthLogs = _logs.where((l) => l.type == 'health').toList();
    final avgHealth = healthLogs.isEmpty
        ? 'N/A'
        : '${healthLogs.map((l) => l.score).reduce((a, b) => a + b) ~/ healthLogs.length}/100';

    final mrLogs = _logs.where((l) => l.type == 'mind_reader').toList();
    final avgInterest = mrLogs.isEmpty
        ? 'N/A'
        : '${mrLogs.map((l) => l.score).reduce((a, b) => a + b) ~/ mrLogs.length}/100';

    return 'Health scores avg: $avgHealth. Interest scores avg: $avgInterest. '
        'Top recurring mistakes: $topMistakes. Total conversations analyzed: ${_logs.length}.';
  }

  // ── Listeners ─────────────────────────────────────────────────────────────

  static void addListener(void Function() cb) {
    if (!_listeners.contains(cb)) _listeners.add(cb);
  }

  static void removeListener(void Function() cb) => _listeners.remove(cb);

  static void _notify() {
    for (final cb in List.from(_listeners)) cb();
  }
}

class _LocalInsight {
  final String emoji;
  final String title;
  final String body;
  final int color;

  const _LocalInsight({
    required this.emoji,
    required this.title,
    required this.body,
    required this.color,
  });
}

// Export so home screen can use it
typedef LocalInsight = _LocalInsight;
