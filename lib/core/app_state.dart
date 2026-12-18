import 'package:flutter/material.dart';
import '../data/credify_api.dart';
import '../data/models.dart';
import '../data/celebrations.dart';

/// UI preferences only. Never stores identity numbers, passwords, PINs or images.
class AppState extends ChangeNotifier {
  AppState({required this.api});

  final CredifyApi api;
  ThemeMode themeMode = ThemeMode.light;
  bool notifications = true;
  CredifySession? session;
  CredifyUser? user;
  CelebrationPreferences? celebrations;
  List<UpcomingCelebration> upcomingCelebrations = const [];
  bool restoringSession = true;
  bool busy = false;

  WalletAccount? wallet;
  bool walletLoading = false;
  String? walletErrorCode;

  List<BeneficiaryRecord> beneficiaries = const [];
  bool beneficiariesLoading = false;
  String? beneficiariesErrorCode;

  TransferHistoryPage? transferHistory;
  bool transfersLoading = false;
  String? transfersErrorCode;

  bool get isAuthenticated => session != null && user != null;
  Future<void> restoreSession() async {
    try {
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
      // A storage or network failure must not crash the design shell.
      session = null;
      user = null;
      celebrations = null;
      upcomingCelebrations = const [];
    } finally {
      restoringSession = false;
      notifyListeners();
    }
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
      celebrations = null;
      upcomingCelebrations = const [];
      try {
        celebrations = await api.getCelebrations();
        upcomingCelebrations = await api.getUpcomingCelebrations();
      } catch (_) {
        // The preferences screen can be opened again from settings.
      }
      wallet = null;
      transferHistory = null;
      beneficiaries = const [];
    } finally {
      busy = false;
      notifyListeners();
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
      beneficiaries = const [];
      beneficiariesErrorCode = null;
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

  Future<void> loadBeneficiaries() async {
    if (!isAuthenticated) return;
    beneficiariesLoading = true;
    beneficiariesErrorCode = null;
    notifyListeners();
    try {
      beneficiaries = await api.listBeneficiaries();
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
      notifyListeners();
      return created;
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

  void _clearExpiredSession(ApiException error) {
    if (error.statusCode == 401) {
      session = null;
      user = null;
      wallet = null;
      transferHistory = null;
      beneficiaries = const [];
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
