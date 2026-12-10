import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'verification_model.dart';

class TierComparisonScreen extends StatefulWidget {
  const TierComparisonScreen({
    super.key,
    this.policies = defaultTierPolicies,
    this.preview = false,
  });
  final List<TierPolicy> policies;
  final bool preview;
  @override
  State<TierComparisonScreen> createState() => _TierComparisonScreenState();
}

class _TierComparisonScreenState extends State<TierComparisonScreen> {
  int _selected = 2;
  void _continue() {
    if (_selected == 1) {
      context.go('/signup');
      return;
    }
    if (!widget.preview || _selected == 3) {
      unavailable(
        context,
        title: 'Complete the earlier tier first',
        detail: _selected == 2
            ? 'Registration and phone verification are required before your BVN check.'
            : 'Complete BVN verification before beginning NIN and facial verification. You can review the individual screens in Interface previews.',
      );
      return;
    }
    context.go(
      '/verification/identity',
      const IdentityFormOptions(IdentityKind.bvn, preview: true),
    );
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Account tiers',
    preview: widget.preview,
    bottom: ActionButton('Continue with Tier $_selected', onPressed: _continue),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'A clear path forward.',
          subtitle:
              'Compare the requirements and choose your next step. Complete each tier in order.',
        ),
        for (final tier in widget.policies) ...[
          Panel(
            borderColor: _selected == tier.number
                ? context.colors.primary
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Tier ${tier.number}',
                      style: context.text.labelLarge?.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
                    if (tier.number == 1) const StatusChip('Current'),
                    if (_selected == tier.number) const StatusChip('Selected'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(tier.name, style: context.text.titleLarge),
                const SizedBox(height: 8),
                Text(tier.description),
                const SizedBox(height: 16),
                for (final requirement in tier.requirements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: context.colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            requirement,
                            style: context.text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 16),
                Text('What this unlocks', style: context.text.labelLarge),
                const SizedBox(height: 4),
                Text(tier.access, style: context.text.bodyMedium),
                const SizedBox(height: 12),
                Text(
                  tier.approvedLimitDescription ??
                      'Limits: assigned after approval',
                  style: context.text.bodyMedium,
                ),
                const SizedBox(height: 16),
                ActionButton(
                  _selected == tier.number
                      ? 'Tier ${tier.number} selected'
                      : 'Select Tier ${tier.number}',
                  outline: true,
                  icon: _selected == tier.number ? Icons.check_rounded : null,
                  onPressed: () => setState(() => _selected = tier.number),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        const Notice(
          'Service access depends on successful checks and Credify’s approved account policy. Requirements and limits can change.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    ),
  );
}
