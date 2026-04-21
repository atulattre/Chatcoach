import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Plan definitions ────────────────────────────────────────────────────────

enum Plan { free, starter, pro }

class PlanConfig {
  final String name;
  final int dailyCredits;       // free plan: resets daily
  final int totalCredits;       // paid plans: one-time pack
  final int maxInputChars;      // hard cap on pasted text
  final int maxMessages;        // max messages per request
  final int cooldownSeconds;    // min seconds between requests
  final bool deepAnalysis;      // mind reader + health score
  final bool profileBuilder;
  final String price;

  const PlanConfig({
    required this.name,
    required this.dailyCredits,
    required this.totalCredits,
    required this.maxInputChars,
    required this.maxMessages,
    required this.cooldownSeconds,
    required this.deepAnalysis,
    required this.profileBuilder,
    required this.price,
  });
}

const Map<Plan, PlanConfig> kPlans = {
  Plan.free: PlanConfig(
    name: 'Free',
    dailyCredits: 5,
    totalCredits: 0,
    maxInputChars: 800,
    maxMessages: 15,
    cooldownSeconds: 15,
    deepAnalysis: false,
    profileBuilder: false,
    price: '₹0',
  ),
  Plan.starter: PlanConfig(
    name: 'Starter',
    dailyCredits: 0,
    totalCredits: 25,
    maxInputChars: 1500,
    maxMessages: 30,
    cooldownSeconds: 5,
    deepAnalysis: true,
    profileBuilder: false,
    price: '₹49',
  ),
  Plan.pro: PlanConfig(
    name: 'Pro',
    dailyCredits: 0,
    totalCredits: 100,
    maxInputChars: 3000,
    maxMessages: 60,
    cooldownSeconds: 0,
    deepAnalysis: true,
    profileBuilder: true,
    price: '₹199',
  ),
};

// ─── Credit feature costs ─────────────────────────────────────────────────────

const Map<String, int> kFeatureCost = {
  'starter':      1,  // Conversation opener
  'reply':        1,  // Reply suggestion
  'rescue':       1,  // Chat rescue
  'mind_reader':  2,  // Interest + mindset (deeper, costs more)
  'health':       2,  // Health score audit
  'profile':      3,  // Profile builder (most output)
};

// ─── Credit Manager ───────────────────────────────────────────────────────────

class CreditManager {
  static const _kPlan          = 'plan';
  static const _kCredits       = 'credits';
  static const _kDailyDate     = 'daily_date';
  static const _kDailyUsed     = 'daily_used';
  static const _kLastRequest   = 'last_request_ts';
  static const _kTotalRequests = 'total_requests';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _resetDailyIfNeeded();
  }

  static SharedPreferences get _p {
    assert(_prefs != null, 'Call CreditManager.init() first');
    return _prefs!;
  }

  // ── Plan ──────────────────────────────────────────────────────────────────

  static Plan get currentPlan {
    final s = _p.getString(_kPlan) ?? 'free';
    return Plan.values.firstWhere((p) => p.name == s, orElse: () => Plan.free);
  }

  static PlanConfig get config => kPlans[currentPlan]!;

  /// Call after successful in-app purchase
  static Future<void> upgradePlan(Plan plan) async {
    await _p.setString(_kPlan, plan.name);
    await _p.setInt(_kCredits, kPlans[plan]!.totalCredits);
  }

  // ── Credits ───────────────────────────────────────────────────────────────

  static int get availableCredits {
    if (currentPlan == Plan.free) {
      _resetDailyIfNeeded();
      final used = _p.getInt(_kDailyUsed) ?? 0;
      return (config.dailyCredits - used).clamp(0, config.dailyCredits);
    }
    return _p.getInt(_kCredits) ?? 0;
  }

  static void _resetDailyIfNeeded() {
    final today = _todayStr();
    final stored = _p.getString(_kDailyDate) ?? '';
    if (stored != today) {
      _p.setString(_kDailyDate, today);
      _p.setInt(_kDailyUsed, 0);
    }
  }

  static String _todayStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  // ── Validation ────────────────────────────────────────────────────────────

  /// Returns null if OK, or an error message string
  static String? canUseFeature(String featureKey) {
    return null;
    final cost = kFeatureCost[featureKey] ?? 1;

    // Credit check
    if (availableCredits < cost) {
      if (currentPlan == Plan.free) {
        return 'You\'ve used all 5 free analyses today.\nUpgrade to continue — from ₹49.';
      }
      return 'Not enough credits. Top up to continue.';
    }

    // Feature gate
    if ((featureKey == 'mind_reader' || featureKey == 'health') && !config.deepAnalysis) {
      return 'Deep analysis is a Starter/Pro feature.\nUpgrade from ₹49.';
    }
    if (featureKey == 'profile' && !config.profileBuilder) {
      return 'Profile Builder is a Pro feature.\nUpgrade to Pro at ₹199.';
    }

    // Cooldown check
    if (config.cooldownSeconds > 0) {
      final last = _p.getInt(_kLastRequest) ?? 0;
      final elapsed = DateTime.now().millisecondsSinceEpoch - last;
      final waitMs = config.cooldownSeconds * 1000;
      if (elapsed < waitMs) {
        final secondsLeft = ((waitMs - elapsed) / 1000).ceil();
        return 'Please wait $secondsLeft second${secondsLeft == 1 ? '' : 's'} before next request.';
      }
    }

    return null; // All good
  }

  /// Deduct credits after a successful API call
  static Future<void> deductCredits(String featureKey) async {
    final cost = kFeatureCost[featureKey] ?? 1;

    if (currentPlan == Plan.free) {
      final used = (_p.getInt(_kDailyUsed) ?? 0) + cost;
      await _p.setInt(_kDailyUsed, used);
    } else {
      final remaining = ((_p.getInt(_kCredits) ?? 0) - cost).clamp(0, 9999);
      await _p.setInt(_kCredits, remaining);
    }

    await _p.setInt(_kLastRequest, DateTime.now().millisecondsSinceEpoch);
    await _p.setInt(_kTotalRequests, (_p.getInt(_kTotalRequests) ?? 0) + 1);
  }

  // ── Input sanitizer ───────────────────────────────────────────────────────

  /// Trim chat text to the plan's character + message limits
  static String sanitizeInput(String raw) {
    if (raw.trim().isEmpty) return raw;

    // 1. Split into lines (messages)
    final lines = raw.split('\n').where((l) => l.trim().isNotEmpty).toList();

    // 2. Keep only last N messages
    final maxMsg = config.maxMessages;
    final trimmedLines = lines.length > maxMsg
        ? lines.sublist(lines.length - maxMsg)
        : lines;

    // 3. Join and hard-cap by characters
    var result = trimmedLines.join('\n');
    final maxChars = config.maxInputChars;
    if (result.length > maxChars) {
      result = result.substring(result.length - maxChars);
      // Don't start mid-line
      final firstNewline = result.indexOf('\n');
      if (firstNewline > 0) result = result.substring(firstNewline + 1);
      result = '[Earlier messages trimmed]\n$result';
    }

    return result;
  }

  // ── Stats (for heavy-user detection) ─────────────────────────────────────

  static int get totalRequests => _p.getInt(_kTotalRequests) ?? 0;

  static Map<String, dynamic> get usageSummary => {
    'plan': currentPlan.name,
    'credits_left': availableCredits,
    'total_requests': totalRequests,
  };
}

    