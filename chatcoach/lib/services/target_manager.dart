import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/target.dart';

class TargetManager {
  static const _kKey = 'targets_v2';
  static SharedPreferences? _prefs;
  static final List<Target> _cache = [];
  static final List<void Function()> _listeners = [];

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _load();
  }

  static void addListener(void Function() cb) {
    if (!_listeners.contains(cb)) _listeners.add(cb);
  }

  static void removeListener(void Function() cb) => _listeners.remove(cb);

  static void _notify() {
    for (final cb in List.from(_listeners)) {
      cb();
    }
  }

  static SharedPreferences get _p {
    assert(_prefs != null, 'Call TargetManager.init() first');
    return _prefs!;
  }

  static void _load() {
    _cache.clear();
    final raw = _p.getString(_kKey);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      _cache.addAll(
          list.map((e) => Target.fromJson(e as Map<String, dynamic>)));
    } catch (_) {}
  }

  static Future<void> _save() async {
    final json = jsonEncode(_cache.map((t) => t.toJson()).toList());
    await _p.setString(_kKey, json);
    _notify();
  }

  static List<Target> get all => List.unmodifiable(_cache);

  static Target? getById(String id) {
    try {
      return _cache.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  static Future<Target> add(Target target) async {
    _cache.add(target);
    await _save();
    return target;
  }

  static Future<void> update(Target target) async {
    final idx = _cache.indexWhere((t) => t.id == target.id);
    if (idx != -1) {
      _cache[idx] = target;
      await _save();
    }
  }

  static Future<void> delete(String id) async {
    _cache.removeWhere((t) => t.id == id);
    await _save();
  }

  /// Saves a new interest score data point to the target's history.
  /// Called automatically from MindReaderScreen when a target is selected.
  static Future<void> addInterestScore(
      String targetId, int score, String label) async {
    final target = getById(targetId);
    if (target == null) return;
    final updated = target.copyWith(
      interestHistory: [
        ...target.interestHistory,
        InterestDataPoint(score: score, label: label, date: DateTime.now()),
      ],
    );
    await update(updated);
  }
}
