import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:warranty_wallet/data/database/app_database.dart';
import 'package:warranty_wallet/data/repositories/auth_repository.dart';
import 'package:warranty_wallet/data/repositories/claim_repository.dart';
import 'package:warranty_wallet/data/repositories/service_centre_repository.dart';
import 'package:warranty_wallet/data/repositories/warranty_repository.dart';
import 'package:warranty_wallet/models/service_centre.dart';
import 'package:warranty_wallet/models/user_profile.dart';
import 'package:warranty_wallet/models/warranty.dart';
import 'package:warranty_wallet/models/warranty_claim.dart';

Warranty sampleWarranty(
  int userId, {
  String productName = 'Galaxy S24',
  DateTime? expiryDate,
  String? receiptPath,
}) {
  final purchase = DateTime(2025, 1, 1);
  return Warranty(
    userId: userId,
    productName: productName,
    brand: 'Samsung',
    category: 'Electronics',
    purchaseDate: purchase,
    purchasePrice: 74999,
    warrantyMonths: 12,
    expiryDate: expiryDate ?? DateTime(2026, 1, 1),
    storeName: 'Croma',
    receiptPath: receiptPath,
    createdAt: DateTime(2025, 1, 2, 10, 30),
    updatedAt: DateTime(2025, 1, 2, 10, 30),
  );
}

ServiceCentre sampleCentre(int userId, {String name = 'Sai Samsung Service'}) {
  return ServiceCentre(
    userId: userId,
    name: name,
    brand: 'Samsung',
    phone: '080 2345 6789',
    email: 'support@sai.example',
    city: 'Bengaluru',
    address: 'MG Road',
    notes: 'Mon-Sat, 10 AM to 7 PM',
    createdAt: DateTime(2025, 1, 2),
    updatedAt: DateTime(2025, 1, 2),
  );
}

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late AuthRepository auth;
  late WarrantyRepository warranties;
  late ServiceCentreRepository centres;
  late ClaimRepository claims;

  setUp(() {
    database = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      pathOverride: inMemoryDatabasePath,
    );
    auth = AuthRepository(database);
    warranties = WarrantyRepository(database);
    centres = ServiceCentreRepository(database);
    claims = ClaimRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<UserProfile> registerPriya() {
    return auth.register(
      fullName: 'Priya Sharma',
      email: 'Priya@Example.com',
      phone: '+91 98765 43210',
      password: 'secret123',
    );
  }

  group('AuthRepository registration and login', () {
    test('registers a user with a unique salt and hashed password', () async {
      final user = await registerPriya();

      expect(user.id, isNotNull);
      expect(user.email, 'priya@example.com');
      expect(user.phone, '+91 98765 43210');
      expect(user.passwordHash, isNotEmpty);
      expect(user.passwordHash, isNot('secret123'));
      expect(user.passwordSalt, isNotEmpty);

      final second = await auth.register(
        fullName: 'Priya Again',
        email: 'priya2@example.com',
        phone: '9876543211',
        password: 'secret123',
      );
      expect(second.passwordSalt, isNot(user.passwordSalt));
      expect(second.passwordHash, isNot(user.passwordHash));
    });

    test('logs in with a case-insensitive email', () async {
      final registered = await registerPriya();
      final loggedIn = await auth.login(
        email: '  PRIYA@example.com ',
        password: 'secret123',
      );
      expect(loggedIn.id, registered.id);
      expect(loggedIn.fullName, 'Priya Sharma');
    });

    test('rejects a wrong password with a safe message', () async {
      await registerPriya();
      await expectLater(
        auth.login(email: 'priya@example.com', password: 'wrongpass1'),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'Incorrect email or password.',
          ),
        ),
      );
    });

    test('rejects an unknown email with the same message', () async {
      await expectLater(
        auth.login(email: 'nobody@example.com', password: 'secret123'),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'Incorrect email or password.',
          ),
        ),
      );
    });

    test('rejects duplicate emails regardless of case', () async {
      await registerPriya();
      await expectLater(
        auth.register(
          fullName: 'Another Person',
          email: 'PRIYA@EXAMPLE.COM',
          phone: '9999999999',
          password: 'secret456',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'An account with this email already exists.',
          ),
        ),
      );
    });

    test('getById returns the saved profile or null', () async {
      final user = await registerPriya();
      final loaded = await auth.getById(user.id!);
      expect(loaded?.email, 'priya@example.com');
      expect(await auth.getById(9999), isNull);
    });
  });

  group('AuthRepository profile and passwords', () {
    test('updates the profile name and phone', () async {
      final user = await registerPriya();
      final updated = await auth.updateProfile(
        userId: user.id!,
        fullName: 'Priya S. Sharma',
        phone: '9123456780',
      );
      expect(updated.fullName, 'Priya S. Sharma');
      expect(updated.phone, '9123456780');
      expect(updated.email, 'priya@example.com');
    });

    test('changePassword verifies the current password and stores the new one', () async {
      final user = await registerPriya();

      await expectLater(
        auth.changePassword(
          userId: user.id!,
          currentPassword: 'notmypassword1',
          newPassword: 'newsecret456',
        ),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            'Your current password is incorrect.',
          ),
        ),
      );

      await auth.changePassword(
        userId: user.id!,
        currentPassword: 'secret123',
        newPassword: 'newsecret456',
      );

      await expectLater(
        auth.login(email: 'priya@example.com', password: 'secret123'),
        throwsA(isA<AuthException>()),
      );
      final loggedIn = await auth.login(
        email: 'priya@example.com',
        password: 'newsecret456',
      );
      expect(loggedIn.id, user.id);
    });

    test('resetPassword requires the matching registered email and phone', () async {
      await registerPriya();

      await expectLater(
        auth.resetPassword(
          email: 'priya@example.com',
          phone: '9000000000',
          newPassword: 'brandnew789',
        ),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        auth.resetPassword(
          email: 'unknown@example.com',
          phone: '9876543210',
          newPassword: 'brandnew789',
        ),
        throwsA(isA<AuthException>()),
      );

      // Phone formatting differences are ignored by comparing digits only.
      await auth.resetPassword(
        email: 'priya@example.com',
        phone: '91 98765-43210',
        newPassword: 'brandnew789',
      );
      final loggedIn = await auth.login(
        email: 'priya@example.com',
        password: 'brandnew789',
      );
      expect(loggedIn.email, 'priya@example.com');
    });
  });

  group('WarrantyRepository', () {
    test('inserts, lists, updates and deletes warranties', () async {
      final user = await registerPriya();
      final saved = await warranties.insert(sampleWarranty(user.id!));
      expect(saved.id, isNotNull);

      final selector = await warranties.insert(
        sampleWarranty(
          user.id!,
          productName: 'Front Load Washing Machine',
          expiryDate: DateTime(2027, 6, 30),
        ),
      );

      final list = await warranties.listByUser(user.id!);
      expect(list, hasLength(2));
      expect(list.map((w) => w.productName), containsAll(<String>['Galaxy S24', 'Front Load Washing Machine']));

      final loaded = await warranties.getById(saved.id!, user.id!);
      expect(loaded?.productName, 'Galaxy S24');
      expect(loaded?.purchasePrice, 74999);
      expect(loaded?.expiryDate, DateTime(2026, 1, 1));
      expect(loaded?.receiptPath, isNull);

      await warranties.update(
        loaded!.copyWith(productName: 'Galaxy S24 Ultra', receiptPath: 'r1.jpg'),
      );
      final updated = await warranties.getById(saved.id!, user.id!);
      expect(updated?.productName, 'Galaxy S24 Ultra');
      expect(updated?.receiptPath, 'r1.jpg');

      await warranties.delete(selector.id!, user.id!);
      final remaining = await warranties.listByUser(user.id!);
      expect(remaining, hasLength(1));
      expect(remaining.single.id, saved.id);
    });

    test('keeps each user\u2019s warranties separate', () async {
      final first = await registerPriya();
      final second = await auth.register(
        fullName: 'Rahul Verma',
        email: 'rahul@example.com',
        phone: '9123456789',
        password: 'secret456',
      );

      await warranties.insert(sampleWarranty(first.id!));
      await warranties.insert(sampleWarranty(second.id!, productName: 'LG TV'));

      expect((await warranties.listByUser(first.id!)).single.productName, 'Galaxy S24');
      expect((await warranties.listByUser(second.id!)).single.productName, 'LG TV');

      final firstWarranty = (await warranties.listByUser(first.id!)).single;
      await expectLater(
        warranties.update(firstWarranty.copyWith(userId: second.id!)),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects updating a warranty without an id', () async {
      final user = await registerPriya();
      await expectLater(
        warranties.update(sampleWarranty(user.id!)),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('ServiceCentreRepository', () {
    test('inserts, lists alphabetically, updates and deletes', () async {
      final user = await registerPriya();
      await centres.insert(sampleCentre(user.id!, name: 'Zenith Electronics Service'));
      final croma = await centres.insert(sampleCentre(user.id!, name: 'Croma Care'));

      var list = await centres.listByUser(user.id!);
      expect(list.map((c) => c.name).toList(), <String>[
        'Croma Care',
        'Zenith Electronics Service',
      ]);
      expect(list.first.city, 'Bengaluru');
      expect(list.first.location, 'Bengaluru, MG Road');

      await centres.update(croma.copyWith(phone: '1800 000 111', notes: 'Updated'));
      list = await centres.listByUser(user.id!);
      expect(list.first.phone, '1800 000 111');
      expect(list.first.notes, 'Updated');

      await centres.delete(croma.id!, user.id!);
      list = await centres.listByUser(user.id!);
      expect(list.single.name, 'Zenith Electronics Service');
    });
  });

  group('ClaimRepository', () {
    test('inserts, updates status and deletes claims', () async {
      final user = await registerPriya();
      final warranty = await warranties.insert(sampleWarranty(user.id!));
      final claim = await claims.insert(
        WarrantyClaim(
          userId: user.id!,
          warrantyId: warranty.id!,
          claimNumber: 'WW-20251223-1234',
          issueDescription: 'Display flickers.',
          generatedText: 'WARRANTY CLAIM REQUEST ...',
          createdAt: DateTime(2025, 12, 23, 11),
          updatedAt: DateTime(2025, 12, 23, 11),
        ),
      );
      expect(claim.id, isNotNull);
      expect(claim.status, WarrantyClaim.statusGenerated);
      expect(claim.isShared, isFalse);

      await claims.updateStatus(claim.id!, user.id!, WarrantyClaim.statusShared);
      final list = await claims.listByUser(user.id!);
      expect(list.single.status, WarrantyClaim.statusShared);
      expect(list.single.isShared, isTrue);
      expect(list.single.claimNumber, 'WW-20251223-1234');

      await claims.delete(claim.id!, user.id!);
      expect(await claims.listByUser(user.id!), isEmpty);
    });

    test('deleting a warranty cascades to its claims', () async {
      final user = await registerPriya();
      final warranty = await warranties.insert(sampleWarranty(user.id!));
      await claims.insert(
        WarrantyClaim(
          userId: user.id!,
          warrantyId: warranty.id!,
          claimNumber: 'WW-20251223-5678',
          issueDescription: 'No power.',
          generatedText: 'Claim text',
          createdAt: DateTime(2025, 12, 23),
          updatedAt: DateTime(2025, 12, 23),
        ),
      );

      await warranties.delete(warranty.id!, user.id!);
      expect(await claims.listByUser(user.id!), isEmpty);
    });
  });
}
