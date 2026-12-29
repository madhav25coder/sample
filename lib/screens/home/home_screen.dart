import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/warranty_card.dart';
import '../../models/user_profile.dart';
import '../../models/warranty.dart';
import '../../state/app_state.dart';
import '../claims/claim_generator_screen.dart';
import '../notifications/notifications_screen.dart';
import '../warranties/add_warranty_screen.dart';
import '../warranties/warranty_details_screen.dart';

/// Home dashboard: greeting, four live metrics, quick actions and the
/// warranties that need attention next.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  Future<void> _openAddWarranty(BuildContext context) async {
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(
        builder: (_) => const AddWarrantyScreen(),
      ),
    );
    if (saved == null || !context.mounted) return;
    final remindersOn = context.read<AppState>().remindersEnabled;
    showAppSnackBar(
      context,
      remindersOn
          ? '${saved.productName} added. Expiry reminders are set.'
          : '${saved.productName} added. Expiry reminders are currently off.',
      isSuccess: true,
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }

  void _openDetails(BuildContext context, Warranty warranty) {
    if (warranty.id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WarrantyDetailsScreen(warrantyId: warranty.id!),
      ),
    );
  }

  void _openClaimGenerator(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ClaimGeneratorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user;
    if (user == null) return const SizedBox.shrink();
    final expiring = appState.expiringSoon;
    final recentlyAdded = appState.recentlyAdded;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: RefreshIndicator(
          onRefresh: () => context.read<AppState>().refresh(),
          color: AppColors.primary,
          backgroundColor: Colors.white,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _DashboardHeader(
                  user: user,
                  protectedValue: appState.protectedValue,
                  protectedCount: appState.totalCount - appState.expiredCount,
                  badgeCount: appState.expiringSoonCount,
                  onBell: () => _openNotifications(context),
                ),
                Transform.translate(
                  offset: const Offset(0, -32),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _StatsGrid(appState: appState),
                            const SizedBox(height: 22),
                            const SectionHeader(title: 'Quick actions'),
                            const SizedBox(height: 12),
                            _QuickActions(
                              onAdd: () => _openAddWarranty(context),
                              onScan: () => onSelectTab(2),
                              onClaim: () => _openClaimGenerator(context),
                              onService: () => onSelectTab(3),
                            ),
                            const SizedBox(height: 24),
                            if (appState.totalCount == 0)
                              _GettingStartedCard(
                                onAdd: () => _openAddWarranty(context),
                                onScan: () => onSelectTab(2),
                              )
                            else ...<Widget>[
                              SectionHeader(
                                title: 'Expiring soon',
                                subtitle: 'Next 30 days',
                                actionLabel: 'View all',
                                onAction: () => _openNotifications(context),
                              ),
                              const SizedBox(height: 12),
                              if (expiring.isEmpty)
                                _AllClearCard(
                                  expiredCount: appState.expiredCount,
                                  onReviewExpired: () =>
                                      _openNotifications(context),
                                )
                              else
                                ...expiring.take(3).map(
                                      (warranty) => WarrantyCard(
                                        warranty: warranty,
                                        margin: const EdgeInsets.only(bottom: 10),
                                        onTap: () =>
                                            _openDetails(context, warranty),
                                      ),
                                    ),
                              const SizedBox(height: 16),
                              SectionHeader(
                                title: 'Recently added',
                                actionLabel: 'All warranties',
                                onAction: () => onSelectTab(1),
                              ),
                              const SizedBox(height: 12),
                              ...recentlyAdded.take(3).map(
                                    (warranty) => WarrantyCard(
                                      warranty: warranty,
                                      margin: const EdgeInsets.only(bottom: 10),
                                      onTap: () =>
                                          _openDetails(context, warranty),
                                    ),
                                  ),
                            ],
                            const SizedBox(height: 22),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.user,
    required this.protectedValue,
    required this.protectedCount,
    required this.badgeCount,
    required this.onBell,
  });

  final UserProfile user;
  final double protectedValue;
  final int protectedCount;
  final int badgeCount;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topInset + 16, 20, 62),
      decoration: const BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -70,
            top: -70,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.055),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${AppDates.greeting()},',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.firstName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Keep your warranties protected.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Semantics(
                        button: true,
                        label: badgeCount > 0
                            ? 'Notifications, $badgeCount expiring soon'
                            : 'Notifications',
                        child: InkWell(
                          onTap: onBell,
                          borderRadius: BorderRadius.circular(15),
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: <Widget>[
                                const Icon(
                                  Icons.notifications_none_rounded,
                                  color: Colors.white,
                                  size: 25,
                                ),
                                if (badgeCount > 0)
                                  Positioned(
                                    top: -5,
                                    right: -5,
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minWidth: 20,
                                        minHeight: 20,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                      ),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFB020),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.primaryDark,
                                          width: 2,
                                        ),
                                      ),
                                      child: Text(
                                        badgeCount > 9 ? '9+' : '$badgeCount',
                                        style: const TextStyle(
                                          color: Color(0xFF3B2500),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.shield_outlined,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Protected purchase value',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Formatters.currency(
                                    protectedValue,
                                    decimals: false,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              '$protectedCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              protectedCount == 1
                                  ? 'product covered'
                                  : 'products covered',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final cards = <_StatData>[
      _StatData(
        label: 'Total products',
        value: appState.totalCount,
        icon: Icons.inventory_2_outlined,
        color: AppColors.primary,
        background: AppColors.primaryLight,
      ),
      _StatData(
        label: 'Active',
        value: appState.activeCount,
        icon: Icons.verified_user_outlined,
        color: AppColors.success,
        background: AppColors.successBg,
      ),
      _StatData(
        label: 'Expiring soon',
        value: appState.expiringSoonCount,
        icon: Icons.timer_outlined,
        color: AppColors.warning,
        background: AppColors.warningBg,
      ),
      _StatData(
        label: 'Expired',
        value: appState.expiredCount,
        icon: Icons.event_busy_outlined,
        color: AppColors.danger,
        background: AppColors.dangerBg,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 112,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemBuilder: (context, index) => _StatCard(data: cards[index]),
        );
      },
    );
  }
}

class _StatData {
  const _StatData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.textDark.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: data.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(data.icon, color: data.color, size: 21),
              ),
              const Spacer(),
              Text(
                '${data.value}',
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            data.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onAdd,
    required this.onScan,
    required this.onClaim,
    required this.onService,
  });

  final VoidCallback onAdd;
  final VoidCallback onScan;
  final VoidCallback onClaim;
  final VoidCallback onService;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _QuickAction(
            label: 'Add Warranty',
            icon: Icons.add_circle_outline_rounded,
            color: AppColors.primary,
            background: AppColors.primaryLight,
            onTap: onAdd,
          ),
          _QuickAction(
            label: 'Scan Receipt',
            icon: Icons.document_scanner_outlined,
            color: AppColors.accent,
            background: AppColors.accentSoft,
            onTap: onScan,
          ),
          _QuickAction(
            label: 'Claim Generator',
            icon: Icons.assignment_outlined,
            color: AppColors.violet,
            background: AppColors.violetBg,
            onTap: onClaim,
          ),
          _QuickAction(
            label: 'Service Centres',
            icon: Icons.support_agent_rounded,
            color: AppColors.teal,
            background: AppColors.tealBg,
            onTap: onService,
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllClearCard extends StatelessWidget {
  const _AllClearCard({
    required this.expiredCount,
    required this.onReviewExpired,
  });

  final int expiredCount;
  final VoidCallback onReviewExpired;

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
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: AppColors.success,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'All clear for the next 30 days',
                  style: TextStyle(
                    color: AppColors.textDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  expiredCount > 0
                      ? 'Reminders are scheduled 30 days and 7 days before expiry, and on expiry day. $expiredCount expired ${expiredCount == 1 ? 'warranty needs' : 'warranties need'} a look.'
                      : 'Reminders are scheduled 30 days and 7 days before expiry, and on expiry day.',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (expiredCount > 0) ...<Widget>[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: onReviewExpired,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Review expired warranties'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GettingStartedCard extends StatelessWidget {
  const _GettingStartedCard({required this.onAdd, required this.onScan});

  final VoidCallback onAdd;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Start your warranty wallet',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add a product manually or scan a purchase receipt. We will track the expiry date and remind you before cover runs out.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Add Warranty'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onScan,
                  icon: const Icon(Icons.document_scanner_outlined, size: 19),
                  label: const Text('Scan Receipt'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
