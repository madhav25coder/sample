import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_wallet/models/service_centre.dart';
import 'package:warranty_wallet/models/user_profile.dart';
import 'package:warranty_wallet/models/warranty.dart';
import 'package:warranty_wallet/services/claim_builder.dart';
import 'package:warranty_wallet/services/notification_service.dart';

Warranty buildWarranty({
  DateTime? purchaseDate,
  DateTime? expiryDate,
  int? warrantyMonths,
  String? receiptPath,
  double purchasePrice = 50000,
  String productName = 'Galaxy S24',
  String brand = 'Samsung',
  String serialNumber = '',
  String storeName = '',
  String notes = '',
}) {
  final purchase = purchaseDate ?? DateTime(2025, 1, 1);
  final expiry = expiryDate ?? DateTime(2026, 1, 1);
  return Warranty(
    id: 7,
    userId: 1,
    productName: productName,
    brand: brand,
    category: 'Electronics',
    purchaseDate: purchase,
    purchasePrice: purchasePrice,
    warrantyMonths:
        warrantyMonths ?? (expiry.year - purchase.year) * 12 + expiry.month - purchase.month,
    expiryDate: expiry,
    storeName: storeName,
    serialNumber: serialNumber,
    notes: notes,
    receiptPath: receiptPath,
    createdAt: DateTime(2025, 1, 1, 10),
    updatedAt: DateTime(2025, 1, 1, 10),
  );
}

final UserProfile customer = UserProfile(
  id: 1,
  fullName: 'Priya Sharma',
  email: 'priya@example.com',
  phone: '9876543210',
  passwordHash: 'hash',
  passwordSalt: 'salt',
  createdAt: DateTime(2025, 1, 1),
  updatedAt: DateTime(2025, 1, 1),
);

void main() {
  group('Warranty status', () {
    final expiry = DateTime(2026, 6, 30);
    final warranty = buildWarranty(
      purchaseDate: DateTime(2025, 6, 30),
      expiryDate: expiry,
    );

    test('is active with more than 30 days remaining', () {
      expect(warranty.statusOn(DateTime(2026, 5, 29)), WarrantyStatus.active);
      expect(warranty.statusOn(DateTime(2026, 5, 30)), WarrantyStatus.active);
      expect(warranty.daysRemainingOn(DateTime(2026, 5, 30)), 31);
    });

    test('is expiring soon from 30 days left up to the expiry day', () {
      expect(
        warranty.statusOn(DateTime(2026, 5, 31)),
        WarrantyStatus.expiringSoon,
      );
      expect(warranty.daysRemainingOn(DateTime(2026, 5, 31)), 30);
      expect(
        warranty.statusOn(DateTime(2026, 6, 1)),
        WarrantyStatus.expiringSoon,
      );
      expect(warranty.daysRemainingOn(DateTime(2026, 6, 1)), 29);
      expect(
        warranty.statusOn(DateTime(2026, 6, 30)),
        WarrantyStatus.expiringSoon,
      );
      expect(warranty.daysRemainingOn(DateTime(2026, 6, 30)), 0);
    });

    test('is expired from the day after expiry', () {
      expect(warranty.statusOn(DateTime(2026, 7, 1)), WarrantyStatus.expired);
      expect(warranty.daysRemainingOn(DateTime(2026, 7, 1)), -1);
    });

    test('day counts ignore the time component', () {
      expect(warranty.daysRemainingOn(DateTime(2026, 6, 30, 23, 59)), 0);
    });
  });

  group('Warranty.progressOn', () {
    final warranty = buildWarranty(
      purchaseDate: DateTime(2026, 1, 1),
      expiryDate: DateTime(2026, 1, 11),
    );

    test('is 0 on the purchase date', () {
      expect(warranty.progressOn(DateTime(2026, 1, 1)), 0);
    });

    test('is 0.5 halfway through', () {
      expect(warranty.progressOn(DateTime(2026, 1, 6)), closeTo(0.5, 0.0001));
    });

    test('is 1 on and after the expiry date', () {
      expect(warranty.progressOn(DateTime(2026, 1, 11)), 1);
      expect(warranty.progressOn(DateTime(2026, 2, 1)), 1);
    });

    test('is clamped to 0 before the purchase date', () {
      expect(warranty.progressOn(DateTime(2025, 12, 20)), 0);
    });
  });

  group('Warranty serialization', () {
    test('round-trips through toMap/fromMap', () {
      final original = buildWarranty(
        receiptPath: 'receipt_123.jpg',
        serialNumber: 'SN-998877',
        storeName: 'Croma',
        notes: 'Keep invoice safe',
        purchasePrice: 74999.5,
      );

      final restored = Warranty.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.userId, original.userId);
      expect(restored.productName, original.productName);
      expect(restored.brand, original.brand);
      expect(restored.purchaseDate, original.purchaseDate);
      expect(restored.expiryDate, original.expiryDate);
      expect(restored.purchasePrice, original.purchasePrice);
      expect(restored.warrantyMonths, original.warrantyMonths);
      expect(restored.receiptPath, 'receipt_123.jpg');
      expect(restored.hasReceipt, isTrue);
      expect(restored.serialNumber, 'SN-998877');
      expect(restored.storeName, 'Croma');
      expect(restored.notes, 'Keep invoice safe');
    });

    test('copyWith can clear the receipt path but keeps it when omitted', () {
      final withReceipt = buildWarranty(receiptPath: 'receipt_1.jpg');
      expect(withReceipt.copyWith(productName: 'New').receiptPath, 'receipt_1.jpg');
      final cleared = withReceipt.copyWith(receiptPath: null);
      expect(cleared.receiptPath, isNull);
      expect(cleared.hasReceipt, isFalse);
    });
  });

  group('ClaimBuilder', () {
    test('newReference uses a WW-yyyyMMdd-NNNN format', () {
      expect(
        ClaimBuilder.newReference(DateTime(2026, 12, 23)),
        matches(RegExp(r'^WW-20261223-\d{4}$')),
      );
    });

    test('builds a complete claim without a service centre', () {
      final warranty = buildWarranty(
        purchaseDate: DateTime(2025, 2, 10),
        expiryDate: DateTime(2026, 2, 10),
        serialNumber: 'SN12345',
        storeName: 'Reliance Digital',
        receiptPath: 'receipt_1.jpg',
      );
      final text = ClaimBuilder.build(
        user: customer,
        warranty: warranty,
        issueDescription: 'The display flickers after 10 minutes of use.',
        reference: 'WW-20251223-4821',
        generatedAt: DateTime(2025, 12, 23),
      );

      expect(text, contains('WARRANTY CLAIM REQUEST'));
      expect(text, contains('Claim Reference : WW-20251223-4821'));
      expect(text, contains('Dear Customer Support Team,'));
      expect(text, contains('Product Name    : Galaxy S24'));
      expect(text, contains('Brand           : Samsung'));
      expect(text, contains('Serial / IMEI   : SN12345'));
      expect(text, contains('Purchase Price  : ₹50,000.00'));
      expect(text, contains('Store Name      : Reliance Digital'));
      expect(text, contains('Warranty Period : 1 year (12 months)'));
      expect(text, contains('Receipt on file : Yes'));
      expect(text, contains('Under warranty (49 day(s) remaining)'));
      expect(
        text,
        contains('The display flickers after 10 minutes of use.'),
      );
      expect(text, contains('Priya Sharma'));
      expect(text, contains('priya@example.com'));
      expect(text, contains('9876543210'));
    });

    test('addresses the claim to a selected service centre', () {
      final warranty = buildWarranty();
      final centre = ServiceCentre(
        userId: 1,
        name: 'Sai Samsung Service Centre',
        brand: 'Samsung',
        phone: '080 2345 6789',
        email: 'support@saisamsung.example',
        city: 'Bengaluru',
        address: 'MG Road',
        createdAt: DateTime(2025, 1, 1),
        updatedAt: DateTime(2025, 1, 1),
      );
      final text = ClaimBuilder.build(
        user: customer,
        warranty: warranty,
        issueDescription: 'Not switching on.',
        reference: 'WW-20251223-1111',
        generatedAt: DateTime(2025, 12, 23),
        centre: centre,
      );

      expect(text, contains('To,'));
      expect(text, contains('Sai Samsung Service Centre'));
      expect(text, contains('Samsung Authorised Service Centre'));
      expect(text, contains('Bengaluru, MG Road'));
      expect(text, contains('Phone: 080 2345 6789'));
      expect(text, contains('Email: support@saisamsung.example'));
      expect(text, contains('Dear Service Team,'));
    });

    test('marks expired warranties in the status line', () {
      final expired = buildWarranty(
        purchaseDate: DateTime(2024, 1, 1),
        expiryDate: DateTime(2025, 1, 1),
      );
      final text = ClaimBuilder.build(
        user: customer,
        warranty: expired,
        issueDescription: 'Stopped working.',
        reference: 'WW-20251223-2222',
        generatedAt: DateTime(2025, 12, 23),
      );

      expect(
        text,
        contains('Expired 356 day(s) before this claim was generated'),
      );
      expect(text, contains('Receipt on file : No'));
    });

    test('emailSubject names the brand and product', () {
      expect(
        ClaimBuilder.emailSubject(buildWarranty()),
        'Warranty Claim – Samsung Galaxy S24',
      );
    });
  });

  group('Reminder schedule', () {
    test('has three slots at 30 days, 7 days and expiry day', () {
      final warranty = buildWarranty(
        purchaseDate: DateTime(2026, 1, 1),
        expiryDate: DateTime(2026, 12, 31),
      );

      final schedule = NotificationService.reminderScheduleFor(
        warranty,
        now: DateTime(2026, 12, 20, 12),
      );

      expect(schedule, hasLength(3));
      expect(schedule[0].slot, 0);
      expect(schedule[0].date, DateTime(2026, 12, 1));
      expect(schedule[0].isPast, isTrue);
      expect(schedule[0].isApplicable, isFalse);

      expect(schedule[1].slot, 1);
      expect(schedule[1].date, DateTime(2026, 12, 24));
      expect(schedule[1].isPast, isFalse);
      expect(schedule[1].isApplicable, isTrue);

      expect(schedule[2].slot, 2);
      expect(schedule[2].date, DateTime(2026, 12, 31));
      expect(schedule[2].isPast, isFalse);
      expect(schedule[2].isApplicable, isTrue);
    });

    test('skips the 30-day reminder when it falls before purchase', () {
      final shortWarranty = buildWarranty(
        purchaseDate: DateTime(2026, 12, 20),
        expiryDate: DateTime(2026, 12, 31),
      );

      final schedule = NotificationService.reminderScheduleFor(
        shortWarranty,
        now: DateTime(2026, 12, 20, 8),
      );

      expect(schedule[0].date, DateTime(2026, 12, 1));
      expect(schedule[0].isApplicable, isFalse);
      expect(schedule[1].date, DateTime(2026, 12, 24));
      expect(schedule[1].isApplicable, isTrue);
      expect(schedule[2].date, DateTime(2026, 12, 31));
      expect(schedule[2].isApplicable, isTrue);
    });

    test('notification ids are unique per warranty and slot', () {
      expect(NotificationService.notificationId(7, 0), 70);
      expect(NotificationService.notificationId(7, 1), 71);
      expect(NotificationService.notificationId(7, 2), 72);
      expect(NotificationService.notificationId(8, 2), 82);
    });
  });
}
