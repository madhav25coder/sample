/// App-wide constant values.
class AppConstants {
  AppConstants._();

  static const String appName = 'WarrantyWallet';
  static const String tagline = 'Every warranty. One wallet.';
  static const String currencySymbol = '₹';

  /// A warranty is "expiring soon" when it expires within this many days.
  static const int expiringSoonDays = 30;
  static const int thirtyDayReminder = 30;
  static const int sevenDayReminder = 7;

  /// Local time at which expiry reminders are delivered.
  static const int reminderHour = 9;
  static const int reminderMinute = 0;

  static const List<String> categories = <String>[
    'Electronics',
    'Mobile & Tablet',
    'Laptop & Computer',
    'Home Appliance',
    'Kitchen Appliance',
    'Furniture',
    'Vehicle',
    'Clothing & Footwear',
    'Personal Care',
    'Other',
  ];
}
