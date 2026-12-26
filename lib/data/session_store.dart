import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models.dart';

abstract interface class SessionStore {
  Future<CredifySession?> read();
  Future<void> write(CredifySession session);
  Future<void> clear();
  Future<bool> hasSeenOnboarding();
  Future<void> markOnboardingSeen();
  Future<String?> readApiBaseUrl();
  Future<void> writeApiBaseUrl(String baseUrl);
  Future<void> clearApiBaseUrl();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'credify.auth.session.v1';
  static const _onboardingKey = 'credify.onboarding.seen.v1';
  static const _apiBaseUrlKey = 'credify.api.base_url.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<CredifySession?> read() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid stored session.');
      }
      return CredifySession.fromJson(decoded);
    } on FormatException {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(CredifySession session) =>
      _storage.write(key: _key, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: _key);

  @override
  Future<bool> hasSeenOnboarding() async {
    final value = await _storage.read(key: _onboardingKey);
    return value == 'true';
  }

  @override
  Future<void> markOnboardingSeen() =>
      _storage.write(key: _onboardingKey, value: 'true');

  @override
  Future<String?> readApiBaseUrl() => _storage.read(key: _apiBaseUrlKey);

  @override
  Future<void> writeApiBaseUrl(String baseUrl) =>
      _storage.write(key: _apiBaseUrlKey, value: baseUrl);

  @override
  Future<void> clearApiBaseUrl() => _storage.delete(key: _apiBaseUrlKey);
}

class MemorySessionStore implements SessionStore {
  MemorySessionStore({
    CredifySession? initialSession,
    bool onboardingSeen = false,
    String? apiBaseUrl,
  }) : _session = initialSession,
       _onboardingSeen = onboardingSeen,
       _apiBaseUrl = apiBaseUrl;

  CredifySession? _session;
  bool _onboardingSeen;
  String? _apiBaseUrl;

  @override
  Future<CredifySession?> read() async => _session;

  @override
  Future<void> write(CredifySession session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;

  @override
  Future<bool> hasSeenOnboarding() async => _onboardingSeen;

  @override
  Future<void> markOnboardingSeen() async => _onboardingSeen = true;

  @override
  Future<String?> readApiBaseUrl() async => _apiBaseUrl;

  @override
  Future<void> writeApiBaseUrl(String baseUrl) async => _apiBaseUrl = baseUrl;

  @override
  Future<void> clearApiBaseUrl() async => _apiBaseUrl = null;
}
