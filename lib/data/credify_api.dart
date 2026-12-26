import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'celebrations.dart';
import 'session_store.dart';

const _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000/api/v1',
);

/// Makes the per-intent key required by the backend. Keep it with the draft so
/// any retry after a timeout reuses the same key.
String newTransferIdempotencyKey() {
  final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
  });

  final String code;
  final String message;
  final int? statusCode;
  final String? requestId;

  @override
  String toString() => 'ApiException($code, status: $statusCode)';
}

class CredifyApi {
  CredifyApi({
    required String baseUrl,
    http.Client? client,
    SessionStore? sessionStore,
    this.timeout = const Duration(seconds: 25),
  }) : _defaultBaseUri = _normalizeBaseUri(baseUrl),
       _baseUri = _normalizeBaseUri(baseUrl),
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _sessionStore = sessionStore ?? SecureSessionStore();

  factory CredifyApi.fromEnvironment({
    http.Client? client,
    SessionStore? sessionStore,
    Duration timeout = const Duration(seconds: 25),
  }) => CredifyApi(
    baseUrl: _apiBaseUrl,
    client: client,
    sessionStore: sessionStore,
    timeout: timeout,
  );

  final Uri _defaultBaseUri;
  Uri _baseUri;
  bool _usingCustomBaseUrl = false;
  final http.Client _client;
  final bool _ownsClient;
  final SessionStore _sessionStore;
  final Duration timeout;
  Future<CredifySession>? _refreshInFlight;

  String get baseUrl => _baseUri.toString();

  String get defaultBaseUrl => _defaultBaseUri.toString();

  bool get isUsingCustomBaseUrl => _usingCustomBaseUrl;

  Future<void> loadSavedBaseUrl() async {
    try {
      final saved = await _sessionStore.readApiBaseUrl();
      if (saved == null || saved.trim().isEmpty) {
        _baseUri = _defaultBaseUri;
        _usingCustomBaseUrl = false;
        return;
      }
      _baseUri = _normalizeBaseUri(saved);
      _usingCustomBaseUrl = _baseUri.toString() != _defaultBaseUri.toString();
    } on ArgumentError {
      await _sessionStore.clearApiBaseUrl();
      _baseUri = _defaultBaseUri;
      _usingCustomBaseUrl = false;
    }
  }

  Future<String> setCustomBaseUrl(String rawUrl) async {
    final normalized = _normalizeBaseUri(rawUrl);
    final value = normalized.toString();
    await _sessionStore.writeApiBaseUrl(value);
    _baseUri = normalized;
    _usingCustomBaseUrl = value != _defaultBaseUri.toString();
    return value;
  }

  Future<void> resetBaseUrl() async {
    await _sessionStore.clearApiBaseUrl();
    _baseUri = _defaultBaseUri;
    _usingCustomBaseUrl = false;
  }

  Future<bool> checkHealth({String? candidateBaseUrl}) async {
    final targetBase = candidateBaseUrl == null
        ? _baseUri
        : _normalizeBaseUri(candidateBaseUrl);
    final uri = targetBase.replace(path: '${targetBase.path}/health/ready');
    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<CredifySession?> restoreSession() => _sessionStore.read();

  Future<bool> hasSeenOnboarding() => _sessionStore.hasSeenOnboarding();

  Future<void> markOnboardingSeen() => _sessionStore.markOnboardingSeen();

  Future<CredifySession?> get currentSession => _sessionStore.read();

  Future<String?> get accessToken async =>
      (await _sessionStore.read())?.accessToken;

  Future<CredifyUser> register({
    required String fullName,
    required String contact,
    required String password,
  }) async {
    final json = await _requestJson(
      'POST',
      '/auth/register',
      body: {'full_name': fullName, 'contact': contact, 'password': password},
    );
    return _parse(CredifyUser.fromJson, json);
  }

  Future<CredifySession> login({
    required String contact,
    required String password,
  }) async {
    final json = await _requestJson(
      'POST',
      '/auth/login',
      body: {'contact': contact, 'password': password},
    );
    final session = _parse(CredifySession.fromJson, json);
    await _sessionStore.write(session);
    return session;
  }

  Future<CredifySession> refreshSession() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;
    final refresh = _refreshStoredSession();
    _refreshInFlight = refresh;
    return refresh.whenComplete(() {
      if (identical(_refreshInFlight, refresh)) _refreshInFlight = null;
    });
  }

  Future<CredifySession> _refreshStoredSession() async {
    final current = await _sessionStore.read();
    if (current == null) throw _unauthenticated();
    try {
      final json = await _requestJson(
        'POST',
        '/auth/refresh',
        body: {'refresh_token': current.refreshToken},
      );
      final refreshed = _parse(CredifySession.fromJson, json);
      await _sessionStore.write(refreshed);
      return refreshed;
    } on ApiException catch (error) {
      if (error.statusCode == 401) await _sessionStore.clear();
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _requestProtected('POST', '/auth/logout');
    } finally {
      await _sessionStore.clear();
    }
  }

  Future<CredifyUser> getMe() async {
    final json = await _requestProtectedJson('GET', '/me');
    return _parse(CredifyUser.fromJson, json);
  }

  Future<CelebrationPreferences> getCelebrations() async {
    final json = await _requestProtectedJson('GET', '/me/celebrations');
    return CelebrationPreferences.fromJson(json);
  }

  Future<CelebrationPreferences> putCelebrations(
    Map<String, bool> events, {
    bool birthdayDateChanged = false,
    int? birthdayMonth,
    int? birthdayDay,
  }) async {
    final json = await _requestProtectedJson(
      'PUT',
      '/me/celebrations',
      body: {
        'events': events,
        'onboarding_completed': true,
        if (birthdayDateChanged) 'birthday_month': birthdayMonth,
        if (birthdayDateChanged) 'birthday_day': birthdayDay,
      },
    );
    return CelebrationPreferences.fromJson(json);
  }

  Future<List<UpcomingCelebration>> getUpcomingCelebrations() async {
    final response = await _requestProtected(
      'GET',
      '/me/celebrations/upcoming',
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return UpcomingCelebration.fromJson(item);
        })
        .toList(growable: false);
  }

  Future<KycSubmissionRecord> submitKyc({
    required String kind,
    required String identifier,
    required String legalName,
    required String dateOfBirthIso,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/kyc/submissions',
      body: {
        'kind': kind,
        'identifier': identifier,
        'legal_name': legalName,
        'date_of_birth': dateOfBirthIso,
        'consent': true,
        'demo_data_only': true,
        'consent_version': 'demo-self-declared-v1',
      },
    );
    return _parse(KycSubmissionRecord.fromJson, json);
  }

  Future<List<KycSubmissionRecord>> listKycSubmissions({int limit = 20}) async {
    _checkLimit(limit);
    final response = await _requestProtected(
      'GET',
      '/kyc/submissions',
      query: {'limit': '$limit'},
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(KycSubmissionRecord.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<WalletAccount> getWallet() async {
    final json = await _requestProtectedJson('GET', '/accounts/me');
    return _parse(WalletAccount.fromJson, json);
  }

  Future<WalletAccount> provisionWallet() async {
    final json = await _requestProtectedJson('POST', '/accounts/me/provision');
    return _parse(WalletAccount.fromJson, json);
  }

  Future<DemoFundReceipt> demoFundWallet({
    required String amount,
    required String idempotencyKey,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/accounts/me/demo-fund',
      headers: {'Idempotency-Key': idempotencyKey},
      body: {'amount': amount, 'currency': 'NGN'},
    );
    return _parse(DemoFundReceipt.fromJson, json);
  }

  Future<AccountLookupResult> lookupAccount(String query) async {
    final json = await _requestProtectedJson(
      'GET',
      '/accounts/lookup',
      query: {'query': query},
    );
    return _parse(AccountLookupResult.fromJson, json);
  }

  Future<List<SavedBeneficiaryDirectoryItem>> listBeneficiariesDirectory({
    int limit = 50,
  }) async {
    _checkLimit(limit);
    final response = await _requestProtected(
      'GET',
      '/accounts/beneficiaries',
      query: {'limit': '$limit'},
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(SavedBeneficiaryDirectoryItem.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<List<ActivityRecord>> listActivity({int limit = 50}) async {
    _checkLimit(limit);
    final json = await _requestProtectedJson(
      'GET',
      '/activity',
      query: {'limit': '$limit'},
    );
    final raw = json['items'];
    if (raw is! List) throw _invalidResponse();
    return raw
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(ActivityRecord.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<List<BeneficiaryRecord>> listBeneficiaries({int limit = 50}) async {
    _checkLimit(limit);
    final response = await _requestProtected(
      'GET',
      '/beneficiaries',
      query: {'limit': '$limit'},
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(BeneficiaryRecord.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<BeneficiaryRecord> addBeneficiary(String recipientUserId) async {
    final json = await _requestProtectedJson(
      'POST',
      '/beneficiaries',
      body: {'recipient_user_id': recipientUserId},
    );
    return _parse(BeneficiaryRecord.fromJson, json);
  }

  Future<void> deleteBeneficiary(String beneficiaryId) async {
    await _requestProtected('DELETE', '/beneficiaries/$beneficiaryId');
  }

  Future<TransferRecord> createTransfer({
    required String beneficiaryId,
    required String amount,
    required String idempotencyKey,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/transfers',
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'beneficiary_id': beneficiaryId,
        'amount': amount,
        'currency': 'NGN',
      },
    );
    return _parse(TransferRecord.fromJson, json);
  }

  Future<TransferRecord> executeTransfer({
    required String workflowId,
    required String password,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/transfers/$workflowId/execute',
      body: {'password': password},
    );
    return _parse(TransferRecord.fromJson, json);
  }

  Future<TransferHistoryPage> listTransfers({
    int limit = 50,
    String? cursor,
  }) async {
    _checkLimit(limit);
    final query = <String, String>{'limit': '$limit'};
    if (cursor != null) query['cursor'] = cursor;
    final json = await _requestProtectedJson('GET', '/transfers', query: query);
    return _parse(TransferHistoryPage.fromJson, json);
  }

  Future<TransferRecord> getTransfer(String workflowId) async {
    final json = await _requestProtectedJson('GET', '/transfers/$workflowId');
    return _parse(TransferRecord.fromJson, json);
  }

  Future<BillCatalog> getBillCatalog() async {
    final json = await _requestJson('GET', '/bills/catalog');
    return _parse(BillCatalog.fromJson, json);
  }

  Future<BillVerifyResult> verifyBill({
    required String category,
    required String providerCode,
    required String productCode,
    required String recipientRef,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/bills/verify',
      body: {
        'category': category,
        'provider_code': providerCode,
        'product_code': productCode,
        'recipient_ref': recipientRef,
      },
    );
    return _parse(BillVerifyResult.fromJson, json);
  }

  Future<BillPaymentReceipt> payBill({
    required String category,
    required String providerCode,
    required String productCode,
    required String recipientRef,
    required String idempotencyKey,
    String? recipientName,
    String? amount,
    int quantity = 1,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/bills/pay',
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'category': category,
        'provider_code': providerCode,
        'product_code': productCode,
        'recipient_ref': recipientRef,
        if (recipientName != null && recipientName.isNotEmpty)
          'recipient_name': recipientName,
        if (amount != null && amount.isNotEmpty) 'amount': amount,
        'quantity': quantity,
      },
    );
    return _parse(BillPaymentReceipt.fromJson, json);
  }

  Future<List<BillPaymentReceipt>> listBillPayments({int limit = 50}) async {
    _checkLimit(limit);
    final response = await _requestProtected(
      'GET',
      '/bills/payments',
      query: {'limit': '$limit'},
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(BillPaymentReceipt.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<List<EventRecord>> listEvents({
    String? query,
    bool mine = false,
    int limit = 50,
  }) async {
    _checkLimit(limit);
    final params = <String, String>{
      'limit': '$limit',
      if (mine) 'mine': 'true',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final response = await _requestProtected('GET', '/events', query: params);
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(EventRecord.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<EventRecord> createEvent({
    required String title,
    required String description,
    required String venue,
    required String category,
    required DateTime startsAt,
    required int expectedAttendance,
    required String expiryOption,
    required List<Map<String, dynamic>> tiers,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/events',
      body: {
        'title': title,
        'description': description,
        'venue': venue,
        'category': category,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'expected_attendance': expectedAttendance,
        'expiry_option': expiryOption,
        'tiers': tiers,
      },
    );
    return _parse(EventRecord.fromJson, json);
  }

  Future<EventWithdrawalReceipt> withdrawEventFunds({
    required String eventId,
    required String idempotencyKey,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/events/$eventId/withdraw',
      headers: {'Idempotency-Key': idempotencyKey},
    );
    return _parse(EventWithdrawalReceipt.fromJson, json);
  }

  Future<EventRecord> getEvent(String eventId) async {
    final json = await _requestProtectedJson('GET', '/events/$eventId');
    return _parse(EventRecord.fromJson, json);
  }

  Future<List<EventTicketRecord>> purchaseEventTickets({
    required String eventId,
    required String tierId,
    required int quantity,
    required String attendeeName,
    required String idempotencyKey,
  }) async {
    final response = await _requestProtected(
      'POST',
      '/events/$eventId/purchase',
      headers: {'Idempotency-Key': idempotencyKey},
      body: {
        'tier_id': tierId,
        'quantity': quantity,
        'attendee_name': attendeeName,
      },
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(EventTicketRecord.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<List<EventTicketRecord>> listMyTickets({int limit = 50}) async {
    _checkLimit(limit);
    final response = await _requestProtected(
      'GET',
      '/events/tickets/me',
      query: {'limit': '$limit'},
    );
    final json = _decodeJson(response);
    if (json is! List) throw _invalidResponse();
    return json
        .map((item) {
          if (item is! Map<String, dynamic>) throw _invalidResponse();
          return _parse(EventTicketRecord.fromJson, item);
        })
        .toList(growable: false);
  }

  Future<EventTicketRecord> checkInTicket({
    required String eventId,
    required String ticketCode,
  }) async {
    final json = await _requestProtectedJson(
      'POST',
      '/events/$eventId/check-in',
      body: {'ticket_code': ticketCode},
    );
    return _parse(EventTicketRecord.fromJson, json);
  }

  Future<LivenessResult> createLivenessAttempt() async {
    final json = await _requestProtectedJson('POST', '/liveness/attempts');
    return _parse(LivenessResult.fromJson, json);
  }

  Future<LivenessResult> submitLivenessCapture(
    String attemptId,
    List<int> jpeg,
  ) async {
    final response = await _requestProtected(
      'POST',
      '/liveness/attempts/$attemptId/capture',
      headers: {'Content-Type': 'image/jpeg'},
      bytes: jpeg,
    );
    return _parse(LivenessResult.fromJson, _decodeObject(response));
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  Future<Map<String, dynamic>> _requestProtectedJson(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    Object? body,
  }) async => _decodeObject(
    await _requestProtected(
      method,
      path,
      query: query,
      headers: headers,
      body: body,
    ),
  );

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    Object? body,
  }) async => _decodeObject(
    await _request(method, path, query: query, headers: headers, body: body),
  );

  Future<http.Response> _requestProtected(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    Object? body,
    List<int>? bytes,
  }) async {
    final current = await _sessionStore.read();
    if (current == null) throw _unauthenticated();
    final tokenUsed = current.accessToken;
    final first = await _request(
      method,
      path,
      query: query,
      headers: {...?headers, 'Authorization': 'Bearer ${current.accessToken}'},
      body: body,
      bytes: bytes,
    );
    if (first.statusCode != 401) return first;

    final latest = await _sessionStore.read();
    if (latest == null) throw _unauthenticated();
    final refreshed = latest.accessToken == tokenUsed
        ? await refreshSession()
        : latest;
    final retried = await _request(
      method,
      path,
      query: query,
      headers: {
        ...?headers,
        'Authorization': 'Bearer ${refreshed.accessToken}',
      },
      body: body,
      bytes: bytes,
    );
    if (retried.statusCode == 401) {
      await _sessionStore.clear();
    }
    return retried;
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    Object? body,
    List<int>? bytes,
  }) async {
    final uri = _uri(path, query);
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      ...?headers,
    };
    try {
      final request = http.Request(method, uri)..headers.addAll(requestHeaders);
      if (body != null) request.body = jsonEncode(body);
      if (bytes != null) request.bodyBytes = bytes;
      final streamed = await _client.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        code: 'network_timeout',
        message: 'The request took too long. Try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        code: 'network_unavailable',
        message: 'Could not reach Credify. Check your connection.',
      );
    }
  }

  Uri _uri(String path, Map<String, String>? query) {
    final uri = _baseUri.replace(path: '${_baseUri.path}$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final value = _decodeJson(response);
    if (value is! Map<String, dynamic>) throw _invalidResponse();
    return value;
  }

  dynamic _decodeJson(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw _invalidResponse(response.statusCode);
    }
  }

  ApiException _apiError(http.Response response) {
    String code = 'request_failed';
    String message = 'The request could not be completed.';
    String? requestId;
    try {
      final json = jsonDecode(response.body);
      final error = json is Map<String, dynamic> ? json['error'] : null;
      if (error is Map<String, dynamic>) {
        final parsedCode = error['code'];
        final parsedMessage = error['message'];
        final parsedRequestId = error['request_id'];
        if (parsedCode is String) code = parsedCode;
        if (parsedMessage is String) message = parsedMessage;
        if (parsedRequestId is String) requestId = parsedRequestId;
      }
    } on FormatException {
      // Return only a static error when the response is not the API error shape.
    }
    return ApiException(
      statusCode: response.statusCode,
      code: code,
      message: message,
      requestId: requestId,
    );
  }

  T _parse<T>(
    T Function(Map<String, dynamic>) parser,
    Map<String, dynamic> json,
  ) {
    try {
      return parser(json);
    } on FormatException {
      throw _invalidResponse();
    } on TypeError {
      throw _invalidResponse();
    }
  }

  void _checkLimit(int limit) {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 100.');
    }
  }

  ApiException _invalidResponse([int? statusCode]) => ApiException(
    code: 'invalid_response',
    message: 'Credify returned a response that could not be read.',
    statusCode: statusCode,
  );

  ApiException _unauthenticated() => const ApiException(
    code: 'unauthenticated',
    message: 'Sign in again to continue.',
    statusCode: 401,
  );
}

class LivenessResult {
  const LivenessResult({required this.id, required this.status, this.reason});
  final String id;
  final String status;
  final String? reason;

  factory LivenessResult.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final status = json['status'];
    final reason = json['reason'];
    if (id is! String ||
        status is! String ||
        (reason != null && reason is! String)) {
      throw const FormatException('Invalid liveness result');
    }
    return LivenessResult(id: id, status: status, reason: reason as String?);
  }
}

Uri _normalizeBaseUri(String baseUrl) {
  final trimmed = baseUrl.trim();
  if (trimmed.isEmpty) {
    throw ArgumentError.value(
      baseUrl,
      'baseUrl',
      'Set API_BASE_URL with --dart-define.',
    );
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      !{'http', 'https'}.contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw ArgumentError.value(baseUrl, 'baseUrl', 'Use an HTTP(S) API URL.');
  }
  var path = uri.path.replaceFirst(RegExp(r'/+$'), '');
  if (!path.endsWith('/api/v1')) path = '$path/api/v1';
  return uri.replace(path: path, query: null, fragment: null);
}
