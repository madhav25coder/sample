import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/launch_utils.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_avatar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/warranty.dart';
import '../../models/warranty_claim.dart';
import '../../services/notification_service.dart';
import '../../state/app_state.dart';
import '../claims/claim_generator_screen.dart';
import '../claims/claim_history_screen.dart';
import '../notifications/notifications_screen.dart';
import 'add_warranty_screen.dart';
import 'receipt_viewer_screen.dart';

/// Complete details for one warranty: timeline, product info, attached
/// receipt, reminder schedule and claim actions.
class WarrantyDetailsScreen extends StatelessWidget {
  const WarrantyDetailsScreen({super.key, required this.warrantyId});

  final int warrantyId;

  Future<void> _edit(BuildContext context, Warranty warranty) async {
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(
        builder: (_) => AddWarrantyScreen(existing: warranty),
      ),
    );
    if (saved == null || !context.mounted) return;
    showAppSnackBar(context, '${saved.productName} updated.', isSuccess: true);
  }

  Future<void> _delete(BuildContext context, Warranty warranty) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete warranty?',
      message:
          '"${warranty.productName}" will be removed along with its receipt and generated claims. This cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !context.mounted || warranty.id == null) return;
    final navigator = Navigator.of(context);
    final appState = context.read<AppState>();
    final name = warranty.productName;
    await appState.deleteWarranty(warranty.id!);
    if (!context.mounted) return;
    navigator.pop();
    showAppSnackBar(context, '$name deleted.');
  }

  void _openReceipt(BuildContext context, Warranty warranty) {
    if (!warranty.hasReceipt) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptViewerScreen(
          receiptFile: warranty.receiptPath,
          title: warranty.productName,
        ),
      ),
    );
  }

  void _openClaimGenerator(BuildContext context, Warranty warranty) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClaimGeneratorScreen(
          preselectedWarrantyId: warranty.id,
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final warranty = appState.warrantyByIdOrNull(warrantyId);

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
        appBar: AppBar(
          title: const Text('Warranty Details'),
          actions: <Widget>[
            if (warranty != null) ...<Widget>[
              IconButton(
                tooltip: 'Edit warranty',
                onPressed: () => _edit(context, warranty),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete warranty',
                onPressed: () => _delete(context, warranty),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ],
        ),
        body: warranty == null
            ? EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Warranty not found',
                message:
                    'This warranty may have been deleted. Go back to see the rest of your wallet.',
                actionLabel: 'Go back',
                actionIcon: Icons.arrow_back_rounded,
                onAction: () => Navigator.of(context).maybePop(),
              )
            : _DetailsBody(
                warranty: warranty,
                appState: appState,
                onEdit: () => _edit(context, warranty),
                onDelete: () => _delete(context, warranty),
                onOpenReceipt: () => _openReceipt(context, warranty),
                onClaim: () => _openClaimGenerator(context, warranty),
                onNotifications: () => _openNotifications(context),
                onHistory: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ClaimHistoryScreen(),
                  ),
                ),
              ),
      ),
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({
    required this.warranty,
    required this.appState,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenReceipt,
    required this.onClaim,
    required this.onNotifications,
    required this.onHistory,
  });

  final Warranty warranty;
  final AppState appState;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onOpenReceipt;
  final VoidCallback onClaim;
  final VoidCallback onNotifications;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = warranty.statusOn(now);
    final days = warranty.daysRemainingOn(now);
    final progress = warranty.progressOn(now);
    final reminders = NotificationService.reminderScheduleFor(warranty, now: now);
    final claims = appState.claimsForWarranty(warranty.id);
    final receiptPath = warranty.hasReceipt
        ? appState.receipts.pathFor(warranty.receiptPath!)
        : '';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _TimelineHeader(
            warranty: warranty,
            status: status,
            days: days,
            progress: progress,
          ),
          const SizedBox(height: 18),
          _SectionCard(
            title: 'Product & purchase',
            icon: Icons.inventory_2_outlined,
            child: Column(
              children: <Widget>[
                DetailRow(
                  icon: Icons.sell_outlined,
                  label: 'Brand',
                  value: warranty.brand,
                ),
                DetailRow(
                  icon: CategoryVisuals.iconForWarranty(warranty),
                  label: 'Category',
                  value: warranty.category,
                ),
                DetailRow(
                  icon: Icons.currency_rupee_rounded,
                  label: 'Purchase price',
                  value: Formatters.currency(warranty.purchasePrice),
                ),
                DetailRow(
                  icon: Icons.storefront_outlined,
                  label: 'Store / seller',
                  value: warranty.storeName.trim().isEmpty
                      ? 'Not added'
                      : warranty.storeName.trim(),
                  valueColor: warranty.storeName.trim().isEmpty
                      ? AppColors.textLight
                      : null,
                ),
                DetailRow(
                  icon: Icons.qr_code_2_rounded,
                  label: 'Serial number / IMEI',
                  value: warranty.serialNumber.trim().isEmpty
                      ? 'Not added'
                      : warranty.serialNumber.trim(),
                  valueColor: warranty.serialNumber.trim().isEmpty
                      ? AppColors.textLight
                      : null,
                ),
                DetailRow(
                  icon: Icons.timelapse_rounded,
                  label: 'Warranty period',
                  value:
                      '${Formatters.months(warranty.warrantyMonths)} (${warranty.warrantyMonths} months)',
                ),
                if (warranty.notes.trim().isNotEmpty) ...<Widget>[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Divider(),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Row(
                            children: <Widget>[
                              Icon(
                                Icons.notes_rounded,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Notes',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            warranty.notes.trim(),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textDark,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Purchase receipt',
            icon: Icons.receipt_long_outlined,
            trailing: warranty.hasReceipt
                ? TextButton(
                    onPressed: onOpenReceipt,
                    child: const Text('View full screen'),
                  )
                : null,
            child: warranty.hasReceipt
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      GestureDetector(
                        onTap: onOpenReceipt,
                        child: ReceiptImageView(
                          path: receiptPath,
                          height: 180,
                          fit: BoxFit.cover,
                          borderRadius: 14,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Row(
                        children: <Widget>[
                          Icon(
                            Icons.zoom_in_rounded,
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tap the receipt to open it and zoom in.',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : _NoReceipt(onAttach: onEdit),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Expiry reminders',
            icon: Icons.notifications_active_outlined,
            trailing: SoftChip(
              label: appState.remindersEnabled ? 'Reminders on' : 'Reminders off',
              icon: appState.remindersEnabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_outlined,
              color: appState.remindersEnabled
                  ? AppColors.success
                  : AppColors.textMuted,
              background: appState.remindersEnabled
                  ? AppColors.successBg
                  : AppColors.fieldFill,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ...reminders.map((reminder) => _ReminderRow(reminder: reminder)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(
                        Icons.schedule_rounded,
                        size: 17,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appState.remindersEnabled
                              ? 'Reminders arrive at 9:00 AM on each date. Delivery may vary slightly while the phone is in battery saver.'
                              : 'Reminders are switched off. Turn them on to get alerts 30 days before, 7 days before and on the expiry date.',
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!appState.remindersEnabled)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onNotifications,
                      icon: const Icon(Icons.notifications_outlined, size: 18),
                      label: const Text('Manage reminder settings'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Warranty claim',
            icon: Icons.assignment_outlined,
            trailing: claims.isEmpty
                ? null
                : TextButton(
                    onPressed: onHistory,
                    child: Text('History (${claims.length})'),
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ...claims.take(2).map(
                      (claim) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _ClaimSummaryTile(claim: claim),
                      ),
                    ),
                const SizedBox(height: 6),
                AppButton(
                  label: 'Generate Claim Request',
                  icon: Icons.assignment_outlined,
                  onPressed: onClaim,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Creates a ready-to-send claim letter with your product, purchase and contact details. Share it by email, WhatsApp or any app.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    height: 1.42,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AppOutlinedButton(
            label: 'Edit Warranty',
            icon: Icons.edit_outlined,
            onPressed: onEdit,
          ),
          const SizedBox(height: 10),
          AppOutlinedButton(
            label: 'Delete Warranty',
            icon: Icons.delete_outline_rounded,
            foregroundColor: AppColors.danger,
            borderColor: AppColors.danger.withValues(alpha: 0.28),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _TimelineHeader extends StatelessWidget {
  const _TimelineHeader({
    required this.warranty,
    required this.status,
    required this.days,
    required this.progress,
  });

  final Warranty warranty;
  final WarrantyStatus status;
  final int days;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  CategoryVisuals.iconForWarranty(warranty),
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      warranty.productName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19.5,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${warranty.brand}  •  ${warranty.category}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              StatusBadge(status: status, daysRemaining: days),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppDates.relativeDaysLabel(days),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Purchased',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDates.formatDate(warranty.purchaseDate),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      'Expires',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDates.formatDate(warranty.expiryDate),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${(progress * 100).round()}% of the warranty period has passed',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _NoReceipt extends StatelessWidget {
  const _NoReceipt({required this.onAttach});

  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: AppColors.textLight,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'No receipt attached',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Attach a photo of the bill to keep proof of purchase handy.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onAttach,
            child: const Text('Attach'),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.reminder});

  final ReminderInfo reminder;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Color background;
    final String statusLabel;
    final IconData icon;
    if (reminder.isApplicable) {
      color = AppColors.primary;
      background = AppColors.primaryLight;
      statusLabel = 'Scheduled';
      icon = Icons.notifications_active_outlined;
    } else if (reminder.isPast) {
      color = AppColors.textMuted;
      background = AppColors.fieldFill;
      statusLabel = reminder.isPast &&
              reminder.date.isBefore(AppDates.today())
          ? 'Passed'
          : 'Passed';
      icon = Icons.notifications_none_rounded;
    } else {
      color = AppColors.textLight;
      background = AppColors.fieldFill;
      statusLabel = 'Not needed';
      icon = Icons.notifications_off_outlined;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  reminder.label,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${AppDates.formatDate(reminder.date)} at 9:00 AM',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaimSummaryTile extends StatelessWidget {
  const _ClaimSummaryTile({required this.claim});

  final WarrantyClaim claim;

  @override
  Widget build(BuildContext context) {
    final shared = claim.isShared;
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ClaimHistoryScreen(),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.fieldFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: shared ? AppColors.successBg : AppColors.violetBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                shared ? Icons.send_rounded : Icons.description_outlined,
                color: shared ? AppColors.success : AppColors.violet,
                size: 19,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    claim.claimNumber,
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${claim.status}  •  ${AppDates.formatDate(claim.createdAt)}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textLight,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}
