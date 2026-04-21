import 'package:flutter/material.dart';
import '../models/target.dart';
import '../services/target_manager.dart';
import '../theme/app_theme.dart';

typedef TargetCallback = void Function(Target?);

/// Compact target selector bar shown at the top of feature screens.
/// Tapping opens a bottom sheet with the target list.
class TargetSelectorWidget extends StatefulWidget {
  final Target? selectedTarget;
  final TargetCallback onTargetChanged;
  final VoidCallback? onManageTargets;

  const TargetSelectorWidget({
    super.key,
    required this.selectedTarget,
    required this.onTargetChanged,
    this.onManageTargets,
  });

  @override
  State<TargetSelectorWidget> createState() => _TargetSelectorWidgetState();
}

class _TargetSelectorWidgetState extends State<TargetSelectorWidget> {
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

  void _openPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TargetPickerSheet(
        selected: widget.selectedTarget,
        onSelected: (t) {
          widget.onTargetChanged(t);
          Navigator.pop(context);
        },
        onManage: () {
          Navigator.pop(context);
          widget.onManageTargets?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.selectedTarget;
    final targets = TargetManager.all;

    return GestureDetector(
      onTap: _openPicker,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: target != null
              ? AppTheme.purple.withValues(alpha: 0.12)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: target != null
                ? AppTheme.purple.withValues(alpha: 0.4)
                : AppTheme.borderDark,
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: target != null
                    ? target.platformColor.withValues(alpha: 0.2)
                    : AppTheme.borderDark,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: target != null
                    ? Text(
                        target.name.isNotEmpty
                            ? target.name[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: target.platformColor,
                        ),
                      )
                    : const Icon(Icons.person_outline_rounded,
                        size: 16, color: Color(0xFF6B6B80)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: target != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${target.name}  ${target.interestHistory.isNotEmpty ? target.interestEmoji : ''}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${target.platform}  •  ${target.trendLabel}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white38),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          targets.isEmpty
                              ? 'Add a target to track'
                              : 'Select a target',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white54,
                          ),
                        ),
                        Text(
                          targets.isEmpty
                              ? 'Results auto-saved per person'
                              : '${targets.length} target${targets.length > 1 ? 's' : ''} saved',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white30),
                        ),
                      ],
                    ),
            ),
            Icon(
              Icons.unfold_more_rounded,
              size: 18,
              color: target != null ? AppTheme.purple : Colors.white30,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Picker Sheet ──────────────────────────────────────────────────────────────

class TargetPickerSheet extends StatelessWidget {
  final Target? selected;
  final ValueChanged<Target?> onSelected;
  final VoidCallback onManage;

  const TargetPickerSheet({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final targets = TargetManager.all;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Select Target',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white),
              ),
              GestureDetector(
                onTap: onManage,
                child: Text(
                  'Manage All →',
                  style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.purple,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (targets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Column(
                  children: [
                    const Text('🎯', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    const Text('No targets yet',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                    const SizedBox(height: 6),
                    const Text(
                      'Add someone to track your connections over time',
                      style: TextStyle(fontSize: 13, color: Colors.white38),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                        onPressed: onManage,
                        child: const Text('Add Target')),
                  ],
                ),
              ),
            )
          else ...[
            _PickerRow(
              title: 'No target selected',
              subtitle: 'Analyze without tracking',
              isSelected: selected == null,
              color: Colors.white38,
              initial: '–',
              onTap: () => onSelected(null),
            ),
            const SizedBox(height: 8),
            ...targets.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _PickerRow(
                  title: t.name,
                  subtitle:
                      '${t.platform}  •  ${t.trendLabel}',
                  isSelected: selected?.id == t.id,
                  color: t.platformColor,
                  initial: t.name.isNotEmpty ? t.name[0].toUpperCase() : '?',
                  trailingEmoji:
                      t.interestHistory.isNotEmpty ? t.interestEmoji : null,
                  onTap: () => onSelected(t),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSelected;
  final Color color;
  final String initial;
  final VoidCallback onTap;
  final String? trailingEmoji;

  const _PickerRow({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.color,
    required this.initial,
    required this.onTap,
    this.trailingEmoji,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.purple.withValues(alpha: 0.15)
              : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppTheme.purple.withValues(alpha: 0.4)
                : AppTheme.borderDark,
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(initial,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white38)),
                ],
              ),
            ),
            if (trailingEmoji != null)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(trailingEmoji!,
                    style: const TextStyle(fontSize: 18)),
              ),
            if (isSelected)
              Icon(Icons.check_circle_rounded,
                  size: 18, color: AppTheme.purple),
          ],
        ),
      ),
    );
  }
}
