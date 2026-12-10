import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class NearbyScreen extends StatelessWidget {
  const NearbyScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Nearby',
    bottom: ActionButton(
      'Check availability',
      onPressed: () => unavailable(
        context,
        title: 'Nearby service not connected',
        detail:
            'No location or Bluetooth permission was requested. No nearby users were discovered.',
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'Connect with someone nearby.',
          subtitle: 'Send, request or buy data for someone close to you.',
        ),
        const EmptyState(
          icon: Icons.radar_rounded,
          title: 'Nearby discovery is unavailable',
          description:
              'People appear here only after the service is connected and both users choose to be discoverable.',
        ),
        MenuRow(
          'Send money',
          icon: Icons.arrow_outward_rounded,
          onTap: () => context.go('/send'),
        ),
        const Divider(),
        MenuRow(
          'Request money',
          icon: Icons.south_west_rounded,
          onTap: () => context.go('/receive'),
        ),
        const Divider(),
        MenuRow(
          'Buy data for someone',
          icon: Icons.wifi_rounded,
          onTap: () => context.go('/data'),
        ),
        const SizedBox(height: 24),
        const Notice(
          'Bluetooth discovery is planned. You can still use a Credify ID when payments are available.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    ),
  );
}

class ReferralsScreen extends StatelessWidget {
  const ReferralsScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Referrals',
    bottom: ActionButton(
      'Get your invite link',
      onPressed: () => unavailable(
        context,
        title: 'Referrals not connected',
        detail:
            'Your invite link and any eligible rewards will appear after your account is connected.',
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'Good things travel.',
          subtitle: 'Invite friends to connect, fund and send with Credify.',
        ),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your invite code',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12),
              Text('Not available yet'),
              SizedBox(height: 16),
              Divider(),
              SizedBox(height: 16),
              Text(
                'Reward eligibility, amounts and terms will be shown here when a referral programme is active.',
              ),
            ],
          ),
        ),
        const SectionLabel('Your friends'),
        const EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'No invites yet',
          description:
              'Your invited friends and referral progress will appear here.',
        ),
      ],
    ),
  );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, this.preview = false});
  final bool preview;
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Notifications',
    preview: preview,
    actions: [
      IconButton(
        tooltip: 'Notification preferences',
        onPressed: () => context.go('/notification-settings'),
        icon: const Icon(Icons.tune_rounded),
      ),
    ],
    child: preview
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Sample updates'),
              MenuRow(
                'Money received',
                icon: Icons.south_west_rounded,
                subtitle: 'Sample · Ada O. sent ₦500.00',
                onTap: () => context.go('/activity/preview'),
              ),
              const Divider(),
              MenuRow(
                'Data delivered',
                icon: Icons.wifi_rounded,
                subtitle: 'Sample · 2GB delivered',
                onTap: () => context.go('/purchase/status'),
              ),
              const Divider(),
              MenuRow(
                'New device signed in',
                icon: Icons.shield_outlined,
                subtitle: 'Sample · Samsung A54',
                onTap: () => context.go('/security'),
              ),
            ],
          )
        : const EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'You’re all caught up.',
            description:
                'Payment updates and account alerts will appear here when your account is connected.',
          ),
  );
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _query = '';
  static const _questions = [
    (
      'Why is my verification pending?',
      'Some identity checks need a review. Check Account verification for an update. Do not resubmit while a check is under review.',
    ),
    (
      'How can I fund my wallet?',
      'Use your dedicated bank transfer details or a linked external bank account. Account details are available only after the funding service is connected.',
    ),
    (
      'Why is my data purchase pending?',
      'Wait for a confirmed network result before trying again. Do not assume a pending purchase failed.',
    ),
    (
      'How long do refunds take?',
      'Refund timing depends on the payment and network response. Check the transaction status and contact support for a confirmed update.',
    ),
    (
      'Where can I see fees and limits?',
      'Approved fees and account limits will be shown before live services are enabled. This UI build does not assign transaction limits.',
    ),
    (
      'How can I reset my PIN?',
      'Use the secure recovery flow after authentication is connected. Never share your transaction PIN with anyone.',
    ),
  ];
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Help centre',
    bottom: ActionButton(
      'Contact support',
      onPressed: () => unavailable(
        context,
        title: 'Support channel not configured',
        detail:
            'No support request was sent. Credify’s verified support contact must be configured before release.',
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('How can we help?'),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Search questions',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SectionLabel('Popular questions'),
        for (final (question, answer) in _questions.where(
          (q) => '${q.$1} ${q.$2}'.toLowerCase().contains(_query.toLowerCase()),
        ))
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.fromLTRB(0, 0, 16, 20),
            title: Text(question, style: context.text.labelLarge),
            children: [Text(answer, style: context.text.bodyLarge)],
          ),
        if (!_questions.any(
          (q) => '${q.$1} ${q.$2}'.toLowerCase().contains(_query.toLowerCase()),
        ))
          const EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No matching questions',
            description: 'Try another search or contact support.',
          ),
      ],
    ),
  );
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'More',
    child: Column(
      children: [
        for (final (label, icon, route) in [
          (
            'Account verification',
            Icons.verified_user_outlined,
            '/verification',
          ),
          ('Linked bank accounts', Icons.account_balance_outlined, '/banks'),
          ('Nearby', Icons.radar_rounded, '/nearby'),
          ('Referrals', Icons.redeem_outlined, '/referrals'),
          ('Notifications', Icons.notifications_none_rounded, '/notifications'),
          ('Security', Icons.shield_outlined, '/security'),
          ('Help centre', Icons.help_outline_rounded, '/help'),
        ]) ...[
          MenuRow(label, icon: icon, onTap: () => context.go(route)),
          const Divider(),
        ],
      ],
    ),
  );
}

enum PaymentPreview { sent, failed, queued, processing }

class PaymentStatusScreen extends StatelessWidget {
  const PaymentStatusScreen({super.key, required this.stage});
  final PaymentPreview stage;
  @override
  Widget build(BuildContext context) {
    final (title, description, icon) = switch (stage) {
      PaymentPreview.sent => (
        'Money sent',
        'Sample receipt · ₦50.00 to Alex Morgan.',
        Icons.check_rounded,
      ),
      PaymentPreview.failed => (
        'Payment didn’t go through',
        'Sample failure · The bank payment could not be completed.',
        Icons.priority_high_rounded,
      ),
      PaymentPreview.queued => (
        'Payment queued',
        'Sample offline state · Waiting for a connection. No actual payment is queued or funds reserved.',
        Icons.cloud_off_outlined,
      ),
      PaymentPreview.processing => (
        'Confirming your data',
        'Sample pending state · Waiting for a confirmed network response. No purchase has been made.',
        Icons.schedule_rounded,
      ),
    };
    return Screen(
      title: 'Payment status',
      preview: true,
      bottom: ActionButton(
        stage == PaymentPreview.failed ? 'Use bank funding' : 'Done',
        onPressed: () => stage == PaymentPreview.failed
            ? context.go('/fund')
            : Navigator.pop(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: stage == PaymentPreview.failed
                  ? context.colors.errorContainer
                  : context.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 32,
              color: stage == PaymentPreview.failed
                  ? context.colors.error
                  : context.colors.primary,
            ),
          ),
          const SizedBox(height: 24),
          Heading(title, subtitle: description),
          if (stage == PaymentPreview.queued ||
              stage == PaymentPreview.processing)
            Panel(
              child: Column(
                children: [
                  MenuRow(
                    'Payment authorization',
                    icon: Icons.check_circle_outline_rounded,
                    subtitle: 'Sample step',
                  ),
                  const Divider(),
                  MenuRow(
                    stage == PaymentPreview.queued
                        ? 'Waiting for network'
                        : 'Confirming with network',
                    icon: Icons.schedule_rounded,
                    subtitle: 'Not an actual payment',
                  ),
                  const Divider(),
                  const MenuRow(
                    'Final result',
                    icon: Icons.radio_button_unchecked_rounded,
                    subtitle: 'Not available',
                  ),
                ],
              ),
            ),
          if (stage == PaymentPreview.sent)
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reference · SAMPLE-88422'),
                  SizedBox(height: 16),
                  Text('Amount · ₦50.00 · sample'),
                  SizedBox(height: 16),
                  Text('Fee · ₦0.00 · sample'),
                ],
              ),
            ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () => context.go('/help'),
            child: const Text('Contact support'),
          ),
          if (stage == PaymentPreview.queued)
            ActionButton(
              'Cancel sample payment',
              outline: true,
              onPressed: () => unavailable(
                context,
                title: 'Nothing to cancel',
                detail: 'This is a design preview. There is no queued payment.',
              ),
            ),
        ],
      ),
    );
  }
}
