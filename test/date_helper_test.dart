import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_wallet/core/utils/date_helper.dart';
import 'package:warranty_wallet/core/utils/validators.dart';

void main() {
  group('AppDates.addMonths', () {
    test('adds whole months', () {
      expect(
        AppDates.addMonths(DateTime(2025, 1, 15), 12),
        DateTime(2026, 1, 15),
      );
    });

    test('clamps 31 Jan + 1 month to 28 Feb in a non-leap year', () {
      expect(
        AppDates.addMonths(DateTime(2025, 1, 31), 1),
        DateTime(2025, 2, 28),
      );
    });

    test('clamps 31 Jan + 1 month to 29 Feb in a leap year', () {
      expect(
        AppDates.addMonths(DateTime(2024, 1, 31), 1),
        DateTime(2024, 2, 29),
      );
    });

    test('clamps 31 Aug + 6 months to end of February', () {
      expect(
        AppDates.addMonths(DateTime(2025, 8, 31), 6),
        DateTime(2026, 2, 28),
      );
    });

    test('rolls over into the next year', () {
      expect(
        AppDates.addMonths(DateTime(2025, 11, 30), 3),
        DateTime(2026, 2, 28),
      );
    });

    test('zero months keeps the same date', () {
      expect(
        AppDates.addMonths(DateTime(2025, 3, 31), 0),
        DateTime(2025, 3, 31),
      );
    });
  });

  group('AppDates.daysBetween', () {
    test('ignores the time of day', () {
      expect(
        AppDates.daysBetween(
          DateTime(2025, 5, 1, 23, 59),
          DateTime(2025, 5, 1, 0, 1),
        ),
        0,
      );
    });

    test('counts days across a month boundary', () {
      expect(
        AppDates.daysBetween(DateTime(2025, 1, 31), DateTime(2025, 2, 2)),
        2,
      );
    });

    test('is negative when the target is earlier', () {
      expect(
        AppDates.daysBetween(DateTime(2025, 2, 2), DateTime(2025, 1, 31)),
        -2,
      );
    });
  });

  group('ISO date helpers', () {
    test('toIsoDate pads month and day', () {
      expect(AppDates.toIsoDate(DateTime(2025, 3, 7, 14, 30)), '2025-03-07');
    });

    test('tryParseIsoDate parses a date-only string', () {
      expect(AppDates.tryParseIsoDate('2025-03-07'), DateTime(2025, 3, 7));
    });

    test('tryParseIsoDate rejects empty or garbage values', () {
      expect(AppDates.tryParseIsoDate(null), isNull);
      expect(AppDates.tryParseIsoDate(''), isNull);
      expect(AppDates.tryParseIsoDate('not a date'), isNull);
    });
  });

  group('AppDates.relativeDaysLabel', () {
    test('formats negative, zero and positive day counts', () {
      expect(AppDates.relativeDaysLabel(-1), 'Expired yesterday');
      expect(AppDates.relativeDaysLabel(-5), 'Expired 5 days ago');
      expect(AppDates.relativeDaysLabel(0), 'Expires today');
      expect(AppDates.relativeDaysLabel(1), 'Expires tomorrow');
      expect(AppDates.relativeDaysLabel(10), '10 days left');
    });
  });

  group('Formatters', () {
    test('months describes durations', () {
      expect(Formatters.months(12), '1 year');
      expect(Formatters.months(18), '1 year 6 months');
      expect(Formatters.months(6), '6 months');
      expect(Formatters.months(1), '1 month');
      expect(Formatters.months(0), '0 months');
      expect(Formatters.months(24), '2 years');
    });

    test('dialablePhone keeps a leading plus and digits only', () {
      expect(Formatters.dialablePhone('+91 98765 43210'), '+919876543210');
      expect(Formatters.dialablePhone('(080) 2345-6789'), '08023456789');
    });

    test('digitsOnly strips every non-digit', () {
      expect(Formatters.digitsOnly('+91-98765 43210'), '919876543210');
    });

    test('currency uses the rupee symbol with Indian digit grouping', () {
      expect(Formatters.currency(123456.5), '₹1,23,456.50');
      expect(Formatters.currency(50000, decimals: false), '₹50,000');
    });

    test('compactCurrency abbreviates lakhs and crores', () {
      expect(Formatters.compactCurrency(5000), '₹5,000');
      expect(Formatters.compactCurrency(100000), '₹1 L');
      expect(Formatters.compactCurrency(250000), '₹2.5 L');
      expect(Formatters.compactCurrency(15000000), '₹1.5 Cr');
    });
  });

  group('Validators', () {
    test('fullName requires 2 to 60 characters', () {
      expect(Validators.fullName('Priya'), isNull);
      expect(Validators.fullName('  '), isNotNull);
      expect(Validators.fullName('A'), isNotNull);
      expect(Validators.fullName('A' * 61), isNotNull);
    });

    test('email accepts common formats and rejects malformed input', () {
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email(' User.Name+warranty@example.co.in '), isNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('user@'), isNotNull);
      expect(Validators.email('user.example.com'), isNotNull);
    });

    test('phone requires 10 to 15 digits and only valid characters', () {
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('+91 98765 43210'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('9876543210a'), isNotNull);
      expect(Validators.phone(''), isNotNull);
    });

    test('password requires 8+ characters with a letter and a number', () {
      expect(Validators.password('secret123'), isNull);
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password(''), isNotNull);
    });

    test('price accepts formatted amounts and rejects invalid values', () {
      expect(Validators.price('1,23,456.50'), isNull);
      expect(Validators.price('499'), isNull);
      expect(Validators.price('0'), isNotNull);
      expect(Validators.price('-5'), isNotNull);
      expect(Validators.price('abc'), isNotNull);
      expect(Validators.price(''), isNotNull);
      expect(Validators.price('100000001'), isNotNull);
    });

    test('optionalEmail allows blank and validates non-empty input', () {
      expect(Validators.optionalEmail(''), isNull);
      expect(Validators.optionalEmail(null), isNull);
      expect(Validators.optionalEmail('support@example.com'), isNull);
      expect(Validators.optionalEmail('not-an-email'), isNotNull);
    });

    test('positiveWholeNumber respects bounds', () {
      expect(
        Validators.positiveWholeNumber('12', field: 'Warranty months'),
        isNull,
      );
      expect(
        Validators.positiveWholeNumber('abc', field: 'Warranty months'),
        isNotNull,
      );
      expect(
        Validators.positiveWholeNumber('0', field: 'Warranty months'),
        isNotNull,
      );
      expect(
        Validators.positiveWholeNumber('1001', field: 'Warranty months'),
        isNotNull,
      );
    });

    test('centreName requires at least 2 characters', () {
      expect(Validators.centreName('Sai Samsung Service'), isNull);
      expect(Validators.centreName(' '), isNotNull);
      expect(Validators.centreName('A'), isNotNull);
    });
  });
}
