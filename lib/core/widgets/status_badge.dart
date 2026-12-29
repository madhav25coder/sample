import 'package:material_ui/material_ui.dart';

import '../../models/warranty.dart';
import '../theme/app_theme.dart';

/// Pill that shows the live status of a warranty.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.daysRemaining,
    this.compact = false,
  });

  final WarrantyStatus status;

  /// Days left; when 0 and status is expiringSoon the badge reads
  /// "Expires today".
  final int? daysRemaining;
  final bool compact;

  static String labelFor(WarrantyStatus status, int? daysRemaining) {
    switch (status) {
      case WarrantyStatus.active:
        return 'Active';
      case WarrantyStatus.expiringSoon:
        return daysRemaining == 0 ? 'Expires today' : 'Expiring soon';
      case WarrantyStatus.expired:
        return 'Expired';
    }
  }

  static Color colorFor(WarrantyStatus status, int? daysRemaining) {
    switch (status) {
      case WarrantyStatus.active:
        return AppColors.success;
      case WarrantyStatus.expiringSoon:
        return daysRemaining == 0 ? AppColors.danger : AppColors.warning;
      case WarrantyStatus.expired:
        return AppColors.danger;
    }
  }

  static Color backgroundFor(WarrantyStatus status, int? daysRemaining) {
    switch (status) {
      case WarrantyStatus.active:
        return AppColors.successBg;
      case WarrantyStatus.expiringSoon:
        return daysRemaining == 0 ? AppColors.dangerBg : AppColors.warningBg;
      case WarrantyStatus.expired:
        return AppColors.dangerBg;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status, daysRemaining);
    final background = backgroundFor(status, daysRemaining);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            labelFor(status, daysRemaining),
            style: TextStyle(
              color: color,
              fontSize: compact ? 11 : 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small neutral chip for categories or metadata.
class SoftChip extends StatelessWidget {
  const SoftChip({
    super.key,
    required this.label,
    this.icon,
    this.color = AppColors.primary,
    this.background = AppColors.primaryLight,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
