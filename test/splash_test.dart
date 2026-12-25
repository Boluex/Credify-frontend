import 'package:credify/main.dart';
import 'package:credify/data/credify_api.dart';
import 'package:credify/data/session_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'splash opens 3-slide onboarding for first-time guest and reaches login',
    (tester) async {
      await tester.pumpWidget(
        CredifyApp(
          initialRoute: '/welcome',
          api: CredifyApi(
            baseUrl: 'http://localhost:8000/api/v1',
            sessionStore: MemorySessionStore(),
          ),
        ),
      );

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      expect(find.bySemanticsLabel('Credify is loading'), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Your 10-digit account, ready in seconds'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.text('Electricity, JAMB, WAEC & daily bills'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Host events & sell tiered QR tickets'), findsOneWidget);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back.'), findsOneWidget);
      expect(find.text('New here? Create an account'), findsOneWidget);
    },
  );

  testWidgets('splash opens login directly for returning guest', (
    tester,
  ) async {
    await tester.pumpWidget(
      CredifyApp(
        initialRoute: '/welcome',
        api: CredifyApi(
          baseUrl: 'http://localhost:8000/api/v1',
          sessionStore: MemorySessionStore(onboardingSeen: true),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Welcome back.'), findsOneWidget);
  });
}
