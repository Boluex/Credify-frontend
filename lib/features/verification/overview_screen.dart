import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import 'verification_model.dart';

class VerificationOverview extends StatefulWidget {
  const VerificationOverview({
    super.key,
    this.preview = false,
    this.policies = defaultTierPolicies,
  });
  final bool preview;
  final List<TierPolicy> policies;

  @override
  State<VerificationOverview> createState() => _VerificationOverviewState();
}

class _VerificationOverviewState extends State<VerificationOverview> {
  bool _loaded = false;
  bool _provisioning = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.preview) return;
    final state = AppScope.of(context);
    if (state.isAuthenticated && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        state.refreshMe();
        state.loadKycSubmissions();
        state.loadWallet();
      });
    }
    if (!state.isAuthenticated) _loaded = false;
  }

  Future<void> _provisionNow() async {
    setState(() => _provisioning = true);
    try {
      final wallet = await AppScope.of(context).provisionWallet();
      if (!mounted) return;
      context.message(
        wallet.accountNumber != null
            ? 'Wallet activated! Account ${wallet.accountNumber}.'
            : 'Wallet activated!',
      );
    } on ApiException catch (error) {
      if (mounted) context.message(error.message);
    } catch (_) {
      if (mounted) context.message('Could not activate wallet right now.');
    } finally {
      if (mounted) setState(() => _provisioning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final state = preview ? null : AppScope.of(context);
    final signedIn = !preview && (state?.isAuthenticated ?? false);
    final user = state?.user;
    final wallet = state?.wallet;
    final tier = preview ? 1 : (user?.tier ?? 0);
    final hasBvn =
        preview ||
        tier >= 1 ||
        (state?.kycSubmissions.any((s) => s.kind == 'bvn' && s.isApproved) ??
            false);
    final hasNin =
        tier >= 2 ||
        (state?.kycSubmissions.any((s) => s.kind == 'nin' && s.isApproved) ??
            false);
    final completedSteps = preview
        ? 1
        : !signedIn
        ? 0
        : hasNin
        ? 3
        : hasBvn
        ? 2
        : 1;

    final String primaryLabel;
    final VoidCallback? primaryAction;
    if (preview) {
      primaryLabel = 'Upgrade to Tier 2';
      primaryAction = () => context.go(
        '/verification/identity',
        const IdentityFormOptions(IdentityKind.bvn, preview: true),
      );
    } else if (!signedIn) {
      primaryLabel = 'Complete basic verification';
      primaryAction = () => context.go('/signup');
    } else if (!hasBvn) {
      primaryLabel = 'Verify BVN & activate wallet';
      primaryAction = () => context.go(
        '/verification/identity',
        const IdentityFormOptions(IdentityKind.bvn, preview: false),
      );
    } else if (wallet == null) {
      primaryLabel = 'Activate 10-digit account number';
      primaryAction = _provisioning ? null : _provisionNow;
    } else if (!hasNin) {
      primaryLabel = 'Add NIN for higher limits';
      primaryAction = () => context.go(
        '/verification/identity',
        const IdentityFormOptions(IdentityKind.nin, preview: false),
      );
    } else {
      primaryLabel = 'Back to wallet';
      primaryAction = () => context.go('/home');
    }

    return Screen(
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
            primaryLabel,
            busy: _provisioning,
            onPressed: primaryAction,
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
            subtitle:
                'Submit your BVN to unlock your 10-digit Credify account number, transfers, bills, and event ticketing.',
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
                        preview
                            ? 'Basic verified'
                            : !signedIn
                            ? 'Setup needed'
                            : hasBvn
                            ? 'Verified · Tier $tier'
                            : 'BVN needed',
                        warning: !preview && (!signedIn || !hasBvn),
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
                          Text(
                            preview
                                ? 'Tier 1'
                                : signedIn
                                ? 'Tier $tier'
                                : 'Tier 1',
                            style: context.text.headlineSmall,
                          ),
                          Text(
                            !signedIn || preview
                                ? widget.policies.first.name
                                : hasNin
                                ? 'BVN & NIN verified · Higher limits'
                                : hasBvn
                                ? 'BVN verified · Wallet active'
                                : 'Basic account · Verify BVN next',
                            style: context.text.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (signedIn && wallet?.accountNumber != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: context.tint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Credify account number',
                                style: context.text.bodySmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                wallet!.accountNumber!,
                                style: context.text.titleMedium?.copyWith(
                                  fontFamily: 'Outfit',
                                  fontWeight: FontWeight.w700,
                                  color: context.colors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy account number',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: wallet.accountNumber!),
                            );
                            if (context.mounted) {
                              context.message('Account number copied.');
                            }
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            color: context.colors.primary,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'Verification progress',
                      style: context.text.labelLarge,
                    ),
                    Text(
                      '$completedSteps of 3 steps',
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
                            color: i < completedSteps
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
                  subtitle: signedIn
                      ? 'Signed in as ${user!.fullName}'
                      : preview
                      ? 'Registration and phone verified'
                      : 'Register and sign in to Credify',
                  done: preview || signedIn,
                  onTap: () => signedIn
                      ? context.message('Your Credify account is active.')
                      : context.go('/signup'),
                ),
                const Divider(indent: 56),
                _Step(
                  number: '2',
                  title: 'Verify your BVN',
                  subtitle: hasBvn
                      ? 'BVN approved · 10-digit account enabled'
                      : 'Activates your Credify NGN wallet & 10-digit account number',
                  done: !preview && hasBvn,
                  active: preview || (signedIn && !hasBvn),
                  onTap: () => preview
                      ? context.go(
                          '/verification/identity',
                          const IdentityFormOptions(
                            IdentityKind.bvn,
                            preview: true,
                          ),
                        )
                      : !signedIn
                      ? _prerequisite(
                          context,
                          'Create or sign in to your account first.',
                        )
                      : hasBvn
                      ? (wallet == null
                            ? _provisionNow()
                            : context.message('Your BVN is already verified.'))
                      : context.go(
                          '/verification/identity',
                          const IdentityFormOptions(
                            IdentityKind.bvn,
                            preview: false,
                          ),
                        ),
                ),
                const Divider(indent: 56),
                _Step(
                  number: '3',
                  title: 'Complete enhanced verification',
                  subtitle: hasNin
                      ? 'NIN approved · Tier 2 active'
                      : 'Add your 11-digit NIN and optional liveness check',
                  done: !preview && hasNin,
                  active: !preview && hasBvn && !hasNin,
                  onTap: () => !signedIn || !hasBvn
                      ? _prerequisite(
                          context,
                          'Complete BVN verification before enhanced verification.',
                        )
                      : hasNin
                      ? context.go('/verification/face')
                      : context.go(
                          '/verification/identity',
                          const IdentityFormOptions(
                            IdentityKind.nin,
                            preview: false,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Notice(
            'Sandbox demo mode: enter any valid 11-digit synthetic BVN or NIN to test wallet activation, transfers, bills, and event ticketing.',
          ),
        ],
      ),
    );
  }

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
