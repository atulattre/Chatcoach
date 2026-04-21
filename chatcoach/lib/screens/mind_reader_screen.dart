import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/claude_service.dart';
import '../services/target_manager.dart';
import '../models/target.dart';
import '../widgets/credit_widgets.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chat_input_widget.dart';
import '../widgets/target_selector_widget.dart';
import 'targets_screen.dart';

class MindReaderScreen extends StatefulWidget {
  const MindReaderScreen({super.key});

  @override
  State<MindReaderScreen> createState() => _MindReaderScreenState();
}

class _MindReaderScreenState extends State<MindReaderScreen> {
  final _chatController = TextEditingController();
  final _behaviorController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _result;
  String? _error;

  // Target selector state
  Target? _selectedTarget;

  Future<void> _analyze() async {
    if (_chatController.text.trim().isEmpty) {
      setState(() => _error = 'Paste your chat first');
      return;
    }
    setState(() {
      _isLoading = true;
      _result = null;
      _error = null;
    });
    try {
      final result = await ClaudeService.analyzeMindset(
        chatHistory: _chatController.text.trim(),
        theirBehavior: _behaviorController.text.trim(),
      );
      setState(() {
        _result = result;
        _isLoading = false;
      });

      // ── Auto-save interest score to target ──────────────────────────
      if (_selectedTarget != null) {
        final score = (result['interest_score'] as num?)?.toInt() ?? 0;
        final label = result['interest_label'] as String? ?? 'Analyzed';
        await TargetManager.addInterestScore(
            _selectedTarget!.id, score, label);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Interest score ($score/100) saved to ${_selectedTarget!.name} 📊'),
              backgroundColor: AppTheme.teal,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } on CreditException catch (e) {
      setState(() => _isLoading = false);
      if (mounted) CreditErrorDialog.show(context, e.message);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Read Their Mind')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Target selector ──────────────────────────────────────
            TargetSelectorWidget(
              selectedTarget: _selectedTarget,
              onTargetChanged: (t) => setState(() => _selectedTarget = t),
              onManageTargets: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TargetsScreen()),
              ),
            ),

            DarkCard(
              borderColor: AppTheme.purple.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Text('🧠', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('What are they really thinking?',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                        Text(
                          _selectedTarget != null
                              ? 'Results will be tracked for ${_selectedTarget!.name}'
                              : 'Paste your chat — I\'ll decode their mindset and interest level',
                          style: TextStyle(
                              fontSize: 13, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),

            const SizedBox(height: 20),

            ChatInputWidget(
              controller: _chatController,
              hint: 'Paste chat or tap Screenshot to upload...',
              maxLines: 6,
              label: 'Paste your chat *',
            ),
            const SizedBox(height: 14),

            _Label('Other observations (optional)'),
            TextField(
              controller: _behaviorController,
              maxLines: 2,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText:
                    'e.g. They watched my stories but didn\'t reply. Online 2 hours ago.',
              ),
            ),

            const SizedBox(height: 8),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!,
                    style: const TextStyle(
                        color: AppTheme.primary, fontSize: 13)),
              ),

            const SizedBox(height: 4),
            GradientButton(
              label: 'Analyze Their Mind',
              icon: Icons.psychology_rounded,
              isLoading: _isLoading,
              onTap: _analyze,
            ),

            if (_result != null) ...[
              const SizedBox(height: 28),
              _MindResults(result: _result!),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Results (identical to before) ─────────────────────────────────────────────

class _MindResults extends StatelessWidget {
  final Map<String, dynamic> result;
  const _MindResults({required this.result});

  @override
  Widget build(BuildContext context) {
    final score = (result['interest_score'] as num?)?.toInt() ?? 0;
    final label = result['interest_label'] ?? '';
    final signals = result['signals'] as Map? ?? {};
    final positiveSignals = signals['positive'] as List? ?? [];
    final negativeSignals = signals['negative'] as List? ?? [];
    final mistakes = result['your_mistakes'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DarkCard(
          child: Row(
            children: [
              InterestCircle(score: score, label: label),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Attachment style',
                        style: TextStyle(
                            fontSize: 12, color: Colors.white54)),
                    const SizedBox(height: 4),
                    Text(
                      result['their_attachment_style'] ?? '',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result['attachment_explanation'] ?? '',
                      style: const TextStyle(
                          fontSize: 13, color: Colors.white60, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(),

        const SizedBox(height: 14),

        if (result['what_they_think'] != null)
          DarkCard(
            borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('💭', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('What they\'re thinking right now',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.purple)),
                ]),
                const SizedBox(height: 10),
                Text(result['what_they_think'],
                    style: const TextStyle(
                        fontSize: 14, color: Colors.white, height: 1.6)),
              ],
            ),
          ).animate().fadeIn(delay: 100.ms),

        const SizedBox(height: 14),

        if (result['their_personality'] != null)
          DarkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🎭', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Their personality type',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70)),
                ]),
                const SizedBox(height: 8),
                Text(result['their_personality'],
                    style: const TextStyle(
                        fontSize: 14, color: Colors.white60, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms),

        const SizedBox(height: 14),

        if (positiveSignals.isNotEmpty || negativeSignals.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: _SignalsCard(
                    title: 'Green signals',
                    signals: positiveSignals.cast<String>(),
                    color: AppTheme.teal,
                    emoji: '✅'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SignalsCard(
                    title: 'Warning signs',
                    signals: negativeSignals.cast<String>(),
                    color: AppTheme.primary,
                    emoji: '⚠️'),
              ),
            ],
          ).animate().fadeIn(delay: 200.ms),

        const SizedBox(height: 14),

        if (result['what_they_want'] != null)
          DarkCard(
            borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🎯', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('What they want from this',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.amber)),
                ]),
                const SizedBox(height: 8),
                Text(result['what_they_want'],
                    style: const TextStyle(
                        fontSize: 14, color: Colors.white70, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 250.ms),

        const SizedBox(height: 14),

        if (mistakes.isNotEmpty)
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🔍', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('What might be hurting your chances',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary)),
                ]),
                const SizedBox(height: 10),
                ...mistakes.map((m) =>
                    BulletItem(text: m.toString(), dotColor: AppTheme.primary)),
              ],
            ),
          ).animate().fadeIn(delay: 300.ms),

        const SizedBox(height: 14),

        if (result['what_to_do_next'] != null)
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('➡️', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Your next move',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.teal)),
                ]),
                const SizedBox(height: 8),
                Text(
                  result['what_to_do_next'],
                  style: const TextStyle(
                      fontSize: 15,
                      color: Colors.white,
                      height: 1.6,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 350.ms),
      ],
    );
  }
}

class _SignalsCard extends StatelessWidget {
  final String title;
  final List<String> signals;
  final Color color;
  final String emoji;

  const _SignalsCard({
    required this.title,
    required this.signals,
    required this.color,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(title,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ]),
          const SizedBox(height: 8),
          if (signals.isEmpty)
            Text('None detected',
                style: TextStyle(fontSize: 12, color: Colors.white38))
          else
            ...signals.take(4).map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $s',
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white60, height: 1.4)),
                )),
        ],
      ),
    );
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
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.7))),
    );
  }
}
