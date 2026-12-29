import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants/app_constants.dart';
import '../core/utils/date_helper.dart';
import '../models/warranty.dart';

/// Schedules local expiry reminders: 30 days before, 7 days before and on the
/// expiry date at 9:00 AM local time.
///
/// Inexact alarm mode is used so the app does not need the restricted
/// `SCHEDULE_EXACT_ALARM` permission. Android may deliver the reminder a
/// little later depending on Doze/battery settings.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get isInitialized => _initialized;

  static const String _channelId = 'warranty_expiry_reminders';
  static const String _channelName = 'Warranty expiry reminders';
  static const String _channelDescription =
      'Reminders 30 days before, 7 days before and on the warranty expiry date.';

  /// Notification id slots for each warranty.
  static const int _slotThirtyDays = 0;
  static const int _slotSevenDays = 1;
  static const int _slotExpiryDay = 2;

  static int notificationId(int warrantyId, int slot) => warrantyId * 10 + slot;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Keep the package's default location if the platform lookup fails.
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Plugin channels are unavailable in unit tests and desktop previews.
      _initialized = false;
    }
  }

  /// Requests the Android 13+ notification permission. Returns `true` when
  /// notifications are allowed (or no runtime permission is needed).
  Future<bool> requestPermission() async {
    if (!_initialized) return true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return true;
      final granted = await android.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_notification',
          category: AndroidNotificationCategory.reminder,
        ),
      );

  /// Cancels and re-schedules all three reminders for [warranty].
  Future<void> scheduleFor(Warranty warranty) async {
    final id = warranty.id;
    if (id == null) return;
    await cancelFor(warranty);
    if (!_initialized) return;

    final now = tz.TZDateTime.now(tz.local);
    final today = DateTime(now.year, now.month, now.day);
    final events = <_ReminderEvent>[
      _ReminderEvent(
        slot: _slotThirtyDays,
        date: warranty.expiryDate
            .subtract(const Duration(days: AppConstants.thirtyDayReminder)),
        title: 'Warranty expires in 30 days',
        body:
            '${warranty.productName} (${warranty.brand}) warranty ends on '
            '${AppDates.formatDate(warranty.expiryDate)}. Keep your receipt handy.',
      ),
      _ReminderEvent(
        slot: _slotSevenDays,
        date: warranty.expiryDate
            .subtract(const Duration(days: AppConstants.sevenDayReminder)),
        title: 'Warranty expires in 7 days',
        body:
            'Only one week left on your ${warranty.brand} '
            '${warranty.productName}. Plan a check-up before '
            '${AppDates.formatDate(warranty.expiryDate)}.',
      ),
      _ReminderEvent(
        slot: _slotExpiryDay,
        date: warranty.expiryDate,
        title: 'Warranty expires today',
        body:
            'Your ${warranty.brand} ${warranty.productName} warranty expires '
            'today (${AppDates.formatDate(warranty.expiryDate)}).',
      ),
    ];

    for (final event in events) {
      // A warranty shorter than 30 or 7 days should not produce reminders
      // dated before the product was even purchased.
      if (event.date.isBefore(warranty.purchaseDate)) continue;
      if (event.date.isBefore(today)) continue;

      final scheduled = tz.TZDateTime(
        tz.local,
        event.date.year,
        event.date.month,
        event.date.day,
        AppConstants.reminderHour,
        AppConstants.reminderMinute,
      );
      if (!scheduled.isAfter(now)) continue;

      try {
        await _plugin.zonedSchedule(
          id: notificationId(id, event.slot),
          title: event.title,
          body: event.body,
          scheduledDate: scheduled,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'warranty:$id',
        );
      } catch (_) {
        // A single failed schedule must not block saving a warranty.
      }
    }
  }

  Future<void> cancelFor(Warranty warranty) async {
    final id = warranty.id;
    if (id == null || !_initialized) return;
    for (final slot in const <int>[
      _slotThirtyDays,
      _slotSevenDays,
      _slotExpiryDay,
    ]) {
      try {
        await _plugin.cancel(id: notificationId(id, slot));
      } catch (_) {
        // Ignore cancellation failures for individual ids.
      }
    }
  }

  Future<void> cancelAllFor(List<Warranty> warranties) async {
    for (final warranty in warranties) {
      await cancelFor(warranty);
    }
  }

  /// Cancels and re-schedules every warranty in [warranties].
  Future<void> syncAll(List<Warranty> warranties) async {
    for (final warranty in warranties) {
      await scheduleFor(warranty);
    }
  }

  /// Human-readable reminder schedule used on the details/notifications UI.
  /// [now] can be injected in tests; it defaults to the current local time.
  static List<ReminderInfo> reminderScheduleFor(
    Warranty warranty, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final items = <ReminderInfo>[];

    void add(int slot, DateTime date, String label) {
      final beforePurchase =
          date.isBefore(AppDates.dateOnly(warranty.purchaseDate));
      final scheduled =
          DateTime(date.year, date.month, date.day, AppConstants.reminderHour,
              AppConstants.reminderMinute);
      final isPast = !scheduled.isAfter(current);
      items.add(
        ReminderInfo(
          slot: slot,
          date: date,
          label: label,
          isApplicable: !beforePurchase && !isPast,
          isPast: isPast,
        ),
      );
    }

    add(
      _slotThirtyDays,
      warranty.expiryDate
          .subtract(const Duration(days: AppConstants.thirtyDayReminder)),
      '30 days before expiry',
    );
    add(
      _slotSevenDays,
      warranty.expiryDate
          .subtract(const Duration(days: AppConstants.sevenDayReminder)),
      '7 days before expiry',
    );
    add(_slotExpiryDay, warranty.expiryDate, 'On expiry date');

    return items;
  }
}

class _ReminderEvent {
  const _ReminderEvent({
    required this.slot,
    required this.date,
    required this.title,
    required this.body,
  });

  final int slot;
  final DateTime date;
  final String title;
  final String body;
}

/// Describes when a reminder is (or was) scheduled.
class ReminderInfo {
  const ReminderInfo({
    required this.slot,
    required this.date,
    required this.label,
    required this.isApplicable,
    required this.isPast,
  });

  final int slot;
  final DateTime date;
  final String label;
  final bool isApplicable;
  final bool isPast;
}
