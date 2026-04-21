import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../models/target.dart';
import '../services/target_manager.dart';
import '../services/claude_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'target_hub_screen.dart';

class TargetsScreen extends StatefulWidget {
  const TargetsScreen({super.key});

  @override
  State<TargetsScreen> createState() => _TargetsScreenState();
}

class _TargetsScreenState extends State<TargetsScreen> {
  @override
  void initState() {
    super.initState();
    TargetManager.addListener(_rebuild);
  }

  @override
  void dispose() {
    TargetManager.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _openForm({Target? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => TargetFormSheet(
        existing: existing,
        onSaved: (target) async {
          if (existing == null) {
            await TargetManager.add(target);
            if (mounted) {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => TargetHubScreen(targetId: target.id)));
            }
          } else {
            await TargetManager.update(target);
          }
        },
      ),
    );
  }

  Future<void> _delete(Target t) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete ${t.name}?',
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: Text('Removes all tracked data. Cannot be undone.',
            style: const TextStyle(color: Colors.white54, fontSize: 13)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: AppTheme.primary))),
        ],
      ),
    );
    if (confirmed == true) await TargetManager.delete(t.id);
  }

  @override
  Widget build(BuildContext context) {
    final targets = TargetManager.all;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Pursuits'),
        actions: [
          IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _openForm()),
        ],
      ),
      body: targets.isEmpty
          ? EmptyState(
              emoji: '🎯',
              title: 'No pursuits yet',
              subtitle: 'Add someone — upload their profile screenshot\nand we\'ll auto-fill everything.',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: targets.length,
              itemBuilder: (context, i) {
                final t = targets[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _TargetCard(
                    target: t,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => TargetHubScreen(targetId: t.id))),
                    onEdit: () => _openForm(existing: t),
                    onDelete: () => _delete(t),
                  ),
                ).animate().fadeIn(delay: Duration(milliseconds: i * 60));
              },
            ),
      floatingActionButton: targets.isEmpty
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppTheme.primary,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text('Add Target',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            )
          : null,
    );
  }
}

// ── Target Card ───────────────────────────────────────────────────────────────

class _TargetCard extends StatelessWidget {
  final Target target;
  final VoidCallback onTap, onEdit, onDelete;

  const _TargetCard({
    required this.target,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final t = target;
    final hasHistory = t.interestHistory.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderDark, width: 0.5),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: t.platformColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: t.platformColor.withValues(alpha: 0.3), width: 1),
                  ),
                  child: Center(
                    child: Text(
                      t.name.isNotEmpty ? t.name[0].toUpperCase() : '?',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: t.platformColor),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(t.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
                        if (hasHistory) ...[
                          const SizedBox(width: 6),
                          Text(t.interestEmoji, style: const TextStyle(fontSize: 13)),
                        ],
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: t.platformColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(t.platform, style: TextStyle(fontSize: 11, color: t.platformColor, fontWeight: FontWeight.w500)),
                        ),
                        const SizedBox(width: 8),
                        Text(t.goal, style: const TextStyle(fontSize: 12, color: Colors.white38)),
                      ]),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  color: AppTheme.cardDark,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white38, size: 20),
                  onSelected: (v) { if (v == 'edit') onEdit(); if (v == 'delete') onDelete(); },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16, color: Colors.white54), SizedBox(width: 8), Text('Edit', style: TextStyle(color: Colors.white, fontSize: 14))])),
                    PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 16, color: AppTheme.primary), SizedBox(width: 8), Text('Delete', style: TextStyle(color: AppTheme.primary, fontSize: 14))])),
                  ],
                ),
              ],
            ),
            if (hasHistory) ...[
              const SizedBox(height: 12),
              Container(height: 1, color: AppTheme.borderDark),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _StatCell(label: 'Interest', value: '${t.latestInterestScore}/100', color: t.interestColor)),
                  Container(width: 1, height: 28, color: AppTheme.borderDark),
                  Expanded(child: _StatCell(
                    label: 'Trend',
                    value: t.trendLabel.contains('↑') ? '↑ Rising' : t.trendLabel.contains('↓') ? '↓ Fading' : '→ Stable',
                    color: t.trendColor,
                  )),
                  Container(width: 1, height: 28, color: AppTheme.borderDark),
                  Expanded(child: _StatCell(label: 'Tracked', value: '${t.interestHistory.length}×', color: Colors.white54)),
                ],
              ),
            ] else if (t.firstImpression.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(t.firstImpression,
                      style: const TextStyle(fontSize: 12, color: Colors.white38),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatCell({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.white30)),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Target Form Sheet — with screenshot auto-fill
// ══════════════════════════════════════════════════════════════════════════════

class TargetFormSheet extends StatefulWidget {
  final Target? existing;
  final ValueChanged<Target> onSaved;

  const TargetFormSheet({super.key, this.existing, required this.onSaved});

  @override
  State<TargetFormSheet> createState() => _TargetFormSheetState();
}

class _TargetFormSheetState extends State<TargetFormSheet> {
  final _nameCtrl       = TextEditingController();
  final _impressionCtrl = TextEditingController();
  final _personalityCtrl = TextEditingController();

  String  _platform = 'Social Media';
  String  _goal     = 'dating';
  String? _error;
  bool    _extracting = false;
  File?   _screenshot;
  final   _picker = ImagePicker();

  // Platform categories
  static const _platforms = [
    {'label': 'Social Media', 'icon': '📱', 'hint': 'Instagram, Snapchat, Twitter'},
    {'label': 'Dating App',   'icon': '💘', 'hint': 'Tinder, Bumble, Hinge'},
    {'label': 'Messaging',    'icon': '💬', 'hint': 'WhatsApp, Telegram, iMessage'},
    {'label': 'In Person',    'icon': '🤝', 'hint': 'Met offline, events, friends'},
    {'label': 'Professional', 'icon': '💼', 'hint': 'LinkedIn, work, college'},
  ];

  static const _goals = [
    {'label': 'dating',       'icon': '💕'},
    {'label': 'serious',      'icon': '💍'},
    {'label': 'friendship',   'icon': '🤝'},
    {'label': 'exploring',    'icon': '🌊'},
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    if (t != null) {
      _nameCtrl.text        = t.name;
      _impressionCtrl.text  = t.firstImpression;
      _personalityCtrl.text = t.personality;
      _platform             = t.platform;
      _goal                 = t.goal;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _impressionCtrl.dispose();
    _personalityCtrl.dispose();
    super.dispose();
  }

  // ── Screenshot auto-extract ───────────────────────────────────────────────

  Future<void> _pickAndExtract() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
    );
    if (picked == null) return;

    final file = File(picked.path);
    setState(() { _screenshot = file; _extracting = true; _error = null; });

    try {
      final result = await ClaudeService.extractProfileFromImage(file);

      // Auto-fill only empty fields — don't overwrite user input
      if (_nameCtrl.text.isEmpty && (result['name'] as String?)?.isNotEmpty == true) {
        _nameCtrl.text = result['name'] as String;
      }

      if (_impressionCtrl.text.isEmpty && (result['about'] as String?)?.isNotEmpty == true) {
        _impressionCtrl.text = result['about'] as String;
      }

      if (_personalityCtrl.text.isEmpty && (result['personality'] as String?)?.isNotEmpty == true) {
        _personalityCtrl.text = result['personality'] as String;
      }

      // Auto-detect platform from screenshot
      final detectedPlatform = result['platform'] as String? ?? '';
      if (detectedPlatform.isNotEmpty) {
        final lower = detectedPlatform.toLowerCase();
        if (lower.contains('instagram') || lower.contains('snapchat') || lower.contains('twitter') || lower.contains('x.com')) {
          _platform = 'Social Media';
        } else if (lower.contains('tinder') || lower.contains('bumble') || lower.contains('hinge') || lower.contains('okcupid')) {
          _platform = 'Dating App';
        } else if (lower.contains('whatsapp') || lower.contains('telegram')) {
          _platform = 'Messaging';
        } else if (lower.contains('linkedin')) {
          _platform = 'Professional';
        }
      }

      setState(() => _extracting = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Profile extracted! Review and edit below ✅'),
          backgroundColor: AppTheme.teal,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ));
      }
    } catch (e) {
      setState(() {
        _extracting = false;
        _error = 'Could not read screenshot. Fill manually.';
      });
    }
  }

  // ── Save ──────────────────────────────────────────────────────────────────

  void _save() {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    final existing = widget.existing;
    final target = Target(
      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(),
      platform: _platform,
      firstImpression: _impressionCtrl.text.trim(),
      personality: _personalityCtrl.text.trim(),
      interestLevel: existing?.interestLevel ?? 'medium',
      goal: _goal,
      notes: existing?.notes ?? [],
      interestHistory: existing?.interestHistory ?? [],
      profileSummary: existing?.profileSummary,
      lastStrategy: existing?.lastStrategy,
      createdAt: existing?.createdAt,
    );
    widget.onSaved(target);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Handle
            Center(child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            )),
            const SizedBox(height: 16),

            Text(
              isEditing ? 'Edit Target' : 'Add Target',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              isEditing ? 'Update their details' : 'Upload a profile screenshot to auto-fill',
              style: const TextStyle(fontSize: 13, color: Colors.white38),
            ),
            const SizedBox(height: 20),

            // ── Screenshot Upload ────────────────────────────────────────
            if (!isEditing) ...[
              GestureDetector(
                onTap: _extracting ? null : _pickAndExtract,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _screenshot != null
                        ? AppTheme.teal.withValues(alpha: 0.12)
                        : AppTheme.purple.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _screenshot != null
                          ? AppTheme.teal.withValues(alpha: 0.4)
                          : AppTheme.purple.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: _extracting
                      ? Column(children: [
                          const SizedBox(
                            width: 24, height: 24,
                            child: CircularProgressIndicator(color: AppTheme.purple, strokeWidth: 2.5),
                          ),
                          const SizedBox(height: 10),
                          Text('Reading profile screenshot...',
                              style: TextStyle(fontSize: 13, color: AppTheme.purple, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          const Text('Extracting name, personality & interests',
                              style: TextStyle(fontSize: 11, color: Colors.white30)),
                        ])
                      : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(
                            _screenshot != null ? Icons.check_circle_rounded : Icons.add_photo_alternate_rounded,
                            color: _screenshot != null ? AppTheme.teal : AppTheme.purple,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _screenshot != null
                                ? 'Screenshot loaded — fields auto-filled below'
                                : 'Upload profile screenshot (Instagram, Bumble, etc.)',
                            style: TextStyle(
                              fontSize: 13,
                              color: _screenshot != null ? AppTheme.teal : AppTheme.purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ]),
                ),
              ),

              // Show thumbnail if screenshot picked
              if (_screenshot != null && !_extracting) ...[
                const SizedBox(height: 10),
                Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(_screenshot!, width: 52, height: 52, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Profile screenshot loaded',
                          style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onTap: _pickAndExtract,
                        child: Text('Change screenshot →',
                            style: TextStyle(fontSize: 12, color: AppTheme.purple)),
                      ),
                    ]),
                  ),
                ]),
              ],

              const SizedBox(height: 20),
              Container(height: 1, color: AppTheme.borderDark),
              const SizedBox(height: 20),
            ],

            // ── Name ─────────────────────────────────────────────────────
            _FLabel('Name *'),
            TextField(
              controller: _nameCtrl,
              autofocus: !isEditing && _screenshot == null,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(hintText: 'e.g. Priya, Aryan, "gym crush"'),
            ),
            const SizedBox(height: 16),

            // ── Where you met ─────────────────────────────────────────────
            _FLabel('Where did you meet?'),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _platforms.map((p) {
                final sel = p['label'] == _platform;
                return GestureDetector(
                  onTap: () => setState(() => _platform = p['label']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? AppTheme.purple.withValues(alpha: 0.18) : AppTheme.cardDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sel ? AppTheme.purple : AppTheme.borderDark,
                        width: sel ? 1 : 0.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(p['icon']!, style: const TextStyle(fontSize: 15)),
                          const SizedBox(width: 6),
                          Text(p['label']!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                                color: sel ? AppTheme.purple : Colors.white70,
                              )),
                        ]),
                        const SizedBox(height: 2),
                        Text(p['hint']!,
                            style: TextStyle(
                              fontSize: 10,
                              color: sel ? AppTheme.purple.withValues(alpha: 0.7) : Colors.white30,
                            )),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ── Goal ─────────────────────────────────────────────────────
            _FLabel('Your intention'),
            Row(
              children: _goals.map((g) {
                final sel = g['label'] == _goal;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _goal = g['label']!),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: sel ? AppTheme.primary.withValues(alpha: 0.15) : AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel ? AppTheme.primary : AppTheme.borderDark,
                            width: sel ? 1 : 0.5,
                          ),
                        ),
                        child: Column(children: [
                          Text(g['icon']!, style: const TextStyle(fontSize: 18)),
                          const SizedBox(height: 4),
                          Text(g['label']!,
                              style: TextStyle(
                                fontSize: 11,
                                color: sel ? AppTheme.primary : Colors.white38,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                              )),
                        ]),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ── First impression / notes ──────────────────────────────────
            _FLabel('About her (auto-filled from screenshot)'),
            TextField(
              controller: _impressionCtrl,
              maxLines: 3,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'e.g. She loves hiking, posts aesthetic content, works in design...',
              ),
            ),
            const SizedBox(height: 16),

            // ── Personality ───────────────────────────────────────────────
            _FLabel('Her personality (auto-filled from screenshot)'),
            TextField(
              controller: _personalityCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'e.g. Confident, dry texter, posts aesthetic content',
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: const TextStyle(color: AppTheme.primary, fontSize: 13)),
              ),

            const SizedBox(height: 24),

            // ── Save Button ───────────────────────────────────────────────
            GestureDetector(
              onTap: _save,
              child: Container(
                width: double.infinity, height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryLight]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: AppTheme.primary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(
                  child: Text(
                    isEditing ? 'Save Changes' : 'Add Target →',
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FLabel extends StatelessWidget {
  final String text;
  const _FLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.7))),
    );
  }
}
