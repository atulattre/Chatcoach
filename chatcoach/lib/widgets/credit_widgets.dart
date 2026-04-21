import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/credit_manager.dart';
import '../theme/app_theme.dart';

/// ─── Credit bar shown at top of every feature screen ─────────────────────────
class CreditStatusBar extends StatelessWidget {
  final String featureKey;
  const CreditStatusBar({super.key, required this.featureKey});

  @override
  Widget build(BuildContext context) {
    final credits  = CreditManager.availableCredits;
    final plan     = CreditManager.currentPlan;
    final cost     = kFeatureCost[featureKey] ?? 1;
    final isEnough = credits >= cost;
    final color    = isEnough
        ? (credits <= 2 ? AppTheme.amber : AppTheme.teal)
        : AppTheme.primary;

    return GestureDetector(
      onTap: () => _showPaywall(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
        ),
        child: Row(
          children: [
            Icon(Icons.bolt_rounded, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: plan == Plan.free
                  ? Text(
                      '$credits / ${kPlans[Plan.free]!.dailyCredits} free analyses left today  •  This uses $cost',
                      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500),
                    )
                  : Text(
                      '$credits credits left  •  This uses $cost  •  ${plan.name} plan',
                      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500),
                    ),
            ),
            if (!isEnough || credits <= 3) ...[
              Text(
                'Upgrade →',
                style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showPaywall(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const PaywallSheet(),
    );
  }
}

/// ─── Paywall bottom sheet ─────────────────────────────────────────────────────
class PaywallSheet extends StatelessWidget {
  const PaywallSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Get more analyses',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            'Each credit = 1 AI analysis. Credits never expire on paid plans.',
            style: TextStyle(fontSize: 14, color: Colors.white54),
          ),
          const SizedBox(height: 20),

          _PlanCard(
            plan: Plan.starter,
            badge: null,
            onTap: () => _buy(context, Plan.starter),
          ),
          const SizedBox(height: 10),
          _PlanCard(
            plan: Plan.pro,
            badge: 'Best value',
            onTap: () => _buy(context, Plan.pro),
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              'Free plan: 5 analyses/day • Renews at midnight',
              style: TextStyle(fontSize: 12, color: Colors.white38),
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 0.1, end: 0, duration: 300.ms);
  }

  void _buy(BuildContext context, Plan plan) async {
    // TODO: wire up real in_app_purchase flow
    // For now: simulate purchase
    await CreditManager.upgradePlan(plan);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${kPlans[plan]!.name} activated! ${kPlans[plan]!.totalCredits} credits added.'),
        backgroundColor: AppTheme.teal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Plan plan;
  final String? badge;
  final VoidCallback onTap;

  const _PlanCard({required this.plan, required this.badge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final config = kPlans[plan]!;
    final isPro  = plan == Plan.pro;

    final features = plan == Plan.starter
        ? ['25 credits pack', '30 messages per analysis', 'All 5 core features', 'Deep analysis unlocked']
        : ['100 credits pack', '60 messages per analysis', 'All 6 features incl. Profile Builder', 'Priority speed', 'No cooldown between requests'];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPro ? AppTheme.primary : AppTheme.borderDark,
            width: isPro ? 1 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      config.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(badge!, style: const TextStyle(fontSize: 11, color: AppTheme.primary, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
                Text(
                  config.price,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: isPro ? AppTheme.primary : Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: features.map((f) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, size: 13, color: AppTheme.teal),
                  const SizedBox(width: 4),
                  Text(f, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                ],
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

/// ─── Error/paywall dialog shown when credits run out ─────────────────────────
class CreditErrorDialog {
  static void show(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bolt_rounded, color: AppTheme.primary, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: Colors.white, height: 1.5),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: AppTheme.surfaceDark,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      builder: (_) => const PaywallSheet(),
                    );
                  },
                  child: const Text('Get More Credits'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Not now', style: TextStyle(color: Colors.white38, fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}