import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/user_profile.dart';
import '../services/user_profile_manager.dart';
import '../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  // Answers
  final _nameCtrl = TextEditingController();
  String _vibe = '';
  final Set<String> _weaknesses = {};
  String _goal = '';
  String _commStyle = '';

  bool get _canNext {
    switch (_page) {
      case 0: return _nameCtrl.text.trim().isNotEmpty;
      case 1: return _vibe.isNotEmpty;
      case 2: return _weaknesses.isNotEmpty;
      case 3: return _goal.isNotEmpty;
      case 4: return _commStyle.isNotEmpty;
      default: return false;
    }
  }

  void _next() {
    if (!_canNext) return;
    if (_page < 4) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
      setState(() => _page++);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_page == 0) return;
    _pageController.previousPage(
        duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    setState(() => _page--);
  }

  Future<void> _finish() async {
    final profile = UserProfile(
      name: _nameCtrl.text.trim(),
      vibe: _vibe,
      weaknesses: _weaknesses.toList(),
      goal: _goal,
      commStyle: _commStyle,
      createdAt: DateTime.now(),
    );
    await UserProfileManager.saveProfile(profile);
    widget.onComplete();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress bar
            _ProgressBar(current: _page, total: 5),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _NamePage(controller: _nameCtrl, onChanged: () => setState(() {})),
                  _ChipPage(
                    emoji: '⚡',
                    title: 'What\'s your vibe?',
                    subtitle: 'This shapes how we write your messages',
                    options: const [
                      'Funny & Witty',
                      'Deep & Thoughtful',
                      'Confident & Bold',
                      'Chill & Easy-going',
                      'Mysterious & Quiet',
                    ],
                    selected: {_vibe},
                    multiSelect: false,
                    onTap: (v) => setState(() => _vibe = v),
                  ),
                  _ChipPage(
                    emoji: '🪞',
                    title: 'Be honest — your weaknesses?',
                    subtitle: 'AI uses this to protect you from your own habits',
                    options: const [
                      'Overthinking',
                      'Needy texter',
                      'Too available',
                      'Dry replies',
                      'Moving too fast',
                      'Low confidence',
                      'Double texting',
                      'Over-explaining',
                    ],
                    selected: _weaknesses,
                    multiSelect: true,
                    onTap: (v) => setState(() {
                      if (_weaknesses.contains(v)) {
                        _weaknesses.remove(v);
                      } else {
                        _weaknesses.add(v);
                      }
                    }),
                  ),
                  _ChipPage(
                    emoji: '🎯',
                    title: 'What are you looking for?',
                    subtitle: 'This guides every strategy we build for you',
                    options: const [
                      'Casual dating',
                      'Serious relationship',
                      'Friendship',
                      'Just exploring',
                    ],
                    selected: {_goal},
                    multiSelect: false,
                    onTap: (v) => setState(() => _goal = v),
                  ),
                  _ChipPage(
                    emoji: '💬',
                    title: 'How do you naturally talk?',
                    subtitle: 'We write in YOUR voice, not a generic AI voice',
                    options: const [
                      'Flirty',
                      'Direct & honest',
                      'Deep & emotional',
                      'Playful & teasing',
                      'Mysterious',
                      'Warm & caring',
                    ],
                    selected: {_commStyle},
                    multiSelect: false,
                    onTap: (v) => setState(() => _commStyle = v),
                  ),
                ],
              ),
            ),

            // Bottom buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _canNext ? _next : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _canNext
                              ? [AppTheme.primary, AppTheme.primaryLight]
                              : [Colors.white12, Colors.white12],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: _canNext
                            ? [
                                BoxShadow(
                                  color: AppTheme.primary.withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                )
                              ]
                            : [],
                      ),
                      child: Center(
                        child: Text(
                          _page == 4 ? 'Start My Journey 🚀' : 'Continue →',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _canNext ? Colors.white : Colors.white30,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_page > 0) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _back,
                      child: const Text('← Back',
                          style: TextStyle(color: Colors.white38, fontSize: 13)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Progress bar ──────────────────────────────────────────────────────────────

class _ProgressBar extends StatelessWidget {
  final int current;
  final int total;
  const _ProgressBar({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: List.generate(total, (i) {
          final done = i <= current;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < total - 1 ? 6 : 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 4,
                decoration: BoxDecoration(
                  color: done ? AppTheme.primary : AppTheme.borderDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Name page ─────────────────────────────────────────────────────────────────

class _NamePage extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;
  const _NamePage({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Text('👋', style: TextStyle(fontSize: 52))
              .animate()
              .scale(duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 20),
          Text(
            'First, what\'s your name?',
            style: const TextStyle(
                fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 8),
          Text(
            'I\'ll personalize every message and strategy to fit YOU.',
            style: TextStyle(fontSize: 15, color: Colors.white.withValues(alpha: 0.5), height: 1.5),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 36),
          TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'Your name...',
              hintStyle: TextStyle(color: Color(0xFF6B6B80), fontSize: 22),
              border: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.borderDark, width: 1),
              ),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.borderDark, width: 1),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.primary, width: 2),
              ),
              filled: false,
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
            onChanged: (_) => onChanged(),
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }
}

// ── Chip selection page ───────────────────────────────────────────────────────

class _ChipPage extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final List<String> options;
  final Set<String> selected;
  final bool multiSelect;
  final void Function(String) onTap;

  const _ChipPage({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.options,
    required this.selected,
    required this.multiSelect,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 52))
              .animate()
              .scale(duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 20),
          Text(title,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white))
              .animate()
              .fadeIn(delay: 100.ms),
          const SizedBox(height: 8),
          Text(subtitle,
                  style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.5),
                      height: 1.5))
              .animate()
              .fadeIn(delay: 180.ms),
          const SizedBox(height: 28),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: options.asMap().entries.map((e) {
              final opt = e.value;
              final isSelected = selected.contains(opt);
              return GestureDetector(
                onTap: () => onTap(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary.withValues(alpha: 0.2)
                        : AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? AppTheme.primary : AppTheme.borderDark,
                      width: isSelected ? 1.5 : 0.5,
                    ),
                  ),
                  child: Text(
                    opt,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? Colors.white : Colors.white54,
                    ),
                  ),
                ),
              )
                  .animate()
                  .fadeIn(delay: Duration(milliseconds: 240 + e.key * 50))
                  .slideY(begin: 0.1, end: 0);
            }).toList(),
          ),
          if (multiSelect)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                'Pick all that apply',
                style: TextStyle(fontSize: 12, color: Colors.white30),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
