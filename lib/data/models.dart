class CredifyUser {
  const CredifyUser({
    required this.id,
    required this.fullName,
    required this.contact,
    required this.contactKind,
    required this.contactVerified,
    required this.tier,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String contact;
  final String contactKind;
  final bool contactVerified;
  final int tier;
  final String role;
  final DateTime createdAt;

  factory CredifyUser.fromJson(Map<String, dynamic> json) => CredifyUser(
    id: _requiredString(json, 'id'),
    fullName: _requiredString(json, 'full_name'),
    contact: _requiredString(json, 'contact'),
    contactKind: _requiredString(json, 'contact_kind'),
    contactVerified: _requiredBool(json, 'contact_verified'),
    tier: _requiredInt(json, 'tier'),
    role: _requiredString(json, 'role'),
    createdAt: _requiredDateTime(json, 'created_at'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'contact': contact,
    'contact_kind': contactKind,
    'contact_verified': contactVerified,
    'tier': tier,
    'role': role,
    'created_at': createdAt.toIso8601String(),
  };
}

class CredifySession {
  const CredifySession({
    required this.accessToken,
    required this.refreshToken,
    required this.sessionId,
    required this.expiresIn,
    required this.refreshExpiresIn,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final String sessionId;
  final int expiresIn;
  final int refreshExpiresIn;
  final CredifyUser user;

  factory CredifySession.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException('Invalid session response.');
    }
    return CredifySession(
      accessToken: _requiredString(json, 'access_token'),
      refreshToken: _requiredString(json, 'refresh_token'),
      sessionId: _requiredString(json, 'session_id'),
      expiresIn: _requiredInt(json, 'expires_in'),
      refreshExpiresIn: _requiredInt(json, 'refresh_expires_in'),
      user: CredifyUser.fromJson(user),
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'session_id': sessionId,
    'expires_in': expiresIn,
    'refresh_expires_in': refreshExpiresIn,
    'user': user.toJson(),
  };
}

class WalletAccount {
  const WalletAccount({
    required this.purpose,
    required this.isActive,
    required this.currency,
    required this.balance,
  });

  final String purpose;
  final bool isActive;
  final String currency;
  final String balance;

  factory WalletAccount.fromJson(Map<String, dynamic> json) => WalletAccount(
    purpose: _requiredString(json, 'purpose'),
    isActive: _requiredBool(json, 'is_active'),
    currency: _requiredString(json, 'currency'),
    balance: _requiredString(json, 'balance'),
  );
}

class BeneficiaryRecord {
  const BeneficiaryRecord({
    required this.id,
    required this.recipientUserId,
    required this.createdAt,
  });

  final String id;
  final String recipientUserId;
  final DateTime createdAt;

  factory BeneficiaryRecord.fromJson(Map<String, dynamic> json) =>
      BeneficiaryRecord(
        id: _requiredString(json, 'id'),
        recipientUserId: _requiredString(json, 'recipient_user_id'),
        createdAt: _requiredDateTime(json, 'created_at'),
      );
}

class TransferRecord {
  const TransferRecord({
    required this.id,
    required this.beneficiaryId,
    required this.amount,
    required this.currency,
    required this.state,
    required this.createdAt,
    required this.completedAt,
    this.executionAvailable = false,
    this.reconciliationAvailable = false,
  });

  final String id;
  final String? beneficiaryId;
  final String amount;
  final String currency;
  final String state;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool executionAvailable;
  final bool reconciliationAvailable;

  factory TransferRecord.fromJson(Map<String, dynamic> json) => TransferRecord(
    id: _requiredString(json, 'id'),
    beneficiaryId: _nullableString(json, 'beneficiary_id'),
    amount: _requiredString(json, 'amount'),
    currency: _requiredString(json, 'currency'),
    state: _requiredString(json, 'state'),
    createdAt: _requiredDateTime(json, 'created_at'),
    completedAt: _nullableDateTime(json, 'completed_at'),
    executionAvailable: _optionalBool(json, 'execution_available'),
    reconciliationAvailable: _optionalBool(json, 'reconciliation_available'),
  );
}

class TransferHistoryPage {
  const TransferHistoryPage({required this.items, required this.nextCursor});

  final List<TransferRecord> items;
  final String? nextCursor;

  factory TransferHistoryPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Invalid transfer history response.');
    }
    return TransferHistoryPage(
      items: rawItems
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid transfer history item.');
            }
            return TransferRecord.fromJson(item);
          })
          .toList(growable: false),
      nextCursor: _nullableString(json, 'next_cursor'),
    );
  }
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) throw FormatException('Invalid $key field.');
  return value;
}

String? _nullableString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Invalid $key field.');
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Invalid $key field.');
  return value;
}

bool _requiredBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! bool) throw FormatException('Invalid $key field.');
  return value;
}

bool _optionalBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return false;
  if (value is bool) return value;
  throw FormatException('Invalid $key field.');
}

DateTime _requiredDateTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String) throw FormatException('Invalid $key field.');
  return DateTime.parse(value);
}

DateTime? _nullableDateTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) throw FormatException('Invalid $key field.');
  return DateTime.parse(value);
}
