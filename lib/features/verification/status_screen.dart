import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'verification_model.dart';

class VerificationStatusScreen extends StatelessWidget {
  const VerificationStatusScreen({super.key, required this.view});
  final VerificationView view;
  @override
  Widget build(BuildContext context) {
    // Result screens are never reachable as genuine outcomes without a provider.
    final stage = view.preview ? view.stage : VerificationStage.unavailable;
    final label = view.kind.label;
    final (title, description, icon) = switch (stage) {
      VerificationStage.processing => (
        'Checking your $label',
        'We’re matching your identity details. Keep this screen open while the check is in progress.',
        Icons.manage_search_rounded,
      ),
      VerificationStage.success => (
        '$label verified',
        view.kind == IdentityKind.bvn
            ? 'Your identity check is complete. Tier 2 is ready in this sample state.'
            : 'Your NIN check is complete. Facial verification is the next step.',
        Icons.check_rounded,
      ),
      VerificationStage.failed => (
        'We couldn’t verify your $label',
        'The details could not be matched. Check your name, date of birth and $label, then try again.',
        Icons.refresh_rounded,
      ),
      VerificationStage.pending => (
        'Your check is under review',
        'Your details need a closer look. A decision will appear here after the review. You don’t need to submit again.',
        Icons.schedule_rounded,
      ),
      VerificationStage.rejected => (
        'Verification needs your attention',
        'Your identity details did not match the supplied record. Review the reason below before trying again.',
        Icons.info_outline_rounded,
      ),
      VerificationStage.unavailable => (
        'Verification isn’t connected yet',
        'No verification request was sent. Your details were cleared from this form and your account tier has not changed.',
        Icons.link_off_rounded,
      ),
    };
    final processing = stage == VerificationStage.processing;
    final failed =
        stage == VerificationStage.failed ||
        stage == VerificationStage.rejected;
    final pending = stage == VerificationStage.pending;
    return Screen(
      title: '$label verification',
      preview: view.preview,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ActionButton(
            failed
                ? 'Review details and retry'
                : pending
                ? 'Back to verification'
                : stage == VerificationStage.success &&
                      view.kind == IdentityKind.nin
                ? 'Continue to facial verification'
                : stage == VerificationStage.success
                ? 'Preview enhanced verification'
                : 'Back to verification',
            onPressed: () {
              if (failed) {
                context.go(
                  '/verification/identity',
                  IdentityFormOptions(view.kind, preview: view.preview),
                );
              } else if (stage == VerificationStage.success &&
                  view.kind == IdentityKind.nin) {
                context.go('/verification/face', true);
              } else if (stage == VerificationStage.success) {
                context.go('/previews/nin/form');
              } else {
                Navigator.popUntil(
                  context,
                  (r) => r.settings.name == '/verification' || r.isFirst,
                );
              }
            },
          ),
          if (failed || pending || stage == VerificationStage.unavailable) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => context.go('/help'),
              child: const Text('Contact support'),
            ),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: failed ? context.colors.errorContainer : context.tint,
              ),
              child: Icon(
                icon,
                size: 38,
                color: failed ? context.colors.error : context.colors.primary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Semantics(
            liveRegion: true,
            child: Heading(title, subtitle: description),
          ),
          if (processing) ...[
            if (MediaQuery.disableAnimationsOf(context))
              Icon(Icons.hourglass_empty_rounded, color: context.colors.primary)
            else
              LinearProgressIndicator(
                color: context.colors.primary,
                backgroundColor: context.colors.outlineVariant,
                minHeight: 4,
              ),
            const SizedBox(height: 32),
          ],
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Detail('Verification', view.kind.fullName),
                _Detail('Account tier', 'Tier ${view.kind.tier}'),
                if (view.preview) _Detail('$label ending', '•••• ••• 0123'),
                _Detail('Status', switch (stage) {
                  VerificationStage.processing => 'In progress',
                  VerificationStage.success => 'Verified · sample',
                  VerificationStage.failed => 'Unsuccessful · sample',
                  VerificationStage.pending => 'Awaiting review · sample',
                  VerificationStage.rejected => 'Rejected · sample',
                  VerificationStage.unavailable => 'Not submitted',
                }, last: true),
              ],
            ),
          ),
          if (failed) ...[
            const SectionLabel('What to do next'),
            if (stage == VerificationStage.rejected)
              const Notice(
                'Sample reason: the legal name does not match the identity record. No real account has been reviewed.',
                icon: Icons.info_outline_rounded,
                error: true,
              ),
            const SizedBox(height: 16),
            const Text(
              '1. Check the details on your identity record.\n\n2. Correct any spelling or date differences.\n\n3. Retry, or contact support if your record needs updating.',
            ),
          ],
          if (pending) ...[
            const SizedBox(height: 24),
            const Notice(
              'Review times depend on the verification service. Support can help if you need an update.',
              icon: Icons.notifications_none_rounded,
            ),
          ],
          if (view.preview) ...[
            const SizedBox(height: 24),
            const Text(
              'Sample screen for design review. This state does not update your real verification status.',
            ),
          ],
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value, {this.last = false});
  final String label, value;
  final bool last;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: context.text.bodyMedium)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: context.text.labelLarge,
          ),
        ),
      ],
    ),
  );
}
