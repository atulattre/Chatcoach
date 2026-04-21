import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/claude_service.dart';
import '../widgets/credit_widgets.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chat_input_widget.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  final _chatController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _result;
  String? _error;

  Future<void> _analyze() async {
    if (_chatController.text.trim().isEmpty) {
      setState(() => _error = 'Paste your conversation first');
      return;
    }
    setState(() { _isLoading = true; _result = null; _error = null; });
    try {
      final result = await ClaudeService.scoreHealth(
        chatHistory: _chatController.text.trim(),
      );
      setState(() { _result = result; _isLoading = false; });
    } on CreditException catch (e) {
      setState(() { _isLoading = false; });
      if (mounted) CreditErrorDialog.show(context, e.message);
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat Health Score'),
        actions: [
          if (_result != null)
            IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _analyze),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DarkCard(
              borderColor: AppTheme.teal.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Text('🧠', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Full conversation audit',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
                        Text('Find out if you\'re coming across needy, boring, or amazing',
                            style: TextStyle(fontSize: 13, color: Colors.white54)),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),

            const SizedBox(height: 20),

            ChatInputWidget(
              controller: _chatController,
              hint: 'Paste full chat or tap Screenshot...',
              maxLines: 8,
              label: 'Paste the full conversation *',
            ),

            const SizedBox(height: 8),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!, style: const TextStyle(color: AppTheme.primary, fontSize: 13)),
              ),

            const SizedBox(height: 4),
            GradientButton(
              label: 'Audit My Conversation',
              icon: Icons.bar_chart_rounded,
              isLoading: _isLoading,
              onTap: _analyze,
            ),

            if (_result != null) ...[
              const SizedBox(height: 28),
              _HealthResults(result: _result!),
            ],
          ],
        ),
      ),
    );
  }
}

class _HealthResults extends StatelessWidget {
  final Map<String, dynamic> result;
  const _HealthResults({required this.result});

  @override
  Widget build(BuildContext context) {
    final overall = (result['overall_score'] as num?)?.toInt() ?? 0;
    final grade = result['grade'] ?? 'C';
    final scores = result['scores'] as Map? ?? {};
    final youAre = result['you_are'] as List? ?? [];
    final quickFixes = result['quick_fixes'] as List? ?? [];

    final gradeColor = {
      'A': AppTheme.teal,
      'B': const Color(0xFF00CEC9),
      'C': AppTheme.amber,
      'D': AppTheme.accent,
      'F': AppTheme.primary,
    }[grade] ?? AppTheme.amber;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Overall score card
        DarkCard(
          child: Row(
            children: [
              // Big grade circle
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: gradeColor, width: 2),
                  color: gradeColor.withValues(alpha: 0.1),
                ),
                child: Center(
                  child: Text(
                    grade,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: gradeColor,
                    ),
                  ),
                ),
              ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),

              const SizedBox(width: 20),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overall score: $overall/100',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    if (youAre.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: youAre.take(3).map((w) =>
                          TagChip(label: w.toString(), color: gradeColor),
                        ).toList(),
                      ),
                    const SizedBox(height: 6),
                    if (result['you_seem'] != null)
                      Text(
                        result['you_seem'],
                        style: const TextStyle(fontSize: 13, color: Colors.white60, height: 1.4),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(),

        const SizedBox(height: 14),

        // Sub-scores
        DarkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'BREAKDOWN', icon: Icons.analytics_outlined),
              const SizedBox(height: 14),
              _SubScore('Conversation balance', scores['balance'], AppTheme.teal),
              const SizedBox(height: 10),
              _SubScore('Attraction level', scores['attraction'], AppTheme.primary),
              const SizedBox(height: 10),
              _SubScore('Emotional depth', scores['depth'], AppTheme.purple),
              const SizedBox(height: 10),
              _SubScore('Your value', scores['your_value'], AppTheme.amber),
              const SizedBox(height: 10),
              _SubScore('Their engagement', scores['their_engagement'], AppTheme.accent),
            ],
          ),
        ).animate().fadeIn(delay: 100.ms),

        const SizedBox(height: 14),

        // Biggest mistake
        if (result['biggest_mistake'] != null)
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🚨', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('#1 thing hurting you', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary)),
                ]),
                const SizedBox(height: 8),
                Text(result['biggest_mistake'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms),

        const SizedBox(height: 10),

        // Biggest strength
        if (result['biggest_strength'] != null)
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('💪', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('What you did well', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.teal)),
                ]),
                const SizedBox(height: 8),
                Text(result['biggest_strength'], style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms),

        const SizedBox(height: 14),

        // Quick fixes
        if (quickFixes.isNotEmpty) ...[
          const Text('Quick fixes', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 10),
          ...quickFixes.asMap().entries.map((e) {
            final fix = e.value as Map;
            final impact = fix['impact'] ?? 'Medium';
            final impactColor = impact == 'High' ? AppTheme.primary : impact == 'Medium' ? AppTheme.amber : AppTheme.teal;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DarkCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        fix['fix'] ?? '',
                        style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4),
                      ),
                    ),
                    const SizedBox(width: 10),
                    TagChip(label: impact, color: impactColor),
                  ],
                ),
              ),
            ).animate().fadeIn(delay: Duration(milliseconds: 250 + e.key * 60));
          }),
        ],

        // Vibe check
        if (result['vibe_check'] != null) ...[
          const SizedBox(height: 4),
          DarkCard(
            borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🔮', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Vibe check', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.purple)),
                ]),
                const SizedBox(height: 8),
                Text(result['vibe_check'], style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 400.ms),
        ],
      ],
    );
  }
}

class _SubScore extends StatelessWidget {
  final String label;
  final dynamic rawScore;
  final Color color;

  const _SubScore(this.label, this.rawScore, this.color);

  @override
  Widget build(BuildContext context) {
    final score = (rawScore as num?)?.toInt() ?? 0;
    return ScoreMeter(score: score, label: label, color: color);
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.7))),
    );
  }
}