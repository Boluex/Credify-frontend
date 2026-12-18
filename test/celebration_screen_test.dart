import 'dart:convert';

import 'package:credify/data/celebrations.dart';
import 'package:credify/data/credify_api.dart';
import 'package:credify/data/models.dart';
import 'package:credify/data/session_store.dart';
import 'package:credify/core/app_state.dart';
import 'package:credify/features/profile/celebration_screen.dart';
import 'package:credify/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('birthday month and day can be selected independently of KYC', (
    tester,
  ) async {
    final api = CredifyApi(
      baseUrl: 'http://localhost:8000/api/v1',
      sessionStore: MemorySessionStore(),
      client: MockClient((_) async => http.Response('', 404)),
    );
    final state = AppState(api: api);
    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: CelebrationScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The birthday date here is only for celebrations. It does not verify your identity.',
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key('birthday_month')));
    await tester.tap(find.byKey(const Key('birthday_month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('February').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButton<int>>(find.byKey(const Key('birthday_month')))
          .value,
      2,
    );
    expect(
      tester
          .widget<DropdownButton<int>>(find.byKey(const Key('birthday_day')))
          .items,
      hasLength(29),
    );
    api.close();
  });

  testWidgets('new user can skip celebrations and reach home', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final user = CredifyUser.fromJson({
      'id': 'user-1',
      'full_name': 'Test Person',
      'contact': 'person@example.com',
      'contact_kind': 'email',
      'contact_verified': false,
      'tier': 0,
      'role': 'customer',
      'created_at': '2026-12-16T00:00:00Z',
    });
    final session = CredifySession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      sessionId: 'session-1',
      expiresIn: 900,
      refreshExpiresIn: 604800,
      user: user,
    );
    Map<String, dynamic>? saved;
    final api = CredifyApi(
      baseUrl: 'http://localhost:8000/api/v1',
      sessionStore: MemorySessionStore(initialSession: session),
      client: MockClient((request) async {
        if (request.url.path == '/api/v1/me') {
          return http.Response(jsonEncode(user.toJson()), 200);
        }
        if (request.url.path == '/api/v1/me/celebrations') {
          if (request.method == 'PUT') saved = jsonDecode(request.body);
          return http.Response(
            jsonEncode({
              'events': saved?['events'] ?? CelebrationPreferences.defaults,
              'onboarding_completed': saved != null,
              'birthday_month': null,
              'birthday_day': null,
            }),
            200,
          );
        }
        return http.Response('', 404);
      }),
    );

    await tester.pumpWidget(
      CredifyApp(initialRoute: '/celebrations/welcome', api: api),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Make room for moments worth celebrating.'),
      findsOneWidget,
    );
    final mothers = tester.widget<CheckboxListTile>(
      find.byKey(const Key('celebration_mothers_day')),
    );
    final christmas = tester.widget<CheckboxListTile>(
      find.byKey(const Key('celebration_christmas')),
    );
    expect(mothers.value, isTrue);
    expect(christmas.value, isFalse);

    await tester.tap(find.text('Skip celebrations for now'));
    await tester.pumpAndSettle();
    expect(saved?['onboarding_completed'], isTrue);
    expect(
      (saved?['events'] as Map<String, dynamic>).values,
      everyElement(isFalse),
    );
    expect(find.text('Make room for moments worth celebrating.'), findsNothing);
    api.close();
  });
}
