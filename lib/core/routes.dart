import 'package:flutter/material.dart';
import '../features/auth/auth_screens.dart';
import '../features/events/events_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/celebration_screen.dart';
import '../features/services/electricity_screen.dart';
import '../features/services/exams_screen.dart';
import '../features/services/product_screens.dart';
import '../features/services/purchase_screen.dart';
import '../features/verification/face_screen.dart';
import '../features/verification/identity_form_screen.dart';
import '../features/verification/overview_screen.dart';
import '../features/verification/preview_gallery.dart';
import '../features/verification/status_screen.dart';
import '../features/verification/tier_comparison_screen.dart';
import '../features/verification/verification_model.dart';
import '../features/wallet/activity_screen.dart';
import '../features/wallet/funding_screen.dart';
import '../features/wallet/home_screen.dart';
import '../features/wallet/qr_scanner_screen.dart';
import '../features/wallet/send_receive_screens.dart';
import 'theme.dart';
import 'widgets.dart';

Route<dynamic> buildRoute(RouteSettings settings) {
  final name = settings.name ?? '/';
  final args = settings.arguments;
  Widget page;
  if (name.startsWith('/previews/bvn/') || name.startsWith('/previews/nin/')) {
    final parts = name.split('/');
    final kind = parts[2] == 'bvn' ? IdentityKind.bvn : IdentityKind.nin;
    if (parts.last == 'form') {
      page = IdentityFormScreen(
        options: IdentityFormOptions(kind, preview: true),
      );
    } else {
      final stage = VerificationStage.values
          .where((v) => v.name == parts.last)
          .firstOrNull;
      page = stage == null
          ? const _MissingScreen()
          : VerificationStatusScreen(
              view: VerificationView(kind, stage, preview: true),
            );
    }
  } else if (name.startsWith('/previews/face/')) {
    final stage = FaceStage.values
        .where((v) => v.name == name.split('/').last)
        .firstOrNull;
    page = stage == null
        ? const _MissingScreen()
        : FaceVerificationScreen(
            options: FaceOptions(stage: stage, preview: true),
          );
  } else {
    page = switch (name) {
      '/' || '/home' => const WalletShell(),
      '/activity' => const WalletShell(initialIndex: 1),
      '/profile' => const WalletShell(initialIndex: 2),
      '/celebrations/welcome' => const CelebrationScreen(onboarding: true),
      '/celebrations' => const CelebrationScreen(),
      '/celebrations/cards' => const CelebrationGalleryScreen(),
      '/welcome' => const WelcomeScreen(),
      '/onboarding' => const OnboardingScreen(),
      '/signup' => const AuthScreen(),
      '/login' => const AuthScreen(login: true),
      '/phone-code' => const PhoneCodeScreen(),
      '/fund' => const FundingScreen(),
      '/banks' => const BanksScreen(),
      '/banks/link' => const LinkBankScreen(),
      '/send' => SendScreen(
        initialRecipientQuery: args is String ? args : null,
      ),
      '/scan-qr' => const QrScannerScreen(),
      '/receive' => const ReceiveScreen(),
      '/receive/preview' => const ReceiveScreen(preview: true),
      '/payment/review' =>
        args is PaymentDraft
            ? ReviewPaymentScreen(draft: args)
            : const _MissingScreen(),
      '/pin' => PinScreen(draft: args is PaymentDraft ? args : null),
      '/activity/preview' => const Scaffold(
        body: SafeArea(child: ActivityScreen(preview: true)),
      ),
      '/transaction' => TransactionDetailScreen(
        transaction: args is SampleTransaction
            ? args
            : sampleTransactions.first,
      ),
      '/airtime' => const PurchaseScreen(),
      '/data' => const PurchaseScreen(data: true),
      '/electricity' => const ElectricityScreen(),
      '/exams' => const ExamsScreen(),
      '/events' => const EventsScreen(),
      '/events/create' => const CreateEventScreen(),
      '/events/detail' =>
        args is String
            ? EventDetailScreen(eventId: args)
            : const _MissingScreen(),
      '/referrals' => const ReferralsScreen(),
      '/notifications' => const NotificationsScreen(),
      '/notifications/preview' => const NotificationsScreen(preview: true),
      '/notification-settings' => const NotificationSettingsScreen(),
      '/help' => const HelpScreen(),
      '/more' => const MoreScreen(),
      '/security' => const SecurityScreen(),
      '/personal' => const PersonalDetailsScreen(),
      '/privacy' => const PrivacyScreen(),
      '/terms' => const PrivacyScreen(terms: true),
      '/verification' => const VerificationOverview(),
      '/verification/tiers' => TierComparisonScreen(preview: args == true),
      '/verification/identity' => IdentityFormScreen(
        options: args is IdentityFormOptions
            ? args
            : const IdentityFormOptions(IdentityKind.bvn),
      ),
      '/verification/status' => VerificationStatusScreen(
        view: args is VerificationView
            ? args
            : const VerificationView(
                IdentityKind.bvn,
                VerificationStage.unavailable,
              ),
      ),
      '/verification/face' => FaceVerificationScreen(
        options: args is FaceOptions
            ? args
            : FaceOptions(preview: args == true),
      ),
      '/previews' => const PreviewGallery(),
      '/previews/overview' => const VerificationOverview(preview: true),
      '/payment/sent' => const PaymentStatusScreen(stage: PaymentPreview.sent),
      '/payment/failed' => const PaymentStatusScreen(
        stage: PaymentPreview.failed,
      ),
      '/payment/queued' => const PaymentStatusScreen(
        stage: PaymentPreview.queued,
      ),
      '/purchase/status' => const PaymentStatusScreen(
        stage: PaymentPreview.processing,
      ),
      _ => const _MissingScreen(),
    };
  }
  return PageRouteBuilder<void>(
    settings: settings,
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        MediaQuery.disableAnimationsOf(context)
        ? child
        : FadeTransition(opacity: animation, child: child),
  );
}

class _MissingScreen extends StatelessWidget {
  const _MissingScreen();
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Page unavailable',
    child: EmptyState(
      icon: Icons.search_off_rounded,
      title: 'We couldn’t find that page.',
      description: 'Go back to your wallet to continue.',
      action: ActionButton(
        'Go to wallet',
        onPressed: () => context.go('/home'),
      ),
    ),
  );
}
