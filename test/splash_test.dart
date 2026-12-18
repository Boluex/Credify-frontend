import 'package:credify/main.dart';
import 'package:credify/data/credify_api.dart';
import 'package:credify/data/session_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('splash opens login in the light theme for a new session', (
    tester,
  ) async {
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
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.text('New here? Create an account'), findsOneWidget);
  });
}
