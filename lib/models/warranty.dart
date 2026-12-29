import '../core/constants/app_constants.dart';
import '../core/utils/date_helper.dart';

/// Computed lifecycle state of a warranty.
enum WarrantyStatus {
  active,
  expiringSoon,
  expired,
}

/// A saved product warranty.
class Warranty {
  const Warranty({
    this.id,
    required this.userId,
    required this.productName,
    required this.brand,
    required this.category,
    required this.purchaseDate,
    required this.purchasePrice,
    required this.warrantyMonths,
    required this.expiryDate,
    this.storeName = '',
    this.serialNumber = '',
    this.notes = '',
    this.receiptPath,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int userId;
  final String productName;
  final String brand;
  final String category;
  final DateTime purchaseDate;
  final double purchasePrice;

  /// Total warranty length in months (years are converted to months).
  final int warrantyMonths;
  final DateTime expiryDate;
  final String storeName;
  final String serialNumber;
  final String notes;

  /// File name (inside the app receipts directory) of the attached receipt.
  final String? receiptPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasReceipt => receiptPath != null && receiptPath!.trim().isNotEmpty;

  /// Days from [today] until expiry. 0 means it expires today, negative means
  /// it has already expired.
  int daysRemainingOn(DateTime today) =>
      AppDates.daysBetween(AppDates.dateOnly(today), expiryDate);

  WarrantyStatus statusOn(DateTime today) {
    final days = daysRemainingOn(today);
    if (days < 0) return WarrantyStatus.expired;
    if (days <= AppConstants.expiringSoonDays) {
      return WarrantyStatus.expiringSoon;
    }
    return WarrantyStatus.active;
  }

  WarrantyStatus get currentStatus => statusOn(AppDates.today());

  /// 0.0 at purchase, 1.0 at expiry. Clamped to the 0..1 range.
  double progressOn(DateTime today) {
    final start = AppDates.dateOnly(purchaseDate);
    final end = AppDates.dateOnly(expiryDate);
    final total = AppDates.daysBetween(start, end);
    if (total <= 0) return 1;
    final elapsed = AppDates.daysBetween(start, AppDates.dateOnly(today));
    return (elapsed / total).clamp(0.0, 1.0);
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'user_id': userId,
      'product_name': productName,
      'brand': brand,
      'category': category,
      'purchase_date': AppDates.toIsoDate(purchaseDate),
      'purchase_price': purchasePrice,
      'warranty_months': warrantyMonths,
      'expiry_date': AppDates.toIsoDate(expiryDate),
      'store_name': storeName,
      'serial_number': serialNumber,
      'notes': notes,
      'receipt_path': receiptPath,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory Warranty.fromMap(Map<String, Object?> map) {
    final purchase = AppDates.tryParseIsoDate(map['purchase_date'] as String?) ??
        AppDates.today();
    final expiry = AppDates.tryParseIsoDate(map['expiry_date'] as String?) ??
        AppDates.addMonths(purchase, 12);
    return Warranty(
      id: map['id'] as int?,
      userId: (map['user_id'] as num?)?.toInt() ?? 0,
      productName: (map['product_name'] as String?) ?? '',
      brand: (map['brand'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Other',
      purchaseDate: purchase,
      purchasePrice: (map['purchase_price'] as num?)?.toDouble() ?? 0,
      warrantyMonths: (map['warranty_months'] as num?)?.toInt() ?? 0,
      expiryDate: expiry,
      storeName: (map['store_name'] as String?) ?? '',
      serialNumber: (map['serial_number'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      receiptPath: map['receipt_path'] as String?,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  static const Object _unset = Object();

  Warranty copyWith({
    int? id,
    int? userId,
    String? productName,
    String? brand,
    String? category,
    DateTime? purchaseDate,
    double? purchasePrice,
    int? warrantyMonths,
    DateTime? expiryDate,
    String? storeName,
    String? serialNumber,
    String? notes,
    Object? receiptPath = _unset,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Warranty(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      productName: productName ?? this.productName,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      warrantyMonths: warrantyMonths ?? this.warrantyMonths,
      expiryDate: expiryDate ?? this.expiryDate,
      storeName: storeName ?? this.storeName,
      serialNumber: serialNumber ?? this.serialNumber,
      notes: notes ?? this.notes,
      receiptPath: identical(receiptPath, _unset)
          ? this.receiptPath
          : receiptPath as String?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
