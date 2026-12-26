import 'package:flutter/material.dart';
import '../data/credify_api.dart';
import '../data/models.dart';
import '../data/celebrations.dart';

/// UI preferences and live session state. Never stores identity numbers, passwords, PINs or images.
class AppState extends ChangeNotifier {
  AppState({required this.api});

  final CredifyApi api;
  ThemeMode themeMode = ThemeMode.light;
  bool notifications = true;
  bool onboardingSeen = false;
  CredifySession? session;
  CredifyUser? user;
  CelebrationPreferences? celebrations;
  List<UpcomingCelebration> upcomingCelebrations = const [];
  bool restoringSession = true;
  bool busy = false;

  WalletAccount? wallet;
  bool walletLoading = false;
  String? walletErrorCode;

  List<KycSubmissionRecord> kycSubmissions = const [];
  bool kycLoading = false;

  List<BeneficiaryRecord> beneficiaries = const [];
  List<SavedBeneficiaryDirectoryItem> savedBeneficiaries = const [];
  bool beneficiariesLoading = false;
  String? beneficiariesErrorCode;
  final Map<String, AccountLookupResult> knownRecipients = {};

  TransferHistoryPage? transferHistory;
  bool transfersLoading = false;
  String? transfersErrorCode;

  List<ActivityRecord> activity = const [];
  bool activityLoading = false;
  String? activityErrorCode;
  final Set<String> _readNotificationIds = {};

  int get unreadNotificationCount =>
      activity.where((item) => !_readNotificationIds.contains(item.id)).length;

  void markNotificationsRead() {
    for (final item in activity) {
      _readNotificationIds.add(item.id);
    }
    notifyListeners();
  }

  bool get isAuthenticated => session != null && user != null;

  Future<void> restoreSession() async {
    try {
      await api.loadSavedBaseUrl();
      onboardingSeen = await api.hasSeenOnboarding();
      session = await api.restoreSession();
      user = session?.user;
      if (session != null) {
        try {
          user = await api.getMe();
        } on ApiException catch (error) {
          if (error.statusCode == 401) {
            session = null;
            user = null;
          }
        }
        if (session != null) {
          try {
            celebrations = await api.getCelebrations();
            upcomingCelebrations = await api.getUpcomingCelebrations();
          } catch (_) {
            // Keep sign-in usable if optional preferences are unavailable.
          }
        }
      }
    } catch (_) {
      session = null;
      user = null;
      celebrations = null;
      upcomingCelebrations = const [];
    } finally {
      restoringSession = false;
      notifyListeners();
    }
  }

  Future<void> markOnboardingSeen() async {
    onboardingSeen = true;
    try {
      await api.markOnboardingSeen();
    } catch (_) {
      // Ignore secure-storage write issues in ephemeral preview environments.
    }
    notifyListeners();
  }

  String get serverBaseUrl => api.baseUrl;
  String get defaultServerBaseUrl => api.defaultBaseUrl;
  bool get isUsingCustomServerUrl => api.isUsingCustomBaseUrl;

  Future<bool> testServerConnection(String rawUrl) =>
      api.checkHealth(candidateBaseUrl: rawUrl);

  Future<void> saveServerBaseUrl(String rawUrl) async {
    await api.setCustomBaseUrl(rawUrl);
    notifyListeners();
  }

  Future<void> resetServerBaseUrl() async {
    await api.resetBaseUrl();
    notifyListeners();
  }

  Future<CredifyUser> register({
    required String fullName,
    required String contact,
    required String password,
  }) async {
    busy = true;
    notifyListeners();
    try {
      return await api.register(
        fullName: fullName,
        contact: contact,
        password: password,
      );
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> login({
    required String contact,
    required String password,
  }) async {
    busy = true;
    notifyListeners();
    try {
      session = await api.login(contact: contact, password: password);
      user = session!.user;
      onboardingSeen = true;
      try {
        await api.markOnboardingSeen();
      } catch (_) {}
      celebrations = null;
      upcomingCelebrations = const [];
      try {
        celebrations = await api.getCelebrations();
        upcomingCelebrations = await api.getUpcomingCelebrations();
      } catch (_) {}
      wallet = null;
      walletErrorCode = null;
      transferHistory = null;
      activity = const [];
      activityErrorCode = null;
      beneficiaries = const [];
      kycSubmissions = const [];
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshMe() async {
    if (!isAuthenticated) return;
    try {
      user = await api.getMe();
      notifyListeners();
    } on ApiException catch (error) {
      _clearExpiredSession(error);
    }
  }

  Future<void> logout() async {
    busy = true;
    notifyListeners();
    try {
      await api.logout();
    } finally {
      busy = false;
      session = null;
      user = null;
      celebrations = null;
      upcomingCelebrations = const [];
      wallet = null;
      walletErrorCode = null;
      transferHistory = null;
      transfersErrorCode = null;
      activity = const [];
      activityErrorCode = null;
      beneficiaries = const [];
      savedBeneficiaries = const [];
      beneficiariesErrorCode = null;
      kycSubmissions = const [];
      knownRecipients.clear();
      _readNotificationIds.clear();
      notifyListeners();
    }
  }

  Future<void> saveCelebrations(
    Map<String, bool> events, {
    bool birthdayDateChanged = false,
    int? birthdayMonth,
    int? birthdayDay,
  }) async {
    celebrations = await api.putCelebrations(
      events,
      birthdayDateChanged: birthdayDateChanged,
      birthdayMonth: birthdayMonth,
      birthdayDay: birthdayDay,
    );
    try {
      upcomingCelebrations = await api.getUpcomingCelebrations();
    } catch (_) {
      upcomingCelebrations = const [];
    }
    notifyListeners();
  }

  Future<CelebrationPreferences> refreshCelebrations() async {
    final value = await api.getCelebrations();
    celebrations = value;
    notifyListeners();
    return value;
  }

  Future<void> refreshUpcomingCelebrations() async {
    upcomingCelebrations = await api.getUpcomingCelebrations();
    notifyListeners();
  }

  Future<void> loadKycSubmissions() async {
    if (!isAuthenticated) return;
    kycLoading = true;
    notifyListeners();
    try {
      kycSubmissions = await api.listKycSubmissions();
    } on ApiException catch (error) {
      _clearExpiredSession(error);
    } catch (_) {
      // Keep prior KYC submissions visible if refresh fails.
    } finally {
      kycLoading = false;
      notifyListeners();
    }
  }

  Future<WalletAccount?> submitKycAndProvision({
    required String kind,
    required String identifier,
    required String legalName,
    required String dateOfBirthIso,
  }) async {
    try {
      await api.submitKyc(
        kind: kind,
        identifier: identifier,
        legalName: legalName,
        dateOfBirthIso: dateOfBirthIso,
      );
      await refreshMe();
      await loadKycSubmissions();
      try {
        wallet = await api.provisionWallet();
        walletErrorCode = null;
        notifyListeners();
        return wallet;
      } on ApiException catch (error) {
        if (error.code == 'sandbox_disabled') return wallet;
        rethrow;
      }
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<WalletAccount> provisionWallet() async {
    try {
      wallet = await api.provisionWallet();
      walletErrorCode = null;
      notifyListeners();
      return wallet!;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<DemoFundReceipt> demoFundWallet({
    required String amount,
    required String idempotencyKey,
  }) async {
    try {
      final receipt = await api.demoFundWallet(
        amount: amount,
        idempotencyKey: idempotencyKey,
      );
      await Future.wait([loadWallet(), loadActivity()]);
      return receipt;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<AccountLookupResult> lookupAccount(String query) async {
    try {
      final match = await api.lookupAccount(query);
      knownRecipients[match.userId] = match;
      notifyListeners();
      return match;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<void> loadWallet() async {
    if (!isAuthenticated) return;
    walletLoading = true;
    walletErrorCode = null;
    notifyListeners();
    try {
      wallet = await api.getWallet();
    } on ApiException catch (error) {
      wallet = null;
      walletErrorCode = error.code;
      _clearExpiredSession(error);
    } catch (_) {
      wallet = null;
      walletErrorCode = 'network_unavailable';
    } finally {
      walletLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadActivity() async {
    if (!isAuthenticated) return;
    activityLoading = true;
    activityErrorCode = null;
    notifyListeners();
    try {
      activity = await api.listActivity();
    } on ApiException catch (error) {
      activityErrorCode = error.code;
      _clearExpiredSession(error);
    } catch (_) {
      activityErrorCode = 'network_unavailable';
    } finally {
      activityLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadBeneficiaries() async {
    if (!isAuthenticated) return;
    beneficiariesLoading = true;
    beneficiariesErrorCode = null;
    notifyListeners();
    try {
      beneficiaries = await api.listBeneficiaries();
      try {
        savedBeneficiaries = await api.listBeneficiariesDirectory();
        for (final item in savedBeneficiaries) {
          if (item.accountNumber != null) {
            knownRecipients[item.recipientUserId] = AccountLookupResult(
              userId: item.recipientUserId,
              fullName: item.fullName,
              accountNumber: item.accountNumber!,
            );
          }
        }
      } catch (_) {
        // Fallback cleanly if sandbox directory is disabled.
      }
    } on ApiException catch (error) {
      beneficiariesErrorCode = error.code;
      _clearExpiredSession(error);
    } catch (_) {
      beneficiariesErrorCode = 'network_unavailable';
    } finally {
      beneficiariesLoading = false;
      notifyListeners();
    }
  }

  Future<BeneficiaryRecord> addBeneficiary(String recipientUserId) async {
    try {
      final created = await api.addBeneficiary(recipientUserId);
      beneficiaries = [
        created,
        ...beneficiaries.where((item) => item.id != created.id),
      ];
      await loadBeneficiaries();
      return created;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<void> deleteBeneficiary(String beneficiaryId) async {
    try {
      await api.deleteBeneficiary(beneficiaryId);
      beneficiaries = beneficiaries
          .where((item) => item.id != beneficiaryId)
          .toList(growable: false);
      savedBeneficiaries = savedBeneficiaries
          .where((item) => item.id != beneficiaryId)
          .toList(growable: false);
      notifyListeners();
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<EventWithdrawalReceipt> withdrawEventFunds({
    required String eventId,
    required String idempotencyKey,
  }) async {
    try {
      final receipt = await api.withdrawEventFunds(
        eventId: eventId,
        idempotencyKey: idempotencyKey,
      );
      await Future.wait([loadWallet(), loadActivity()]);
      return receipt;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<void> loadTransferHistory({String? cursor}) async {
    if (!isAuthenticated || transfersLoading) return;
    transfersLoading = true;
    transfersErrorCode = null;
    notifyListeners();
    try {
      final next = await api.listTransfers(cursor: cursor);
      if (cursor == null || transferHistory == null) {
        transferHistory = next;
      } else {
        final known = transferHistory!.items.map((item) => item.id).toSet();
        transferHistory = TransferHistoryPage(
          items: [
            ...transferHistory!.items,
            ...next.items.where((item) => !known.contains(item.id)),
          ],
          nextCursor: next.nextCursor,
        );
      }
    } on ApiException catch (error) {
      transfersErrorCode = error.code;
      _clearExpiredSession(error);
    } catch (_) {
      transfersErrorCode = 'network_unavailable';
    } finally {
      transfersLoading = false;
      notifyListeners();
    }
  }

  Future<TransferRecord> createTransferIntent({
    required String beneficiaryId,
    required String amount,
    required String idempotencyKey,
  }) async {
    try {
      final transfer = await api.createTransfer(
        beneficiaryId: beneficiaryId,
        amount: amount,
        idempotencyKey: idempotencyKey,
      );
      await loadTransferHistory();
      return transfer;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  Future<TransferRecord> executeTransfer({
    required String workflowId,
    required String password,
  }) async {
    try {
      final result = await api.executeTransfer(
        workflowId: workflowId,
        password: password,
      );
      await Future.wait([loadWallet(), loadActivity(), loadTransferHistory()]);
      return result;
    } on ApiException catch (error) {
      _clearExpiredSession(error);
      rethrow;
    }
  }

  void _clearExpiredSession(ApiException error) {
    if (error.statusCode == 401) {
      session = null;
      user = null;
      wallet = null;
      transferHistory = null;
      activity = const [];
      beneficiaries = const [];
      kycSubmissions = const [];
      notifyListeners();
    }
  }

  void setTheme(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void setNotifications(bool value) {
    notifications = value;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
