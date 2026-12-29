import '../models/parsed_receipt.dart';

/// Heuristic parser that turns raw OCR text from an Indian retail receipt into
/// structured warranty fields. OCR output is noisy, so the result is always
/// treated as a suggestion that the user can edit before saving.
class ReceiptParser {
  const ReceiptParser._();

  static ParsedReceipt parse(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return const ParsedReceipt();

    final lines = trimmed
        .split(RegExp(r'\r?\n'))
        .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final brand = _extractBrand(lines, trimmed);
    return ParsedReceipt(
      productName: _extractProductName(lines, brand),
      brand: brand,
      purchaseDate: _extractDate(lines),
      purchasePrice: _extractPrice(lines),
      warrantyMonths: _extractWarrantyMonths(lines),
      storeName: _extractStoreName(lines),
    );
  }

  // ---------------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------------

  static const List<String> _brands = <String>[
    'Samsung', 'Apple', 'Sony', 'LG', 'Whirlpool', 'Bosch', 'Siemens', 'IFB',
    'Haier', 'Panasonic', 'Philips', 'Dell', 'HP', 'Lenovo', 'Asus', 'Acer',
    'OnePlus', 'Xiaomi', 'Redmi', 'Realme', 'Oppo', 'Vivo', 'Motorola', 'Nokia',
    'Google', 'Nothing', 'Boat', 'JBL', 'Sennheiser', 'Logitech', 'Canon',
    'Nikon', 'Epson', 'Brother', 'TCL', 'Godrej', 'Voltas', 'Blue Star',
    'Daikin', 'Hitachi', 'Carrier', 'Crompton', 'Bajaj', 'Preethi', 'Butterfly',
    'Pigeon', 'Havells', 'Orient', 'V-Guard', 'Microtek', 'Luminous', 'Exide',
    'Amaron', 'Honda', 'TVS', 'Hero', 'Royal Enfield', 'Yamaha', 'Suzuki',
    'Hyundai', 'Tata', 'Mahindra', 'Kenstar', 'Usha', 'Morphy Richards',
    'Inalsa', 'Wonderchef', 'Agaro', 'Wipro', 'Syska', 'Mi', 'Compaq',
    'Microsoft', 'Xbox', 'PlayStation', 'Nintendo', 'Garmin', 'Fitbit', 'Noise',
    'Fire-Boltt', 'Boult', 'iQOO', 'Poco', 'Honor', 'Tecno', 'Infinix', 'Lava',
    'Micromax', 'Milton', 'Cello', 'Prestige', 'Hawkins', 'Kaff', 'Faber',
    'Glen', 'Elica', 'BlueStar',
  ];

  /// Common words that are also brands; only trust them when the receipt
  /// clearly looks like a product receipt.
  static const Set<String> _ambiguousBrands = <String>{
    'apple', 'google', 'tata', 'hero', 'bajaj', 'carrier', 'orient', 'nothing',
    'pigeon', 'mi',
  };

  static String? _extractBrand(List<String> lines, String rawText) {
    final looksLikeProductReceipt = _productKeywords.hasMatch(rawText);
    String? bestBrand;
    int bestLine = 1 << 30;
    int bestStart = 1 << 30;
    int bestLength = -1;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      for (final brand in _brands) {
        if (!looksLikeProductReceipt &&
            _ambiguousBrands.contains(brand.toLowerCase())) {
          continue;
        }
        final alias = brand == 'BlueStar' ? 'Blue Star' : brand;
        final pattern = alias
            .split(RegExp(r'\s+'))
            .map(RegExp.escape)
            .join(r'\s+');
        final match = RegExp('\\b$pattern\\b', caseSensitive: false)
            .firstMatch(line);
        if (match == null) continue;
        final isBetter = i < bestLine ||
            (i == bestLine && match.start < bestStart) ||
            (i == bestLine &&
                match.start == bestStart &&
                alias.length > bestLength);
        if (isBetter) {
          bestBrand = brand == 'BlueStar' ? 'Blue Star' : brand;
          bestLine = i;
          bestStart = match.start;
          bestLength = alias.length;
        }
      }
    }
    return bestBrand;
  }

  // ---------------------------------------------------------------------------
  // Product name
  // ---------------------------------------------------------------------------

  static final RegExp _productKeywords = RegExp(
    r'\b(?:television|smart\s*tv|led\s*tv|oled|qled|uhd\s*tv|tv|refrigerator|fridge|'
    r'washing\s*machine|washer|dryer|air\s*conditioner|split\s*ac|window\s*ac|ac|'
    r'inverter|air\s*cooler|cooler|laptop|notebook|desktop|computer|monitor|printer|'
    r'scanner|smartphone|mobile\s*phone|mobile|cell\s*phone|tablet|ipad|iphone|'
    r'macbook|smartwatch|smart\s*watch|fitness\s*band|earbuds|earphones|headphones|'
    r'headset|speaker|soundbar|home\s*theatre|home\s*theater|camera|dslr|camcorder|'
    r'microwave|oven|toaster|mixer\s*grinder|mixer|grinder|blender|juicer|kettle|'
    r'coffee\s*maker|induction|hob|chimney|cooktop|dishwasher|ceiling\s*fan|'
    r'table\s*fan|fan|air\s*purifier|water\s*purifier|purifier|vacuum\s*cleaner|'
    r'vacuum|iron|hair\s*dryer|trimmer|shaving|keyboard|mouse|router|modem|'
    r'hard\s*disk|hard\s*drive|ssd|pen\s*drive|power\s*bank|charger|battery|'
    r'tyre|tire|bicycle|cycle|scooter|motorcycle|bike|car|sofa|mattress|chair|'
    r'table|bed|wardrobe|recliner|shoes?|sneakers|jacket|watch)\b',
    caseSensitive: false,
  );

  static final RegExp _excludedProductLine = RegExp(
    r'tax\s*invoice|cash\s*memo|retail\s*invoice|invoice\s*(no|#|number|date|id)|'
    r'bill\s*(no|#|number|date)|receipt|gstin|gst\s*no|pan\s*no|'
    r'phone|mobile\s*(no|number)?\s*[:.]|mob\s*[:.]|tel\s*[:.]|email|e-mail|'
    r'www\.|https?://|address|customer\s*(care|name|copy)|thank\s*you|'
    r'visit\s*again|terms\s*(&|and)\s*conditions|subject\s*to|original\s*for|'
    r'duplicate\s*for|authori[sz]ed\s*signatory|grand\s*total|sub\s*-?\s*total|'
    r'\btotal\b|\bdiscount\b|\bcgst\b|\bsgst\b|\bigst\b|\bhsn\b|\bsac\s*code\b|'
    r'\bqty\b|\bquantity\b|\brate\b|\bamount\b|warrant|guarant|warrent|'
    r'serial\s*(no|number)|imei|date\s*[:.]|order\s*(no|id)|'
    r'ship(ping)?\s*(to|address)|billing\s*address|delivery\s*address|'
    r'store\s*manager|signature|generated\s*on|computer\s*generated|'
    r'page\s*\d|opening\s*time|closing\s*time|happy\s*shopping',
    caseSensitive: false,
  );

  static String? _extractProductName(List<String> lines, String? brand) {
    // Pass 1: a line containing a clear product keyword.
    for (final line in lines) {
      if (_excludedProductLine.hasMatch(line)) continue;
      if (line.length < 3) continue;
      if (!_productKeywords.hasMatch(line)) continue;
      // Lines like "Mobile No: ..." are already excluded; also skip lines
      // that are clearly just the store name.
      final cleaned = _cleanProductLine(line, brand);
      if (cleaned.length >= 3) return cleaned;
    }

    // Pass 2: fallback for receipts that only mention a model line, e.g.
    // "Samsung Galaxy S24 Ultra 256GB".
    if (brand != null) {
      for (final line in lines) {
        if (_excludedProductLine.hasMatch(line)) continue;
        if (line.length < 6 || line.length > 90) continue;
        if (!RegExp('\\b${RegExp.escape(brand)}\\b', caseSensitive: false)
            .hasMatch(line)) {
          continue;
        }
        // Avoid picking the store's own name (usually has no digits).
        if (!RegExp(r'\d').hasMatch(line)) continue;
        final cleaned = _cleanProductLine(line, brand);
        if (cleaned.length >= 6) return cleaned;
      }
    }
    return null;
  }

  static String _cleanProductLine(String line, String? brand) {
    var value = line.trim();
    value = value.replaceFirst(
      RegExp(r'^\s*(?:\d{1,2}[.)]|[-•*])\s*'),
      '',
    );
    value = value.replaceFirst(RegExp(r'^\s*\d{1,2}\s*[xX*]\s+'), '');
    value = value.replaceFirst(
      RegExp(r'^\s*(?:description|item|product|particulars)\s*[:\-]\s*',
          caseSensitive: false),
      '',
    );
    // Strip a trailing price only when it looks like a price (currency prefix,
    // thousands separators or two decimal places). This keeps model numbers
    // such as "55" or "S24" intact.
    value = value.replaceFirst(
      RegExp(
        r'\s+(?:(?:rs\.?|inr)\s*|₹\s*)?(?:\d{1,3}(?:,\d{2,3})+|\d+\.\d{2})\s*$',
        caseSensitive: false,
      ),
      '',
    );
    value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    value = value.replaceAll(RegExp(r'^[\-:.,]+|[\-:.,]+$'), '').trim();
    if (value.length > 90) {
      final cut = value.substring(0, 90);
      final lastSpace = cut.lastIndexOf(' ');
      value = (lastSpace > 40 ? cut.substring(0, lastSpace) : cut).trim();
    }
    return value;
  }

  // ---------------------------------------------------------------------------
  // Store name
  // ---------------------------------------------------------------------------

  static final RegExp _storeKeywords = RegExp(
    r'\b(?:reliance\s+digital|croma|vijay\s+sales|pai\s+international|'
    r'sangeetha\s+mobiles|poorvika|vasanth\s*&\s*co|saravana\s+stores|flipkart|'
    r'amazon(?:\.in)?|myntra|ajio|meesho|nykaa|decathlon|titan|bata|liberty|'
    r'd-?mart|dmart|big\s*bazaar|more\s+supermarket|reliance\s+trends|'
    r'retail|electronics|electricals|appliances|enterprises|traders|agencies|'
    r'mart|mall|store|showroom|digital|mobiles|computers?|infotech|world|'
    r'centre|center|bazaar|supermarket|hypermarket)\b',
    caseSensitive: false,
  );

  static String? _extractStoreName(List<String> lines) {
    for (final line in lines) {
      if (_excludedProductLine.hasMatch(line)) continue;
      if (line.length < 3 || line.length > 60) continue;
      // Skip product lines; they are not the store name.
      if (_productKeywords.hasMatch(line) && !_storeKeywords.hasMatch(line)) {
        continue;
      }
      if (_productKeywords.hasMatch(line) &&
          RegExp(r'\d').hasMatch(line) &&
          !_storeKeywords.hasMatch(line)) {
        continue;
      }
      if (!_storeKeywords.hasMatch(line)) continue;
      if (RegExp(r'\d{2,}').hasMatch(line)) continue; // phone / GST / pincode
      var value = line
          .replaceFirst(
            RegExp(r'^\s*(?:store\s*name|store|from|seller|sold\s*by)\s*[:\-]\s*',
                caseSensitive: false),
            '',
          )
          .trim();
      value = value.replaceAll(RegExp(r'\s+'), ' ');
      if (value.length < 3) continue;
      // A product line such as "Samsung 55 inch LED TV" could match "TV"? No,
      // but a line like "Croma Electronics" should be treated as store.
      if (RegExp(r'\b(?:led|smart)\s+tv\b', caseSensitive: false)
          .hasMatch(value)) {
        continue;
      }
      return _smartTitleCase(value);
    }
    return null;
  }

  static String _smartTitleCase(String value) {
    final hasLower = RegExp(r'[a-z]').hasMatch(value);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    if (hasLower && hasUpper) return value; // already mixed case
    if (hasLower && !hasUpper) {
      // lowercase line: title case it
    }
    return value
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          if (word == '&' || word == 'AND') return word == 'AND' ? 'and' : word;
          final lower = word.toLowerCase();
          return lower[0].toUpperCase() + lower.substring(1);
        })
        .join(' ');
  }

  // ---------------------------------------------------------------------------
  // Purchase date
  // ---------------------------------------------------------------------------

  static const Map<String, int> _monthNumbers = <String, int>{
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  static DateTime? _extractDate(List<String> lines) {
    final keyword = RegExp(
      r'\b(?:date|dated|dt)\b|invoice\s*date|bill\s*date|purchase\s*date',
      caseSensitive: false,
    );
    final ordered = <String>[
      ...lines.where(keyword.hasMatch),
      ...lines.where((line) => !keyword.hasMatch(line)),
    ];
    for (final line in ordered) {
      final parsed = _dateFromLine(line);
      if (parsed != null) return parsed;
    }
    return null;
  }

  static DateTime? _dateFromLine(String line) {
    // 1) ISO-like: 2026-01-15 or 2026/01/15
    var match = RegExp(r'\b(20\d{2})[\/\-.](\d{1,2})[\/\-.](\d{1,2})\b')
        .firstMatch(line);
    if (match != null) {
      final parsed = _validDate(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      );
      if (parsed != null) return parsed;
    }

    // 2) Day-first numeric: 15/01/2026, 15-01-26, 15.01.2026
    match = RegExp(r'\b(\d{1,2})[\/\-.](\d{1,2})[\/\-.](\d{2,4})\b')
        .firstMatch(line);
    if (match != null) {
      final a = int.parse(match.group(1)!);
      final b = int.parse(match.group(2)!);
      var year = int.parse(match.group(3)!);
      if (year < 100) year += year < 50 ? 2000 : 1900;
      // Indian receipts are day-first. Handle obvious US-style month-first
      // dates gracefully when the second number cannot be a month.
      final day = a > 12 ? a : (b > 12 ? b : a);
      final month = a > 12 ? b : (b > 12 ? a : b);
      final parsed = _validDate(year, month, day);
      if (parsed != null) return parsed;
    }

    // 3) 15 Jan 2026 / 15-Jan-26 / 15th January, 2026
    match = RegExp(
      r'\b(\d{1,2})(?:st|nd|rd|th)?[\s\-./]+([A-Za-z]{3,9})[,.\s\-/]+(\d{2,4})\b',
    ).firstMatch(line);
    if (match != null) {
      final month = _monthNumbers[match.group(2)!.toLowerCase().substring(0, 3)];
      if (month != null) {
        var year = int.parse(match.group(3)!);
        if (year < 100) year += year < 50 ? 2000 : 1900;
        final parsed = _validDate(year, month, int.parse(match.group(1)!));
        if (parsed != null) return parsed;
      }
    }

    // 4) Jan 15, 2026 / January 15 2026
    match = RegExp(
      r'\b([A-Za-z]{3,9})[\s\-./]+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{2,4})\b',
    ).firstMatch(line);
    if (match != null) {
      final month = _monthNumbers[match.group(1)!.toLowerCase().substring(0, 3)];
      if (month != null) {
        var year = int.parse(match.group(3)!);
        if (year < 100) year += year < 50 ? 2000 : 1900;
        final parsed = _validDate(year, month, int.parse(match.group(2)!));
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static DateTime? _validDate(int year, int month, int day) {
    if (year < 2000 || year > DateTime.now().year + 1) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  // ---------------------------------------------------------------------------
  // Purchase price
  // ---------------------------------------------------------------------------

  static final RegExp _amountRegex = RegExp(
    r'(?:(?:₹|rs\.?|inr|\$)\s*)?(\d{1,3}(?:,\d{2,3})+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static List<double> _amountsInLine(String line) {
    final values = <double>[];
    for (final match in _amountRegex.allMatches(line)) {
      final raw = match.group(1)!.replaceAll(',', '');
      final value = double.tryParse(raw);
      if (value != null) values.add(value);
    }
    return values;
  }

  static double? _extractPrice(List<String> lines) {
    final groups = <RegExp>[
      RegExp(
        r'grand\s*total|total\s*amount|amount\s*payable|net\s*payable|'
        r'net\s*amount|total\s*payable|amount\s*paid|bill\s*total|invoice\s*total|'
        r'final\s*total|total\s*invoice\s*value|total\s*value',
        caseSensitive: false,
      ),
      RegExp(r'\btotal\b', caseSensitive: false),
      RegExp(r'sub\s*-?\s*total', caseSensitive: false),
      RegExp(r'₹|\brs\.?\b|\binr\b|\$', caseSensitive: false),
    ];

    for (var groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      for (final line in lines) {
        if (!groups[groupIndex].hasMatch(line)) continue;
        final lower = line.toLowerCase();
        if (groupIndex == 0 &&
            RegExp(r'\b(?:cgst|sgst|igst|tax|discount|savings?)\b')
                .hasMatch(lower)) {
          continue;
        }
        if (groupIndex == 1) {
          if (lower.contains('subtotal') ||
              lower.contains('sub total') ||
              lower.contains('sub-total')) {
            continue;
          }
          if (RegExp(r'\b(?:items?|qty|quantity|savings?|discount|tax|gst)\b')
              .hasMatch(lower)) {
            continue;
          }
        }
        if (groupIndex == 2 &&
            RegExp(r'\b(?:tax|gst|discount)\b').hasMatch(lower)) {
          continue;
        }
        final amounts = _amountsInLine(line);
        if (amounts.isEmpty) continue;
        final value = amounts.last;
        if (value > 0 && value <= 100000000) return value;
      }
    }

    // Last resort: largest price-looking number (decimal or thousands comma)
    // outside known non-price contexts.
    double? best;
    final excludedContext = RegExp(
      r'gstin|gst\s*no|pan\b|phone|mobile|mob\b|tel\b|invoice\s*no|bill\s*no|'
      r'hsn|sac\b|pin\s*code|pincode|date|imei|serial',
      caseSensitive: false,
    );
    for (final line in lines) {
      if (excludedContext.hasMatch(line)) continue;
      for (final match in _amountRegex.allMatches(line)) {
        final raw = match.group(1)!;
        final isPriceLike = raw.contains('.') || raw.contains(',');
        if (!isPriceLike) continue;
        final value = double.tryParse(raw.replaceAll(',', ''));
        if (value == null || value <= 0 || value > 100000000) continue;
        if (best == null || value > best) best = value;
      }
    }
    return best;
  }

  // ---------------------------------------------------------------------------
  // Warranty duration
  // ---------------------------------------------------------------------------

  static final RegExp _warrantyKeyword =
      RegExp(r'warrant|guarant|warrent', caseSensitive: false);

  static final RegExp _durationRegex = RegExp(
    r'(\d{1,3}(?:\.\d+)?)\s*[-+]?\s*(years?|yrs?|y|months?|mon|mos?)\b',
    caseSensitive: false,
  );

  static int? _extractWarrantyMonths(List<String> lines) {
    for (var i = 0; i < lines.length; i++) {
      if (!_warrantyKeyword.hasMatch(lines[i])) continue;
      final same = _durationInLine(lines[i]);
      if (same != null) return same;
      if (i + 1 < lines.length) {
        final next = _durationInLine(lines[i + 1]);
        if (next != null) return next;
      }
      if (i - 1 >= 0) {
        final previous = _durationInLine(lines[i - 1]);
        if (previous != null) return previous;
      }
    }
    return null;
  }

  static int? _durationInLine(String line) {
    final match = _durationRegex.firstMatch(line);
    if (match == null) return null;
    final value = double.tryParse(match.group(1)!);
    if (value == null || value <= 0) return null;
    final unit = match.group(2)!.toLowerCase();
    final months = unit.startsWith('y') ? (value * 12).round() : value.round();
    if (months < 1 || months > 600) return null;
    return months;
  }
}
