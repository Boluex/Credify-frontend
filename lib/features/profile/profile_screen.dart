import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final appState = AppScope.of(context);
    final user = appState.user;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Profile', style: context.text.headlineSmall),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.tint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: context.colors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appState.isAuthenticated && user != null
                          ? user.fullName
                          : 'Guest account',
                      style: context.text.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      appState.isAuthenticated && user != null
                          ? user.contact
                          : 'Not signed in',
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (appState.isAuthenticated && user != null)
            InkWell(
              onTap: () => context.go('/verification'),
              borderRadius: BorderRadius.circular(20),
              child: Panel(
                borderColor: context.colors.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: context.colors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tier ${user.tier}',
                            style: context.text.titleMedium,
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    const SizedBox(height: 16),
                    StatusChip(
                      user.contactVerified
                          ? 'Contact verified'
                          : 'Contact unverified',
                      warning: !user.contactVerified,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.contactVerified
                          ? 'Your contact is verified. Account tier changes depend on completed verification requirements.'
                          : 'Your contact has not been verified. Phone verification is not available yet.',
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'View account verification',
                      style: context.text.labelLarge?.copyWith(
                        color: context.colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            const Notice(
              'Sign in to view your account details and verification status.',
              icon: Icons.person_outline_rounded,
            ),
          const SectionLabel('Account'),
          MenuRow(
            'Personal details',
            icon: Icons.person_outline_rounded,
            onTap: () => context.go('/personal'),
          ),
          const Divider(),
          MenuRow(
            'Security',
            icon: Icons.shield_outlined,
            onTap: () => context.go('/security'),
          ),
          const Divider(),
          MenuRow(
            'Linked bank accounts',
            icon: Icons.account_balance_outlined,
            onTap: () => context.go('/banks'),
          ),
          const SectionLabel('Preferences'),
          MenuRow(
            'Appearance',
            icon: Icons.contrast_rounded,
            subtitle: _modeLabel(AppScope.of(context).themeMode),
            onTap: () => showAppearancePicker(context),
          ),
          const Divider(),
          MenuRow(
            'Notifications',
            icon: Icons.notifications_none_rounded,
            onTap: () => context.go('/notification-settings'),
          ),
          const Divider(),
          MenuRow(
            'Celebration reminders',
            icon: Icons.celebration_outlined,
            subtitle: 'Choose the days you want to celebrate',
            onTap: () => context.go('/celebrations'),
          ),
          const Divider(),
          const MenuRow(
            'Currency',
            icon: Icons.payments_outlined,
            trailing: Text('NGN'),
          ),
          const Divider(),
          const MenuRow(
            'Language',
            icon: Icons.language_rounded,
            trailing: Text('English'),
          ),
          const SectionLabel('Help'),
          MenuRow(
            'Help centre',
            icon: Icons.help_outline_rounded,
            onTap: () => context.go('/help'),
          ),
          const Divider(),
          MenuRow(
            'Privacy and identity checks',
            icon: Icons.lock_outline_rounded,
            onTap: () => context.go('/privacy'),
          ),
          const SectionLabel('Design review'),
          MenuRow(
            'Interface previews',
            icon: Icons.dashboard_customize_outlined,
            subtitle: 'KYC, liveness and sample product states',
            onTap: () => context.go('/previews'),
          ),
          const SizedBox(height: 24),
          if (appState.isAuthenticated)
            ActionButton(
              'Sign out',
              outline: true,
              busy: appState.busy,
              onPressed: appState.busy
                  ? null
                  : () async {
                      try {
                        await appState.logout();
                      } catch (_) {
                        // Local credentials are cleared by AppState even if the
                        // server session could not be closed.
                      } finally {
                        if (context.mounted) context.go('/welcome');
                      }
                    },
            )
          else
            ActionButton(
              'Sign in or create an account',
              outline: true,
              onPressed: () => context.go('/welcome'),
            ),
        ],
      ),
    );
  }

  String _modeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Use device setting',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };
}

Future<void> showAppearancePicker(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Appearance', style: context.text.headlineSmall),
              const SizedBox(height: 16),
              RadioGroup<ThemeMode>(
                groupValue: AppScope.of(context).themeMode,
                onChanged: (v) {
                  if (v != null) {
                    AppScope.of(context).setTheme(v);
                    Navigator.pop(sheetContext);
                  }
                },
                child: Column(
                  children: [
                    for (final (mode, name) in [
                      (ThemeMode.system, 'Use device setting'),
                      (ThemeMode.light, 'Light'),
                      (ThemeMode.dark, 'Dark'),
                    ])
                      RadioListTile<ThemeMode>(
                        contentPadding: EdgeInsets.zero,
                        title: Text(name),
                        value: mode,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

class PersonalDetailsScreen extends StatelessWidget {
  const PersonalDetailsScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Personal details',
    bottom: ActionButton(
      'Create account',
      onPressed: () => context.go('/signup'),
    ),
    child: const EmptyState(
      icon: Icons.person_outline_rounded,
      title: 'Your details, in one place.',
      description:
          'Sign in to a connected account to view or update your name and contact details.',
    ),
  );
}

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Security',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('Keep your account safe.'),
        const SectionLabel('Sign-in and payments'),
        MenuRow(
          'Transaction PIN',
          icon: Icons.pin_outlined,
          subtitle: 'Set or change your payment PIN',
          onTap: () => context.go('/pin'),
        ),
        const Divider(),
        MenuRow(
          'Fingerprint authentication',
          icon: Icons.fingerprint_rounded,
          subtitle: 'Not configured',
          onTap: () => unavailable(
            context,
            title: 'Biometric authentication not connected',
            detail:
                'Device biometrics will use the operating system’s secure authentication. No fingerprint has been enabled or collected.',
          ),
        ),
        const Divider(),
        MenuRow(
          'Login alerts',
          icon: Icons.notifications_active_outlined,
          subtitle: 'Get updates about new sign-ins',
          onTap: () => context.go('/notification-settings'),
        ),
        const SectionLabel('Trusted devices'),
        const Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'No device information available',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 8),
              Text(
                'Your signed-in devices will appear here when authentication is connected.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Notice(
          'Review unfamiliar devices and contact support if you don’t recognize a sign-in.',
        ),
        const SizedBox(height: 24),
        ActionButton(
          'Manage trusted devices',
          outline: true,
          onPressed: () => unavailable(
            context,
            title: 'Device management not connected',
            detail:
                'Sign in to a connected account to review or remove trusted devices.',
          ),
        ),
      ],
    ),
  );
}

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Notification preferences',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading('Choose your updates.'),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Account notifications'),
          subtitle: const Text('Preference for this preview session only'),
          value: AppScope.of(context).notifications,
          onChanged: AppScope.of(context).setNotifications,
        ),
        const SizedBox(height: 24),
        const Notice(
          'Push delivery and device notification permission are not connected. This control changes only the local preview preference.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    ),
  );
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key, this.terms = false});
  final bool terms;
  @override
  Widget build(BuildContext context) => Screen(
    title: terms ? 'Terms information' : 'Privacy and identity checks',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(
          terms
              ? 'Before live services begin.'
              : 'Your identity deserves care.',
        ),
        if (terms)
          const Notice(
            'Official service terms have not been supplied. No live account can be opened in this build.',
            icon: Icons.info_outline_rounded,
          )
        else ...[
          const SectionLabel('What this interface collects'),
          const Text(
            'Identity form previews keep typed numbers in memory while the form is open and clear them when you leave. The live liveness demo sends one camera photo to the Credify backend for an anti-spoofing assessment. The backend does not store the photo; the app deletes its temporary photo after the attempt finishes.',
          ),
          const SectionLabel('Before a live check'),
          const Text(
            'The liveness demo uses a passive model on the Credify backend. It does not match your face to an identity record or change your account tier. Any official identity check needs separate provider and privacy information before it begins.',
          ),
          const SectionLabel('Your controls'),
          const Text(
            'You choose when to take a photo and can leave before capture. Android camera permission can be changed in device settings.',
          ),
          const SizedBox(height: 24),
          const Notice(
            'This is interface guidance, not Credify’s final privacy policy. An approved policy and provider disclosures are required before live verification.',
            icon: Icons.info_outline_rounded,
          ),
        ],
        const SizedBox(height: 24),
        ActionButton(
          'Get help',
          outline: true,
          onPressed: () => context.go('/help'),
        ),
      ],
    ),
  );
}
