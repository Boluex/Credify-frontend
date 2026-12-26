import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges native Android & iOS shake detection and credify://pay deep links safely.
class DeviceBridge {
  static const _shakeEvents = EventChannel('app.credify.credify/shake');
  static const _deepLinkMethod = MethodChannel('app.credify.credify/deeplink');
  static const _deepLinkEvents = EventChannel(
    'app.credify.credify/deeplink_events',
  );

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Stream<void> shakeStream() {
    if (!_supported) {
      return const Stream<void>.empty();
    }
    return _shakeEvents
        .receiveBroadcastStream()
        .map((_) {})
        .handleError((_) {});
  }

  static Future<String?> getInitialDeepLink() async {
    if (!_supported) {
      return null;
    }
    try {
      return await _deepLinkMethod.invokeMethod<String>('getInitialLink');
    } catch (_) {
      return null;
    }
  }

  static Stream<String> deepLinkStream() {
    if (!_supported) {
      return const Stream<String>.empty();
    }
    return _deepLinkEvents
        .receiveBroadcastStream()
        .where((event) => event is String)
        .cast<String>()
        .handleError((_) {});
  }

  /// Extracts a 10-digit Credify account number from deep links or QR payloads.
  static String? parseCredifyAccountFromPayload(String raw) {
    final trimmed = raw.trim();
    if (RegExp(r'^\d{10}$').hasMatch(trimmed)) return trimmed;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'credify') {
      final acct = uri.queryParameters['account'];
      if (acct != null && RegExp(r'^\d{10}$').hasMatch(acct)) return acct;
      final segments = uri.pathSegments;
      if (segments.isNotEmpty && RegExp(r'^\d{10}$').hasMatch(segments.last)) {
        return segments.last;
      }
    }
    final match = RegExp(r'credify:account:(\d{10})').firstMatch(trimmed);
    return match?.group(1);
  }
}
