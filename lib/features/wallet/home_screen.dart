import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../profile/profile_screen.dart';
import 'activity_screen.dart';

class WalletShell extends StatefulWidget {
  const WalletShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  State<WalletShell> createState() => _WalletShellState();
}

class _WalletShellState extends State<WalletShell> {
  late final int _index = widget.initialIndex;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _index == 0
        ? null
        : AppBar(
            leading: IconButton(
              tooltip: 'Back to home',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => context.go('/home'),
            ),
          ),
    body: SafeArea(
      bottom: false,
      child: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onActivity: () => context.go('/activity')),
          const ActivityScreen(),
          const ProfileScreen(),
        ],
      ),
    ),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onActivity});
  final VoidCallback onActivity;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _balanceVisible = true;
  bool? _lastAuthenticated;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (_lastAuthenticated != state.isAuthenticated) {
      _lastAuthenticated = state.isAuthenticated;
      if (state.isAuthenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (mounted) {
            state.loadWallet();
            state.loadTransferHistory();
            try {
              await state.refreshUpcomingCelebrations();
            } catch (_) {
              // Existing choices remain visible if the calendar is unavailable.
            }
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppScope.of(context);
    final wallet = appState.wallet;
    final nextCelebration = appState.upcomingCelebrations.firstOrNull;
    final nextCelebrationName = switch (nextCelebration?.event) {
      'mothers_day' => 'Mother’s Day',
      'fathers_day' => 'Father’s Day',
      'workers_day' => 'Workers’ Day',
      'christmas' => 'Christmas',
      'eid_al_adha' => 'Eid al-Adha',
      'new_year' => 'New Year',
      'birthday' => 'Birthday',
      _ => null,
    };
    final celebrationSummary = nextCelebration == null
        ? 'Choose the moments you want to celebrate.'
        : nextCelebration.today
        ? '$nextCelebrationName is today!'
        : nextCelebration.date == null
        ? '$nextCelebrationName date pending confirmation.'
        : '$nextCelebrationName · ${MaterialLocalizations.of(context).formatMediumDate(nextCelebration.date!)}';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandLogo(),
              const Spacer(),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.go('/notifications'),
                icon: const Icon(Icons.notifications_none_rounded),
              ),
              IconButton(
                tooltip: 'Profile',
                onPressed: () => context.go('/profile'),
                icon: const Icon(Icons.person_outline_rounded),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Your wallet.', style: context.text.headlineSmall),
          const SizedBox(height: 4),
          const Text('Your account and transfer requests.'),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Brand.deep,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Wallet balance',
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                    IconButton(
                      tooltip: _balanceVisible
                          ? 'Hide balance'
                          : 'Show balance',
                      onPressed: () =>
                          setState(() => _balanceVisible = !_balanceVisible),
                      icon: Icon(
                        _balanceVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                Text(
                  !appState.isAuthenticated
                      ? 'Sign in to view'
                      : appState.walletLoading
                      ? 'Loading…'
                      : wallet != null
                      ? _balanceVisible
                            ? '${wallet.currency} ${wallet.balance}'
                            : '••••••'
                      : '—',
                  style: context.text.headlineLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  !appState.isAuthenticated
                      ? 'Sign in to view your wallet.'
                      : wallet != null
                      ? wallet.isActive
                            ? 'Wallet account active'
                            : 'Wallet account inactive'
                      : appState.walletLoading
                      ? 'Checking wallet account…'
                      : appState.walletErrorCode == 'account_not_found'
                      ? 'Wallet setup is pending.'
                      : appState.walletErrorCode != null
                      ? 'Wallet details are temporarily unavailable.'
                      : 'No wallet details available.',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Brand.deep,
                    ),
                    onPressed: () => appState.isAuthenticated
                        ? context.go('/fund')
                        : context.go('/welcome'),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: Text(
                      appState.isAuthenticated ? 'Fund wallet' : 'Sign in',
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (appState.isAuthenticated &&
              appState.walletErrorCode != null &&
              appState.walletErrorCode != 'account_not_found') ...[
            const SizedBox(height: 12),
            const Notice(
              'Wallet details could not be loaded. Check your connection and try again.',
              error: true,
            ),
            TextButton.icon(
              onPressed: appState.walletLoading ? null : appState.loadWallet,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: 8,
              runSpacing: 16,
              children: [
                for (final (label, icon, route) in [
                  ('Send', Icons.arrow_outward_rounded, '/send'),
                  ('Receive', Icons.south_west_rounded, '/receive'),
                  ('Airtime', Icons.phone_android_outlined, '/airtime'),
                  ('Data', Icons.wifi_rounded, '/data'),
                  ('Banks', Icons.account_balance_outlined, '/banks'),
                  ('Nearby', Icons.radar_rounded, '/nearby'),
                  ('Refer', Icons.redeem_outlined, '/referrals'),
                  ('More', Icons.grid_view_rounded, '/more'),
                ])
                  SizedBox(
                    width: (constraints.maxWidth - 24) / 4,
                    child: InkWell(
                      onTap: () => context.go(route),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: context.colors.outlineVariant,
                                ),
                              ),
                              child: Icon(icon, color: context.colors.primary),
                            ),
                            const SizedBox(height: 8),
                            Text(label, style: context.text.bodyMedium),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          InkWell(
            onTap: () => context.go('/verification'),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start your verification',
                          style: context.text.labelLarge,
                        ),
                        const SizedBox(height: 4),
                        const Text('Your account tier, in one place.'),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
          if (appState.isAuthenticated) ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: () => context.go(
                nextCelebration == null
                    ? '/celebrations'
                    : '/celebrations/cards',
              ),
              borderRadius: BorderRadius.circular(16),
              child: Panel(
                color: Brand.pale,
                child: Row(
                  children: [
                    const Icon(Icons.celebration_rounded, color: Brand.deep),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nextCelebration?.today == true
                                ? 'Celebrate today'
                                : 'Upcoming celebrations',
                            style: context.text.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(celebrationSummary),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ],
          SectionLabel(
            'Recent activity',
            action: 'See all',
            onAction: widget.onActivity,
          ),
          Panel(child: _recentActivity(context, appState)),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: context.colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appState.isAuthenticated
                      ? 'Wallet and transfer details load from your account.'
                      : 'Sign in to load your wallet and transfer history.',
                  style: context.text.bodyMedium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recentActivity(BuildContext context, AppState state) {
    final history = state.transferHistory;
    if (!state.isAuthenticated) {
      return const Text('Sign in to see your transfer requests.');
    }
    if (state.transfersLoading && history == null) {
      return const Text('Loading transfer requests…');
    }
    if (state.transfersErrorCode != null && history == null) {
      return const Text('Transfer history is temporarily unavailable.');
    }
    if (history == null || history.items.isEmpty) {
      return const Text('No transfer requests yet.');
    }
    return Column(
      children: [
        for (final transfer in history.items.take(3))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.arrow_outward_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Transfer request', style: context.text.labelLarge),
                      Text(
                        transfer.state.replaceAll('_', ' '),
                        style: context.text.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text('${transfer.currency} ${transfer.amount}'),
              ],
            ),
          ),
      ],
    );
  }
}
