import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/warranty.dart';
import '../../models/warranty_claim.dart';
import '../../services/claim_builder.dart';
import '../../state/app_state.dart';

/// Every claim request the user has generated, newest first.
class ClaimHistoryScreen extends StatelessWidget {
  const ClaimHistoryScreen({super.key});

  void _openClaim(BuildContext context, int claimId) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ClaimDetailSheet(claimId: claimId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final claims = appState.claims;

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
        appBar: AppBar(title: const Text('Claim History')),
        body: claims.isEmpty
            ? EmptyState(
                icon: Icons.assignment_outlined,
                title: 'No claims yet',
                message:
                    'Open any saved warranty and tap "Generate Claim Request" to create a claim letter you can share by email or WhatsApp.',
                actionLabel: 'Go back',
                actionIcon: Icons.arrow_back_rounded,
                onAction: () => Navigator.of(context).maybePop(),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                children: <Widget>[
                  const SectionHeader(
                    title: 'Saved claim requests',
                    subtitle: 'Tap a claim to read, share or delete it',
                  ),
                  const SizedBox(height: 12),
                  ...claims.map(
                    (claim) => _ClaimCard(
                      claim: claim,
                      productName: appState
                          .warrantyByIdOrNull(claim.warrantyId)
                          ?.productName,
                      onTap: claim.id == null
                          ? null
                          : () => _openClaim(context, claim.id!),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.claim,
    required this.productName,
    required this.onTap,
  });

  final WarrantyClaim claim;
  final String? productName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shared = claim.isShared;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: shared ? AppColors.successBg : AppColors.violetBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  shared
                      ? Icons.send_rounded
                      : Icons.description_outlined,
                  color: shared ? AppColors.success : AppColors.violet,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      claim.claimNumber,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      productName ?? 'Warranty no longer in wallet',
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
              ),
              const SizedBox(width: 8),
              SoftChip(
                label: claim.status,
                icon: shared ? Icons.send_rounded : Icons.description_outlined,
                color: shared ? AppColors.success : AppColors.violet,
                background: shared ? AppColors.successBg : AppColors.violetBg,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            claim.issueDescription,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppColors.textLight,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  AppDates.formatDateTime(claim.createdAt),
                  style: const TextStyle(
                    color: AppColors.textLight,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Text(
                'View claim',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClaimDetailSheet extends StatefulWidget {
  const _ClaimDetailSheet({required this.claimId});

  final int claimId;

  @override
  State<_ClaimDetailSheet> createState() => _ClaimDetailSheetState();
}

class _ClaimDetailSheetState extends State<_ClaimDetailSheet> {
  bool _busy = false;
  bool _copied = false;

  Future<void> _share(WarrantyClaim claim) async {
    if (_busy) return;
    setState(() => _busy = true);
    final appState = context.read<AppState>();
    final warranty = appState.warrantyByIdOrNull(claim.warrantyId);
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: claim.generatedText,
          subject: warranty == null
              ? 'Warranty Claim ${claim.claimNumber}'
              : ClaimBuilder.emailSubject(warranty),
          title: 'Warranty Claim ${claim.claimNumber}',
        ),
      );
      await appState.markClaimShared(claim);
      if (!mounted) return;
      setState(() => _busy = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppSnackBar(
        context,
        'Could not open the share sheet. Try copying the claim text instead.',
        isError: true,
      );
    }
  }

  Future<void> _copy(WarrantyClaim claim) async {
    if (_busy) return;
    final appState = context.read<AppState>();
    try {
      await Clipboard.setData(ClipboardData(text: claim.generatedText));
      await appState.markClaimShared(claim);
      if (!mounted) return;
      setState(() => _copied = true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not copy the claim text. Please try again.',
        isError: true,
      );
    }
  }

  Future<void> _delete(WarrantyClaim claim) async {
    if (_busy || claim.id == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete claim?',
      message:
          'Claim ${claim.claimNumber} will be removed from your claim history. This cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final appState = context.read<AppState>();
    final navigator = Navigator.of(context);
    try {
      await appState.deleteClaim(claim.id!);
      if (!mounted) return;
      showAppSnackBar(context, 'Claim ${claim.claimNumber} deleted.');
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppSnackBar(
        context,
        'Could not delete the claim. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    WarrantyClaim? claim;
    for (final item in appState.claims) {
      if (item.id == widget.claimId) {
        claim = item;
        break;
      }
    }
    if (claim == null) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 40),
        child: Text(
          'This claim is no longer available.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted, fontSize: 14),
        ),
      );
    }

    final Warranty? warranty = appState.warrantyByIdOrNull(claim.warrantyId);
    final shared = claim.isShared;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      claim.claimNumber,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      warranty == null
                          ? 'Warranty no longer in wallet'
                          : '${warranty.productName}  •  ${warranty.brand}',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SoftChip(
                label: claim.status,
                icon: shared ? Icons.send_rounded : Icons.description_outlined,
                color: shared ? AppColors.success : AppColors.violet,
                background: shared ? AppColors.successBg : AppColors.violetBg,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Generated ${AppDates.formatDateTime(claim.createdAt)}',
            style: const TextStyle(
              color: AppColors.textLight,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.fieldFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: SelectableText(
                  claim.generatedText,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 12.2,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _share(claim!),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Share'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _copy(claim!),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(
                      color: AppColors.primarySoft,
                      width: 1.3,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 18,
                  ),
                  label: Text(_copied ? 'Copied' : 'Copy text'),
                ),
              ),
            ],
          ),
          Center(
            child: TextButton.icon(
              onPressed: _busy ? null : () => _delete(claim!),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Delete claim'),
            ),
          ),
        ],
      ),
    );
  }
}
