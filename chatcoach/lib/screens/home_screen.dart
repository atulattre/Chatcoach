import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/target.dart';
import '../models/user_profile.dart';
import '../services/target_manager.dart';
import '../services/user_profile_manager.dart';
import '../services/claude_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'target_hub_screen.dart';
import 'targets_screen.dart';
import 'onboarding_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _insightLoading = false;
  Map<String, dynamic>? _deepInsight;

  @override
  void initState() {
    super.initState();
    TargetManager.addListener(_rebuild);
    UserProfileManager.addListener(_rebuild);
  }

  @override
  void dispose() {
    TargetManager.removeListener(_rebuild);
    UserProfileManager.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _getDeepInsight() async {
    setState(() { _insightLoading = true; _deepInsight = null; });
    try {
      final result = await ClaudeService.analyzeMyBehavior(
        context: UserProfileManager.buildAnalysisContext(),
        profile: UserProfileManager.profile,
      );
      setState(() { _deepInsight = result; _insightLoading = false; });
    } catch (e) {
      setState(() => _insightLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.primary,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  void _openAddTarget() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => TargetFormSheet(
        onSaved: (t) async {
          await TargetManager.add(t);
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TargetHubScreen(targetId: t.id)),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = UserProfileManager.profile;
    final targets = TargetManager.all;
    final localInsights = UserProfileManager.computeLocalInsights();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── User Profile Card ────────────────────────────────────
              if (profile != null)
                _ProfileCard(profile: profile).animate().fadeIn(),

              const SizedBox(height: 20),

              // ── Add Pursuit Button ───────────────────────────────────
              _AddPursuitButton(onTap: _openAddTarget)
                  .animate()
                  .fadeIn(delay: 80.ms)
                  .slideY(begin: 0.05, end: 0),

              const SizedBox(height: 28),

              // ── Active Pursuits ──────────────────────────────────────
              if (targets.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Active Pursuits',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                    GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const TargetsScreen())),
                      child: Text('Manage all →',
                          style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w500)),
                    ),
                  ],
                ).animate().fadeIn(delay: 120.ms),
                const SizedBox(height: 12),
                ...targets.asMap().entries.map((e) {
                  final t = e.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PursuitCard(
                      target: t,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TargetHubScreen(targetId: t.id)),
                      ),
                    ),
                  ).animate().fadeIn(
                      delay: Duration(milliseconds: 160 + e.key * 60));
                }),
                const SizedBox(height: 24),
              ],

              // ── Behavior Insights ────────────────────────────────────
              if (localInsights.isNotEmpty || UserProfileManager.logs.isNotEmpty) ...[
                Row(
                  children: [
                    const Text('🧠',
                        style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    const Text('Your Behavior Insights',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ],
                ).animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 6),
                Text(
                  'Patterns detected from all your conversations',
                  style: TextStyle(fontSize: 13, color: Colors.white38),
                ).animate().fadeIn(delay: 230.ms),
                const SizedBox(height: 12),

                if (localInsights.isEmpty)
                  DarkCard(
                    child: Row(children: [
                      const Text('📊', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Run Mind Reader or Health Score a few times — patterns will appear here automatically.',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.white54, height: 1.5),
                        ),
                      ),
                    ]),
                  ).animate().fadeIn(delay: 260.ms)
                else
                  ...localInsights.asMap().entries.map((e) {
                    final ins = e.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _InsightCard(insight: ins),
                    ).animate().fadeIn(
                        delay: Duration(milliseconds: 260 + e.key * 70));
                  }),

                const SizedBox(height: 12),

                // Deep AI analysis button — 1 API call
                if (UserProfileManager.logs.length >= 2 && _deepInsight == null)
                  GestureDetector(
                    onTap: _insightLoading ? null : _getDeepInsight,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.purple.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppTheme.purple.withValues(alpha: 0.35),
                            width: 0.5),
                      ),
                      child: _insightLoading
                          ? const Center(
                              child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: AppTheme.purple, strokeWidth: 2.5)),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.auto_awesome_rounded,
                                    size: 16, color: AppTheme.purple),
                                const SizedBox(width: 8),
                                Text(
                                  'Get deep AI analysis of your patterns',
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: AppTheme.purple,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                    ),
                  ).animate().fadeIn(delay: 340.ms),

                if (_deepInsight != null) ...[
                  const SizedBox(height: 12),
                  _DeepInsightCard(result: _deepInsight!)
                      .animate()
                      .fadeIn()
                      .slideY(begin: 0.05, end: 0),
                ],
                const SizedBox(height: 20),
              ],

              // ── Empty state ──────────────────────────────────────────
              if (targets.isEmpty && localInsights.isEmpty)
                _EmptyState(onAdd: _openAddTarget)
                    .animate()
                    .fadeIn(delay: 150.ms),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Profile Card ──────────────────────────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final UserProfile profile;
  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.15),
            AppTheme.purple.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.25), width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryLight]),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hey, ${profile.name} 👋',
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  '${profile.vibe}  •  ${profile.goal}',
                  style: TextStyle(
                      fontSize: 13, color: Colors.white.withValues(alpha: 0.5)),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: profile.weaknesses.take(3).map((w) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(w,
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.primary)),
                  )).toList(),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OnboardingScreen(
                    onComplete: () => Navigator.pop(context),
                  ),
                ),
              );
            },
            child: const Icon(Icons.edit_outlined,
                size: 18, color: Colors.white30),
          ),
        ],
      ),
    );
  }
}

// ── Add Pursuit Button ────────────────────────────────────────────────────────

class _AddPursuitButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddPursuitButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppTheme.primary, AppTheme.primaryLight]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: Colors.white, size: 22),
            SizedBox(width: 10),
            Text(
              'Start a New Pursuit',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Pursuit Card ──────────────────────────────────────────────────────────────

class _PursuitCard extends StatelessWidget {
  final Target target;
  final VoidCallback onTap;
  const _PursuitCard({required this.target, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = target;
    final hasHistory = t.interestHistory.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderDark, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: t.platformColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(
                    color: t.platformColor.withValues(alpha: 0.3), width: 1),
              ),
              child: Center(
                child: Text(
                  t.name.isNotEmpty ? t.name[0].toUpperCase() : '?',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: t.platformColor),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(t.name,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                      const SizedBox(width: 6),
                      if (hasHistory)
                        Text(t.interestEmoji,
                            style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hasHistory
                        ? '${t.platform}  •  ${t.trendLabel}  •  ${t.latestInterestScore}/100'
                        : '${t.platform}  •  ${t.goal}',
                    style: const TextStyle(fontSize: 12, color: Colors.white38),
                  ),
                ],
              ),
            ),
            // Mini interest bar
            if (hasHistory) ...[
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${t.latestInterestScore}',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: t.interestColor),
                  ),
                  Text('/100',
                      style: const TextStyle(
                          fontSize: 10, color: Colors.white30)),
                ],
              ),
            ],
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 13, color: Colors.white30),
          ],
        ),
      ),
    );
  }
}

// ── Insight Card (local) ──────────────────────────────────────────────────────

class _InsightCard extends StatelessWidget {
  final LocalInsight insight;
  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    final color = Color(insight.color);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(insight.emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(insight.title,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color)),
                const SizedBox(height: 4),
                Text(insight.body,
                    style: const TextStyle(
                        fontSize: 13, color: Colors.white70, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Deep AI Insight Card ──────────────────────────────────────────────────────

class _DeepInsightCard extends StatelessWidget {
  final Map<String, dynamic> result;
  const _DeepInsightCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final strengths = result['strengths'] as List? ?? [];
    final patterns = result['negative_patterns'] as List? ?? [];
    final actions = result['action_plan'] as List? ?? [];

    return DarkCard(
      borderColor: AppTheme.purple.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('🧠', style: TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text('AI Deep Analysis',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.purple)),
          ]),
          const SizedBox(height: 12),

          if ((result['summary'] as String?)?.isNotEmpty == true) ...[
            Text(result['summary'],
                style: const TextStyle(
                    fontSize: 14, color: Colors.white, height: 1.6)),
            const SizedBox(height: 12),
          ],

          if (strengths.isNotEmpty) ...[
            Text('What you\'re doing right',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF00B894))),
            const SizedBox(height: 6),
            ...strengths.map((s) =>
                BulletItem(text: s.toString(), dotColor: const Color(0xFF00B894))),
            const SizedBox(height: 10),
          ],

          if (patterns.isNotEmpty) ...[
            Text('Patterns holding you back',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary)),
            const SizedBox(height: 6),
            ...patterns.map((p) =>
                BulletItem(text: p.toString(), dotColor: AppTheme.primary)),
            const SizedBox(height: 10),
          ],

          if (actions.isNotEmpty) ...[
            Text('Your action plan',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.amber)),
            const SizedBox(height: 6),
            ...actions.asMap().entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppTheme.amber.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text('${e.key + 1}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.amber)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(e.value.toString(),
                            style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                                height: 1.4)),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text('🎯', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 16),
          const Text('No pursuits yet',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            'Add someone you\'re talking to.\nAll 6 features will be available inside.',
            style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.45),
                height: 1.6),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
