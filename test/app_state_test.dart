import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:warranty_wallet/data/database/app_database.dart';
import 'package:warranty_wallet/data/repositories/auth_repository.dart';
import 'package:warranty_wallet/models/service_centre.dart';
import 'package:warranty_wallet/models/warranty.dart';
import 'package:warranty_wallet/services/notification_service.dart';
import 'package:warranty_wallet/services/receipt_storage.dart';
import 'package:warranty_wallet/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late AppDatabase database;
  late AppState state;

  DateTime dayOffset(int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.add(Duration(days: days));
  }

  Warranty warrantyFor(
    int userId, {
    required String name,
    required int expiresInDays,
    double price = 1000,
  }) {
    return Warranty(
      userId: userId,
      productName: name,
      brand: 'Samsung',
      category: 'Electronics',
      purchaseDate: dayOffset(-10),
      purchasePrice: price,
      warrantyMonths: 12,
      expiryDate: dayOffset(expiresInDays),
      createdAt: dayOffset(-10),
      updatedAt: dayOffset(-10),
    );
  }

  AppState newState() => AppState(
        database: database,
        notifications: NotificationService(),
        receipts: ReceiptStorage(),
      );

  Future<int> signUp() async {
    await state.register(
      fullName: 'Priya Sharma',
      email: 'priya@example.com',
      phone: '9876543210',
      password: 'secret123',
    );
    return state.user!.id!;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    database = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      pathOverride: inMemoryDatabasePath,
    );
    state = newState();
    await state.initialize();
  });

  tearDown(() async {
    await database.close();
  });

  test('initialises with an empty wallet and no signed-in user', () {
    expect(state.initialized, isTrue);
    expect(state.user, isNull);
    expect(state.startupError, isNull);
    expect(state.remindersEnabled, isTrue);
    expect(state.totalCount, 0);
    expect(state.warranties, isEmpty);
    expect(state.claims, isEmpty);
    expect(state.serviceCentres, isEmpty);
  });

  test('register signs in and a new session restores the saved user', () async {
    final userId = await signUp();
    expect(state.user?.id, userId);
    expect(state.user?.initials, 'PS');

    await state.addWarranty(
      warrantyFor(userId, name: 'Galaxy S24', expiresInDays: 120),
    );

    final restored = newState();
    await restored.initialize();
    expect(restored.user?.id, userId);
    expect(restored.warranties.single.productName, 'Galaxy S24');
  });

  test('logout clears the user, data in memory and the saved session', () async {
    final userId = await signUp();
    await state.addWarranty(
      warrantyFor(userId, name: 'Galaxy S24', expiresInDays: 120),
    );

    await state.logout();
    expect(state.user, isNull);
    expect(state.totalCount, 0);

    final restored = newState();
    await restored.initialize();
    expect(restored.user, isNull);
    expect(restored.warranties, isEmpty);
  });

  test('dashboard counts and protected value use the 30-day boundary', () async {
    final userId = await signUp();
    await state.addWarranty(
      warrantyFor(userId, name: 'Active Laptop', expiresInDays: 90, price: 60000),
    );
    await state.addWarranty(
      warrantyFor(userId, name: 'Expiring Phone', expiresInDays: 10, price: 30000),
    );
    await state.addWarranty(
      warrantyFor(userId, name: 'Expired Fridge', expiresInDays: -5, price: 20000),
    );

    expect(state.totalCount, 3);
    expect(state.activeCount, 1);
    expect(state.expiringSoonCount, 1);
    expect(state.expiredCount, 1);
    expect(state.protectedValue, 90000);
    expect(state.activeOnly.single.productName, 'Active Laptop');
    expect(state.expiringSoon.single.productName, 'Expiring Phone');
    expect(state.expired.single.productName, 'Expired Fridge');
    expect(state.warrantyByIdOrNull(state.expiringSoon.single.id)?.productName, 'Expiring Phone');
    expect(state.warrantyByIdOrNull(99999), isNull);
  });

  test('updateWarranty moves a product between status groups', () async {
    final userId = await signUp();
    final saved = await state.addWarranty(
      warrantyFor(userId, name: 'Old Name', expiresInDays: 90),
    );
    expect(state.activeCount, 1);

    await state.updateWarranty(
      saved.copyWith(productName: 'New Name', expiryDate: dayOffset(-1)),
    );

    expect(state.activeCount, 0);
    expect(state.expiredCount, 1);
    expect(state.warrantyByIdOrNull(saved.id)?.productName, 'New Name');

    await expectLater(
      state.updateWarranty(warrantyFor(userId, name: 'Ghost', expiresInDays: 5)),
      throwsA(isA<StateError>()),
    );
  });

  test('deleteWarranty removes the product and its claims', () async {
    final userId = await signUp();
    final saved = await state.addWarranty(
      warrantyFor(userId, name: 'Galaxy S24', expiresInDays: 90),
    );
    await state.saveClaim(
      warranty: saved,
      claimNumber: 'WW-20261223-1111',
      issueDescription: 'Screen flickers.',
      generatedText: 'Claim text',
    );

    await state.deleteWarranty(saved.id!);

    expect(state.totalCount, 0);
    expect(state.warrantyByIdOrNull(saved.id), isNull);
    expect(state.claims, isEmpty);
  });

  test('claims can be saved, shared and deleted', () async {
    final userId = await signUp();
    final saved = await state.addWarranty(
      warrantyFor(userId, name: 'Galaxy S24', expiresInDays: 90),
    );

    final claim = await state.saveClaim(
      warranty: saved,
      claimNumber: 'WW-20261223-1000',
      issueDescription: '  Screen flickers.  ',
      generatedText: 'Claim body',
    );

    expect(claim.id, isNotNull);
    expect(claim.status, 'Generated');
    expect(claim.issueDescription, 'Screen flickers.');
    expect(state.claims, hasLength(1));
    expect(state.claimsForWarranty(saved.id), hasLength(1));

    final shared = await state.markClaimShared(claim);
    expect(shared.isShared, isTrue);
    expect(state.claims.single.status, 'Shared');

    final alreadyShared = await state.markClaimShared(shared);
    expect(alreadyShared.isShared, isTrue);

    await state.deleteClaim(claim.id!);
    expect(state.claims, isEmpty);
  });

  test('service centres stay sorted by name through add, update and delete', () async {
    final userId = await signUp();
    ServiceCentre centre(String name) => ServiceCentre(
          userId: userId,
          name: name,
          phone: '9876543210',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        );

    final zenith = await state.addServiceCentre(centre('Zenith Care'));
    final alpha = await state.addServiceCentre(centre('Alpha Care'));
    expect(
      state.serviceCentres.map((c) => c.name).toList(),
      <String>['Alpha Care', 'Zenith Care'],
    );

    await state.updateServiceCentre(alpha.copyWith(name: 'Aardvark Care'));
    expect(state.serviceCentres.first.name, 'Aardvark Care');

    await state.deleteServiceCentre(zenith.id!);
    expect(state.serviceCentres.single.name, 'Aardvark Care');
  });

  test('profile and password changes go through the auth repository', () async {
    await signUp();

    await state.updateProfile(fullName: 'Priya S. Sharma', phone: '9000000001');
    expect(state.user?.fullName, 'Priya S. Sharma');
    expect(state.user?.phone, '9000000001');

    await expectLater(
      state.changePassword(
        currentPassword: 'wrongpass1',
        newPassword: 'another123',
      ),
      throwsA(isA<AuthException>()),
    );

    await state.changePassword(
      currentPassword: 'secret123',
      newPassword: 'newsecret456',
    );
    await state.logout();
    await state.login(email: 'priya@example.com', password: 'newsecret456');
    expect(state.user?.fullName, 'Priya S. Sharma');
  });

  test('resetPassword works offline with email and phone', () async {
    await signUp();
    await state.resetPassword(
      email: 'priya@example.com',
      phone: '9876543210',
      newPassword: 'resetpass789',
    );
    await state.login(email: 'priya@example.com', password: 'resetpass789');
    expect(state.user?.email, 'priya@example.com');
  });
}
