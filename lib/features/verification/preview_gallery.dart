import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../profile/profile_screen.dart';

class PreviewGallery extends StatelessWidget {
  const PreviewGallery({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Interface previews',
    actions: [
      IconButton(
        tooltip: 'Change appearance',
        onPressed: () => showAppearancePicker(context),
        icon: const Icon(Icons.contrast_rounded),
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'Every state, considered.',
          subtitle:
              'Review sample interfaces without completing a real verification or payment.',
        ),
        const Notice(
          'Design review only. Sample outcomes never update account verification or move money.',
          icon: Icons.info_outline_rounded,
        ),
        const SectionLabel('Account verification'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              MenuRow(
                'Overview · Tier 1 sample',
                icon: Icons.verified_user_outlined,
                onTap: () => context.go('/previews/overview'),
              ),
              const Divider(indent: 52),
              MenuRow(
                'Tier comparison',
                icon: Icons.format_list_bulleted_rounded,
                onTap: () => context.go('/verification/tiers'),
              ),
            ],
          ),
        ),
        for (final kind in ['bvn', 'nin']) ...[
          SectionLabel('${kind.toUpperCase()} verification'),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (final (idx, item) in [
                  ('form', 'Identity form', Icons.badge_outlined),
                  (
                    'processing',
                    'Verification in progress',
                    Icons.schedule_rounded,
                  ),
                  (
                    'success',
                    'Verification successful',
                    Icons.check_circle_outline_rounded,
                  ),
                  (
                    'failed',
                    'Verification failed / retry',
                    Icons.refresh_rounded,
                  ),
                  ('pending', 'Pending manual review', Icons.pending_outlined),
                  (
                    'rejected',
                    'Rejected with next steps',
                    Icons.info_outline_rounded,
                  ),
                ].indexed) ...[
                  if (idx > 0) const Divider(indent: 52),
                  MenuRow(
                    item.$2,
                    icon: item.$3,
                    onTap: () => context.go('/previews/$kind/${item.$1}'),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SectionLabel('Facial verification and liveness'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              for (final (idx, item) in [
                (
                  'introduction',
                  'Introduction',
                  Icons.face_retouching_natural_outlined,
                ),
                ('permission', 'Camera permission', Icons.camera_alt_outlined),
                (
                  'positioning',
                  'Face positioning',
                  Icons.center_focus_strong_outlined,
                ),
                ('capture', 'Liveness capture layout', Icons.crop_free_rounded),
                (
                  'processing',
                  'Capture processing',
                  Icons.hourglass_empty_rounded,
                ),
                (
                  'success',
                  'Successful facial check',
                  Icons.check_circle_outline_rounded,
                ),
                ('failed', 'Failed capture / retry', Icons.refresh_rounded),
                (
                  'denied',
                  'Camera permission denied',
                  Icons.no_photography_outlined,
                ),
              ].indexed) ...[
                if (idx > 0) const Divider(indent: 52),
                MenuRow(
                  item.$2,
                  icon: item.$3,
                  onTap: () => context.go('/previews/face/${item.$1}'),
                ),
              ],
            ],
          ),
        ),
        const SectionLabel('Existing product journeys'),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              for (final (idx, item) in [
                ('Onboarding', '/welcome', Icons.waving_hand_outlined),
                ('Registration', '/signup', Icons.person_add_alt_1_outlined),
                ('Log in', '/login', Icons.login_rounded),
                ('Phone verification', '/phone-code', Icons.sms_outlined),
                (
                  'Sample activity',
                  '/activity/preview',
                  Icons.receipt_long_outlined,
                ),
                (
                  'QR receiving · sample',
                  '/receive/preview',
                  Icons.qr_code_2_rounded,
                ),
                (
                  'Money sent · sample',
                  '/payment/sent',
                  Icons.check_circle_outline_rounded,
                ),
                (
                  'Payment failed · sample',
                  '/payment/failed',
                  Icons.info_outline_rounded,
                ),
                (
                  'Offline queue · sample',
                  '/payment/queued',
                  Icons.cloud_off_outlined,
                ),
                (
                  'Purchase pending · sample',
                  '/purchase/status',
                  Icons.schedule_rounded,
                ),
                (
                  'Notifications · sample',
                  '/notifications/preview',
                  Icons.notifications_none_rounded,
                ),
              ].indexed) ...[
                if (idx > 0) const Divider(indent: 52),
                MenuRow(
                  item.$1,
                  icon: item.$3,
                  onTap: () => context.go(item.$2),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
