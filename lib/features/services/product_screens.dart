import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../wallet/activity_screen.dart';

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
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.tint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.redeem_rounded,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your invite code',
                      style: context.text.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Not available yet', style: context.text.headlineSmall),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'Reward eligibility, amounts and terms will be shown here when a referral programme is active.',
                style: context.text.bodyMedium,
              ),
            ],
          ),
        ),
        const SectionLabel('Your friends'),
        const Panel(
          child: EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No invites yet',
            description:
                'Your invited friends and referral progress will appear here.',
          ),
        ),
      ],
    ),
  );
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.preview = false});
  final bool preview;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.preview || _initialized) return;
    _initialized = true;
    final state = AppScope.of(context);
    if (state.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await state.loadActivity();
        if (mounted) state.markNotificationsRead();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final state = preview ? null : AppScope.of(context);
    final items = state?.activity ?? const [];

    return Screen(
      title: 'Notifications',
      preview: preview,
      actions: [
        if (!preview && (state?.isAuthenticated ?? false))
          IconButton(
            tooltip: 'Refresh alerts',
            onPressed: () async {
              await state!.loadActivity();
              state.markNotificationsRead();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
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
                Panel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      MenuRow(
                        'Money received',
                        icon: Icons.south_west_rounded,
                        subtitle: 'Sample · Ada O. sent ₦500.00',
                        onTap: () => context.go('/activity/preview'),
                      ),
                      const Divider(indent: 52),
                      MenuRow(
                        'Data delivered',
                        icon: Icons.wifi_rounded,
                        subtitle: 'Sample · 2GB delivered',
                        onTap: () => context.go('/purchase/status'),
                      ),
                      const Divider(indent: 52),
                      MenuRow(
                        'New device signed in',
                        icon: Icons.shield_outlined,
                        subtitle: 'Sample · Samsung A54',
                        onTap: () => context.go('/security'),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : !state!.isAuthenticated
          ? Panel(
              child: EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'Sign in for payment alerts',
                description:
                    'Incoming transfers, bill receipts, and event ticket alerts appear here after sign-in.',
                action: ActionButton(
                  'Log in',
                  onPressed: () => context.go('/login'),
                ),
              ),
            )
          : state.activityLoading && items.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          : items.isEmpty
          ? const Panel(
              child: EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'You’re all caught up.',
                description:
                    'Payment alerts, electricity tokens, exam e-PINs, and event sales will appear here.',
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel('Recent alerts (${items.length})'),
                Panel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const Divider(indent: 52),
                        Builder(
                          builder: (context) {
                            final item = items[i];
                            final sign = item.isIncoming ? '+' : '−';
                            final amt =
                                '$sign${formatMoney(item.currency, item.amount)}';
                            final dateLabel = MaterialLocalizations.of(
                              context,
                            ).formatMediumDate(item.createdAt.toLocal());
                            final icon = switch (item.kind) {
                              'funding' => Icons.add_circle_outline_rounded,
                              'bill' => Icons.receipt_long_rounded,
                              'ticket' => Icons.confirmation_num_outlined,
                              _ =>
                                item.isIncoming
                                    ? Icons.south_west_rounded
                                    : Icons.arrow_outward_rounded,
                            };
                            return MenuRow(
                              item.title,
                              icon: icon,
                              subtitle: '$amt · ${item.subtitle} · $dateLabel',
                              onTap: () =>
                                  showActivityReceiptSheet(context, item),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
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
  Widget build(BuildContext context) {
    final matches = _questions
        .where(
          (q) => '${q.$1} ${q.$2}'.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    return Screen(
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
          if (matches.isEmpty)
            const Panel(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No matching questions',
                description: 'Try another search or contact support.',
              ),
            )
          else
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Theme(
                data: context.theme.copyWith(dividerColor: Colors.transparent),
                child: Column(
                  children: [
                    for (var i = 0; i < matches.length; i++) ...[
                      if (i > 0) const Divider(),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.fromLTRB(
                          0,
                          0,
                          12,
                          16,
                        ),
                        title: Text(
                          matches[i].$1,
                          style: context.text.labelLarge,
                        ),
                        children: [
                          Text(matches[i].$2, style: context.text.bodyMedium),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'More services',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Payments & bills'),
        _ServiceGridPanel(
          items: const [
            ('Send', Icons.arrow_outward_rounded, '/send'),
            ('Receive', Icons.south_west_rounded, '/receive'),
            ('Electricity', Icons.bolt_rounded, '/electricity'),
            ('Exams', Icons.school_rounded, '/exams'),
            ('Airtime', Icons.phone_android_rounded, '/airtime'),
            ('Data', Icons.wifi_rounded, '/data'),
            ('Events', Icons.confirmation_num_rounded, '/events'),
            ('Fund', Icons.add_circle_outline_rounded, '/fund'),
          ],
        ),
        const SectionLabel('Account & verification'),
        _ServiceGridPanel(
          items: const [
            ('Verify', Icons.verified_user_outlined, '/verification'),
            ('Banks', Icons.account_balance_outlined, '/banks'),
            ('Security', Icons.shield_outlined, '/security'),
            ('Refer', Icons.redeem_outlined, '/referrals'),
          ],
        ),
        const SectionLabel('Support & extras'),
        _ServiceGridPanel(
          items: const [
            ('Celebrate', Icons.celebration_rounded, '/celebrations'),
            ('Alerts', Icons.notifications_none_rounded, '/notifications'),
            ('Help', Icons.help_outline_rounded, '/help'),
            ('Previews', Icons.dashboard_customize_outlined, '/previews'),
          ],
        ),
      ],
    ),
  );
}

class _ServiceGridPanel extends StatelessWidget {
  const _ServiceGridPanel({required this.items});
  final List<(String, IconData, String)> items;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
    child: LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: 4,
        runSpacing: 18,
        children: [
          for (final (label, icon, route) in items)
            SizedBox(
              width: (constraints.maxWidth - 12) / 4,
              child: ServiceTile(
                label: label,
                icon: icon,
                onTap: () => context.go(route),
              ),
            ),
        ],
      ),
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
    final isFailed = stage == PaymentPreview.failed;
    final isPending =
        stage == PaymentPreview.queued || stage == PaymentPreview.processing;
    final circleBg = isFailed
        ? context.colors.errorContainer
        : isPending
        ? (context.dark ? const Color(0xFF443216) : const Color(0xFFFEF3DC))
        : context.tint;
    final iconColor = isFailed
        ? context.colors.error
        : isPending
        ? (context.dark ? const Color(0xFFFFD28A) : Brand.warning)
        : context.colors.primary;
    return Screen(
      title: 'Payment status',
      preview: true,
      bottom: ActionButton(
        isFailed ? 'Use bank funding' : 'Done',
        onPressed: () =>
            isFailed ? context.go('/fund') : Navigator.pop(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: circleBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: iconColor),
            ),
          ),
          const SizedBox(height: 24),
          Heading(title, subtitle: description),
          if (isPending)
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  const MenuRow(
                    'Payment authorization',
                    icon: Icons.check_circle_outline_rounded,
                    subtitle: 'Sample step',
                  ),
                  const Divider(indent: 52),
                  MenuRow(
                    stage == PaymentPreview.queued
                        ? 'Waiting for network'
                        : 'Confirming with network',
                    icon: Icons.schedule_rounded,
                    subtitle: 'Not an actual payment',
                  ),
                  const Divider(indent: 52),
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
                  Divider(height: 24),
                  Text('Amount · ₦50.00 · sample'),
                  Divider(height: 24),
                  Text('Fee · ₦0.00 · sample'),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Center(
            child: TextButton(
              onPressed: () => context.go('/help'),
              child: const Text('Contact support'),
            ),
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
