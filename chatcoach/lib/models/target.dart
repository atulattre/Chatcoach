import 'package:flutter/material.dart';

class InterestDataPoint {
  final int score;
  final String label;
  final DateTime date;

  const InterestDataPoint({
    required this.score,
    required this.label,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'score': score,
        'label': label,
        'date': date.millisecondsSinceEpoch,
      };

  factory InterestDataPoint.fromJson(Map<String, dynamic> json) =>
      InterestDataPoint(
        score: (json['score'] as num?)?.toInt() ?? 0,
        label: json['label'] as String? ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(json['date'] as int? ?? 0),
      );
}

class Target {
  final String id;
  final String name;
  final String platform;
  final String firstImpression;
  final String personality;
  final String interestLevel; // low | medium | high
  final String goal; // dating | friendship | serious
  final List<String> notes;
  final List<InterestDataPoint> interestHistory;
  final String? profileSummary;
  final String? lastStrategy;
  final DateTime createdAt;
  final DateTime updatedAt;

  Target({
    required this.id,
    required this.name,
    this.platform = 'Instagram',
    this.firstImpression = '',
    this.personality = '',
    this.interestLevel = 'medium',
    this.goal = 'dating',
    List<String>? notes,
    List<InterestDataPoint>? interestHistory,
    this.profileSummary,
    this.lastStrategy,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : notes = notes ?? [],
        interestHistory = interestHistory ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  int get latestInterestScore =>
      interestHistory.isEmpty ? 0 : interestHistory.last.score;

  Color get interestColor {
    final s = latestInterestScore;
    if (s >= 70) return const Color(0xFF00B894);
    if (s >= 40) return const Color(0xFFFDCB6E);
    return const Color(0xFFE8445A);
  }

  String get interestEmoji {
    final s = latestInterestScore;
    if (s >= 70) return '🔥';
    if (s >= 50) return '😊';
    if (s >= 30) return '😐';
    return '❄️';
  }

  Color get platformColor {
    switch (platform) {
      case 'Instagram':
        return const Color(0xFFE1306C);
      case 'WhatsApp':
        return const Color(0xFF25D366);
      case 'Tinder':
        return const Color(0xFFFF6B6B);
      case 'Bumble':
        return const Color(0xFFFFC629);
      case 'LinkedIn':
        return const Color(0xFF0077B5);
      case 'Snapchat':
        return const Color(0xFFFFFC00);
      case 'Telegram':
        return const Color(0xFF2AABEE);
      default:
        return const Color(0xFF7C5CBF);
    }
  }

  String get trendLabel {
    if (interestHistory.length < 2) return 'Not tracked yet';
    final last = interestHistory.last.score;
    final prev = interestHistory[interestHistory.length - 2].score;
    final diff = last - prev;
    if (diff > 5) return 'Interest increasing ↑';
    if (diff < -5) return 'Losing interest ↓';
    return 'Holding steady →';
  }

  Color get trendColor {
    if (interestHistory.length < 2) return const Color(0xFF6B6B80);
    final last = interestHistory.last.score;
    final prev = interestHistory[interestHistory.length - 2].score;
    final diff = last - prev;
    if (diff > 5) return const Color(0xFF00B894);
    if (diff < -5) return const Color(0xFFE8445A);
    return const Color(0xFFFDCB6E);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'platform': platform,
        'firstImpression': firstImpression,
        'personality': personality,
        'interestLevel': interestLevel,
        'goal': goal,
        'notes': notes,
        'interestHistory': interestHistory.map((p) => p.toJson()).toList(),
        'profileSummary': profileSummary,
        'lastStrategy': lastStrategy,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  factory Target.fromJson(Map<String, dynamic> json) => Target(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        platform: json['platform'] as String? ?? 'Instagram',
        firstImpression: json['firstImpression'] as String? ?? '',
        personality: json['personality'] as String? ?? '',
        interestLevel: json['interestLevel'] as String? ?? 'medium',
        goal: json['goal'] as String? ?? 'dating',
        notes: (json['notes'] as List?)?.cast<String>() ?? [],
        interestHistory: (json['interestHistory'] as List?)
                ?.map((e) =>
                    InterestDataPoint.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        profileSummary: json['profileSummary'] as String?,
        lastStrategy: json['lastStrategy'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            json['createdAt'] as int? ?? 0),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
            json['updatedAt'] as int? ?? 0),
      );

  Target copyWith({
    String? name,
    String? platform,
    String? firstImpression,
    String? personality,
    String? interestLevel,
    String? goal,
    List<String>? notes,
    List<InterestDataPoint>? interestHistory,
    String? profileSummary,
    String? lastStrategy,
  }) =>
      Target(
        id: id,
        name: name ?? this.name,
        platform: platform ?? this.platform,
        firstImpression: firstImpression ?? this.firstImpression,
        personality: personality ?? this.personality,
        interestLevel: interestLevel ?? this.interestLevel,
        goal: goal ?? this.goal,
        notes: notes ?? List.from(this.notes),
        interestHistory: interestHistory ?? List.from(this.interestHistory),
        profileSummary: profileSummary ?? this.profileSummary,
        lastStrategy: lastStrategy ?? this.lastStrategy,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}
