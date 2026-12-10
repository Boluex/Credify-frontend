import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models.dart';

abstract interface class SessionStore {
  Future<CredifySession?> read();
  Future<void> write(CredifySession session);
  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'credify.auth.session.v1';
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
}

class MemorySessionStore implements SessionStore {
  MemorySessionStore({CredifySession? initialSession})
    : _session = initialSession;

  CredifySession? _session;

  @override
  Future<CredifySession?> read() async => _session;

  @override
  Future<void> write(CredifySession session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}
