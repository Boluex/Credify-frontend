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
    this.accountNumber,
  });

  final String purpose;
  final bool isActive;
  final String currency;
  final String balance;
  final String? accountNumber;

  factory WalletAccount.fromJson(Map<String, dynamic> json) => WalletAccount(
    purpose: _requiredString(json, 'purpose'),
    isActive: _requiredBool(json, 'is_active'),
    currency: _requiredString(json, 'currency'),
    balance: _requiredString(json, 'balance'),
    accountNumber: _nullableString(json, 'account_number'),
  );
}

class KycSubmissionRecord {
  const KycSubmissionRecord({
    required this.id,
    required this.kind,
    required this.status,
    required this.revision,
    required this.maskedIdentifier,
    required this.reasonCode,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String kind;
  final String status;
  final int revision;
  final String? maskedIdentifier;
  final String? reasonCode;
  final DateTime createdAt;
  final DateTime expiresAt;

  bool get isApproved => status == 'APPROVED_BY_ADMIN_FOR_DEMO';

  factory KycSubmissionRecord.fromJson(Map<String, dynamic> json) =>
      KycSubmissionRecord(
        id: _requiredString(json, 'id'),
        kind: _requiredString(json, 'kind'),
        status: _requiredString(json, 'status'),
        revision: _requiredInt(json, 'revision'),
        maskedIdentifier: _nullableString(json, 'masked_identifier'),
        reasonCode: _nullableString(json, 'reason_code'),
        createdAt: _requiredDateTime(json, 'created_at'),
        expiresAt: _requiredDateTime(json, 'expires_at'),
      );
}

class DemoFundReceipt {
  const DemoFundReceipt({
    required this.id,
    required this.reference,
    required this.amount,
    required this.currency,
    required this.balance,
    required this.accountNumber,
    required this.createdAt,
  });

  final String id;
  final String reference;
  final String amount;
  final String currency;
  final String balance;
  final String? accountNumber;
  final DateTime createdAt;

  factory DemoFundReceipt.fromJson(Map<String, dynamic> json) =>
      DemoFundReceipt(
        id: _requiredString(json, 'id'),
        reference: _requiredString(json, 'reference'),
        amount: _requiredString(json, 'amount'),
        currency: _requiredString(json, 'currency'),
        balance: _requiredString(json, 'balance'),
        accountNumber: _nullableString(json, 'account_number'),
        createdAt: _requiredDateTime(json, 'created_at'),
      );
}

class AccountLookupResult {
  const AccountLookupResult({
    required this.userId,
    required this.fullName,
    required this.accountNumber,
  });

  final String userId;
  final String fullName;
  final String accountNumber;

  factory AccountLookupResult.fromJson(Map<String, dynamic> json) =>
      AccountLookupResult(
        userId: _requiredString(json, 'user_id'),
        fullName: _requiredString(json, 'full_name'),
        accountNumber: _requiredString(json, 'account_number'),
      );
}

class ActivityRecord {
  const ActivityRecord({
    required this.id,
    required this.kind,
    required this.direction,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.currency,
    required this.status,
    required this.reference,
    required this.createdAt,
    required this.metadata,
  });

  final String id;
  final String kind;
  final String direction;
  final String title;
  final String subtitle;
  final String amount;
  final String currency;
  final String status;
  final String? reference;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  bool get isIncoming => direction == 'incoming';

  factory ActivityRecord.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['metadata'];
    return ActivityRecord(
      id: _requiredString(json, 'id'),
      kind: _requiredString(json, 'kind'),
      direction: _requiredString(json, 'direction'),
      title: _requiredString(json, 'title'),
      subtitle: _requiredString(json, 'subtitle'),
      amount: _requiredString(json, 'amount'),
      currency: _requiredString(json, 'currency'),
      status: _requiredString(json, 'status'),
      reference: _nullableString(json, 'reference'),
      createdAt: _requiredDateTime(json, 'created_at'),
      metadata: rawMeta is Map<String, dynamic>
          ? Map<String, dynamic>.unmodifiable(rawMeta)
          : const {},
    );
  }
}

class BillProductItem {
  const BillProductItem({
    required this.code,
    required this.name,
    required this.price,
    required this.subtitle,
  });

  final String code;
  final String name;
  final String? price;
  final String subtitle;

  factory BillProductItem.fromJson(Map<String, dynamic> json) =>
      BillProductItem(
        code: _requiredString(json, 'code'),
        name: _requiredString(json, 'name'),
        price: _nullableString(json, 'price'),
        subtitle: _requiredString(json, 'subtitle'),
      );
}

class BillProviderItem {
  const BillProviderItem({
    required this.code,
    required this.name,
    required this.category,
    required this.products,
  });

  final String code;
  final String name;
  final String category;
  final List<BillProductItem> products;

  factory BillProviderItem.fromJson(Map<String, dynamic> json) {
    final rawProducts = json['products'];
    if (rawProducts is! List) {
      throw const FormatException('Invalid bill products list.');
    }
    return BillProviderItem(
      code: _requiredString(json, 'code'),
      name: _requiredString(json, 'name'),
      category: _requiredString(json, 'category'),
      products: rawProducts
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid bill product item.');
            }
            return BillProductItem.fromJson(item);
          })
          .toList(growable: false),
    );
  }
}

class BillCatalog {
  const BillCatalog({
    required this.electricity,
    required this.education,
    required this.airtime,
    required this.data,
  });

  final List<BillProviderItem> electricity;
  final List<BillProviderItem> education;
  final List<BillProviderItem> airtime;
  final List<BillProviderItem> data;

  factory BillCatalog.fromJson(Map<String, dynamic> json) => BillCatalog(
    electricity: _parseProviderList(json['electricity']),
    education: _parseProviderList(json['education']),
    airtime: _parseProviderList(json['airtime']),
    data: _parseProviderList(json['data']),
  );

  static List<BillProviderItem> _parseProviderList(Object? raw) {
    if (raw is! List) throw const FormatException('Invalid bill providers.');
    return raw
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid bill provider item.');
          }
          return BillProviderItem.fromJson(item);
        })
        .toList(growable: false);
  }
}

class BillVerifyResult {
  const BillVerifyResult({
    required this.valid,
    required this.customerName,
    required this.addressOrDetail,
    required this.providerName,
    required this.productName,
    required this.minAmount,
  });

  final bool valid;
  final String customerName;
  final String addressOrDetail;
  final String providerName;
  final String productName;
  final String minAmount;

  factory BillVerifyResult.fromJson(Map<String, dynamic> json) =>
      BillVerifyResult(
        valid: _requiredBool(json, 'valid'),
        customerName: _requiredString(json, 'customer_name'),
        addressOrDetail: _requiredString(json, 'address_or_detail'),
        providerName: _requiredString(json, 'provider_name'),
        productName: _requiredString(json, 'product_name'),
        minAmount: _requiredString(json, 'min_amount'),
      );
}

class BillPaymentReceipt {
  const BillPaymentReceipt({
    required this.id,
    required this.category,
    required this.providerCode,
    required this.providerName,
    required this.productCode,
    required this.productName,
    required this.recipientRef,
    required this.recipientName,
    required this.amount,
    required this.currency,
    required this.status,
    required this.tokenOrPin,
    required this.serialNumber,
    required this.units,
    required this.reference,
    required this.createdAt,
  });

  final String id;
  final String category;
  final String providerCode;
  final String providerName;
  final String productCode;
  final String productName;
  final String recipientRef;
  final String? recipientName;
  final String amount;
  final String currency;
  final String status;
  final String? tokenOrPin;
  final String? serialNumber;
  final String? units;
  final String reference;
  final DateTime createdAt;

  factory BillPaymentReceipt.fromJson(Map<String, dynamic> json) =>
      BillPaymentReceipt(
        id: _requiredString(json, 'id'),
        category: _requiredString(json, 'category'),
        providerCode: _requiredString(json, 'provider_code'),
        providerName: _requiredString(json, 'provider_name'),
        productCode: _requiredString(json, 'product_code'),
        productName: _requiredString(json, 'product_name'),
        recipientRef: _requiredString(json, 'recipient_ref'),
        recipientName: _nullableString(json, 'recipient_name'),
        amount: _requiredString(json, 'amount'),
        currency: _requiredString(json, 'currency'),
        status: _requiredString(json, 'status'),
        tokenOrPin: _nullableString(json, 'token_or_pin'),
        serialNumber: _nullableString(json, 'serial_number'),
        units: _nullableString(json, 'units'),
        reference: _requiredString(json, 'reference'),
        createdAt: _requiredDateTime(json, 'created_at'),
      );
}

class EventTierRecord {
  const EventTierRecord({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.currency,
    required this.quantityTotal,
    required this.quantitySold,
    required this.quantityRemaining,
    required this.shareUrl,
  });

  final String id;
  final String name;
  final String description;
  final String price;
  final String currency;
  final int quantityTotal;
  final int quantitySold;
  final int quantityRemaining;
  final String shareUrl;

  factory EventTierRecord.fromJson(Map<String, dynamic> json) =>
      EventTierRecord(
        id: _requiredString(json, 'id'),
        name: _requiredString(json, 'name'),
        description: _requiredString(json, 'description'),
        price: _requiredString(json, 'price'),
        currency: _requiredString(json, 'currency'),
        quantityTotal: _requiredInt(json, 'quantity_total'),
        quantitySold: _requiredInt(json, 'quantity_sold'),
        quantityRemaining: _requiredInt(json, 'quantity_remaining'),
        shareUrl: _nullableString(json, 'share_url') ?? '',
      );
}

class EventRecord {
  const EventRecord({
    required this.id,
    required this.code,
    required this.organizerUserId,
    required this.organizerName,
    required this.title,
    required this.description,
    required this.venue,
    required this.category,
    required this.startsAt,
    required this.expectedAttendance,
    required this.expiryOption,
    required this.expiresAt,
    required this.isExpired,
    required this.status,
    required this.shareUrl,
    required this.totalCapacity,
    required this.totalSold,
    required this.totalRevenue,
    required this.subwalletAccountNumber,
    required this.subwalletBalance,
    required this.totalWithdrawn,
    required this.isOrganizer,
    required this.tiers,
    required this.createdAt,
  });

  final String id;
  final String code;
  final String organizerUserId;
  final String organizerName;
  final String title;
  final String description;
  final String venue;
  final String category;
  final DateTime startsAt;
  final int expectedAttendance;
  final String expiryOption;
  final DateTime expiresAt;
  final bool isExpired;
  final String status;
  final String shareUrl;
  final int totalCapacity;
  final int totalSold;
  final String? totalRevenue;
  final String? subwalletAccountNumber;
  final String? subwalletBalance;
  final String? totalWithdrawn;
  final bool isOrganizer;
  final List<EventTierRecord> tiers;
  final DateTime createdAt;

  factory EventRecord.fromJson(Map<String, dynamic> json) {
    final rawTiers = json['tiers'];
    if (rawTiers is! List) throw const FormatException('Invalid event tiers.');
    final created = _requiredDateTime(json, 'created_at');
    return EventRecord(
      id: _requiredString(json, 'id'),
      code: _requiredString(json, 'code'),
      organizerUserId: _requiredString(json, 'organizer_user_id'),
      organizerName: _requiredString(json, 'organizer_name'),
      title: _requiredString(json, 'title'),
      description: _requiredString(json, 'description'),
      venue: _requiredString(json, 'venue'),
      category: _requiredString(json, 'category'),
      startsAt: _requiredDateTime(json, 'starts_at'),
      expectedAttendance: _requiredInt(json, 'expected_attendance'),
      expiryOption: _nullableString(json, 'expiry_option') ?? '1_month',
      expiresAt:
          _nullableDateTime(json, 'expires_at') ??
          created.add(const Duration(days: 30)),
      isExpired: _optionalBool(json, 'is_expired'),
      status: _requiredString(json, 'status'),
      shareUrl: _nullableString(json, 'share_url') ?? '',
      totalCapacity: _requiredInt(json, 'total_capacity'),
      totalSold: _requiredInt(json, 'total_sold'),
      totalRevenue: _nullableString(json, 'total_revenue'),
      subwalletAccountNumber: _nullableString(json, 'subwallet_account_number'),
      subwalletBalance: _nullableString(json, 'subwallet_balance'),
      totalWithdrawn: _nullableString(json, 'total_withdrawn'),
      isOrganizer: _optionalBool(json, 'is_organizer'),
      tiers: rawTiers
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid event tier.');
            }
            return EventTierRecord.fromJson(item);
          })
          .toList(growable: false),
      createdAt: created,
    );
  }
}

class EventWithdrawalReceipt {
  const EventWithdrawalReceipt({
    required this.id,
    required this.eventId,
    required this.reference,
    required this.amount,
    required this.currency,
    required this.eventSubwalletBalance,
    required this.mainWalletBalance,
    required this.createdAt,
  });

  final String id;
  final String eventId;
  final String reference;
  final String amount;
  final String currency;
  final String eventSubwalletBalance;
  final String mainWalletBalance;
  final DateTime createdAt;

  factory EventWithdrawalReceipt.fromJson(Map<String, dynamic> json) =>
      EventWithdrawalReceipt(
        id: _requiredString(json, 'id'),
        eventId: _requiredString(json, 'event_id'),
        reference: _requiredString(json, 'reference'),
        amount: _requiredString(json, 'amount'),
        currency: _requiredString(json, 'currency'),
        eventSubwalletBalance: _requiredString(json, 'event_subwallet_balance'),
        mainWalletBalance: _requiredString(json, 'main_wallet_balance'),
        createdAt: _requiredDateTime(json, 'created_at'),
      );
}

class SavedBeneficiaryDirectoryItem {
  const SavedBeneficiaryDirectoryItem({
    required this.id,
    required this.recipientUserId,
    required this.fullName,
    required this.accountNumber,
    required this.createdAt,
  });

  final String id;
  final String recipientUserId;
  final String fullName;
  final String? accountNumber;
  final DateTime createdAt;

  factory SavedBeneficiaryDirectoryItem.fromJson(Map<String, dynamic> json) =>
      SavedBeneficiaryDirectoryItem(
        id: _requiredString(json, 'id'),
        recipientUserId: _requiredString(json, 'recipient_user_id'),
        fullName: _requiredString(json, 'full_name'),
        accountNumber: _nullableString(json, 'account_number'),
        createdAt: _requiredDateTime(json, 'created_at'),
      );
}

class EventTicketRecord {
  const EventTicketRecord({
    required this.id,
    required this.eventId,
    required this.eventTitle,
    required this.eventVenue,
    required this.eventStartsAt,
    required this.tierId,
    required this.tierName,
    required this.attendeeName,
    required this.ticketCode,
    required this.amount,
    required this.currency,
    required this.status,
    required this.createdAt,
    required this.checkedInAt,
  });

  final String id;
  final String eventId;
  final String eventTitle;
  final String eventVenue;
  final DateTime eventStartsAt;
  final String tierId;
  final String tierName;
  final String attendeeName;
  final String ticketCode;
  final String amount;
  final String currency;
  final String status;
  final DateTime createdAt;
  final DateTime? checkedInAt;

  bool get isCheckedIn => status == 'CHECKED_IN';

  factory EventTicketRecord.fromJson(Map<String, dynamic> json) =>
      EventTicketRecord(
        id: _requiredString(json, 'id'),
        eventId: _requiredString(json, 'event_id'),
        eventTitle: _requiredString(json, 'event_title'),
        eventVenue: _requiredString(json, 'event_venue'),
        eventStartsAt: _requiredDateTime(json, 'event_starts_at'),
        tierId: _requiredString(json, 'tier_id'),
        tierName: _requiredString(json, 'tier_name'),
        attendeeName: _requiredString(json, 'attendee_name'),
        ticketCode: _requiredString(json, 'ticket_code'),
        amount: _requiredString(json, 'amount'),
        currency: _requiredString(json, 'currency'),
        status: _requiredString(json, 'status'),
        createdAt: _requiredDateTime(json, 'created_at'),
        checkedInAt: _nullableDateTime(json, 'checked_in_at'),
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
