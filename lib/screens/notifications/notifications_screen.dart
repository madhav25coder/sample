import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/warranty_card.dart';
import '../../models/warranty.dart';
import '../../state/app_state.dart';
import '../warranties/add_warranty_screen.dart';
import '../warranties/warranty_details_screen.dart';

/// Notification centre: reminder settings plus warranties that are expiring
/// soon or have already expired.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _working = false;

  Future<void> _toggleReminders(bool enabled) async {
    if (_working) return;
    setState(() => _working = true);
    final appState = context.read<AppState>();
    final ok = await appState.setRemindersEnabled(enabled);
    if (!mounted) return;
    setState(() => _working = false);
    if (enabled && !ok) {
      showAppSnackBar(
        context,
        'Notifications are blocked. Allow notifications for WarrantyWallet in Android Settings to turn reminders on.',
        isError: true,
      );
    } else {
      showAppSnackBar(
        context,
        enabled ? 'Expiry reminders are on.' : 'Expiry reminders are off.',
        isSuccess: enabled,
      );
    }
  }

  Future<void> _openAdd() async {
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(builder: (_) => const AddWarrantyScreen()),
    );
    if (saved == null || !mounted) return;
    final remindersOn = context.read<AppState>().remindersEnabled;
    showAppSnackBar(
      context,
      remindersOn
          ? '${saved.productName} added. Expiry reminders are set.'
          : '${saved.productName} added. Expiry reminders are currently off.',
      isSuccess: true,
    );
  }

  void _openDetails(Warranty warranty) {
    if (warranty.id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WarrantyDetailsScreen(warrantyId: warranty.id!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final expiring = appState.expiringSoon;
    final expired = appState.expired;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.surface,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Notifications')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: <Widget>[
            _ReminderSettingsCard(
              enabled: appState.remindersEnabled,
              working: _working,
              onChanged: _toggleReminders,
            ),
            if (!appState.remindersEnabled) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.notifications_off_outlined,
                      color: AppColors.warning,
                      size: 19,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Reminders are off. Turn the switch on to get expiry alerts. If Android blocks the permission, open Settings › Apps › WarrantyWallet › Notifications and allow them.',
                        style: TextStyle(
                          color: AppColors.warning,
                          fontSize: 12.5,
                          height: 1.42,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            if (appState.totalCount == 0) ...<Widget>[
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: EmptyState(
                  compact: true,
                  icon: Icons.notifications_none_rounded,
                  title: 'No warranties to watch yet',
                  message:
                      'Add a product warranty and we will alert you 30 days before, 7 days before and on the expiry date.',
                  actionLabel: 'Add Warranty',
                  actionIcon: Icons.add_rounded,
                  onAction: _openAdd,
                ),
              ),
            ] else ...<Widget>[
              SectionHeader(
                title: 'Expiring soon',
                subtitle: expiring.isEmpty
                    ? 'Nothing expires in the next 30 days'
                    : '${expiring.length} ${expiring.length == 1 ? 'warranty expires' : 'warranties expire'} within 30 days',
              ),
              const SizedBox(height: 12),
              if (expiring.isEmpty)
                _CalmCard(
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.success,
                  background: AppColors.successBg,
                  title: 'All clear for now',
                  message:
                      'No warranties expire in the next 30 days. You will see them here as soon as they enter that window.',
                )
              else
                ...expiring.map(
                  (warranty) => WarrantyCard(
                    warranty: warranty,
                    margin: const EdgeInsets.only(bottom: 10),
                    onTap: () => _openDetails(warranty),
                  ),
                ),
              if (expired.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                SectionHeader(
                  title: 'Expired warranties',
                  subtitle:
                      '${expired.length} ${expired.length == 1 ? 'warranty has' : 'warranties have'} passed the expiry date',
                ),
                const SizedBox(height: 12),
                ...expired.map(
                  (warranty) => WarrantyCard(
                    warranty: warranty,
                    margin: const EdgeInsets.only(bottom: 10),
                    onTap: () => _openDetails(warranty),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _CalmCard(
                icon: Icons.lightbulb_outline_rounded,
                color: AppColors.primary,
                background: AppColors.primaryLight,
                title: 'Make the most of your cover',
                message:
                    'Book a check-up or raise a claim before the expiry date. Expired warranties are kept in your wallet as a record.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReminderSettingsCard extends StatelessWidget {
  const _ReminderSettingsCard({
    required this.enabled,
    required this.working,
    required this.onChanged,
  });

  final bool enabled;
  final bool working;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: enabled ? AppColors.primaryLight : AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  enabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  color: enabled ? AppColors.primary : AppColors.textMuted,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Expiry reminders',
                      style: TextStyle(
                        color: AppColors.textDark,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Local alerts at 9:00 AM on this device',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (working)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                )
              else
                Switch(
                  value: enabled,
                  onChanged: onChanged,
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 12),
          const _MilestoneRow(
            dateLabel: '30 days before expiry',
            description: 'Time to plan a service check-up or inspection.',
          ),
          const _MilestoneRow(
            dateLabel: '7 days before expiry',
            description: 'A final nudge to use your cover before it ends.',
          ),
          const _MilestoneRow(
            dateLabel: 'On the expiry date',
            description: 'Know the exact day your warranty runs out.',
            isLast: true,
          ),
          const SizedBox(height: 4),
          const Text(
            'Reminders are stored on your phone and need no internet. Android may delay delivery slightly in battery saver mode.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.8,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.dateLabel,
    required this.description,
    this.isLast = false,
  });

  final String dateLabel;
  final String description;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 10 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  dateLabel,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalmCard extends StatelessWidget {
  const _CalmCard({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
