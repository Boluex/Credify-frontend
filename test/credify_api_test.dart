import 'dart:async';
import 'dart:convert';

import 'package:credify/data/credify_api.dart';
import 'package:credify/data/celebrations.dart';
import 'package:credify/data/models.dart';
import 'package:credify/data/session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CredifyApi', () {
    test(
      'login stores the returned session and getMe sends its access token',
      () async {
        final store = MemorySessionStore();
        late http.Request loginRequest;
        late http.Request profileRequest;
        final api = CredifyApi(
          baseUrl: 'http://127.0.0.1:8000',
          sessionStore: store,
          client: MockClient((request) async {
            if (request.url.path.endsWith('/auth/login')) {
              loginRequest = request;
              return http.Response(jsonEncode(sessionJson()), 200);
            }
            if (request.url.path.endsWith('/me')) {
              profileRequest = request;
              return http.Response(jsonEncode(userJson()), 200);
            }
            return http.Response('', 404);
          }),
        );

        final loggedIn = await api.login(
          contact: 'person@example.com',
          password: 'a safe long test passphrase',
        );
        final profile = await api.getMe();

        expect(loginRequest.url.path, '/api/v1/auth/login');
        expect(jsonDecode(loginRequest.body), {
          'contact': 'person@example.com',
          'password': 'a safe long test passphrase',
        });
        expect(profileRequest.headers['authorization'], 'Bearer access-secret');
        expect(loggedIn.user.id, 'user-1');
        expect(profile.fullName, 'Test Person');
        expect((await store.read())?.refreshToken, 'refresh-secret');
        api.close();
      },
    );

    test(
      'refreshes once after a protected 401 and retries with new token',
      () async {
        final store = MemorySessionStore(initialSession: session());
        final requests = <http.Request>[];
        final api = CredifyApi(
          baseUrl: 'http://127.0.0.1:8000/api/v1/',
          sessionStore: store,
          client: MockClient((request) async {
            requests.add(request);
            if (request.url.path.endsWith('/me') && requests.length == 1) {
              return http.Response(
                jsonEncode({
                  'error': {
                    'code': 'unauthenticated',
                    'message': 'Authentication required.',
                    'request_id': 'request-1',
                  },
                }),
                401,
              );
            }
            if (request.url.path.endsWith('/auth/refresh')) {
              expect(jsonDecode(request.body), {
                'refresh_token': 'refresh-secret',
              });
              return http.Response(
                jsonEncode(sessionJson(access: 'new-access')),
                200,
              );
            }
            if (request.url.path.endsWith('/me')) {
              return http.Response(jsonEncode(userJson()), 200);
            }
            return http.Response('', 404);
          }),
        );

        final profile = await api.getMe();

        expect(profile.id, 'user-1');
        expect(requests, hasLength(3));
        expect(requests[0].headers['authorization'], 'Bearer access-secret');
        expect(requests[2].headers['authorization'], 'Bearer new-access');
        expect((await store.read())?.accessToken, 'new-access');
        api.close();
      },
    );

    test(
      'a delayed parallel 401 reuses a completed refresh instead of replaying it',
      () async {
        final store = MemorySessionStore(initialSession: session());
        final delayedWallet401 = Completer<http.Response>();
        final walletRequestStarted = Completer<void>();
        var refreshCalls = 0;
        final api = CredifyApi(
          baseUrl: 'http://127.0.0.1:8000',
          sessionStore: store,
          client: MockClient((request) async {
            if (request.url.path.endsWith('/accounts/me') &&
                request.headers['authorization'] == 'Bearer access-secret') {
              walletRequestStarted.complete();
              return delayedWallet401.future;
            }
            if (request.url.path.endsWith('/accounts/me')) {
              return http.Response(
                jsonEncode({
                  'purpose': 'primary_wallet',
                  'is_active': true,
                  'currency': 'NGN',
                  'balance': '12.50',
                }),
                200,
              );
            }
            if (request.url.path.endsWith('/me') &&
                request.headers['authorization'] == 'Bearer access-secret') {
              return http.Response(
                jsonEncode({
                  'error': {
                    'code': 'unauthenticated',
                    'message': 'Authentication required.',
                  },
                }),
                401,
              );
            }
            if (request.url.path.endsWith('/auth/refresh')) {
              refreshCalls += 1;
              return http.Response(
                jsonEncode(sessionJson(access: 'new-access')),
                200,
              );
            }
            if (request.url.path.endsWith('/me')) {
              return http.Response(jsonEncode(userJson()), 200);
            }
            return http.Response('', 404);
          }),
        );

        final walletFuture = api.getWallet();
        await walletRequestStarted.future;
        final profileFuture = api.getMe();
        await profileFuture;
        delayedWallet401.complete(
          http.Response(
            jsonEncode({
              'error': {'code': 'unauthenticated'},
            }),
            401,
          ),
        );

        final wallet = await walletFuture;
        expect(wallet.balance, '12.50');
        expect(refreshCalls, 1);
        api.close();
      },
    );

    test('parses wallet, beneficiary and transfer responses', () async {
      final store = MemorySessionStore()..write(session());
      final api = CredifyApi(
        baseUrl: 'http://localhost:8000/api/v1',
        sessionStore: store,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/accounts/me')) {
            return http.Response(
              jsonEncode({
                'purpose': 'primary_wallet',
                'is_active': true,
                'currency': 'NGN',
                'balance': '12.50',
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/beneficiaries')) {
            return http.Response(jsonEncode([beneficiaryJson()]), 200);
          }
          if (request.url.path.endsWith('/transfers') &&
              request.method == 'POST') {
            expect(request.headers['idempotency-key'], 'key-1');
            expect(jsonDecode(request.body), {
              'beneficiary_id': 'beneficiary-1',
              'amount': '10.00',
              'currency': 'NGN',
            });
            return http.Response(jsonEncode(transferJson()), 202);
          }
          if (request.url.path.endsWith('/transfers') &&
              request.method == 'GET') {
            expect(request.url.queryParameters['limit'], '2');
            expect(request.url.queryParameters['cursor'], 'next-page');
            return http.Response(
              jsonEncode({
                'items': [transferHistoryJson()],
                'next_cursor': null,
              }),
              200,
            );
          }
          return http.Response('', 404);
        }),
      );

      final wallet = await api.getWallet();
      final beneficiaries = await api.listBeneficiaries();
      final created = await api.createTransfer(
        beneficiaryId: 'beneficiary-1',
        amount: '10.00',
        idempotencyKey: 'key-1',
      );
      final history = await api.listTransfers(limit: 2, cursor: 'next-page');

      expect(wallet.balance, '12.50');
      expect(beneficiaries.single.recipientUserId, 'recipient-1');
      expect(created.state, 'CREATED');
      expect(history.items.single.id, 'transfer-1');
      expect(history.nextCursor, isNull);
      api.close();
    });

    test('does not expose raw server bodies in fallback errors', () async {
      final api = CredifyApi(
        baseUrl: 'http://localhost:8000',
        sessionStore: MemorySessionStore(initialSession: session()),
        client: MockClient(
          (_) async => http.Response('private upstream body', 502),
        ),
      );

      try {
        await api.getMe();
        fail('Expected ApiException');
      } on ApiException catch (error) {
        expect(error.code, 'request_failed');
        expect(error.toString(), isNot(contains('private')));
        expect(error.message, isNot(contains('private')));
      }
      api.close();
    });

    test('loads and saves owner celebration choices', () async {
      final requests = <http.Request>[];
      final api = CredifyApi(
        baseUrl: 'http://localhost:8000/api/v1',
        sessionStore: MemorySessionStore(initialSession: session()),
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'events': request.method == 'PUT'
                  ? (jsonDecode(request.body) as Map<String, dynamic>)['events']
                  : CelebrationPreferences.defaults,
              'onboarding_completed': request.method == 'PUT',
              'birthday_month': null,
              'birthday_day': null,
            }),
            200,
          );
        }),
      );

      final initial = await api.getCelebrations();
      final chosen = {...initial.events, 'christmas': true};
      final saved = await api.putCelebrations(chosen);

      expect(initial.onboardingCompleted, isFalse);
      expect(initial.events['eid_al_adha'], isFalse);
      expect(saved.onboardingCompleted, isTrue);
      expect(saved.events['christmas'], isTrue);
      expect(
        requests.map((r) => r.url.path),
        everyElement('/api/v1/me/celebrations'),
      );
      expect(
        requests.every(
          (r) => r.headers['authorization'] == 'Bearer access-secret',
        ),
        isTrue,
      );
      expect(jsonDecode(requests.last.body), {
        'events': chosen,
        'onboarding_completed': true,
      });
      api.close();
    });

    test('parses upcoming dates and leaves unconfirmed Eid undated', () async {
      final api = CredifyApi(
        baseUrl: 'http://localhost:8000/api/v1',
        sessionStore: MemorySessionStore(initialSession: session()),
        client: MockClient(
          (request) async => http.Response(
            jsonEncode([
              {
                'event': 'birthday',
                'date': '2027-03-08',
                'date_status': 'rule',
                'today': false,
              },
              {
                'event': 'eid_al_adha',
                'date': null,
                'date_status': 'pending_confirmation',
                'today': false,
              },
            ]),
            200,
          ),
        ),
      );
      final events = await api.getUpcomingCelebrations();
      expect(events.first.event, 'birthday');
      expect(events.first.date, DateTime(2027, 3, 8));
      expect(events.last.date, isNull);
      expect(events.last.dateStatus, 'pending_confirmation');
      api.close();
    });

    test('sends a manual birthday month and day only when edited', () async {
      late Map<String, dynamic> payload;
      final api = CredifyApi(
        baseUrl: 'http://localhost:8000/api/v1',
        sessionStore: MemorySessionStore(initialSession: session()),
        client: MockClient((request) async {
          payload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'events': payload['events'],
              'onboarding_completed': true,
              'birthday_month': payload['birthday_month'],
              'birthday_day': payload['birthday_day'],
              'birthday_source': 'manual',
            }),
            200,
          );
        }),
      );
      final saved = await api.putCelebrations(
        CelebrationPreferences.defaults,
        birthdayDateChanged: true,
        birthdayMonth: 2,
        birthdayDay: 29,
      );
      expect(payload['birthday_month'], 2);
      expect(payload['birthday_day'], 29);
      expect(saved.birthdaySource, 'manual');
      api.close();
    });

    test(
      'rejects a missing configured base URL and out-of-range page sizes',
      () async {
        expect(() => CredifyApi(baseUrl: ''), throwsArgumentError);
        final api = CredifyApi(
          baseUrl: 'http://localhost:8000',
          sessionStore: MemorySessionStore(),
          client: MockClient((_) async => http.Response('', 500)),
        );
        await expectLater(api.listTransfers(limit: 101), throwsArgumentError);
        api.close();
      },
    );

    test(
      'parses fintech sandbox endpoints: wallet provision, demo fund, lookup, bills, and events',
      () async {
        final store = MemorySessionStore(initialSession: session());
        final api = CredifyApi(
          baseUrl: 'http://localhost:8000/api/v1',
          sessionStore: store,
          client: MockClient((request) async {
            final path = request.url.path;
            if (path.endsWith('/accounts/me/provision')) {
              return http.Response(
                jsonEncode({
                  'purpose': 'primary_wallet',
                  'is_active': true,
                  'currency': 'NGN',
                  'balance': '0.00',
                  'account_number': '8100000011',
                }),
                201,
              );
            }
            if (path.endsWith('/accounts/me/demo-fund')) {
              return http.Response(
                jsonEncode({
                  'id': 'fund-1',
                  'reference': 'CRD-FND-1234',
                  'amount': '10000.00',
                  'currency': 'NGN',
                  'balance': '10000.00',
                  'account_number': '8100000011',
                  'created_at': '2026-12-25T12:00:00Z',
                }),
                201,
              );
            }
            if (path.endsWith('/accounts/lookup')) {
              return http.Response(
                jsonEncode({
                  'user_id': 'user-2',
                  'full_name': 'Jane Doe',
                  'account_number': '8100000012',
                }),
                200,
              );
            }
            if (path.endsWith('/bills/pay')) {
              return http.Response(
                jsonEncode({
                  'id': 'bill-1',
                  'category': 'electricity',
                  'provider_code': 'ikedc',
                  'provider_name': 'Ikeja Electric (IKEDC)',
                  'product_code': 'prepaid',
                  'product_name': 'Prepaid Meter',
                  'recipient_ref': '45012345678',
                  'recipient_name': 'ADEWALE OLAYINKA',
                  'amount': '2500.00',
                  'currency': 'NGN',
                  'status': 'SUCCEEDED',
                  'token_or_pin': '1111-2222-3333-4444-5555',
                  'serial_number': null,
                  'units': '36.5 kWh',
                  'reference': 'CRD-BIL-999',
                  'created_at': '2026-12-25T12:00:00Z',
                }),
                201,
              );
            }
            if (path.endsWith('/events/ev-1/purchase')) {
              return http.Response(
                jsonEncode([
                  {
                    'id': 'tkt-1',
                    'event_id': 'ev-1',
                    'event_title': 'Lagos Concert',
                    'event_venue': 'Landmark Centre',
                    'event_starts_at': '2027-01-10T18:00:00Z',
                    'tier_id': 'tier-1',
                    'tier_name': 'Exclusive',
                    'attendee_name': 'Test Person',
                    'ticket_code': 'CRDTKT-ABCD1234',
                    'amount': '25000.00',
                    'currency': 'NGN',
                    'status': 'VALID',
                    'created_at': '2026-12-25T12:00:00Z',
                    'checked_in_at': null,
                  },
                ]),
                201,
              );
            }
            return http.Response('', 404);
          }),
        );

        final wallet = await api.provisionWallet();
        final funded = await api.demoFundWallet(
          amount: '10000.00',
          idempotencyKey: 'k1',
        );
        final lookup = await api.lookupAccount('8100000012');
        final bill = await api.payBill(
          category: 'electricity',
          providerCode: 'ikedc',
          productCode: 'prepaid',
          recipientRef: '45012345678',
          amount: '2500.00',
          idempotencyKey: 'k2',
        );
        final tickets = await api.purchaseEventTickets(
          eventId: 'ev-1',
          tierId: 'tier-1',
          quantity: 1,
          attendeeName: 'Test Person',
          idempotencyKey: 'k3',
        );

        expect(wallet.accountNumber, '8100000011');
        expect(funded.balance, '10000.00');
        expect(lookup.fullName, 'Jane Doe');
        expect(bill.tokenOrPin, '1111-2222-3333-4444-5555');
        expect(tickets.single.tierName, 'Exclusive');
        expect(tickets.single.ticketCode, 'CRDTKT-ABCD1234');
        api.close();
      },
    );

    test(
      'persists custom server URL overrides, verifies health, and resets cleanly',
      () async {
        final store = MemorySessionStore();
        final requested = <Uri>[];
        final api = CredifyApi(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          sessionStore: store,
          client: MockClient((request) async {
            requested.add(request.url);
            if (request.url.path.endsWith('/health/ready')) {
              return http.Response('{"status":"ready"}', 200);
            }
            return http.Response('', 404);
          }),
        );

        expect(api.baseUrl, 'http://127.0.0.1:8000/api/v1');
        expect(api.isUsingCustomBaseUrl, isFalse);

        final healthy = await api.checkHealth(
          candidateBaseUrl: 'https://demo-credify.trycloudflare.com',
        );
        expect(healthy, isTrue);
        expect(
          requested.last.toString(),
          'https://demo-credify.trycloudflare.com/api/v1/health/ready',
        );

        final saved = await api.setCustomBaseUrl(
          'https://demo-credify.trycloudflare.com/',
        );
        expect(saved, 'https://demo-credify.trycloudflare.com/api/v1');
        expect(api.isUsingCustomBaseUrl, isTrue);
        expect(
          await store.readApiBaseUrl(),
          'https://demo-credify.trycloudflare.com/api/v1',
        );

        final reloaded = CredifyApi(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          sessionStore: store,
          client: MockClient((_) async => http.Response('', 200)),
        );
        await reloaded.loadSavedBaseUrl();
        expect(
          reloaded.baseUrl,
          'https://demo-credify.trycloudflare.com/api/v1',
        );
        expect(reloaded.isUsingCustomBaseUrl, isTrue);

        await reloaded.resetBaseUrl();
        expect(reloaded.baseUrl, 'http://127.0.0.1:8000/api/v1');
        expect(reloaded.isUsingCustomBaseUrl, isFalse);
        expect(await store.readApiBaseUrl(), isNull);

        api.close();
        reloaded.close();
      },
    );
  });
}

CredifySession session({String access = 'access-secret'}) => CredifySession(
  accessToken: access,
  refreshToken: 'refresh-secret',
  sessionId: 'session-1',
  expiresIn: 900,
  refreshExpiresIn: 604800,
  user: CredifyUser.fromJson(userJson()),
);

Map<String, dynamic> sessionJson({String access = 'access-secret'}) => {
  'access_token': access,
  'refresh_token': 'refresh-secret',
  'session_id': 'session-1',
  'token_type': 'bearer',
  'expires_in': 900,
  'refresh_expires_in': 604800,
  'user': userJson(),
};

Map<String, dynamic> userJson() => {
  'id': 'user-1',
  'full_name': 'Test Person',
  'contact': 'person@example.com',
  'contact_kind': 'email',
  'contact_verified': false,
  'tier': 0,
  'role': 'customer',
  'created_at': '2026-12-07T12:00:00Z',
};

Map<String, dynamic> beneficiaryJson() => {
  'id': 'beneficiary-1',
  'recipient_user_id': 'recipient-1',
  'created_at': '2026-12-07T12:00:00Z',
};

Map<String, dynamic> transferJson() => {
  'id': 'transfer-1',
  'beneficiary_id': 'beneficiary-1',
  'amount': '10.00',
  'currency': 'NGN',
  'state': 'CREATED',
  'execution_available': false,
  'reconciliation_available': false,
  'created_at': '2026-12-07T12:00:00Z',
};

Map<String, dynamic> transferHistoryJson() => {
  'id': 'transfer-1',
  'beneficiary_id': 'beneficiary-1',
  'amount': '10.00',
  'currency': 'NGN',
  'state': 'CREATED',
  'created_at': '2026-12-07T12:00:00Z',
  'completed_at': null,
};
