/// Form validation helpers. Every validator returns `null` when valid.
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Full name is required';
    if (v.length < 2) return 'Name must be at least 2 characters';
    if (v.length > 60) return 'Name is too long';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    final regex = RegExp(r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Phone number is required';
    final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid phone number (10–15 digits)';
    }
    if (!RegExp(r'^[0-9+\-\s()]+$').hasMatch(v)) {
      return 'Phone number contains invalid characters';
    }
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Use at least 8 characters';
    if (v.length > 64) return 'Password is too long';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'[0-9]').hasMatch(v)) {
      return 'Include at least one letter and one number';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    return null;
  }

  static String? productName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Product name is required';
    if (v.length < 2) return 'Product name is too short';
    if (v.length > 90) return 'Keep the product name under 90 characters';
    return null;
  }

  static String? brand(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Brand is required';
    if (v.length > 50) return 'Brand name is too long';
    return null;
  }

  static String? price(String? value) {
    final v = value?.trim().replaceAll(',', '') ?? '';
    if (v.isEmpty) return 'Purchase price is required';
    final amount = double.tryParse(v);
    if (amount == null) return 'Enter a valid amount';
    if (amount <= 0) return 'Price must be greater than 0';
    if (amount > 100000000) return 'Price seems too large';
    return null;
  }

  static String? positiveWholeNumber(
    String? value, {
    required String field,
    int min = 1,
    int max = 1000,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required';
    final number = int.tryParse(v);
    if (number == null) return 'Enter a whole number';
    if (number < min) return '$field must be at least $min';
    if (number > max) return '$field must be at most $max';
    return null;
  }

  static String? optionalEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    return email(v)?.replaceFirst('Email is required', 'Enter a valid email');
  }

  static String? centreName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Service centre name is required';
    if (v.length < 2) return 'Name is too short';
    return null;
  }
}
