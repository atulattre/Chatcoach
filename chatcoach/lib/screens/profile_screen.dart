import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/claude_service.dart';
import '../widgets/credit_widgets.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _interestsController = TextEditingController();
  final _jobController = TextEditingController();
  final _vibeController = TextEditingController();
  final _currentBioController = TextEditingController();

  String _platform = 'Tinder';
  String _gender = 'Male';
  bool _isLoading = false;
  Map<String, dynamic>? _result;
  String? _error;

  final List<String> _platforms = ['Tinder', 'Bumble', 'Instagram', 'WhatsApp', 'LinkedIn', 'Hinge'];
  final List<String> _genders = ['Male', 'Female', 'Non-binary'];

  Future<void> _generate() async {
    if (_interestsController.text.trim().isEmpty) {
      setState(() => _error = 'Tell me your interests at least');
      return;
    }
    setState(() { _isLoading = true; _result = null; _error = null; });
    try {
      final result = await ClaudeService.buildProfile(
        name: _nameController.text.trim(),
        age: _ageController.text.trim(),
        gender: _gender,
        interests: _interestsController.text.trim(),
        job: _jobController.text.trim(),
        vibe: _vibeController.text.trim(),
        platform: _platform,
        currentBio: _currentBioController.text.trim(),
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
        title: const Text('Profile Builder'),
        actions: [
          if (_result != null)
            IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _generate),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DarkCard(
              borderColor: AppTheme.accent.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Text('✨', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Make a killer first impression',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
                        Text('Your bio is your first message. Let\'s make it unforgettable.',
                            style: TextStyle(fontSize: 13, color: Colors.white54)),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),

            const SizedBox(height: 20),

            // Platform selector
            _Label('Platform'),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _platforms.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final p = _platforms[i];
                  final selected = p == _platform;
                  return GestureDetector(
                    onTap: () => setState(() => _platform = p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.accent.withValues(alpha: 0.2) : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppTheme.accent : AppTheme.borderDark,
                          width: selected ? 1 : 0.5,
                        ),
                      ),
                      child: Text(p,
                        style: TextStyle(
                          fontSize: 13,
                          color: selected ? AppTheme.accent : Colors.white54,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // Gender
            _Label('I am'),
            Row(
              children: _genders.map((g) {
                final selected = g == _gender;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _gender = g),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.primary.withValues(alpha: 0.2) : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppTheme.primary : AppTheme.borderDark,
                          width: selected ? 1 : 0.5,
                        ),
                      ),
                      child: Text(g,
                        style: TextStyle(
                          fontSize: 13,
                          color: selected ? AppTheme.primary : Colors.white54,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Label('First name (optional)'),
                      TextField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(hintText: 'e.g. Aryan'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Label('Age (optional)'),
                      TextField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(hintText: 'e.g. 23'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _Label('Job / field of study'),
            TextField(
              controller: _jobController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(hintText: 'e.g. Software engineer, MBA student, Freelance photographer'),
            ),
            const SizedBox(height: 14),

            _Label('Interests & hobbies *'),
            TextField(
              controller: _interestsController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'e.g. gym, travelling, photography, cooking new cuisines, F1 racing, gaming, reading thriller novels',
              ),
            ),
            const SizedBox(height: 14),

            _Label('Your vibe / personality'),
            TextField(
              controller: _vibeController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'e.g. sarcastic but kind, adventurous, introvert who loves deep talks, ambitious',
              ),
            ),
            const SizedBox(height: 14),

            _Label('Current bio (optional — paste to improve it)'),
            TextField(
              controller: _currentBioController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Paste your current bio here to get a rewrite...',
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
              label: 'Build My Profile',
              icon: Icons.auto_awesome_rounded,
              isLoading: _isLoading,
              onTap: _generate,
            ),

            if (_result != null) ...[
              const SizedBox(height: 28),
              _ProfileResults(result: _result!, platform: _platform),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileResults extends StatelessWidget {
  final Map<String, dynamic> result;
  final String platform;
  const _ProfileResults({required this.result, required this.platform});

  @override
  Widget build(BuildContext context) {
    final bios = result['bios'] as List? ?? [];
    final headlines = result['headlines'] as List? ?? [];
    final prompts = result['prompt_answers'] as List? ?? [];
    final redFlags = result['bio_red_flags'] as List? ?? [];
    final photoTips = result['photo_tips'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bio personality read
        if (result['your_brand'] != null)
          DarkCard(
            borderColor: AppTheme.accent.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('🎯', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Your personal brand', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.accent)),
                ]),
                const SizedBox(height: 8),
                Text(result['your_brand'], style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.5)),
              ],
            ),
          ).animate().fadeIn(),

        const SizedBox(height: 16),

        // Generated bios
        if (bios.isNotEmpty) ...[
          Text('Bio options for $platform', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 10),
          ...bios.asMap().entries.map((e) {
            final bio = e.value as Map;
            final styleColors = {
              'Witty': AppTheme.amber,
              'Confident': AppTheme.primary,
              'Mysterious': AppTheme.purple,
              'Warm': AppTheme.teal,
              'Bold': AppTheme.primaryLight,
              'Playful': AppTheme.accent,
            };
            final style = bio['style'] ?? 'Default';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BioCopyCard(
                text: bio['text'] ?? '',
                label: style,
                why: bio['why'] ?? '',
                labelColor: styleColors[style] ?? AppTheme.teal,
              ),
            ).animate().fadeIn(delay: Duration(milliseconds: 80 * e.key));
          }),
        ],

        const SizedBox(height: 6),

        // Conversation starters from bio
        if (prompts.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Prompt / question answers', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 4),
          Text('(For Hinge / Bumble prompts)', style: TextStyle(fontSize: 12, color: Colors.white38)),
          const SizedBox(height: 10),
          ...prompts.map((p) {
            final prompt = p as Map;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DarkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(prompt['question'] ?? '', style: TextStyle(fontSize: 12, color: Colors.white38)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(prompt['answer'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4)),
                        ),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: prompt['answer'] ?? ''));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: const Text('Copied'), backgroundColor: AppTheme.teal, duration: const Duration(seconds: 1), behavior: SnackBarBehavior.floating),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(color: AppTheme.borderDark, borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.copy_rounded, size: 14, color: Colors.white60),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],

        // Headlines (for LinkedIn)
        if (headlines.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Headline options', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 10),
          ...headlines.map((h) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BioCopyCard(
              text: h['text'] ?? '',
              label: h['tone'] ?? '',
              why: h['why'] ?? '',
              labelColor: AppTheme.purple,
            ),
          )),
        ],

        // Red flags in current bio
        if (redFlags.isNotEmpty) ...[
          const SizedBox(height: 10),
          DarkCard(
            borderColor: AppTheme.primary.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('⚠️', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Red flags in your current bio', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary)),
                ]),
                const SizedBox(height: 10),
                ...redFlags.map((r) => BulletItem(text: r.toString(), dotColor: AppTheme.primary)),
              ],
            ),
          ).animate().fadeIn(),
        ],

        // Photo tips
        if (photoTips.isNotEmpty) ...[
          const SizedBox(height: 10),
          DarkCard(
            borderColor: AppTheme.teal.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Text('📸', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('Photo tips for $platform', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.teal)),
                ]),
                const SizedBox(height: 10),
                ...photoTips.map((t) => BulletItem(text: t.toString(), dotColor: AppTheme.teal)),
              ],
            ),
          ).animate().fadeIn(),
        ],
      ],
    );
  }
}

class _BioCopyCard extends StatelessWidget {
  final String text;
  final String label;
  final String why;
  final Color labelColor;

  const _BioCopyCard({
    required this.text,
    required this.label,
    required this.why,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return DarkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TagChip(label: label, color: labelColor),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Bio copied!'),
                      backgroundColor: AppTheme.teal,
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: AppTheme.borderDark, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.copy_rounded, size: 14, color: Colors.white60),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.6)),
          const SizedBox(height: 8),
          Text(why, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.45), height: 1.4)),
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
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.7))),
    );
  }
}