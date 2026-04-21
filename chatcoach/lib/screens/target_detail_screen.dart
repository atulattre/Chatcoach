import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/target.dart';
import '../services/target_manager.dart';
import '../services/claude_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'targets_screen.dart';

class TargetDetailScreen extends StatefulWidget {
  final String targetId;
  const TargetDetailScreen({super.key, required this.targetId});

  @override
  State<TargetDetailScreen> createState() => _TargetDetailScreenState();
}

class _TargetDetailScreenState extends State<TargetDetailScreen> {
  // Strategy
  bool _strategyLoading = false;
  Map<String, dynamic>? _strategy;
  String? _strategyError;

  // Profile Analyzer
  final _bioCtrl = TextEditingController();
  bool _analyzerLoading = false;
  Map<String, dynamic>? _analyzerResult;
  String? _analyzerError;

  @override
  void initState() {
    super.initState();
    TargetManager.addListener(_rebuild);
  }

  @override
  void dispose() {
    TargetManager.removeListener(_rebuild);
    _bioCtrl.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Target? get _target => TargetManager.getById(widget.targetId);

  Future<void> _generateStrategy() async {
    final t = _target;
    if (t == null) return;
    setState(() {
      _strategyLoading = true;
      _strategy = null;
      _strategyError = null;
    });
    try {
      final result = await ClaudeService.getStrategy(
        targetName: t.name,
        platform: t.platform,
        personality: t.personality,
        firstImpression: t.firstImpression,
        goal: t.goal,
        latestInterestScore: t.latestInterestScore,
        historyCount: t.interestHistory.length,
      );
      final summary =
          result['goal_this_week'] ?? result['current_stage'] ?? '';
      await TargetManager.update(t.copyWith(lastStrategy: summary));
      setState(() {
        _strategy = result;
        _strategyLoading = false;
      });
    } catch (e) {
      setState(() {
        _strategyError = e.toString();
        _strategyLoading = false;
      });
    }
  }

  Future<void> _analyzeProfile() async {
    final t = _target;
    if (t == null) return;
    if (_bioCtrl.text.trim().isEmpty) {
      setState(
          () => _analyzerError = 'Paste their bio or describe their behavior');
      return;
    }
    setState(() {
      _analyzerLoading = true;
      _analyzerResult = null;
      _analyzerError = null;
    });
    try {
      final result = await ClaudeService.analyzeProfile(
        bio: _bioCtrl.text.trim(),
        name: t.name,
        platform: t.platform,
      );
      final summary = result['personality_type'] ?? '';
      await TargetManager.update(t.copyWith(profileSummary: summary));
      setState(() {
        _analyzerResult = result;
        _analyzerLoading = false;
      });
    } catch (e) {
      setState(() {
        _analyzerError = e.toString();
        _analyzerLoading = false;
      });
    }
  }

  void _openEdit() {
    final t = _target;
    if (t == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => TargetFormSheet(
        existing: t,
        onSaved: (updated) async => await TargetManager.update(updated),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _target;
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
            child: Text('Target not found',
                style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.name),
        actions: [
          IconButton(
              icon: const Icon(Icons.edit_outlined), onPressed: _openEdit),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ────────────────────────────────────────────────
            _TargetHeader(target: t).animate().fadeIn(),
            const SizedBox(height: 24),

            // ── Connection Tracker ─────────────────────────────────────
            _SectionLabel(emoji: '📊', title: 'Connection Tracker'),
            const SizedBox(height: 10),
            _TrackerSection(target: t),
            const SizedBox(height: 28),

            // ── Strategy Engine ────────────────────────────────────────
            _SectionLabel(emoji: '🎯', title: 'Strategy Engine'),
            const SizedBox(height: 4),
            Text(
              'Step-by-step roadmap based on where things stand right now',
              style: TextStyle(fontSize: 13, color: Colors.white38),
            ),
            const SizedBox(height: 12),
            _StrategySection(
              target: t,
              isLoading: _strategyLoading,
              result: _strategy,
              error: _strategyError,
              onGenerate: _generateStrategy,
            ),
            const SizedBox(height: 28),

            // ── Profile Analyzer ───────────────────────────────────────
            _SectionLabel(emoji: '🔍', title: 'Profile Analyzer'),
            const SizedBox(height: 4),
            Text(
              'Paste their bio, posts, or observations — get a full personality read',
              style: TextStyle(fontSize: 13, color: Colors.white38),
            ),
            const SizedBox(height: 12),
            _AnalyzerSection(
              target: t,
              bioCtrl: _bioCtrl,
              isLoading: _analyzerLoading,
              result: _analyzerResult,
              error: _analyzerError,
              onAnalyze: _analyzeProfile,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _TargetHeader extends StatelessWidget {
  final Target target;
  const _TargetHeader({required this.target});

  @override
  Widget build(BuildContext context) {
    final t = target;
    return DarkCard(
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: t.platformColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(
                  color: t.platformColor.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Center(
              child: Text(
                t.name.isNotEmpty ? t.name[0].toUpperCase() : '?',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: t.platformColor),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.name,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: t.platformColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(t.platform,
                          style: TextStyle(
                              fontSize: 12,
                              color: t.platformColor,
                              fontWeight: FontWeight.w500)),
                    ),
                    const SizedBox(width: 8),
                    Text('• ${t.goal}',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white38)),
                  ],
                ),
                if (t.firstImpression.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(t.firstImpression,
                      style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                          height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
                if (t.personality.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('🎭 ${t.personality}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white38,
                          height: 1.4),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String emoji;
  final String title;
  const _SectionLabel({required this.emoji, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ],
    );
  }
}

// ── Connection Tracker ────────────────────────────────────────────────────────

class _TrackerSection extends StatelessWidget {
  final Target target;
  const _TrackerSection({required this.target});

  String _fmtDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${d.day}/${d.month}';
  }

  @override
  Widget build(BuildContext context) {
    final history = target.interestHistory;

    if (history.isEmpty) {
      return DarkCard(
        child: Column(
          children: [
            const SizedBox(height: 8),
            const Text('📈', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 12),
            const Text('No data yet',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(height: 8),
            Text(
              'Run Mind Reader with "${target.name}" selected.\nYour interest scores will appear here over time.',
              style:
                  const TextStyle(fontSize: 13, color: Colors.white38, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    }

    return DarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Interest: ${target.latestInterestScore}/100',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: target.interestColor),
                  ),
                  const SizedBox(height: 2),
                  Text(target.trendLabel,
                      style:
                          TextStyle(fontSize: 12, color: target.trendColor)),
                ],
              ),
              Text(target.interestEmoji,
                  style: const TextStyle(fontSize: 32)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 110,
            child: CustomPaint(
              painter: InterestChartPainter(data: history),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${history.length} data point${history.length > 1 ? 's' : ''}',
                style: const TextStyle(fontSize: 11, color: Colors.white30),
              ),
              Text(
                'Last: ${_fmtDate(history.last.date)}',
                style: const TextStyle(fontSize: 11, color: Colors.white30),
              ),
            ],
          ),
          if (history.length >= 2) ...[
            const SizedBox(height: 12),
            Container(height: 1, color: AppTheme.borderDark),
            const SizedBox(height: 10),
            ...history.reversed.take(3).map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _dotColor(p.score),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${p.score}  —  ${p.label}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white60)),
                        const Spacer(),
                        Text(_fmtDate(p.date),
                            style: const TextStyle(
                                fontSize: 11, color: Colors.white30)),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Color _dotColor(int s) {
    if (s >= 70) return const Color(0xFF00B894);
    if (s >= 40) return const Color(0xFFFDCB6E);
    return const Color(0xFFE8445A);
  }
}

// ── Chart Painter ─────────────────────────────────────────────────────────────

class InterestChartPainter extends CustomPainter {
  final List<InterestDataPoint> data;
  const InterestChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    const pL = 8.0, pR = 8.0, pT = 18.0, pB = 8.0;
    final cW = size.width - pL - pR;
    final cH = size.height - pT - pB;

    final pts = <Offset>[];
    for (int i = 0; i < data.length; i++) {
      final x = pL +
          (data.length == 1 ? cW / 2 : (i / (data.length - 1)) * cW);
      final y = pT + (1 - data[i].score / 100) * cH;
      pts.add(Offset(x, y));
    }

    final latest = data.last.score;
    final lc = latest >= 70
        ? const Color(0xFF00B894)
        : latest >= 40
            ? const Color(0xFFFDCB6E)
            : const Color(0xFFE8445A);

    if (pts.length > 1) {
      // Gradient fill
      final fill = Path()
        ..moveTo(pts.first.dx, size.height - pB);
      for (int i = 0; i < pts.length; i++) {
        if (i == 0) {
          fill.lineTo(pts[i].dx, pts[i].dy);
        } else {
          final cpX = (pts[i - 1].dx + pts[i].dx) / 2;
          fill.cubicTo(
              cpX, pts[i - 1].dy, cpX, pts[i].dy, pts[i].dx, pts[i].dy);
        }
      }
      fill
        ..lineTo(pts.last.dx, size.height - pB)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, pT),
            Offset(0, size.height - pB),
            [lc.withOpacity(0.35), lc.withOpacity(0.0)],
          ),
      );

      // Line
      final line = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        final cpX = (pts[i - 1].dx + pts[i].dx) / 2;
        line.cubicTo(
            cpX, pts[i - 1].dy, cpX, pts[i].dy, pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = lc
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    // Dots + score labels
    for (int i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], 5, Paint()..color = lc);
      canvas.drawCircle(
          pts[i], 3, Paint()..color = const Color(0xFF22222E));

      final tp = TextPainter(
        text: TextSpan(
          text: '${data[i].score}',
          style: TextStyle(
              fontSize: 10, color: lc, fontWeight: FontWeight.w700),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(
          canvas, Offset(pts[i].dx - tp.width / 2, pts[i].dy - 17));
    }
  }

  @override
  bool shouldRepaint(covariant InterestChartPainter old) =>
      old.data.length != data.length;
}

// ── Strategy Section ──────────────────────────────────────────────────────────

class _StrategySection extends StatelessWidget {
  final Target target;
  final bool isLoading;
  final Map<String, dynamic>? result;
  final String? error;
  final VoidCallback onGenerate;

  const _StrategySection({
    required this.target,
    required this.isLoading,
    required this.result,
    required this.error,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (target.lastStrategy != null && result == null) ...[
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('💡', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last goal',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.teal)),
                    const SizedBox(height: 4),
                    Text(target.lastStrategy!,
                        style: const TextStyle(
                            fontSize: 14, color: Colors.white, height: 1.4)),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 10),
        ],
        GradientButton(
          label: result != null ? 'Regenerate Strategy' : 'Generate Strategy',
          icon: Icons.map_outlined,
          isLoading: isLoading,
          onTap: onGenerate,
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error!,
                style: const TextStyle(
                    color: AppTheme.primary, fontSize: 13)),
          ),
        if (result != null) ...[
          const SizedBox(height: 16),
          _StrategyResults(result: result!),
        ],
      ],
    );
  }
}

class _StrategyResults extends StatelessWidget {
  final Map<String, dynamic> result;
  const _StrategyResults({required this.result});

  @override
  Widget build(BuildContext context) {
    final moves = result['next_moves'] as List? ?? [];
    final dontDo = result['what_not_to_do'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stage card
        DarkCard(
          borderColor: AppTheme.purple.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('📍', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Text('Current stage',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.purple)),
              ]),
              const SizedBox(height: 8),
              Text(result['current_stage'] ?? '',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 4),
              Text(result['stage_description'] ?? '',
                  style: const TextStyle(
                      fontSize: 13, color: Colors.white60, height: 1.4)),
            ],
          ),
        ).animate().fadeIn(),
        const SizedBox(height: 10),

        if (result['goal_this_week'] != null)
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('🏆', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Goal this week',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.teal)),
                    const SizedBox(height: 4),
                    Text(result['goal_this_week'],
                        style: const TextStyle(
                            fontSize: 14, color: Colors.white, height: 1.4)),
                  ],
                ),
              ),
            ]),
          ).animate().fadeIn(delay: 60.ms),

        const SizedBox(height: 14),
        const Text('Next moves',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
        const SizedBox(height: 8),

        ...moves.asMap().entries.map((e) {
          final m = e.value as Map;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DarkCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${(m['priority'] as int?) ?? e.key + 1}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m['action'] ?? '',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                        if ((m['message'] as String?)?.isNotEmpty == true) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceDark,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '"${m['message']}"',
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                  fontStyle: FontStyle.italic,
                                  height: 1.4),
                            ),
                          ),
                        ],
                        if ((m['why'] as String?)?.isNotEmpty == true) ...[
                          const SizedBox(height: 6),
                          Text(m['why'],
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white38,
                                  height: 1.3)),
                        ],
                        if ((m['timing'] as String?)?.isNotEmpty == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: TagChip(
                                label: '⏱ ${m['timing']}',
                                color: AppTheme.amber),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(
              delay: Duration(milliseconds: 80 + e.key * 70));
        }),

        if (dontDo.isNotEmpty) ...[
          const SizedBox(height: 8),
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🚫', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Text('Do NOT do these',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary)),
                ]),
                const SizedBox(height: 8),
                ...dontDo.map((d) => BulletItem(
                    text: d.toString(), dotColor: AppTheme.primary)),
              ],
            ),
          ).animate().fadeIn(),
        ],

        if ((result['timeline'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          DarkCard(
            borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('🗓', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Timeline',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.amber)),
                    const SizedBox(height: 4),
                    Text(result['timeline'],
                        style: const TextStyle(
                            fontSize: 13, color: Colors.white70, height: 1.4)),
                  ],
                ),
              ),
            ]),
          ).animate().fadeIn(),
        ],
      ],
    );
  }
}

// ── Profile Analyzer Section ──────────────────────────────────────────────────

class _AnalyzerSection extends StatelessWidget {
  final Target target;
  final TextEditingController bioCtrl;
  final bool isLoading;
  final Map<String, dynamic>? result;
  final String? error;
  final VoidCallback onAnalyze;

  const _AnalyzerSection({
    required this.target,
    required this.bioCtrl,
    required this.isLoading,
    required this.result,
    required this.error,
    required this.onAnalyze,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (target.profileSummary != null && result == null) ...[
          DarkCard(
            borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('🧬', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last analysis',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.purple)),
                    const SizedBox(height: 4),
                    Text(target.profileSummary!,
                        style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                            height: 1.4)),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 10),
        ],

        TextField(
          controller: bioCtrl,
          maxLines: 4,
          style:
              const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
          decoration: InputDecoration(
            hintText:
                'Paste ${target.name}\'s bio, captions, posts, or observations...',
            hintStyle:
                const TextStyle(color: Color(0xFF6B6B80), fontSize: 13),
            filled: true,
            fillColor: AppTheme.cardDark,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.borderDark, width: 0.5)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.borderDark, width: 0.5)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.purple, width: 1)),
          ),
        ),

        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error!,
                style: const TextStyle(
                    color: AppTheme.primary, fontSize: 13)),
          ),

        const SizedBox(height: 10),
        GestureDetector(
          onTap: isLoading ? null : onAnalyze,
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.purple,
                  AppTheme.purple.withValues(alpha: 0.75)
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.purple.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: isLoading
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.psychology_rounded,
                          size: 18, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Analyze Their Profile',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
          ),
        ),

        if (result != null) ...[
          const SizedBox(height: 16),
          _AnalyzerResults(result: result!),
        ],
      ],
    );
  }
}

class _AnalyzerResults extends StatelessWidget {
  final Map<String, dynamic> result;
  const _AnalyzerResults({required this.result});

  @override
  Widget build(BuildContext context) {
    final greenFlags = result['green_flags'] as List? ?? [];
    final redFlags = result['red_flags'] as List? ?? [];
    final topics = result['topics_she_loves'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DarkCard(
          borderColor: AppTheme.purple.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('🧬', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text('Personality type',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.purple)),
              ]),
              const SizedBox(height: 8),
              Text(result['personality_type'] ?? '',
                  style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              if ((result['mbti_hint'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 6),
                TagChip(label: result['mbti_hint'], color: AppTheme.purple),
              ],
              if ((result['what_she_wants'] as String?)?.isNotEmpty ==
                  true) ...[
                const SizedBox(height: 8),
                Text(result['what_she_wants'],
                    style: const TextStyle(
                        fontSize: 13, color: Colors.white60, height: 1.5)),
              ],
            ],
          ),
        ).animate().fadeIn(),

        const SizedBox(height: 10),

        if (greenFlags.isNotEmpty || redFlags.isNotEmpty)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (greenFlags.isNotEmpty)
                Expanded(
                    child: _FlagColumn(
                        title: 'Green flags',
                        items: greenFlags.cast<String>(),
                        color: AppTheme.teal,
                        emoji: '✅')),
              if (greenFlags.isNotEmpty && redFlags.isNotEmpty)
                const SizedBox(width: 10),
              if (redFlags.isNotEmpty)
                Expanded(
                    child: _FlagColumn(
                        title: 'Red flags',
                        items: redFlags.cast<String>(),
                        color: AppTheme.primary,
                        emoji: '⚠️')),
            ],
          ).animate().fadeIn(delay: 80.ms),

        const SizedBox(height: 10),

        if ((result['approach_style'] as String?)?.isNotEmpty == true)
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🎯', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 8),
                  Text('How to approach her',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.teal)),
                ]),
                const SizedBox(height: 8),
                Text(result['approach_style'],
                    style: const TextStyle(
                        fontSize: 14, color: Colors.white, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 120.ms),

        if (topics.isNotEmpty) ...[
          const SizedBox(height: 10),
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Topics she loves',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white54)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: topics
                      .map((t) => TagChip(
                          label: t.toString(), color: AppTheme.amber))
                      .toList(),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms),
        ],

        if ((result['avoid'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.2),
            child: Row(children: [
              const Text('🚫', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Avoid',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white38)),
                    const SizedBox(height: 4),
                    Text(result['avoid'],
                        style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white54,
                            height: 1.4)),
                  ],
                ),
              ),
            ]),
          ).animate().fadeIn(delay: 180.ms),
        ],

        if ((result['opening_angle'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          DarkCard(
            borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('⚡', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Best opening angle',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.amber)),
                    const SizedBox(height: 4),
                    Text(result['opening_angle'],
                        style: const TextStyle(
                            fontSize: 14, color: Colors.white, height: 1.4)),
                  ],
                ),
              ),
            ]),
          ).animate().fadeIn(delay: 210.ms),
        ],
      ],
    );
  }
}

class _FlagColumn extends StatelessWidget {
  final String title;
  final List<String> items;
  final Color color;
  final String emoji;

  const _FlagColumn({
    required this.title,
    required this.items,
    required this.color,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 6),
            Text(title,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ]),
          const SizedBox(height: 8),
          ...items.take(4).map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• $f',
                    style: const TextStyle(
                        fontSize: 12, color: Colors.white60, height: 1.4)),
              )),
        ],
      ),
    );
  }
}
