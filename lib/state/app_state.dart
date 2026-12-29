import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/claim_repository.dart';
import '../data/repositories/service_centre_repository.dart';
import '../data/repositories/warranty_repository.dart';
import '../models/service_centre.dart';
import '../models/user_profile.dart';
import '../models/warranty.dart';
import '../models/warranty_claim.dart';
import '../services/notification_service.dart';
import '../services/receipt_storage.dart';

/// Single source of truth for authentication state, saved data and reminder
/// preferences. Widgets listen to this object through Provider.
class AppState extends ChangeNotifier {
  AppState({
    required AppDatabase database,
    required this.notifications,
    required this.receipts,
  }) : _database = database {
    _authRepository = AuthRepository(database);
    _warrantyRepository = WarrantyRepository(database);
    _serviceCentreRepository = ServiceCentreRepository(database);
    _claimRepository = ClaimRepository(database);
  }

  static const String _kSessionUserId = 'session_user_id';
  static const String _kRemindersEnabled = 'reminders_enabled';
  static const String _kNotificationPrompted = 'notification_prompted';

  final AppDatabase _database;
  final NotificationService notifications;
  final ReceiptStorage receipts;

  late final AuthRepository _authRepository;
  late final WarrantyRepository _warrantyRepository;
  late final ServiceCentreRepository _serviceCentreRepository;
  late final ClaimRepository _claimRepository;

  SharedPreferences? _prefs;
  bool _initialized = false;
  bool _busy = false;
  bool _remindersEnabled = true;
  bool _notificationPrompted = false;
  String? _startupError;
  UserProfile? _user;
  List<Warranty> _warranties = <Warranty>[];
  List<ServiceCentre> _serviceCentres = <ServiceCentre>[];
  List<WarrantyClaim> _claims = <WarrantyClaim>[];

  bool get initialized => _initialized;
  bool get busy => _busy;
  bool get remindersEnabled => _remindersEnabled;
  String? get startupError => _startupError;
  UserProfile? get user => _user;
  List<Warranty> get warranties => List<Warranty>.unmodifiable(_warranties);
  List<ServiceCentre> get serviceCentres =>
      List<ServiceCentre>.unmodifiable(_serviceCentres);
  List<WarrantyClaim> get claims => List<WarrantyClaim>.unmodifiable(_claims);
  NotificationService get notificationService => notifications;

  // ---------------------------------------------------------------------------
  // Startup & session
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _database.database;
      _prefs = await SharedPreferences.getInstance();
      _remindersEnabled = _prefs?.getBool(_kRemindersEnabled) ?? true;
      _notificationPrompted = _prefs?.getBool(_kNotificationPrompted) ?? false;
      await receipts.initialize();
      await notifications.initialize();

      final savedUserId = _prefs?.getInt(_kSessionUserId);
      if (savedUserId != null) {
        final savedUser = await _authRepository.getById(savedUserId);
        if (savedUser != null) {
          _user = savedUser;
          await _loadUserData();
          await _syncReminders();
        } else {
          await _prefs?.remove(_kSessionUserId);
        }
      }
    } catch (error) {
      _startupError = 'Local data could not be loaded. $error';
    }
    _initialized = true;
    notifyListeners();
  }

  void setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notifyListeners();
  }

  Future<void> _loadUserData() async {
    final userId = _user?.id;
    if (userId == null) {
      _warranties = <Warranty>[];
      _serviceCentres = <ServiceCentre>[];
      _claims = <WarrantyClaim>[];
      return;
    }
    _warranties = await _warrantyRepository.listByUser(userId);
    _serviceCentres = await _serviceCentreRepository.listByUser(userId);
    _claims = await _claimRepository.listByUser(userId);
  }

  Future<void> _finishSignIn(UserProfile user) async {
    _prefs ??= await SharedPreferences.getInstance();
    _user = user;
    await _prefs?.setInt(_kSessionUserId, user.id!);
    await _loadUserData();
    await _syncReminders();
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    final user = await _authRepository.login(email: email, password: password);
    await _finishSignIn(user);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final user = await _authRepository.register(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
    );
    await _finishSignIn(user);
  }

  Future<void> resetPassword({
    required String email,
    required String phone,
    required String newPassword,
  }) async {
    await _authRepository.resetPassword(
      email: email,
      phone: phone,
      newPassword: newPassword,
    );
  }

  Future<void> logout() async {
    final existing = _warranties;
    await notifications.cancelAllFor(existing);
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs?.remove(_kSessionUserId);
    _user = null;
    _warranties = <Warranty>[];
    _serviceCentres = <ServiceCentre>[];
    _claims = <WarrantyClaim>[];
    notifyListeners();
  }

  Future<void> updateProfile({required String fullName, required String phone}) async {
    final current = _user;
    if (current?.id == null) {
      throw const AuthException('Your account could not be found.');
    }
    _user = await _authRepository.updateProfile(
      userId: current!.id!,
      fullName: fullName,
      phone: phone,
    );
    notifyListeners();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final userId = _user?.id;
    if (userId == null) {
      throw const AuthException('Your account could not be found.');
    }
    await _authRepository.changePassword(
      userId: userId,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  // ---------------------------------------------------------------------------
  // Reminders
  // ---------------------------------------------------------------------------

  Future<void> _syncReminders() async {
    try {
      if (_remindersEnabled) {
        await notifications.syncAll(_warranties);
      } else {
        await notifications.cancelAllFor(_warranties);
      }
    } catch (_) {
      // Reminders are best-effort; data operations must still succeed.
    }
  }

  /// Asks for Android 13+ notification permission once, the first time a
  /// reminder needs to be scheduled.
  Future<void> _ensureReminderPermission() async {
    if (!_remindersEnabled || _notificationPrompted) return;
    final granted = await notifications.requestPermission();
    _notificationPrompted = true;
    await _prefs?.setBool(_kNotificationPrompted, true);
    if (!granted) {
      _remindersEnabled = false;
      await _prefs?.setBool(_kRemindersEnabled, false);
      notifyListeners();
    }
  }

  Future<void> _afterWarrantyChanged(Warranty warranty) async {
    if (!_remindersEnabled) return;
    await _ensureReminderPermission();
    if (!_remindersEnabled) return;
    try {
      await notifications.scheduleFor(warranty);
    } catch (_) {
      // Ignore scheduling failures; the warranty is already saved.
    }
  }

  /// Enables or disables expiry reminders. Returns `false` when the user
  /// denied the Android notification permission.
  Future<bool> setRemindersEnabled(bool enabled) async {
    _prefs ??= await SharedPreferences.getInstance();
    if (!enabled) {
      _remindersEnabled = false;
      await _prefs?.setBool(_kRemindersEnabled, false);
      try {
        await notifications.cancelAllFor(_warranties);
      } catch (_) {
        // Best effort.
      }
      notifyListeners();
      return true;
    }

    final granted = await notifications.requestPermission();
    _notificationPrompted = true;
    await _prefs?.setBool(_kNotificationPrompted, true);
    if (!granted) {
      _remindersEnabled = false;
      await _prefs?.setBool(_kRemindersEnabled, false);
      notifyListeners();
      return false;
    }
    _remindersEnabled = true;
    await _prefs?.setBool(_kRemindersEnabled, true);
    notifyListeners();
    try {
      await notifications.syncAll(_warranties);
    } catch (_) {
      // Best effort.
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Warranties
  // ---------------------------------------------------------------------------

  Future<Warranty> addWarranty(Warranty warranty) async {
    final saved = await _warrantyRepository.insert(warranty);
    _warranties = <Warranty>[saved, ..._warranties];
    notifyListeners();
    await _afterWarrantyChanged(saved);
    return saved;
  }

  Future<void> updateWarranty(Warranty warranty) async {
    final index = _warranties.indexWhere((item) => item.id == warranty.id);
    if (index == -1) throw StateError('Warranty not found.');
    final old = _warranties[index];
    await _warrantyRepository.update(warranty);

    final updated = List<Warranty>.from(_warranties);
    updated[index] = warranty;
    _warranties = updated;

    if (old.hasReceipt && old.receiptPath != warranty.receiptPath) {
      await receipts.delete(old.receiptPath);
    }
    notifyListeners();
    await _afterWarrantyChanged(warranty);
  }

  Future<void> deleteWarranty(int id) async {
    final userId = _user?.id;
    final existing = warrantyByIdOrNull(id);
    if (userId == null || existing == null) return;

    await _warrantyRepository.delete(id, userId);
    try {
      await notifications.cancelFor(existing);
    } catch (_) {
      // Best effort.
    }
    await receipts.delete(existing.receiptPath);
    _warranties = _warranties.where((item) => item.id != id).toList();
    _claims = _claims.where((claim) => claim.warrantyId != id).toList();
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_user == null) return;
    await _loadUserData();
    await _syncReminders();
    notifyListeners();
  }

  Warranty? warrantyByIdOrNull(int? id) {
    if (id == null) return null;
    for (final warranty in _warranties) {
      if (warranty.id == id) return warranty;
    }
    return null;
  }

  List<Warranty> get expiringSoon {
    final today = DateTime.now();
    final list = _warranties
        .where((w) => w.statusOn(today) == WarrantyStatus.expiringSoon)
        .toList();
    list.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return list;
  }

  List<Warranty> get expired {
    final today = DateTime.now();
    final list = _warranties
        .where((w) => w.statusOn(today) == WarrantyStatus.expired)
        .toList();
    list.sort((a, b) => b.expiryDate.compareTo(a.expiryDate));
    return list;
  }

  /// Warranties with more than 30 days of cover remaining.
  List<Warranty> get activeOnly {
    final today = DateTime.now();
    return _warranties
        .where((w) => w.statusOn(today) == WarrantyStatus.active)
        .toList();
  }

  int get totalCount => _warranties.length;
  int get activeCount => activeOnly.length;
  int get expiringSoonCount => expiringSoon.length;
  int get expiredCount => expired.length;

  /// Total purchase value of products whose warranty has not yet expired.
  double get protectedValue {
    final today = DateTime.now();
    var total = 0.0;
    for (final warranty in _warranties) {
      if (warranty.daysRemainingOn(today) >= 0) {
        total += warranty.purchasePrice;
      }
    }
    return total;
  }

  List<Warranty> get recentlyAdded {
    final list = List<Warranty>.from(_warranties);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ---------------------------------------------------------------------------
  // Service centres
  // ---------------------------------------------------------------------------

  Future<ServiceCentre> addServiceCentre(ServiceCentre centre) async {
    final saved = await _serviceCentreRepository.insert(centre);
    final updated = <ServiceCentre>[saved, ..._serviceCentres];
    updated.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    _serviceCentres = updated;
    notifyListeners();
    return saved;
  }

  Future<void> updateServiceCentre(ServiceCentre centre) async {
    await _serviceCentreRepository.update(centre);
    final updated = _serviceCentres
        .map((item) => item.id == centre.id ? centre : item)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _serviceCentres = updated;
    notifyListeners();
  }

  Future<void> deleteServiceCentre(int id) async {
    final userId = _user?.id;
    if (userId == null) return;
    await _serviceCentreRepository.delete(id, userId);
    _serviceCentres =
        _serviceCentres.where((item) => item.id != id).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Claims
  // ---------------------------------------------------------------------------

  Future<WarrantyClaim> saveClaim({
    required Warranty warranty,
    required String claimNumber,
    required String issueDescription,
    required String generatedText,
  }) async {
    final userId = _user?.id;
    if (userId == null || warranty.id == null) {
      throw StateError('A warranty is required to generate a claim.');
    }
    final now = DateTime.now();
    final claim = WarrantyClaim(
      userId: userId,
      warrantyId: warranty.id!,
      claimNumber: claimNumber,
      issueDescription: issueDescription.trim(),
      generatedText: generatedText,
      createdAt: now,
      updatedAt: now,
    );
    final saved = await _claimRepository.insert(claim);
    _claims = <WarrantyClaim>[saved, ..._claims];
    notifyListeners();
    return saved;
  }

  Future<WarrantyClaim> markClaimShared(WarrantyClaim claim) async {
    final userId = _user?.id;
    if (userId == null || claim.id == null) return claim;
    if (claim.isShared) return claim;
    await _claimRepository.updateStatus(
      claim.id!,
      userId,
      WarrantyClaim.statusShared,
    );
    final updated = claim.copyWith(
      status: WarrantyClaim.statusShared,
      updatedAt: DateTime.now(),
    );
    _claims = _claims
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
    notifyListeners();
    return updated;
  }

  Future<void> deleteClaim(int id) async {
    final userId = _user?.id;
    if (userId == null) return;
    await _claimRepository.delete(id, userId);
    _claims = _claims.where((claim) => claim.id != id).toList();
    notifyListeners();
  }

  List<WarrantyClaim> claimsForWarranty(int? warrantyId) =>
      _claims.where((claim) => claim.warrantyId == warrantyId).toList();
}
