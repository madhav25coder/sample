import 'dart:math';

import '../core/utils/date_helper.dart';
import '../models/service_centre.dart';
import '../models/user_profile.dart';
import '../models/warranty.dart';

/// Builds a clear, complete warranty claim request that can be shared by
/// email, WhatsApp or any other app.
class ClaimBuilder {
  const ClaimBuilder._();

  /// Generates a human-readable reference such as `WW-20261223-4821`.
  static String newReference([DateTime? now]) {
    final date = now ?? DateTime.now();
    final stamp = '${date.year.toString().padLeft(4, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';
    final random = Random().nextInt(9000) + 1000;
    return 'WW-$stamp-$random';
  }

  /// Email subject line for the generated claim.
  static String emailSubject(Warranty warranty) {
    return 'Warranty Claim – ${warranty.brand} ${warranty.productName}';
  }

  static String build({
    required UserProfile user,
    required Warranty warranty,
    required String issueDescription,
    required String reference,
    required DateTime generatedAt,
    ServiceCentre? centre,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('WARRANTY CLAIM REQUEST');
    buffer.writeln('==============================');
    buffer.writeln('Claim Reference : $reference');
    buffer.writeln('Date Generated  : ${AppDates.formatDate(generatedAt)}');
    buffer.writeln();

    if (centre != null) {
      buffer.writeln('To,');
      buffer.writeln(centre.name);
      if (centre.brand.trim().isNotEmpty) {
        buffer.writeln('${centre.brand.trim()} Authorised Service Centre');
      }
      final location = centre.location;
      if (location.isNotEmpty) buffer.writeln(location);
      if (centre.phone.trim().isNotEmpty) {
        buffer.writeln('Phone: ${centre.phone.trim()}');
      }
      if (centre.email.trim().isNotEmpty) {
        buffer.writeln('Email: ${centre.email.trim()}');
      }
      buffer.writeln();
      buffer.writeln('Dear Service Team,');
    } else {
      buffer.writeln('Dear Customer Support Team,');
    }
    buffer.writeln();
    buffer.writeln(
      'I would like to raise a warranty claim for the product detailed below. '
      'The purchase and warranty details are listed here, and I can provide '
      'the purchase receipt for verification.',
    );
    buffer.writeln();

    buffer.writeln('PRODUCT DETAILS');
    buffer.writeln('-------------------------------');
    buffer.writeln('Product Name    : ${warranty.productName}');
    buffer.writeln('Brand           : ${warranty.brand}');
    buffer.writeln('Category        : ${warranty.category}');
    if (warranty.serialNumber.trim().isNotEmpty) {
      buffer.writeln('Serial / IMEI   : ${warranty.serialNumber.trim()}');
    }
    buffer.writeln();
    buffer.writeln('PURCHASE & WARRANTY DETAILS');
    buffer.writeln('-------------------------------');
    buffer.writeln(
      'Purchase Date   : ${AppDates.formatDate(warranty.purchaseDate)}',
    );
    buffer.writeln(
      'Purchase Price  : ${Formatters.currency(warranty.purchasePrice)}',
    );
    if (warranty.storeName.trim().isNotEmpty) {
      buffer.writeln('Store Name      : ${warranty.storeName.trim()}');
    }
    buffer.writeln(
      'Warranty Period : ${Formatters.months(warranty.warrantyMonths)} '
      '(${warranty.warrantyMonths} months)',
    );
    buffer.writeln(
      'Expiry Date     : ${AppDates.formatDate(warranty.expiryDate)}',
    );
    buffer.writeln(
      'Status          : ${_statusLabel(warranty, generatedAt)}',
    );
    buffer.writeln(
      'Receipt on file : ${warranty.hasReceipt ? 'Yes (stored in WarrantyWallet)' : 'No'}',
    );
    buffer.writeln();

    buffer.writeln('ISSUE DESCRIPTION');
    buffer.writeln('-------------------------------');
    buffer.writeln(issueDescription.trim());
    buffer.writeln();

    buffer.writeln('CUSTOMER DETAILS');
    buffer.writeln('-------------------------------');
    buffer.writeln('Name            : ${user.fullName}');
    buffer.writeln('Email           : ${user.email}');
    buffer.writeln('Phone           : ${user.phone}');
    buffer.writeln();
    buffer.writeln(
      'I request you to inspect the product and repair or replace it under '
      'the applicable warranty terms. Please let me know if any further '
      'information or documents are required.',
    );
    buffer.writeln();
    buffer.writeln('Thank you,');
    buffer.writeln(user.fullName);
    buffer.writeln(user.phone);
    return buffer.toString().trimRight();
  }

  static String _statusLabel(Warranty warranty, DateTime generatedAt) {
    final days = warranty.daysRemainingOn(generatedAt);
    if (days < 0) {
      return 'Expired ${days.abs()} day(s) before this claim was generated';
    }
    if (days == 0) return 'Expires today';
    return 'Under warranty ($days day(s) remaining)';
  }
}
