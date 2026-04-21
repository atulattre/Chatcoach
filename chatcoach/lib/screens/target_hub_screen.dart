import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/target.dart';
import '../models/user_profile.dart';
import '../services/target_manager.dart';
import '../services/user_profile_manager.dart';
import '../services/claude_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/chat_input_widget.dart';
import 'targets_screen.dart';
import 'target_detail_screen.dart' show InterestChartPainter;

class TargetHubScreen extends StatefulWidget {
  final String targetId;
  const TargetHubScreen({super.key, required this.targetId});

  @override
  State<TargetHubScreen> createState() => _TargetHubScreenState();
}

class _TargetHubScreenState extends State<TargetHubScreen> {
  int _tab = 0;

  @override
  void initState() { super.initState(); TargetManager.addListener(_rebuild); }

  @override
  void dispose() { TargetManager.removeListener(_rebuild); super.dispose(); }

  void _rebuild() { if (mounted) setState(() {}); }

  Target? get _target => TargetManager.getById(widget.targetId);

  void _openEdit() {
    final t = _target; if (t == null) return;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => TargetFormSheet(existing: t, onSaved: (u) async => await TargetManager.update(u)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _target;
    if (t == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Not found', style: TextStyle(color: Colors.white))));

    final tabs = [
      _OverviewTab(target: t),
      _OpenerTab(target: t),
      _MindReaderTab(target: t),
      _ReplyRescueTab(target: t),
      _HealthTab(target: t),
      _AnalyzerTab(target: t),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: t.platformColor.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: Center(child: Text(t.name.isNotEmpty ? t.name[0].toUpperCase() : '?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.platformColor))),
          ),
          const SizedBox(width: 10),
          Text(t.name),
          if (t.interestHistory.isNotEmpty) ...[const SizedBox(width: 6), Text(t.interestEmoji, style: const TextStyle(fontSize: 14))],
        ]),
        actions: [IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: _openEdit)],
      ),
      body: IndexedStack(index: _tab, children: tabs),
      bottomNavigationBar: _HubBottomNav(active: _tab, onTap: (i) => setState(() => _tab = i)),
    );
  }
}

// ── Bottom Nav ────────────────────────────────────────────────────────────────

class _HubBottomNav extends StatelessWidget {
  final int active;
  final ValueChanged<int> onTap;

  const _HubBottomNav({required this.active, required this.onTap});

  static const _items = [
    {'icon': Icons.dashboard_outlined,     'activeIcon': Icons.dashboard_rounded,     'label': 'Track'},
    {'icon': Icons.chat_bubble_outline,    'activeIcon': Icons.chat_bubble_rounded,    'label': 'Opener'},
    {'icon': Icons.psychology_outlined,    'activeIcon': Icons.psychology_rounded,     'label': 'Mind'},
    {'icon': Icons.reply_outlined,         'activeIcon': Icons.reply_rounded,          'label': 'Reply'},
    {'icon': Icons.bar_chart_outlined,     'activeIcon': Icons.bar_chart_rounded,      'label': 'Health'},
    {'icon': Icons.manage_search_outlined, 'activeIcon': Icons.manage_search_rounded,  'label': 'Analyze'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: const Border(top: BorderSide(color: AppTheme.borderDark, width: 0.5)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(_items.length, (i) {
              final item = _items[i];
              final isActive = i == active;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive ? AppTheme.primary.withValues(alpha: 0.15) : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          isActive ? (item['activeIcon'] as IconData) : (item['icon'] as IconData),
                          size: 22,
                          color: isActive ? AppTheme.primary : const Color(0xFF6B6B80),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['label'] as String,
                        style: TextStyle(
                          fontSize: 10,
                          color: isActive ? AppTheme.primary : const Color(0xFF6B6B80),
                          fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 0 — Track (Overview + Strategy)
// ══════════════════════════════════════════════════════════════════════════════

class _OverviewTab extends StatefulWidget {
  final Target target;
  const _OverviewTab({required this.target});
  @override State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  bool _strategyLoading = false;
  Map<String, dynamic>? _strategy;
  String? _strategyError;

  Future<void> _generateStrategy() async {
    final t = widget.target;
    setState(() { _strategyLoading = true; _strategy = null; _strategyError = null; });
    try {
      final r = await ClaudeService.getStrategy(
        targetName: t.name, platform: t.platform, personality: t.personality,
        firstImpression: t.firstImpression, goal: t.goal,
        latestInterestScore: t.latestInterestScore, historyCount: t.interestHistory.length,
      );
      await TargetManager.update(t.copyWith(lastStrategy: r['goal_this_week'] ?? r['current_stage'] ?? ''));
      setState(() { _strategy = r; _strategyLoading = false; });
    } catch (e) { setState(() { _strategyError = e.toString(); _strategyLoading = false; }); }
  }

  String _fmt(DateTime d) {
    final diff = DateTime.now().difference(d).inDays;
    if (diff == 0) return 'Today'; if (diff == 1) return 'Yesterday';
    return '${d.day}/${d.month}';
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.target;
    final h = t.interestHistory;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SecTitle('📈', 'Interest Tracker'), const SizedBox(height: 10),
        DarkCard(child: h.isEmpty
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Column(children: [
                const Text('📊', style: TextStyle(fontSize: 36)), const SizedBox(height: 10),
                Text('Use Mind tab with ${t.name}\'s chat\nto start tracking interest.',
                    style: const TextStyle(fontSize: 13, color: Colors.white38, height: 1.6), textAlign: TextAlign.center),
              ]))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${t.latestInterestScore}/100', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: t.interestColor)),
                    Text(t.trendLabel, style: TextStyle(fontSize: 12, color: t.trendColor)),
                  ]),
                  Text(t.interestEmoji, style: const TextStyle(fontSize: 36)),
                ]),
                const SizedBox(height: 14),
                SizedBox(height: 100, child: CustomPaint(painter: InterestChartPainter(data: h), size: Size.infinite)),
                const SizedBox(height: 10),
                ...h.reversed.take(3).map((p) => Padding(padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(
                      color: p.score >= 70 ? AppTheme.teal : p.score >= 40 ? AppTheme.amber : AppTheme.primary,
                      shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text('${p.score}  —  ${p.label}', style: const TextStyle(fontSize: 12, color: Colors.white60)),
                    const Spacer(),
                    Text(_fmt(p.date), style: const TextStyle(fontSize: 11, color: Colors.white30)),
                  ]),
                )),
              ])).animate().fadeIn(),

        const SizedBox(height: 28),
        _SecTitle('🎯', 'Strategy Engine'), const SizedBox(height: 4),
        const Text('Personalized step-by-step roadmap', style: TextStyle(fontSize: 13, color: Colors.white38)),
        const SizedBox(height: 12),
        if (t.lastStrategy != null && _strategy == null)
          Padding(padding: const EdgeInsets.only(bottom: 10),
            child: DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3),
              child: Row(children: [
                const Text('💡', style: TextStyle(fontSize: 14)), const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Last goal', style: TextStyle(fontSize: 11, color: AppTheme.teal, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(t.lastStrategy!, style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.4)),
                ])),
              ])),
          ),
        GradientButton(label: _strategy != null ? 'Refresh Strategy' : 'Generate My Strategy',
            icon: Icons.map_outlined, isLoading: _strategyLoading, onTap: _generateStrategy),
        if (_strategyError != null)
          Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(_strategyError!, style: const TextStyle(color: AppTheme.primary, fontSize: 13))),
        if (_strategy != null) ...[const SizedBox(height: 16), _StrategyResult(result: _strategy!)],
        const SizedBox(height: 20),
      ]),
    );
  }
}

class _StrategyResult extends StatelessWidget {
  final Map<String, dynamic> result;
  const _StrategyResult({required this.result});

  @override
  Widget build(BuildContext context) {
    final moves  = result['next_moves'] as List? ?? [];
    final dontDo = result['what_not_to_do'] as List? ?? [];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      DarkCard(borderColor: AppTheme.purple.withValues(alpha: 0.3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('📍  ${result['current_stage'] ?? ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 4),
        Text(result['stage_description'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.white60, height: 1.4)),
      ])).animate().fadeIn(),
      const SizedBox(height: 10),
      if (result['goal_this_week'] != null)
        DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3),
          child: Row(children: [const Text('🏆', style: TextStyle(fontSize: 16)), const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Goal this week', style: TextStyle(fontSize: 11, color: AppTheme.teal, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(result['goal_this_week'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
            ])),
          ])).animate().fadeIn(delay: 60.ms),
      const SizedBox(height: 14),
      const Text('Next moves', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
      const SizedBox(height: 8),
      ...moves.asMap().entries.map((e) {
        final m = e.value as Map;
        return Padding(padding: const EdgeInsets.only(bottom: 8),
          child: DarkCard(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 26, height: 26,
              decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.15), shape: BoxShape.circle),
              child: Center(child: Text('${e.key + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary)))),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m['action'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
              if ((m['message'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 6),
                Container(padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppTheme.surfaceDark, borderRadius: BorderRadius.circular(8)),
                  child: Text('"${m['message']}"', style: const TextStyle(fontSize: 12, color: Colors.white70, fontStyle: FontStyle.italic, height: 1.4))),
              ],
              if ((m['why'] as String?)?.isNotEmpty == true) ...[const SizedBox(height: 4), Text(m['why'], style: const TextStyle(fontSize: 11, color: Colors.white38, height: 1.3))],
              if ((m['timing'] as String?)?.isNotEmpty == true)
                Padding(padding: const EdgeInsets.only(top: 6), child: TagChip(label: '⏱  ${m['timing']}', color: AppTheme.amber)),
            ])),
          ])),
        ).animate().fadeIn(delay: Duration(milliseconds: 80 + e.key * 60));
      }),
      if (dontDo.isNotEmpty) ...[const SizedBox(height: 6),
        DarkCard(borderColor: AppTheme.primary.withValues(alpha: 0.3),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🚫  Do NOT do these', style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...dontDo.map((d) => BulletItem(text: d.toString(), dotColor: AppTheme.primary)),
          ])).animate().fadeIn(),
      ],
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 1 — Opener
// ══════════════════════════════════════════════════════════════════════════════

class _OpenerTab extends StatefulWidget {
  final Target target;
  const _OpenerTab({required this.target});
  @override State<_OpenerTab> createState() => _OpenerTabState();
}

class _OpenerTabState extends State<_OpenerTab> {
  final _aboutCtrl = TextEditingController();
  final _goalCtrl  = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    final t = widget.target;
    final parts = <String>[];
    if (t.firstImpression.isNotEmpty) parts.add(t.firstImpression);
    if (t.personality.isNotEmpty) parts.add('Personality: ${t.personality}');
    if (parts.isNotEmpty) _aboutCtrl.text = parts.join('\n');
  }

  @override
  void dispose() { _aboutCtrl.dispose(); _goalCtrl.dispose(); super.dispose(); }

  Future<void> _generate() async {
    if (_aboutCtrl.text.trim().isEmpty) { setState(() => _error = 'Tell me something about them first'); return; }
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final r = await ClaudeService.generateOpeners(name: widget.target.name, about: _aboutCtrl.text.trim(),
          platform: widget.target.platform, yourGoal: _goalCtrl.text.trim().isEmpty ? widget.target.goal : _goalCtrl.text.trim());
      setState(() { _result = r; _loading = false; });
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final openers = _result?['openers'] as List? ?? [];
    final tc = {'Witty': AppTheme.amber, 'Playful': AppTheme.amber, 'Confident': AppTheme.primary,
      'Bold': AppTheme.primaryLight, 'Teasing': AppTheme.accent, 'Charming': AppTheme.primaryLight};
    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChatInputWidget(controller: _aboutCtrl, label: 'About ${widget.target.name} *', hint: 'Their bio, posts, interests...', maxLines: 4, showScreenshotButton: true),
      const SizedBox(height: 14),
      _FL('Your goal (optional)'),
      TextField(controller: _goalCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'e.g. get a date, build comfort')),
      _E(_error), const SizedBox(height: 12),
      GradientButton(label: 'Generate Openers', icon: Icons.auto_awesome_rounded, isLoading: _loading, onTap: _generate),
      if (_result != null) ...[
        const SizedBox(height: 20),
        if (_result!['their_likely_type'] != null)
          DarkCard(borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Text(_result!['their_likely_type'], style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.5))).animate().fadeIn(),
        const SizedBox(height: 12),
        ...openers.asMap().entries.map((e) {
          final o = e.value as Map; final tone = o['tone'] ?? 'Default';
          return Padding(padding: const EdgeInsets.only(bottom: 10),
            child: ReplyCard(text: o['message'] ?? '', label: tone, why: o['smile_trigger'] ?? '',
                labelColor: tc[tone] ?? AppTheme.primary),
          ).animate().fadeIn(delay: Duration(milliseconds: 60 * e.key));
        }),
        if (_result!['golden_rule'] != null)
          DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Row(children: [const Text('✨', style: TextStyle(fontSize: 16)), const SizedBox(width: 10),
              Expanded(child: Text(_result!['golden_rule'], style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.5)))])),
      ],
    ]));
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 2 — Mind Reader
// ══════════════════════════════════════════════════════════════════════════════

class _MindReaderTab extends StatefulWidget {
  final Target target;
  const _MindReaderTab({required this.target});
  @override State<_MindReaderTab> createState() => _MindReaderTabState();
}

class _MindReaderTabState extends State<_MindReaderTab> {
  final _chatCtrl = TextEditingController();
  final _behCtrl  = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() { _chatCtrl.dispose(); _behCtrl.dispose(); super.dispose(); }

  Future<void> _analyze() async {
    if (_chatCtrl.text.trim().isEmpty) { setState(() => _error = 'Paste your chat first'); return; }
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final r = await ClaudeService.analyzeMindset(chatHistory: _chatCtrl.text.trim(), theirBehavior: _behCtrl.text.trim());
      setState(() { _result = r; _loading = false; });
      final score = (r['interest_score'] as num?)?.toInt() ?? 0;
      final label = r['interest_label'] as String? ?? 'Analyzed';
      await TargetManager.addInterestScore(widget.target.id, score, label);
      final mistakes = (r['your_mistakes'] as List?)?.cast<String>() ?? [];
      await UserProfileManager.addLog(BehaviorLog(type: 'mind_reader', score: score, mistakes: mistakes, date: DateTime.now()));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Score ($score/100) saved to tracker 📊'), backgroundColor: AppTheme.teal,
        behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 2)));
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final signals = r?['signals'] as Map? ?? {};
    final pos = signals['positive'] as List? ?? [];
    final neg = signals['negative'] as List? ?? [];
    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChatInputWidget(controller: _chatCtrl, hint: 'Paste chat or upload screenshot...', maxLines: 6, label: 'Chat with ${widget.target.name} *'),
      const SizedBox(height: 14),
      _FL('Other observations (optional)'),
      TextField(controller: _behCtrl, maxLines: 2, style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'e.g. Watched story but didn\'t reply')),
      _E(_error), const SizedBox(height: 12),
      GradientButton(label: 'Read Their Mind', icon: Icons.psychology_rounded, isLoading: _loading, onTap: _analyze),
      if (r != null) ...[
        const SizedBox(height: 20),
        DarkCard(child: Row(children: [
          InterestCircle(score: (r['interest_score'] as num?)?.toInt() ?? 0, label: r['interest_label'] ?? ''),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r['their_attachment_style'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 6),
            Text(r['attachment_explanation'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.white54, height: 1.4)),
          ])),
        ])).animate().fadeIn(),
        const SizedBox(height: 10),
        if (r['what_they_think'] != null)
          DarkCard(borderColor: AppTheme.purple.withValues(alpha: 0.3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('💭  What they\'re thinking', style: TextStyle(fontSize: 12, color: AppTheme.purple, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(r['what_they_think'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.6)),
          ])).animate().fadeIn(delay: 80.ms),
        if (pos.isNotEmpty || neg.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (pos.isNotEmpty) Expanded(child: _SigB(title: 'Green signals', items: pos.cast<String>(), color: AppTheme.teal, emoji: '✅')),
            if (pos.isNotEmpty && neg.isNotEmpty) const SizedBox(width: 10),
            if (neg.isNotEmpty) Expanded(child: _SigB(title: 'Warning signs', items: neg.cast<String>(), color: AppTheme.primary, emoji: '⚠️')),
          ]).animate().fadeIn(delay: 120.ms),
        ],
        if (r['what_to_do_next'] != null) ...[
          const SizedBox(height: 10),
          DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('➡️  Your next move', style: TextStyle(fontSize: 12, color: AppTheme.teal, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(r['what_to_do_next'], style: const TextStyle(fontSize: 15, color: Colors.white, height: 1.5, fontWeight: FontWeight.w500)),
          ])).animate().fadeIn(delay: 140.ms),
        ],
        if ((r['your_mistakes'] as List?)?.isNotEmpty == true) ...[
          const SizedBox(height: 10),
          DarkCard(borderColor: AppTheme.primary.withValues(alpha: 0.3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('What\'s hurting your chances', style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...(r['your_mistakes'] as List).map((m) => BulletItem(text: m.toString(), dotColor: AppTheme.primary)),
          ])).animate().fadeIn(delay: 180.ms),
        ],
      ],
    ]));
  }
}

class _SigB extends StatelessWidget {
  final String title, emoji;
  final List<String> items;
  final Color color;
  const _SigB({required this.title, required this.emoji, required this.items, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppTheme.cardDark, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Text(emoji, style: const TextStyle(fontSize: 12)), const SizedBox(width: 5),
          Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color))]),
        const SizedBox(height: 8),
        if (items.isEmpty) Text('None', style: const TextStyle(fontSize: 12, color: Colors.white30))
        else ...items.take(3).map((s) => Padding(padding: const EdgeInsets.only(bottom: 4),
            child: Text('• $s', style: const TextStyle(fontSize: 11, color: Colors.white60, height: 1.4)))),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 3 — Reply + Rescue
// ══════════════════════════════════════════════════════════════════════════════

class _ReplyRescueTab extends StatefulWidget {
  final Target target;
  const _ReplyRescueTab({required this.target});
  @override State<_ReplyRescueTab> createState() => _ReplyRescueTabState();
}

class _ReplyRescueTabState extends State<_ReplyRescueTab> with SingleTickerProviderStateMixin {
  late TabController _inner;
  @override void initState() { super.initState(); _inner = TabController(length: 2, vsync: this); }
  @override void dispose() { _inner.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TabBar(controller: _inner, indicatorColor: AppTheme.primary, indicatorSize: TabBarIndicatorSize.label,
          labelColor: AppTheme.primary, unselectedLabelColor: Colors.white38,
          tabs: const [Tab(text: '↩️  What to reply'), Tab(text: '🚑  Rescue chat')]),
      Expanded(child: TabBarView(controller: _inner, children: [_ReplyI(target: widget.target), _RescueI(target: widget.target)])),
    ]);
  }
}

class _ReplyI extends StatefulWidget {
  final Target target;
  const _ReplyI({required this.target});
  @override State<_ReplyI> createState() => _ReplyIState();
}

class _ReplyIState extends State<_ReplyI> {
  final _chatCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _sitCtrl  = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;
  @override void dispose() { _chatCtrl.dispose(); _lastCtrl.dispose(); _sitCtrl.dispose(); super.dispose(); }

  Future<void> _suggest() async {
    if (_lastCtrl.text.trim().isEmpty) { setState(() => _error = 'Enter their last message'); return; }
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final r = await ClaudeService.suggestReplies(chatHistory: _chatCtrl.text.trim(), theirLastMessage: _lastCtrl.text.trim(),
          yourSituation: _sitCtrl.text.trim().isEmpty ? 'Talking to ${widget.target.name} on ${widget.target.platform}' : _sitCtrl.text.trim());
      setState(() { _result = r; _loading = false; });
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final replies = _result?['replies'] as List? ?? [];
    final timing  = _result?['timing'] as Map? ?? {};
    final lc = {'Safe': AppTheme.teal, 'Bold': AppTheme.primary, 'Playful': AppTheme.amber, 'Vulnerable': AppTheme.purple, 'Witty': AppTheme.accent};
    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _FL('Their last message *'),
      TextField(controller: _lastCtrl, maxLines: 2, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'What did they just send?')),
      const SizedBox(height: 14),
      ChatInputWidget(controller: _chatCtrl, hint: 'Paste recent chat (optional)...', maxLines: 4, label: 'Chat history (optional)'),
      const SizedBox(height: 14),
      _FL('Situation (optional)'),
      TextField(controller: _sitCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'e.g. Day 3 of talking, things getting cold')),
      _E(_error), const SizedBox(height: 12),
      GradientButton(label: 'Get Reply Ideas', icon: Icons.lightbulb_outline_rounded, isLoading: _loading, onTap: _suggest),
      if (_result != null) ...[
        const SizedBox(height: 16),
        if (timing['advice'] != null)
          DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Row(children: [const Text('⏰', style: TextStyle(fontSize: 16)), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('When to reply', style: TextStyle(fontSize: 11, color: AppTheme.teal, fontWeight: FontWeight.w600)),
                Text(timing['advice'], style: const TextStyle(fontSize: 13, color: Colors.white))]))])).animate().fadeIn(),
        const SizedBox(height: 10),
        ...replies.asMap().entries.map((e) {
          final r = e.value as Map; final label = r['label'] ?? 'Reply';
          return Padding(padding: const EdgeInsets.only(bottom: 10),
            child: ReplyCard(text: r['text'] ?? '', label: label, why: r['why'] ?? '', labelColor: lc[label] ?? AppTheme.primary),
          ).animate().fadeIn(delay: Duration(milliseconds: 60 * e.key));
        }),
        if (_result!['power_move'] != null)
          DarkCard(borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Row(children: [const Text('⚡', style: TextStyle(fontSize: 16)), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Power move', style: TextStyle(fontSize: 11, color: AppTheme.amber, fontWeight: FontWeight.w600)),
                Text(_result!['power_move'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4))]))])).animate().fadeIn(),
      ],
    ]));
  }
}

class _RescueI extends StatefulWidget {
  final Target target;
  const _RescueI({required this.target});
  @override State<_RescueI> createState() => _RescueIState();
}

class _RescueIState extends State<_RescueI> {
  final _chatCtrl = TextEditingController();
  final _whatCtrl = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;
  @override void dispose() { _chatCtrl.dispose(); _whatCtrl.dispose(); super.dispose(); }

  Future<void> _rescue() async {
    if (_chatCtrl.text.trim().isEmpty) { setState(() => _error = 'Paste the conversation'); return; }
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final r = await ClaudeService.rescueChat(chatHistory: _chatCtrl.text.trim(), whatHappened: _whatCtrl.text.trim());
      setState(() { _result = r; _loading = false; });
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final moves = _result?['rescue_moves'] as List? ?? [];
    final shouldText = _result?['should_you_text'] as bool? ?? true;
    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChatInputWidget(controller: _chatCtrl, hint: 'Paste the dead/boring chat...', maxLines: 5, label: 'The conversation *'),
      const SizedBox(height: 14),
      _FL('What happened? (optional)'),
      TextField(controller: _whatCtrl, maxLines: 2, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(hintText: 'e.g. She stopped replying 3 days ago')),
      _E(_error), const SizedBox(height: 12),
      GradientButton(label: 'Rescue This Chat', icon: Icons.healing_rounded, isLoading: _loading, onTap: _rescue),
      if (_result != null) ...[
        const SizedBox(height: 16),
        if (_result!['diagnosis'] != null)
          DarkCard(borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Text(_result!['diagnosis'], style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.5))).animate().fadeIn(),
        const SizedBox(height: 10),
        if (shouldText)
          ...moves.asMap().entries.map((e) {
            final m = e.value as Map;
            return Padding(padding: const EdgeInsets.only(bottom: 10),
              child: ReplyCard(text: m['message'] ?? '', label: m['type'] ?? 'Move', why: m['explanation'] ?? '', labelColor: AppTheme.teal),
            ).animate().fadeIn(delay: Duration(milliseconds: 60 * e.key));
          })
        else if (_result!['if_no_text_reason'] != null)
          DarkCard(borderColor: AppTheme.primary.withValues(alpha: 0.4),
            child: Text(_result!['if_no_text_reason'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5))).animate().fadeIn(),
        if (_result!['nuclear_option'] != null)
          DarkCard(borderColor: AppTheme.primary.withValues(alpha: 0.4),
            child: Row(children: [const Text('💥', style: TextStyle(fontSize: 18)), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Nuclear option', style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600)),
                Text(_result!['nuclear_option'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4))]))])).animate().fadeIn(),
      ],
    ]));
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 4 — Health
// ══════════════════════════════════════════════════════════════════════════════

class _HealthTab extends StatefulWidget {
  final Target target;
  const _HealthTab({required this.target});
  @override State<_HealthTab> createState() => _HealthTabState();
}

class _HealthTabState extends State<_HealthTab> {
  final _chatCtrl = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;
  @override void dispose() { _chatCtrl.dispose(); super.dispose(); }

  Future<void> _analyze() async {
    if (_chatCtrl.text.trim().isEmpty) { setState(() => _error = 'Paste your conversation first'); return; }
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final r = await ClaudeService.scoreHealth(chatHistory: _chatCtrl.text.trim());
      setState(() { _result = r; _loading = false; });
      final score = (r['overall_score'] as num?)?.toInt() ?? 0;
      final mistakes = [(r['biggest_mistake'] as String?) ?? ''].where((s) => s.isNotEmpty).toList();
      await UserProfileManager.addLog(BehaviorLog(type: 'health', score: score, mistakes: mistakes, youSeem: r['you_seem'] as String?, date: DateTime.now()));
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final overall = (_result?['overall_score'] as num?)?.toInt() ?? 0;
    final grade   = _result?['grade'] ?? 'C';
    final scores  = _result?['scores'] as Map? ?? {};
    final fixes   = _result?['quick_fixes'] as List? ?? [];
    final gc = {'A': AppTheme.teal, 'B': AppTheme.teal, 'C': AppTheme.amber, 'D': AppTheme.accent, 'F': AppTheme.primary}[grade] ?? AppTheme.amber;

    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChatInputWidget(controller: _chatCtrl, hint: 'Paste the full conversation...', maxLines: 7, label: 'Full conversation *'),
      _E(_error), const SizedBox(height: 12),
      GradientButton(label: 'Audit My Chat', icon: Icons.bar_chart_rounded, isLoading: _loading, onTap: _analyze),
      if (_result != null) ...[
        const SizedBox(height: 20),
        DarkCard(child: Row(children: [
          Container(width: 72, height: 72,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gc, width: 2), color: gc.withValues(alpha: 0.1)),
            child: Center(child: Text(grade, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: gc)))).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$overall/100', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
            if (_result!['you_seem'] != null) ...[const SizedBox(height: 4), Text(_result!['you_seem'], style: const TextStyle(fontSize: 13, color: Colors.white54, height: 1.4))],
          ])),
        ])).animate().fadeIn(),
        const SizedBox(height: 10),
        DarkCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('BREAKDOWN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white38, letterSpacing: 0.5)),
          const SizedBox(height: 12),
          ScoreMeter(score: (scores['balance'] as num?)?.toInt() ?? 0, label: 'Conversation balance', color: AppTheme.teal),
          const SizedBox(height: 10),
          ScoreMeter(score: (scores['attraction'] as num?)?.toInt() ?? 0, label: 'Attraction level', color: AppTheme.primary),
          const SizedBox(height: 10),
          ScoreMeter(score: (scores['depth'] as num?)?.toInt() ?? 0, label: 'Emotional depth', color: AppTheme.purple),
          const SizedBox(height: 10),
          ScoreMeter(score: (scores['your_value'] as num?)?.toInt() ?? 0, label: 'Your value', color: AppTheme.amber),
        ])).animate().fadeIn(delay: 80.ms),
        const SizedBox(height: 10),
        if (_result!['biggest_mistake'] != null)
          DarkCard(borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('🚨  #1 thing hurting you', style: TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(_result!['biggest_mistake'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5))])).animate().fadeIn(delay: 120.ms),
        if (_result!['biggest_strength'] != null) ...[const SizedBox(height: 8),
          DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('💪  What you did well', style: TextStyle(fontSize: 12, color: AppTheme.teal, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(_result!['biggest_strength'], style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.5))])).animate().fadeIn(delay: 150.ms),
        ],
        if (fixes.isNotEmpty) ...[const SizedBox(height: 10),
          ...fixes.asMap().entries.map((e) {
            final fix = e.value as Map; final impact = fix['impact'] ?? 'Medium';
            final ic = impact == 'High' ? AppTheme.primary : impact == 'Medium' ? AppTheme.amber : AppTheme.teal;
            return Padding(padding: const EdgeInsets.only(bottom: 8),
              child: DarkCard(child: Row(children: [
                Expanded(child: Text(fix['fix'] ?? '', style: const TextStyle(fontSize: 13, color: Colors.white, height: 1.4))),
                TagChip(label: impact, color: ic)]))).animate().fadeIn(delay: Duration(milliseconds: 180 + e.key * 60));
          }),
        ],
      ],
    ]));
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// TAB 5 — Profile Analyzer
// ══════════════════════════════════════════════════════════════════════════════

class _AnalyzerTab extends StatefulWidget {
  final Target target;
  const _AnalyzerTab({required this.target});
  @override State<_AnalyzerTab> createState() => _AnalyzerTabState();
}

class _AnalyzerTabState extends State<_AnalyzerTab> {
  final _bioCtrl = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;
  String? _error;
  @override void dispose() { _bioCtrl.dispose(); super.dispose(); }

  Future<void> _analyze() async {
    if (_bioCtrl.text.trim().isEmpty) { setState(() => _error = 'Paste something about them first'); return; }
    setState(() { _loading = true; _result = null; _error = null; });
    try {
      final r = await ClaudeService.analyzeProfile(bio: _bioCtrl.text.trim(), name: widget.target.name, platform: widget.target.platform);
      await TargetManager.update(widget.target.copyWith(profileSummary: r['personality_type'] as String? ?? ''));
      setState(() { _result = r; _loading = false; });
    } catch (e) { setState(() { _error = e.toString(); _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.target;
    final greenFlags = _result?['green_flags'] as List? ?? [];
    final redFlags   = _result?['red_flags'] as List? ?? [];
    final topics     = _result?['topics_she_loves'] as List? ?? [];

    return SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (t.profileSummary != null && _result == null)
        Padding(padding: const EdgeInsets.only(bottom: 14),
          child: DarkCard(borderColor: AppTheme.purple.withValues(alpha: 0.3),
            child: Row(children: [const Text('🧬', style: TextStyle(fontSize: 16)), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Last read', style: TextStyle(fontSize: 11, color: AppTheme.purple, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(t.profileSummary!, style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4))]))]))),
      TextField(controller: _bioCtrl, maxLines: 4, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
        decoration: InputDecoration(
          hintText: 'Paste ${t.name}\'s bio, captions, posts, or observations...',
          hintStyle: const TextStyle(color: Color(0xFF6B6B80), fontSize: 13),
          filled: true, fillColor: AppTheme.cardDark,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.borderDark, width: 0.5)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.borderDark, width: 0.5)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.purple, width: 1)))),
      _E(_error), const SizedBox(height: 12),
      GestureDetector(onTap: _loading ? null : _analyze,
        child: Container(width: double.infinity, height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [AppTheme.purple, AppTheme.purple.withValues(alpha: 0.75)]),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: AppTheme.purple.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))]),
          child: _loading
              ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)))
              : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.psychology_rounded, size: 18, color: Colors.white), SizedBox(width: 8),
                  Text('Analyze Their Profile', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))]))),
      if (_result != null) ...[
        const SizedBox(height: 20),
        DarkCard(borderColor: AppTheme.purple.withValues(alpha: 0.3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('🧬  Personality type', style: TextStyle(fontSize: 12, color: AppTheme.purple, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(_result!['personality_type'] ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
          if ((_result!['mbti_hint'] as String?)?.isNotEmpty == true) ...[const SizedBox(height: 6), TagChip(label: _result!['mbti_hint'], color: AppTheme.purple)],
          if ((_result!['what_she_wants'] as String?)?.isNotEmpty == true) ...[const SizedBox(height: 8), Text(_result!['what_she_wants'], style: const TextStyle(fontSize: 13, color: Colors.white60, height: 1.5))],
        ])).animate().fadeIn(),
        const SizedBox(height: 10),
        if (greenFlags.isNotEmpty || redFlags.isNotEmpty)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (greenFlags.isNotEmpty) Expanded(child: _SigB(title: 'Green flags', items: greenFlags.cast<String>(), color: AppTheme.teal, emoji: '✅')),
            if (greenFlags.isNotEmpty && redFlags.isNotEmpty) const SizedBox(width: 10),
            if (redFlags.isNotEmpty) Expanded(child: _SigB(title: 'Red flags', items: redFlags.cast<String>(), color: AppTheme.primary, emoji: '⚠️')),
          ]).animate().fadeIn(delay: 80.ms),
        if ((_result!['approach_style'] as String?)?.isNotEmpty == true) ...[const SizedBox(height: 10),
          DarkCard(borderColor: AppTheme.teal.withValues(alpha: 0.3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🎯  How to approach', style: TextStyle(fontSize: 12, color: AppTheme.teal, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(_result!['approach_style'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5))])).animate().fadeIn(delay: 120.ms),
        ],
        if (topics.isNotEmpty) ...[const SizedBox(height: 10),
          DarkCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Topics she loves', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white54)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 4, children: topics.map((t) => TagChip(label: t.toString(), color: AppTheme.amber)).toList())])).animate().fadeIn(delay: 150.ms),
        ],
        if ((_result!['opening_angle'] as String?)?.isNotEmpty == true) ...[const SizedBox(height: 10),
          DarkCard(borderColor: AppTheme.amber.withValues(alpha: 0.3),
            child: Row(children: [const Text('⚡', style: TextStyle(fontSize: 16)), const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Best opening angle', style: TextStyle(fontSize: 12, color: AppTheme.amber, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(_result!['opening_angle'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4))]))])).animate().fadeIn(delay: 180.ms),
        ],
      ],
    ]));
  }
}

// ── Shared micro widgets ──────────────────────────────────────────────────────

class _SecTitle extends StatelessWidget {
  final String emoji, title;
  const _SecTitle(this.emoji, this.title);
  @override Widget build(BuildContext context) => Row(children: [
    Text(emoji, style: const TextStyle(fontSize: 16)), const SizedBox(width: 8),
    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
  ]);
}

class _FL extends StatelessWidget {
  final String text;
  const _FL(this.text);
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.7))),
  );
}

class _E extends StatelessWidget {
  final String? text;
  const _E(this.text);
  @override Widget build(BuildContext context) {
    if (text == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 8), child: Text(text!, style: const TextStyle(color: AppTheme.primary, fontSize: 13)));
  }
}
