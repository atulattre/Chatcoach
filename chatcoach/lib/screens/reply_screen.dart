import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/claude_service.dart';
import '../widgets/credit_widgets.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chat_input_widget.dart';

class ReplyScreen extends StatefulWidget {
  const ReplyScreen({super.key});

  @override
  State<ReplyScreen> createState() => _ReplyScreenState();
}

class _ReplyScreenState extends State<ReplyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reply Helper'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppTheme.primary,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: AppTheme.primary,
          unselectedLabelColor: Colors.white38,
          tabs: const [
            Tab(text: 'What to reply'),
            Tab(text: 'Rescue chat'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _ReplyTab(),
          _RescueTab(),
        ],
      ),
    );
  }
}

// ─── What to Reply ───────────────────────────────────────────────────────────

class _ReplyTab extends StatefulWidget {
  const _ReplyTab();

  @override
  State<_ReplyTab> createState() => _ReplyTabState();
}

class _ReplyTabState extends State<_ReplyTab> {
  final _chatController = TextEditingController();
  final _lastMsgController = TextEditingController();
  final _situationController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _result;
  String? _error;

  Future<void> _getSuggestions() async {
    if (_lastMsgController.text.trim().isEmpty) {
      setState(() => _error = 'Enter their last message');
      return;
    }
    setState(() { _isLoading = true; _result = null; _error = null; });
    try {
      final result = await ClaudeService.suggestReplies(
        chatHistory: _chatController.text.trim(),
        theirLastMessage: _lastMsgController.text.trim(),
        yourSituation: _situationController.text.trim().isEmpty
            ? 'General dating conversation'
            : _situationController.text.trim(),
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label('Their last message *'),
          TextField(
            controller: _lastMsgController,
            style: const TextStyle(color: Colors.white),
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'What did they just say?'),
          ),
          const SizedBox(height: 14),

          ChatInputWidget(
            controller: _chatController,
            hint: 'Paste the last few messages or tap Screenshot...',
            maxLines: 5,
            label: 'Chat history (optional but helps)',
          ),
          const SizedBox(height: 14),

          _Label('Your situation (optional)'),
          TextField(
            controller: _situationController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'e.g. We met 2 days ago on Tinder, this is our 3rd day talking',
            ),
          ),

          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_error!, style: const TextStyle(color: AppTheme.primary, fontSize: 13)),
            ),

          const SizedBox(height: 4),
          GradientButton(
            label: 'Get Reply Suggestions',
            icon: Icons.lightbulb_outline_rounded,
            isLoading: _isLoading,
            onTap: _getSuggestions,
          ),

          if (_result != null) ...[
            const SizedBox(height: 28),
            _ReplyResults(result: _result!),
          ],
        ],
      ),
    );
  }
}

class _ReplyResults extends StatelessWidget {
  final Map<String, dynamic> result;
  const _ReplyResults({required this.result});

  @override
  Widget build(BuildContext context) {
    final replies = result['replies'] as List? ?? [];
    final timing = result['timing'] as Map? ?? {};

    final labelColors = {
      'Safe': AppTheme.teal,
      'Bold': AppTheme.primary,
      'Playful': AppTheme.amber,
      'Vulnerable': AppTheme.purple,
      'Witty': AppTheme.accent,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Their vibe
        if (result['their_vibe'] != null)
          DarkCard(
            borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Row(
              children: [
                Text('💭', style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Their vibe right now', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.purple)),
                      const SizedBox(height: 4),
                      Text(result['their_vibe'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(),

        const SizedBox(height: 14),

        // Timing badge
        if (timing['advice'] != null)
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Row(
              children: [
                Text('⏰', style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('When to reply', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.teal)),
                      const SizedBox(height: 4),
                      Text(timing['advice'], style: const TextStyle(fontSize: 14, color: Colors.white)),
                      if (timing['reason'] != null)
                        Text(timing['reason'], style: const TextStyle(fontSize: 12, color: Colors.white54)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 80.ms),

        const SizedBox(height: 16),
        Text('Reply options', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 10),

        ...replies.asMap().entries.map((e) {
          final r = e.value as Map;
          final label = r['label'] ?? 'Reply';
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              children: [
                ReplyCard(
                  text: r['text'] ?? '',
                  label: label,
                  why: r['why'] ?? '',
                  labelColor: labelColors[label] ?? AppTheme.primary,
                ),
                if (r['expected_reaction'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, left: 4),
                    child: Row(
                      children: [
                        Icon(Icons.arrow_forward, size: 12, color: Colors.white38),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Expected: ${r['expected_reaction']}',
                            style: const TextStyle(fontSize: 11, color: Colors.white38),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }),

        // Power move
        if (result['power_move'] != null) ...[
          const SizedBox(height: 4),
          DarkCard(
            borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Row(
              children: [
                Text('⚡', style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Power move (bold option)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.amber)),
                      const SizedBox(height: 4),
                      Text(result['power_move'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 300.ms),
        ],

        // Avoid
        if (result['avoid'] != null) ...[
          const SizedBox(height: 10),
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.2),
            child: Row(
              children: [
                Text('🚫', style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Avoid saying', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white54)),
                      const SizedBox(height: 4),
                      Text(result['avoid'], style: const TextStyle(fontSize: 13, color: Colors.white54, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Rescue Chat ─────────────────────────────────────────────────────────────

class _RescueTab extends StatefulWidget {
  const _RescueTab();

  @override
  State<_RescueTab> createState() => _RescueTabState();
}

class _RescueTabState extends State<_RescueTab> {
  final _chatController = TextEditingController();
  final _whatHappenedController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _result;
  String? _error;

  Future<void> _rescue() async {
    if (_chatController.text.trim().isEmpty) {
      setState(() => _error = 'Paste the conversation');
      return;
    }
    setState(() { _isLoading = true; _result = null; _error = null; });
    try {
      final result = await ClaudeService.rescueChat(
        chatHistory: _chatController.text.trim(),
        whatHappened: _whatHappenedController.text.trim(),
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DarkCard(
            borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Row(
              children: [
                Text('🚑', style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Chat dying? We can fix it.', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
                      Text('Paste the boring/dead chat. I\'ll diagnose it and give you moves to bring it back to life.', style: TextStyle(fontSize: 13, color: Colors.white54)),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(),

          const SizedBox(height: 20),

          ChatInputWidget(
            controller: _chatController,
            hint: 'Paste the boring chat or tap Screenshot...',
            maxLines: 5,
            label: 'The dead chat *',
          ),
          const SizedBox(height: 14),

          _Label('What happened? (optional)'),
          TextField(
            controller: _whatHappenedController,
            maxLines: 2,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'e.g. She stopped replying 3 days ago. Or: it got boring after a good start.',
            ),
          ),

          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_error!, style: const TextStyle(color: AppTheme.primary, fontSize: 13)),
            ),

          const SizedBox(height: 4),
          GradientButton(
            label: 'Rescue This Chat',
            icon: Icons.healing_rounded,
            isLoading: _isLoading,
            onTap: _rescue,
          ),

          if (_result != null) ...[
            const SizedBox(height: 28),
            _RescueResults(result: _result!),
          ],
        ],
      ),
    );
  }
}

class _RescueResults extends StatelessWidget {
  final Map<String, dynamic> result;
  const _RescueResults({required this.result});

  @override
  Widget build(BuildContext context) {
    final moves = result['rescue_moves'] as List? ?? [];
    final shouldText = result['should_you_text'] as bool? ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Diagnosis
        DarkCard(
          borderColor: AppTheme.amber.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text('🔍', style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text('Diagnosis', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.amber)),
              ]),
              const SizedBox(height: 8),
              Text(result['diagnosis'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.5)),
              if (result['the_real_problem'] != null) ...[
                const SizedBox(height: 8),
                Text('Root cause: ${result['the_real_problem']}',
                    style: const TextStyle(fontSize: 12, color: Colors.white38, height: 1.4)),
              ],
            ],
          ),
        ).animate().fadeIn(),

        const SizedBox(height: 14),

        // Should you text?
        if (!shouldText && result['if_no_text_reason'] != null)
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text('⛔', style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Don\'t text right now', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                ]),
                const SizedBox(height: 8),
                Text(result['if_no_text_reason'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(delay: 80.ms),

        if (shouldText) ...[
          Text('Rescue moves', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 10),

          ...moves.asMap().entries.map((e) {
            final m = e.value as Map;
            final typeColors = {
              'Topic shift': AppTheme.teal,
              'Callback': AppTheme.purple,
              'Playful tease': AppTheme.amber,
              'Vulnerability': AppTheme.accent,
              'Bold question': AppTheme.primary,
            };
            final type = m['type'] ?? 'Move';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReplyCard(
                text: m['message'] ?? '',
                label: type,
                why: '${m['explanation'] ?? ''}\nEnergy shift: ${m['energy_shift'] ?? ''}',
                labelColor: typeColors.entries
                    .firstWhere((e) => type.contains(e.key), orElse: () => MapEntry('', AppTheme.teal))
                    .value,
              ),
            );
          }),

          // Nuclear option
          if (result['nuclear_option'] != null) ...[
            const SizedBox(height: 4),
            DarkCard(
              borderColor: AppTheme.primary.withValues(alpha: 0.4),
              child: Row(
                children: [
                  Text('💥', style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nuclear option', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                        const SizedBox(height: 4),
                        Text(result['nuclear_option'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),
          ],
        ],

        // Lesson
        if (result['lesson'] != null) ...[
          const SizedBox(height: 10),
          DarkCard(
            child: Row(
              children: [
                Text('📚', style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lesson for next time', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white54)),
                      const SizedBox(height: 4),
                      Text(result['lesson'], style: const TextStyle(fontSize: 13, color: Colors.white60, height: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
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
      child: Text(
        text,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.7)),
      ),
    );
  }
}