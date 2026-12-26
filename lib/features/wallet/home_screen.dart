import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../profile/profile_screen.dart';
import '../verification/verification_model.dart';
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
            state.loadActivity();
            state.loadTransferHistory();
            try {
              await state.refreshUpcomingCelebrations();
            } catch (_) {}
          }
        });
      }
    }
  }

  Future<void> _onRefresh() async {
    final state = AppScope.of(context);
    if (!state.isAuthenticated) return;
    await Future.wait([
      state.refreshMe(),
      state.loadWallet(),
      state.loadActivity(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppScope.of(context);
    final wallet = appState.wallet;
    final user = appState.user;
    final firstName = (user?.fullName ?? '').trim().split(RegExp(r'\s+')).first;
    final needsActivation =
        appState.isAuthenticated &&
        wallet == null &&
        !appState.walletLoading &&
        appState.walletErrorCode == 'account_not_found';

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

    final amountText = !appState.isAuthenticated
        ? 'Sign in to view'
        : appState.walletLoading && wallet == null
        ? 'Loading…'
        : wallet != null
        ? _balanceVisible
              ? formatMoney(wallet.currency, wallet.balance)
              : '••••••'
        : needsActivation
        ? 'Activate wallet'
        : '—';

    final statusText = !appState.isAuthenticated
        ? 'Sign in to view your wallet.'
        : wallet != null
        ? wallet.isActive
              ? 'Credify NGN Wallet · Active'
              : 'Wallet account inactive'
        : appState.walletLoading
        ? 'Checking wallet account…'
        : needsActivation
        ? 'Verify your BVN to generate your 10-digit account number.'
        : appState.walletErrorCode != null
        ? 'Wallet details are temporarily unavailable.'
        : 'No wallet details available.';

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Profile',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: () => context.go('/profile'),
                  icon: appState.isAuthenticated && user != null
                      ? AvatarInitials(name: user.fullName, size: 44)
                      : Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.tint,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: context.colors.primary,
                            size: 24,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting(DateTime.now()),
                        style: context.text.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        appState.isAuthenticated && firstName.isNotEmpty
                            ? firstName
                            : 'Welcome to Credify',
                        style: context.text.titleMedium?.copyWith(
                          fontFamily: 'Outfit',
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        shape: BoxShape.circle,
                        border: context.dark
                            ? Border.all(color: context.colors.outlineVariant)
                            : null,
                        boxShadow: context.cardShadow,
                      ),
                      child: IconButton(
                        tooltip: 'Notifications',
                        padding: EdgeInsets.zero,
                        onPressed: () => context.go('/notifications'),
                        icon: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                    if (appState.isAuthenticated &&
                        appState.unreadNotificationCount > 0)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: ExcludeSemantics(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            decoration: BoxDecoration(
                              color: context.colors.error,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: context.theme.scaffoldBackgroundColor,
                                width: 1.5,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              appState.unreadNotificationCount > 9
                                  ? '9+'
                                  : '${appState.unreadNotificationCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Brand.deep, Brand.deeper],
                  ),
                  boxShadow: context.dark
                      ? const []
                      : const [
                          BoxShadow(
                            color: Color(0x24087254),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          runSpacing: 2,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Available balance',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: _balanceVisible
                                      ? 'Hide balance'
                                      : 'Show balance',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => setState(
                                    () => _balanceVisible = !_balanceVisible,
                                  ),
                                  icon: Icon(
                                    _balanceVisible
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: widget.onActivity,
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(32, 32),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Transaction history',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          amountText,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontFamilyFallback: ['Inter'],
                            fontSize: 34,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (wallet?.accountNumber case final acct?)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
                            await Clipboard.setData(ClipboardData(text: acct));
                            if (context.mounted) {
                              context.message('Account $acct copied.');
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 15,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Acct $acct',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Text(
                          statusText,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 14,
                          ),
                        ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Brand.deep,
                            shape: const StadiumBorder(),
                            minimumSize: const Size(48, 50),
                          ),
                          onPressed: () {
                            if (!appState.isAuthenticated) {
                              context.go('/welcome');
                            } else if (needsActivation) {
                              context.go(
                                '/verification/identity',
                                const IdentityFormOptions(
                                  IdentityKind.bvn,
                                  preview: false,
                                ),
                              );
                            } else {
                              context.go('/fund');
                            }
                          },
                          icon: Icon(
                            !appState.isAuthenticated
                                ? Icons.login_rounded
                                : needsActivation
                                ? Icons.verified_user_outlined
                                : Icons.add_rounded,
                            size: 20,
                          ),
                          label: Text(
                            !appState.isAuthenticated
                                ? 'Sign in'
                                : needsActivation
                                ? 'Verify BVN to activate'
                                : 'Add money',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
            const SizedBox(height: 16),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: QuickAction(
                      label: 'Send',
                      icon: Icons.arrow_outward_rounded,
                      onTap: () => context.go('/send'),
                    ),
                  ),
                  Expanded(
                    child: QuickAction(
                      label: 'Receive',
                      icon: Icons.south_west_rounded,
                      onTap: () => context.go('/receive'),
                    ),
                  ),
                  Expanded(
                    child: QuickAction(
                      label: 'Events',
                      icon: Icons.confirmation_num_outlined,
                      onTap: () => context.go('/events'),
                    ),
                  ),
                ],
              ),
            ),
            const SectionLabel('Services'),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
              child: LayoutBuilder(
                builder: (context, constraints) => Wrap(
                  spacing: 4,
                  runSpacing: 18,
                  children: [
                    for (final (label, icon, route) in [
                      ('Airtime', Icons.phone_android_rounded, '/airtime'),
                      ('Data', Icons.wifi_rounded, '/data'),
                      ('Electricity', Icons.bolt_rounded, '/electricity'),
                      ('Exams', Icons.school_rounded, '/exams'),
                      ('Events', Icons.confirmation_num_rounded, '/events'),
                      ('Verify', Icons.verified_user_rounded, '/verification'),
                      ('Celebrate', Icons.celebration_rounded, '/celebrations'),
                      ('More', Icons.grid_view_rounded, '/more'),
                    ])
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
            ),
            const SizedBox(height: 16),
            if (!appState.isAuthenticated || wallet == null)
              InkWell(
                onTap: () => context.go('/verification'),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.tint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          shape: BoxShape.circle,
                          boxShadow: context.cardShadow,
                        ),
                        child: Icon(
                          Icons.verified_user_outlined,
                          color: context.colors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appState.isAuthenticated
                                  ? 'Activate your 10-digit account'
                                  : 'Start your verification',
                              style: context.text.labelLarge?.copyWith(
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              appState.isAuthenticated
                                  ? 'Submit your BVN to unlock transfers, bills, and events.'
                                  : 'Your account tier, in one place.',
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            if (appState.isAuthenticated) ...[
              const SizedBox(height: 14),
              InkWell(
                onTap: () => context.go(
                  nextCelebration == null
                      ? '/celebrations'
                      : '/celebrations/cards',
                ),
                borderRadius: BorderRadius.circular(20),
                child: Panel(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: context.tint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.celebration_rounded,
                          color: context.colors.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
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
                            const SizedBox(height: 2),
                            Text(
                              celebrationSummary,
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.colors.onSurfaceVariant,
                      ),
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
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: _recentActivity(context, appState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentActivity(BuildContext context, AppState state) {
    if (!state.isAuthenticated) {
      return Text(
        'Sign in to see your transactions.',
        style: context.text.bodyMedium,
      );
    }
    if (state.activityLoading && state.activity.isEmpty) {
      return Text('Loading activity…', style: context.text.bodyMedium);
    }
    if (state.activityErrorCode != null && state.activity.isEmpty) {
      return Text(
        'Activity is temporarily unavailable.',
        style: context.text.bodyMedium,
      );
    }
    if (state.activity.isEmpty) {
      return Text(
        'No transactions yet. Fund your wallet or pay a bill to get started.',
        style: context.text.bodyMedium,
      );
    }
    final items = state.activity.take(5).toList();
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 12),
          ActivityRecordRow(
            record: items[i],
            onTap: () => showActivityReceiptSheet(context, items[i]),
          ),
        ],
      ],
    );
  }
}
