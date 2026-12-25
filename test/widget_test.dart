import 'package:credify/main.dart';
import 'package:credify/features/verification/identity_form_screen.dart';
import 'package:credify/features/verification/status_screen.dart';
import 'package:credify/features/verification/verification_model.dart';
import 'package:credify/core/widgets.dart';
import 'package:credify/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const routes = [
  '/',
  '/profile',
  '/activity',
  '/welcome',
  '/onboarding',
  '/signup',
  '/login',
  '/phone-code',
  '/fund',
  '/banks',
  '/banks/link',
  '/send',
  '/receive',
  '/receive/preview',
  '/pin',
  '/activity/preview',
  '/transaction',
  '/airtime',
  '/data',
  '/electricity',
  '/exams',
  '/events',
  '/events/create',
  '/referrals',
  '/notifications',
  '/notifications/preview',
  '/notification-settings',
  '/help',
  '/more',
  '/security',
  '/personal',
  '/privacy',
  '/terms',
  '/verification',
  '/verification/tiers',
  '/previews',
  '/previews/overview',
  '/payment/sent',
  '/payment/failed',
  '/payment/queued',
  '/purchase/status',
];
final verificationRoutes = [
  for (final kind in ['bvn', 'nin'])
    for (final status in [
      'form',
      'processing',
      'success',
      'failed',
      'pending',
      'rejected',
    ])
      '/previews/$kind/$status',
  for (final stage in [
    'introduction',
    'permission',
    'positioning',
    'capture',
    'processing',
    'success',
    'failed',
    'denied',
  ])
    '/previews/face/$stage',
];
Future<void> pumpApp(
  WidgetTester tester,
  String route, {
  ThemeMode mode = ThemeMode.light,
  double width = 390,
  double scale = 1,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  await tester.pumpWidget(
    CredifyApp(key: UniqueKey(), initialRoute: route, initialTheme: mode),
  );
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump(const Duration(milliseconds: 100));
}

void resetView(WidgetTester tester) {
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetViewInsets();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

void main() {
  setUpAll(() async {
    for (final (name, file, weights) in [
      ('Inter', 'inter', [400, 500, 600]),
      ('Outfit', 'outfit', [600, 700, 800]),
    ]) {
      final loader = FontLoader(name);
      for (final weight in weights) {
        loader.addFont(rootBundle.load('assets/fonts/$file-$weight.ttf'));
      }
      await loader.load();
    }
  });
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final width in [320.0, 390.0]) {
      testWidgets(
        'all routes render without exceptions: $mode, ${width.toInt()}px',
        (tester) async {
          resetView(tester);
          for (final route in [...routes, ...verificationRoutes]) {
            await pumpApp(tester, route, mode: mode, width: width);
            expect(tester.takeException(), isNull, reason: route);
          }
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
  testWidgets('key journeys support 200 percent text', (tester) async {
    resetView(tester);
    for (final route in [
      '/',
      '/onboarding',
      '/electricity',
      '/exams',
      '/events',
      '/events/create',
      '/profile',
      '/verification',
      '/verification/tiers',
      '/previews/bvn/form',
      '/previews/face/capture',
      '/fund',
      '/signup',
      '/previews/bvn/success',
    ]) {
      await pumpApp(tester, route, width: 390, scale: 2);
      expect(tester.takeException(), isNull, reason: route);
    }
  });
  testWidgets('form actions stay above the keyboard', (tester) async {
    resetView(tester);
    for (final route in [
      '/signup',
      '/previews/bvn/form',
      '/previews/nin/form',
      '/send',
      '/pin',
    ]) {
      await pumpApp(tester, route);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      final action = find.byType(ActionButton).first;
      expect(
        tester.getRect(action).bottom,
        lessThanOrEqualTo(544),
        reason: route,
      );
      expect(tester.takeException(), isNull, reason: route);
      tester.view.resetViewInsets();
    }
  });
  testWidgets('wallet has no bottom bar and activity remains reachable', (
    tester,
  ) async {
    resetView(tester);
    final handle = tester.ensureSemantics();
    await pumpApp(tester, '/');
    expect(find.bySemanticsLabel('Home'), findsNothing);
    expect(find.bySemanticsLabel('Activity'), findsNothing);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsOneWidget);
    await tester.ensureVisible(find.text('See all'));
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to view activity'), findsOneWidget);
    expect(find.byTooltip('Back to home'), findsOneWidget);
    handle.dispose();
  });
  testWidgets('guest profile does not invent account verification data', (
    tester,
  ) async {
    resetView(tester);
    await pumpApp(tester, '/profile');
    expect(find.text('Guest account'), findsOneWidget);
    expect(find.text('Not signed in'), findsOneWidget);
    expect(
      find.text(
        'Sign in to view your account details and verification status.',
      ),
      findsOneWidget,
    );
  });
  testWidgets('bank funding preserves linking without a payment-card option', (
    tester,
  ) async {
    resetView(tester);
    await pumpApp(tester, '/fund');
    expect(find.text('Bank transfer'), findsOneWidget);
    expect(find.textContaining('Card'), findsNothing);
    await tester.tap(find.text('Linked bank'));
    await tester.pumpAndSettle();
    expect(find.text('No linked bank accounts'), findsOneWidget);
    await tester.tap(find.text('Link a bank account'));
    await tester.pumpAndSettle();
    expect(find.text('Access Bank'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no matching bank');
    await tester.pumpAndSettle();
    expect(find.text('No matching banks'), findsOneWidget);
  });
  testWidgets('invalid identity form remains on form and explains errors', (
    tester,
  ) async {
    resetView(tester);
    await pumpApp(tester, '/previews/bvn/form');
    await tester.tap(find.text('Continue securely'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your 11-digit BVN.'), findsOneWidget);
    expect(find.text('Consent is required to continue.'), findsOneWidget);
  });
  testWidgets(
    'valid sample form clears identifiers and cannot fabricate verification',
    (tester) async {
      resetView(tester);
      await pumpApp(tester, '/previews/bvn/form');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '01234567890');
      await tester.enterText(fields.at(1), 'Sample');
      await tester.enterText(fields.at(2), 'Person');
      await tester.enterText(fields.at(3), '01/01/2000');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.tap(find.text('Continue securely'));
      await tester.pumpAndSettle();
      expect(find.text('Verification isn’t connected yet'), findsOneWidget);
      expect(find.text('Not submitted'), findsOneWidget);
      expect(find.text('BVN verified'), findsNothing);
      final hiddenInputs = tester.widgetList<TextFormField>(
        find.byType(TextFormField, skipOffstage: false),
      );
      expect(hiddenInputs.every((f) => f.controller!.text.isEmpty), isTrue);
    },
  );
  testWidgets('result views without preview authorization render unavailable', (
    tester,
  ) async {
    resetView(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: Brand.theme(Brightness.light),
        home: const VerificationStatusScreen(
          view: VerificationView(IdentityKind.bvn, VerificationStage.success),
        ),
      ),
    );
    expect(find.text('Verification isn’t connected yet'), findsOneWidget);
    expect(find.text('BVN verified'), findsNothing);
  });
  testWidgets('live check explains camera use before opening it', (
    tester,
  ) async {
    resetView(tester);
    await pumpApp(tester, '/verification/face');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to camera'));
    await tester.pumpAndSettle();
    expect(find.text('Get ready for your check'), findsOneWidget);
    expect(find.textContaining('single photo is assessed'), findsOneWidget);
  });
  testWidgets('capture has no enabled capture control or fake feed', (
    tester,
  ) async {
    resetView(tester);
    await pumpApp(tester, '/previews/face/capture');
    expect(find.text('Camera preview unavailable'), findsOneWidget);
    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.camera_alt_outlined),
    );
    expect(button.onPressed, isNull);
    expect(find.byType(PreviewNotice), findsOneWidget);
  });
  testWidgets('all success and review previews carry a preview notice', (
    tester,
  ) async {
    resetView(tester);
    for (final route in verificationRoutes.where((r) => !r.endsWith('form'))) {
      await pumpApp(tester, route);
      expect(find.byType(PreviewNotice), findsOneWidget, reason: route);
    }
    expect(find.byType(IdentityFormScreen), findsNothing);
  });
}
