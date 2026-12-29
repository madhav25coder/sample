import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_wallet/services/receipt_parser.dart';

void main() {
  group('ReceiptParser.parse', () {
    test('returns an empty result for blank text', () {
      final parsed = ReceiptParser.parse('   \n  ');
      expect(parsed.hasAnyData, isFalse);
      expect(parsed.filledFieldCount, 0);
    });

    test('extracts fields from an electronics store invoice', () {
      const rawText = '''
Croma Electronics
Store: Croma, Koramangala
GSTIN: 29AABCC1234D1Z5
Invoice No: INV-2041
Date: 15/01/2026
Samsung Galaxy S24 Ultra 5G (12GB + 256GB)
HSN: 85171300   Qty: 1   Rate: 1,29,999.00
Sub Total 1,29,999.00
CGST 9% 11,699.91
SGST 9% 11,699.91
Grand Total ₹1,53,398.82
Warranty: 12 months
Thank you for shopping!
''';

      final parsed = ReceiptParser.parse(rawText);

      expect(parsed.brand, 'Samsung');
      expect(parsed.productName, 'Samsung Galaxy S24 Ultra 5G (12GB + 256GB)');
      expect(parsed.storeName, 'Croma Electronics');
      expect(parsed.purchaseDate, DateTime(2026, 1, 15));
      expect(parsed.purchasePrice, closeTo(153398.82, 0.001));
      expect(parsed.warrantyMonths, 12);
      expect(parsed.filledFieldCount, 6);
      expect(parsed.hasAnyData, isTrue);
    });

    test('reads a day-month-year date and per-unit price on a TV bill', () {
      const rawText = '''
Flipkart
Order ID: OD123456
Sony Bravia 55 inch 4K Ultra HD LED TV
Price: ₹79,990.00
Invoice Date: 03-Feb-2026
1 Year Warranty
''';

      final parsed = ReceiptParser.parse(rawText);

      expect(parsed.brand, 'Sony');
      expect(parsed.productName, 'Sony Bravia 55 inch 4K Ultra HD LED TV');
      expect(parsed.purchaseDate, DateTime(2026, 2, 3));
      expect(parsed.purchasePrice, closeTo(79990.00, 0.001));
      expect(parsed.warrantyMonths, 12);
    });

    test('handles 24 months warranty written in months', () {
      const rawText = '''
Reliance Digital
LG 1.5 Ton 5 Star Split AC
Invoice Date: 20.03.2026
Total Amount: Rs. 42,500.00
Warranty: 24 Months
''';

      final parsed = ReceiptParser.parse(rawText);

      expect(parsed.brand, 'LG');
      expect(parsed.productName, contains('Split AC'));
      expect(parsed.purchaseDate, DateTime(2026, 3, 20));
      expect(parsed.purchasePrice, closeTo(42500.00, 0.001));
      expect(parsed.warrantyMonths, 24);
    });

    test('prefers the grand total over the sub total', () {
      const rawText = '''
Samsung 55 inch LED TV
Sub Total 40,000.00
Discount 2,000.00
Grand Total 45,000.00
''';

      final parsed = ReceiptParser.parse(rawText);

      expect(parsed.purchasePrice, closeTo(45000.00, 0.001));
    });

    test('reads warranty duration written as years or on a separate line', () {
      final years = ReceiptParser.parse('Warranty: 2 Years\n');
      expect(years.warrantyMonths, 24);

      const separateLine = '''
Apple iPhone 15
Warranty
6 months
''';
      final parsed = ReceiptParser.parse(separateLine);
      expect(parsed.warrantyMonths, 6);
    });

    test('returns nulls for text that contains no receipt details', () {
      final parsed = ReceiptParser.parse('Hello there\nHow are you today');
      expect(parsed.brand, isNull);
      expect(parsed.purchaseDate, isNull);
      expect(parsed.purchasePrice, isNull);
      expect(parsed.warrantyMonths, isNull);
    });

    test('ignores an implausible numeric date like 31/02/2026', () {
      const rawText = '''
Croma
Date: 31/02/2026
Sony Speaker
''';
      final parsed = ReceiptParser.parse(rawText);
      expect(parsed.purchaseDate, isNull);
    });
  });
}
