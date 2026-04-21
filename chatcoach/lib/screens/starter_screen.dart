import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/claude_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/credit_widgets.dart';
import '../widgets/chat_input_widget.dart';
import '../widgets/target_selector_widget.dart';
import '../services/credit_manager.dart';
import '../models/target.dart';
import 'targets_screen.dart';

class StarterScreen extends StatefulWidget {
  const StarterScreen({super.key});

  @override
  State<StarterScreen> createState() => _StarterScreenState();
}

class _StarterScreenState extends State<StarterScreen> {
  final _nameController = TextEditingController();
  final _aboutController = TextEditingController();
  final _goalController = TextEditingController();

  String _platform = 'Dating App';
  bool _isLoading = false;
  Map<String, dynamic>? _result;
  String? _error;

  // Target selector
  Target? _selectedTarget;

  final List<Map<String, dynamic>> _platforms = [
    {'label': 'Dating App', 'icon': '💘', 'color': AppTheme.primary, 'examples': 'Tinder, Bumble, Hinge'},
    {'label': 'Social Media', 'icon': '📱', 'color': AppTheme.purple, 'examples': 'Instagram, Snapchat'},
    {'label': 'Messaging', 'icon': '💬', 'color': AppTheme.teal, 'examples': 'WhatsApp, Telegram'},
    {'label': 'Professional', 'icon': '💼', 'color': AppTheme.amber, 'examples': 'LinkedIn, Email'},
    {'label': 'In Person', 'icon': '🤝', 'color': AppTheme.accent, 'examples': 'Met in real life'},
  ];

  void _onTargetSelected(Target? target) {
    setState(() {
      _selectedTarget = target;
      if (target != null) {
        // Auto-fill name from target
        if (_nameController.text.isEmpty) {
          _nameController.text = target.name;
        }
        // Auto-select closest platform match
        final tp = target.platform.toLowerCase();
        if (tp.contains('instagram') || tp.contains('snapchat')) {
          _platform = 'Social Media';
        } else if (tp.contains('whatsapp') || tp.contains('telegram')) {
          _platform = 'Messaging';
        } else if (tp.contains('linkedin')) {
          _platform = 'Professional';
        } else if (tp.contains('tinder') ||
            tp.contains('bumble') ||
            tp.contains('hinge')) {
          _platform = 'Dating App';
        } else if (tp == 'irl') {
          _platform = 'In Person';
        }
        // Pre-fill about from first impression + personality
        if (_aboutController.text.isEmpty) {
          final parts = <String>[];
          if (target.firstImpression.isNotEmpty) parts.add(target.firstImpression);
          if (target.personality.isNotEmpty) parts.add('Personality: ${target.personality}');
          if (parts.isNotEmpty) _aboutController.text = parts.join('\n');
        }
      }
    });
  }

  Future<void> _generate() async {
    if (_aboutController.text.trim().isEmpty) {
      setState(() => _error = 'Tell me something about this person');
      return;
    }
    setState(() { _isLoading = true; _result = null; _error = null; });
    try {
      final result = await ClaudeService.generateOpeners(
        name: _nameController.text.trim().isEmpty
            ? (_selectedTarget?.name ?? 'them')
            : _nameController.text.trim(),
        about: _aboutController.text.trim(),
        platform: _platform,
        yourGoal: _goalController.text.trim().isEmpty
            ? 'get to know them'
            : _goalController.text.trim(),
      );
      setState(() { _result = result; _isLoading = false; });
    } on CreditException catch (e) {
      setState(() => _isLoading = false);
      if (mounted) CreditErrorDialog.show(context, e.message);
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sel = _platforms.firstWhere((p) => p['label'] == _platform);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversation Starter'),
        actions: [
          if (_result != null)
            IconButton(
                icon: const Icon(Icons.refresh_rounded), onPressed: _generate),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CreditStatusBar(featureKey: 'starter'),

            // ── Target selector ────────────────────────────────────────
            TargetSelectorWidget(
              selectedTarget: _selectedTarget,
              onTargetChanged: _onTargetSelected,
              onManageTargets: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TargetsScreen()),
              ),
            ),

            DarkCard(
              borderColor: AppTheme.primary.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Text('💌', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Start perfectly',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                        Text(
                          _selectedTarget != null
                              ? 'Generating openers for ${_selectedTarget!.name}'
                              : 'Tell me about them — I\'ll write openers that actually get replies',
                          style: TextStyle(fontSize: 13, color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),

            const SizedBox(height: 20),

            _Label('Their name (optional)'),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                  hintText: 'e.g. Priya, Aryan, "gym crush"'),
            ),
            const SizedBox(height: 16),

            ChatInputWidget(
              controller: _aboutController,
              label: 'About them * — or upload their profile screenshot',
              hint: 'e.g. She loves travel, posts gym photos, works in marketing, has a dog...',
              maxLines: 4,
              showScreenshotButton: true,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 5, bottom: 16),
              child: Text(
                'Tip: screenshot their Tinder/Instagram profile — Claude reads it automatically',
                style: TextStyle(fontSize: 11, color: Colors.white24),
              ),
            ),

            _Label('Where are you messaging them?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _platforms.map((p) {
                final isSelected = p['label'] == _platform;
                final color = p['color'] as Color;
                return GestureDetector(
                  onTap: () => setState(() => _platform = p['label'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? color.withValues(alpha: 0.15)
                          : AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? color : AppTheme.borderDark,
                        width: isSelected ? 1 : 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(p['icon'] as String,
                            style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 6),
                        Text(
                          p['label'] as String,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected ? color : Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 5, bottom: 16),
              child: Text(
                'e.g. ${sel['examples']}',
                style: TextStyle(fontSize: 11, color: Colors.white30),
              ),
            ),

            _Label('Your goal (optional)'),
            TextField(
              controller: _goalController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText:
                    'e.g. Get a date, just vibe, reconnect, make friends',
              ),
            ),

            const SizedBox(height: 10),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!,
                    style: const TextStyle(
                        color: AppTheme.primary, fontSize: 13)),
              ),

            const SizedBox(height: 4),
            GradientButton(
              label: 'Generate Openers',
              icon: Icons.auto_awesome_rounded,
              isLoading: _isLoading,
              onTap: _generate,
            ),

            if (_result != null) ...[
              const SizedBox(height: 28),
              _Results(result: _result!),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Results (unchanged) ───────────────────────────────────────────────────────

class _Results extends StatelessWidget {
  final Map<String, dynamic> result;
  const _Results({required this.result});

  @override
  Widget build(BuildContext context) {
    final openers = result['openers'] as List? ?? [];
    final toneColors = {
      'Playful': AppTheme.amber,
      'Confident': AppTheme.primary,
      'Curious': AppTheme.purple,
      'Vulnerable': AppTheme.teal,
      'Bold': AppTheme.primaryLight,
      'Witty': AppTheme.accent,
      'Teasing': AppTheme.amber,
      'Charming': AppTheme.primaryLight,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (result['their_likely_type'] != null) ...[
          DarkCard(
            borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🧠', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('My read on them',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.purple)),
                ]),
                const SizedBox(height: 8),
                Text(result['their_likely_type'],
                    style: const TextStyle(
                        fontSize: 14, color: Colors.white70, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(),
          const SizedBox(height: 14),
        ],

        const Text('Opening messages',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 12),

        ...openers.asMap().entries.map((e) {
          final o = e.value as Map;
          final tone = o['tone'] ?? 'Default';
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ReplyCard(
              text: o['message'] ?? '',
              label: tone,
              why: '${o['profile_detail_used'] != null ? 'Used: ${o['profile_detail_used']}\n' : ''}'
                  '${o['smile_trigger'] ?? ''}',
              labelColor: toneColors[tone] ?? AppTheme.primary,
            ),
          ).animate().fadeIn(delay: Duration(milliseconds: 60 * e.key));
        }),

        const SizedBox(height: 14),

        if (result['golden_rule'] != null)
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('✨', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Golden rule',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.teal,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(result['golden_rule'],
                        style: const TextStyle(
                            fontSize: 14, color: Colors.white, height: 1.5)),
                  ],
                ),
              ),
            ]),
          ),

        const SizedBox(height: 10),

        if (result['avoid'] != null)
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Row(children: [
              const Text('⚠️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Don\'t do this',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(result['avoid'],
                        style: const TextStyle(
                            fontSize: 14, color: Colors.white70, height: 1.5)),
                  ],
                ),
              ),
            ]),
          ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.7))),
      );
}
