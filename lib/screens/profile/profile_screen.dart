import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/user_profile.dart';
import '../../state/app_state.dart';
import '../auth/login_screen.dart';
import '../claims/claim_history_screen.dart';
import '../notifications/notifications_screen.dart';
import '../service_centre/service_centre_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

/// Account hub: profile details, quick access to records and sign out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _openEditProfile(BuildContext context) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const EditProfileScreen()),
    );
    if (updated == true && context.mounted) {
      showAppSnackBar(context, 'Profile updated.', isSuccess: true);
    }
  }

  Future<void> _openChangePassword(BuildContext context) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const ChangePasswordScreen()),
    );
    if (updated == true && context.mounted) {
      showAppSnackBar(context, 'Password updated.', isSuccess: true);
    }
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }

  void _openClaims(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ClaimHistoryScreen()),
    );
  }

  void _openServiceCentres(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ServiceCentreScreen()),
    );
  }

  void _showAbout(BuildContext context) {
    showAppInfoDialog(
      context,
      title: 'WarrantyWallet',
      message:
          'Version 1.0.0 (build 1)\n\n'
          'Every warranty. One wallet.\n\n'
          'WarrantyWallet works fully offline. Your account, warranties, receipts and claims are stored only on this device in a private local database. Receipt text recognition runs on-device with Google ML Kit.\n\n'
          'Currency values are shown in Indian Rupees (₹).',
      icon: Icons.verified_user_outlined,
      buttonLabel: 'Close',
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message:
          'Your saved warranties stay safely on this device. Sign in again with your email and password whenever you need them.',
      confirmLabel: 'Sign Out',
      cancelLabel: 'Cancel',
      destructive: true,
      icon: Icons.logout_rounded,
    );
    if (!confirmed || !context.mounted) return;

    final appState = context.read<AppState>();
    final navigator = Navigator.of(context);
    await appState.logout();
    if (!context.mounted) return;
    await navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user;
    if (user == null) return const SizedBox.shrink();

    final claimCount = appState.claims.length;
    final centreCount = appState.serviceCentres.length;
    final remindersOn = appState.remindersEnabled;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.surface,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: <Widget>[
            _ProfileHeader(user: user),
            const SizedBox(height: 12),
            _StatsCard(
              warrantyCount: appState.totalCount,
              claimCount: claimCount,
              centreCount: centreCount,
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Account'),
            const SizedBox(height: 10),
            _MenuCard(
              children: <Widget>[
                _MenuTile(
                  icon: Icons.person_outline_rounded,
                  title: 'Edit profile',
                  subtitle: 'Name and phone number',
                  onTap: () => _openEditProfile(context),
                ),
                const _MenuDivider(),
                _MenuTile(
                  icon: Icons.lock_reset_rounded,
                  title: 'Change password',
                  subtitle: 'Update your local account password',
                  onTap: () => _openChangePassword(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Preferences & records'),
            const SizedBox(height: 10),
            _MenuCard(
              children: <Widget>[
                _MenuTile(
                  icon: remindersOn
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  title: 'Expiry reminders',
                  subtitle: remindersOn
                      ? 'On • 30 days, 7 days and expiry day'
                      : 'Off • Turn on to get expiry alerts',
                  trailing: SoftChip(
                    label: remindersOn ? 'On' : 'Off',
                    color: remindersOn ? AppColors.success : AppColors.textMuted,
                    background: remindersOn
                        ? AppColors.successBg
                        : AppColors.fieldFill,
                  ),
                  onTap: () => _openNotifications(context),
                ),
                const _MenuDivider(),
                _MenuTile(
                  icon: Icons.history_rounded,
                  title: 'Claim history',
                  subtitle: claimCount == 0
                      ? 'No claims generated yet'
                      : '$claimCount ${claimCount == 1 ? 'claim request' : 'claim requests'} saved',
                  trailing: _CountBadge(count: claimCount),
                  onTap: () => _openClaims(context),
                ),
                const _MenuDivider(),
                _MenuTile(
                  icon: Icons.support_agent_rounded,
                  title: 'Service centres',
                  subtitle: centreCount == 0
                      ? 'No contacts saved'
                      : '$centreCount ${centreCount == 1 ? 'contact' : 'contacts'} saved',
                  trailing: _CountBadge(count: centreCount),
                  onTap: () => _openServiceCentres(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'About'),
            const SizedBox(height: 10),
            _MenuCard(
              children: <Widget>[
                _MenuTile(
                  icon: Icons.info_outline_rounded,
                  title: 'About WarrantyWallet',
                  subtitle: 'Version 1.0.0 • Offline & private',
                  onTap: () => _showAbout(context),
                ),
              ],
            ),
            const SizedBox(height: 22),
            AppOutlinedButton(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              foregroundColor: AppColors.danger,
              borderColor: AppColors.danger.withValues(alpha: 0.28),
              onPressed: () => _signOut(context),
            ),
            const SizedBox(height: 16),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  Icons.lock_outline_rounded,
                  size: 14,
                  color: AppColors.textLight,
                ),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Your data stays on this device and is never uploaded.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 68,
                height: 68,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.32),
                    width: 2,
                  ),
                ),
                child: Text(
                  user.initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.mail_outline_rounded,
                          color: Colors.white.withValues(alpha: 0.78),
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.86),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.phone_outlined,
                          color: Colors.white.withValues(alpha: 0.78),
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            user.phone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.86),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.lock_outline_rounded,
                  color: Colors.white.withValues(alpha: 0.9),
                  size: 15,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Local account  •  Member since ${AppDates.formatDate(user.createdAt)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11.8,
                      fontWeight: FontWeight.w600,
                    ),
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

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.warrantyCount,
    required this.claimCount,
    required this.centreCount,
  });

  final int warrantyCount;
  final int claimCount;
  final int centreCount;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _Stat(value: warrantyCount, label: 'Warranties'),
          ),
          const SizedBox(height: 36, child: VerticalDivider(width: 1)),
          Expanded(
            child: _Stat(value: claimCount, label: 'Claims'),
          ),
          const SizedBox(height: 36, child: VerticalDivider(width: 1)),
          Expanded(
            child: _Stat(value: centreCount, label: 'Centres'),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          '$value',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.textDark.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 66),
      child: Divider(height: 1),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.8,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 8),
                trailing!,
              ],
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textLight,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
