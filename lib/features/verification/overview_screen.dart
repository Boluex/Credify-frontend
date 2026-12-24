import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'verification_model.dart';

class VerificationOverview extends StatelessWidget {
  const VerificationOverview({
    super.key,
    this.preview = false,
    this.policies = defaultTierPolicies,
  });
  final bool preview;
  final List<TierPolicy> policies;
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Account verification',
    preview: preview,
    actions: [
      IconButton(
        tooltip: 'Verification help',
        onPressed: () => context.go('/help'),
        icon: const Icon(Icons.help_outline_rounded),
      ),
    ],
    bottom: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ActionButton(
          preview ? 'Upgrade to Tier 2' : 'Complete basic verification',
          onPressed: () => context.go(
            preview ? '/verification/identity' : '/signup',
            preview
                ? const IdentityFormOptions(IdentityKind.bvn, preview: true)
                : null,
          ),
        ),
        if (!preview)
          TextButton.icon(
            onPressed: () => context.go('/verification/face'),
            icon: const Icon(Icons.face_outlined),
            label: const Text('Try liveness check'),
          ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => context.go('/verification/tiers', preview),
          child: const Text('Compare account tiers'),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'Verify your account',
          subtitle: 'A few checks to help keep your money and identity safe.',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Current account tier',
                      style: context.text.bodyMedium,
                    ),
                    StatusChip(
                      preview ? 'Basic verified' : 'Setup needed',
                      warning: !preview,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: context.tint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.verified_user_outlined,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tier 1', style: context.text.headlineSmall),
                        Text(
                          policies.first.name,
                          style: context.text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text('Verification progress', style: context.text.labelLarge),
                  Text(
                    preview ? '1 of 3 tiers' : '0 of 3 tiers',
                    style: context.text.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: List.generate(
                  3,
                  (i) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: preview && i == 0
                              ? context.colors.primary
                              : context.colors.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SectionLabel('Your next steps'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              _Step(
                number: '1',
                title: 'Basic account',
                subtitle: preview
                    ? 'Registration and phone verified'
                    : 'Register and verify your phone number',
                done: preview,
                onTap: () => context.go('/signup'),
              ),
              const Divider(indent: 56),
              _Step(
                number: '2',
                title: 'Verify your BVN',
                subtitle: 'Identity details and BVN check',
                active: preview,
                onTap: () => preview
                    ? context.go(
                        '/verification/identity',
                        const IdentityFormOptions(
                          IdentityKind.bvn,
                          preview: true,
                        ),
                      )
                    : _prerequisite(
                        context,
                        'Complete your basic account first.',
                      ),
              ),
              const Divider(indent: 56),
              _Step(
                number: '3',
                title: 'Complete enhanced verification',
                subtitle: 'NIN, facial verification and liveness',
                onTap: () => _prerequisite(
                  context,
                  'Complete BVN verification before enhanced verification.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Notice(
          'Your identity details are used only for verification. Review how your information is handled before each check.',
        ),
        const SizedBox(height: 16),
        Text(
          'Service availability and account limits are set by Credify after review. No transaction limits have been assigned in this interface.',
          style: context.text.bodyMedium,
        ),
      ],
    ),
  );
  void _prerequisite(BuildContext context, String message) =>
      unavailable(context, title: 'One step at a time', detail: message);
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.subtitle,
    this.done = false,
    this.active = false,
    this.onTap,
  });
  final String number, title, subtitle;
  final bool done, active;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done || active ? context.tint : context.colors.surface,
              border: Border.all(
                color: active
                    ? context.colors.primary
                    : context.colors.outlineVariant,
              ),
            ),
            child: Center(
              child: done
                  ? Icon(
                      Icons.check_rounded,
                      color: context.colors.primary,
                      size: 20,
                    )
                  : Text(number, style: context.text.labelLarge),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: context.text.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    ),
  );
}
