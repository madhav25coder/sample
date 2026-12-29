/// Result of heuristically parsing OCR text from a purchase receipt.
/// Every field is optional because receipts vary widely and the user can
/// correct anything on the review screen.
class ParsedReceipt {
  const ParsedReceipt({
    this.productName,
    this.brand,
    this.purchaseDate,
    this.purchasePrice,
    this.warrantyMonths,
    this.storeName,
  });

  final String? productName;
  final String? brand;
  final DateTime? purchaseDate;
  final double? purchasePrice;
  final int? warrantyMonths;
  final String? storeName;

  bool get hasAnyData =>
      (productName?.isNotEmpty ?? false) ||
      (brand?.isNotEmpty ?? false) ||
      purchaseDate != null ||
      purchasePrice != null ||
      warrantyMonths != null ||
      (storeName?.isNotEmpty ?? false);

  int get filledFieldCount {
    var count = 0;
    if (productName?.isNotEmpty ?? false) count++;
    if (brand?.isNotEmpty ?? false) count++;
    if (purchaseDate != null) count++;
    if (purchasePrice != null) count++;
    if (warrantyMonths != null) count++;
    if (storeName?.isNotEmpty ?? false) count++;
    return count;
  }

  @override
  String toString() {
    return 'ParsedReceipt(product: $productName, brand: $brand, date: '
        '$purchaseDate, price: $purchasePrice, warrantyMonths: $warrantyMonths, '
        'store: $storeName)';
  }
}
