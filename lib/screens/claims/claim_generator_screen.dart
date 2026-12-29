import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/launch_utils.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_avatar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/service_centre.dart';
import '../../models/warranty.dart';
import '../../models/warranty_claim.dart';
import '../../services/claim_builder.dart';
import '../../state/app_state.dart';
import '../warranties/add_warranty_screen.dart';
import 'claim_history_screen.dart';

/// Builds a complete warranty claim request from a saved warranty, an issue
/// description and an optional service centre. The generated request is saved
/// to claim history and can be shared by email, WhatsApp, anywhere or copied.
class ClaimGeneratorScreen extends StatefulWidget {
  const ClaimGeneratorScreen({super.key, this.preselectedWarrantyId});

  final int? preselectedWarrantyId;

  @override
  State<ClaimGeneratorScreen> createState() => _ClaimGeneratorScreenState();
}

class _ClaimGeneratorScreenState extends State<ClaimGeneratorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _issueController = TextEditingController();

  int? _warrantyId;
  int? _centreId;
  String _reference = ClaimBuilder.newReference();
  DateTime _generatedAt = DateTime.now();
  WarrantyClaim? _generatedClaim;
  bool _generating = false;
  bool _sharing = false;

  static const List<String> _issueSuggestions = <String>[
    'Not switching on',
    'Display / screen problem',
    'Battery draining fast',
    'Unusual noise',
    'Heating issue',
    'Stopped working',
    'Damaged on arrival',
  ];

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    if (appState.warrantyByIdOrNull(widget.preselectedWarrantyId) != null) {
      _warrantyId = widget.preselectedWarrantyId;
    } else if (appState.warranties.length == 1) {
      _warrantyId = appState.warranties.first.id;
    }
  }

  @override
  void dispose() {
    _issueController.dispose();
    super.dispose();
  }

  ServiceCentre? _selectedCentre(AppState appState) {
    final id = _centreId;
    if (id == null) return null;
    for (final centre in appState.serviceCentres) {
      if (centre.id == id) return centre;
    }
    return null;
  }

  /// Clears a previously generated claim when any input changes and prepares
  /// a fresh reference for the next draft.
  void _onDraftChanged() {
    setState(() {
      if (_generatedClaim != null) {
        _generatedClaim = null;
        _reference = ClaimBuilder.newReference();
        _generatedAt = DateTime.now();
      }
    });
  }

  void _appendSuggestion(String suggestion) {
    final current = _issueController.text.trim();
    String separator;
    if (current.isEmpty) {
      separator = '';
    } else if (RegExp(r'[.!?]$').hasMatch(current)) {
      separator = ' ';
    } else {
      separator = '. ';
    }
    final next = '$current$separator$suggestion';
    if (next.length > 600) {
      showAppSnackBar(
        context,
        'The issue description is full. Remove some text before adding more.',
      );
      return;
    }
    _setIssueText(next);
  }

  void _setIssueText(String value) {
    _issueController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _onDraftChanged();
  }

  String? _validateIssue(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Describe what went wrong with the product';
    if (text.length < 10) {
      return 'Add a little more detail (at least 10 characters)';
    }
    return null;
  }

  Future<void> _openAddWarranty() async {
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(builder: (_) => const AddWarrantyScreen()),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _warrantyId = saved.id;
      _generatedClaim = null;
      _reference = ClaimBuilder.newReference();
      _generatedAt = DateTime.now();
    });
    showAppSnackBar(
      context,
      '${saved.productName} added and selected for this claim.',
      isSuccess: true,
    );
  }

  Future<void> _generate() async {
    if (_generating) return;
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final appState = context.read<AppState>();
    final warranty = appState.warrantyByIdOrNull(_warrantyId);
    final user = appState.user;
    if (warranty == null || warranty.id == null || user == null) {
      showAppSnackBar(
        context,
        'Select a saved warranty before generating a claim.',
        isError: true,
      );
      return;
    }

    final issue = _issueController.text.trim();
    final text = ClaimBuilder.build(
      user: user,
      warranty: warranty,
      issueDescription: issue,
      reference: _reference,
      generatedAt: _generatedAt,
      centre: _selectedCentre(appState),
    );

    setState(() => _generating = true);
    try {
      final saved = await appState.saveClaim(
        warranty: warranty,
        claimNumber: _reference,
        issueDescription: issue,
        generatedText: text,
      );
      if (!mounted) return;
      setState(() {
        _generatedClaim = saved;
        _generating = false;
      });
      showAppSnackBar(
        context,
        'Claim ${saved.claimNumber} generated and saved to history.',
        isSuccess: true,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _generating = false);
      showAppSnackBar(
        context,
        'Could not generate the claim. Please try again.',
        isError: true,
      );
    }
  }

  void _startAnother() {
    setState(() {
      _generatedClaim = null;
      _issueController.clear();
      _reference = ClaimBuilder.newReference();
      _generatedAt = DateTime.now();
    });
  }

  Future<WarrantyClaim> _markShared(WarrantyClaim claim, AppState appState) {
    return appState.markClaimShared(claim);
  }

  Future<void> _shareClaim(WarrantyClaim claim) async {
    if (_sharing) return;
    setState(() => _sharing = true);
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
      final updated = await _markShared(claim, appState);
      if (!mounted) return;
      setState(() {
        _generatedClaim = updated;
        _sharing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _sharing = false);
      showAppSnackBar(
        context,
        'Could not open the share sheet. Try copying the claim text instead.',
        isError: true,
      );
    }
  }

  Future<void> _emailClaim(WarrantyClaim claim) async {
    if (_sharing) return;
    final appState = context.read<AppState>();
    final warranty = appState.warrantyByIdOrNull(claim.warrantyId);
    final centre = _selectedCentre(appState);
    final subject = warranty == null
        ? 'Warranty Claim ${claim.claimNumber}'
        : ClaimBuilder.emailSubject(warranty);
    final uri = Uri(
      scheme: 'mailto',
      path: centre?.email.trim() ?? '',
      queryParameters: <String, String>{
        'subject': subject,
        'body': claim.generatedText,
      },
    );

    setState(() => _sharing = true);
    final launched = await launchExternal(
      context,
      uri,
      failureMessage:
          'No email app is available. Copy the claim text and paste it into your email.',
    );
    if (!mounted) return;
    if (!launched) {
      setState(() => _sharing = false);
      return;
    }
    final updated = await _markShared(claim, appState);
    if (!mounted) return;
    setState(() {
      _generatedClaim = updated;
      _sharing = false;
    });
  }

  Future<void> _whatsappClaim(WarrantyClaim claim) async {
    if (_sharing) return;
    final appState = context.read<AppState>();
    final centre = _selectedCentre(appState);
    final digits = centre == null ? '' : Formatters.digitsOnly(centre.phone);
    String target;
    if (digits.length == 10) {
      target = '91$digits';
    } else if (digits.length == 12 && digits.startsWith('91')) {
      target = digits;
    } else {
      target = '';
    }
    final encoded = Uri.encodeComponent(claim.generatedText);
    final uri = Uri.parse(
      target.isEmpty
          ? 'https://wa.me/?text=$encoded'
          : 'https://wa.me/$target?text=$encoded',
    );

    setState(() => _sharing = true);
    final launched = await launchExternal(
      context,
      uri,
      failureMessage:
          'Could not open WhatsApp. Copy the claim text and paste it into a chat instead.',
    );
    if (!mounted) return;
    if (!launched) {
      setState(() => _sharing = false);
      return;
    }
    final updated = await _markShared(claim, appState);
    if (!mounted) return;
    setState(() {
      _generatedClaim = updated;
      _sharing = false;
    });
  }

  Future<void> _copyClaim(WarrantyClaim claim) async {
    if (_sharing) return;
    final appState = context.read<AppState>();
    try {
      await Clipboard.setData(ClipboardData(text: claim.generatedText));
      final updated = await _markShared(claim, appState);
      if (!mounted) return;
      setState(() => _generatedClaim = updated);
      showAppSnackBar(
        context,
        'Claim text copied. Paste it into any app.',
        isSuccess: true,
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not copy the claim text. Please try again.',
        isError: true,
      );
    }
  }

  void _openHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ClaimHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user;
    final warranties = appState.warranties;
    final warranty = appState.warrantyByIdOrNull(_warrantyId);
    final centre = _selectedCentre(appState);
    final generatedClaim = _generatedClaim;
    final issueText = _issueController.text.trim();

    final previewText = warranty != null && user != null
        ? ClaimBuilder.build(
            user: user,
            warranty: warranty,
            issueDescription: issueText.isEmpty
                ? 'Describe the problem with the product here…'
                : issueText,
            reference: _reference,
            generatedAt: _generatedAt,
            centre: centre,
          )
        : '';

    final expired =
        warranty != null && warranty.statusOn(DateTime.now()) == WarrantyStatus.expired;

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
          title: const Text('Claim Generator'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Claim history',
              onPressed: _openHistory,
              icon: const Icon(Icons.history_rounded),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: warranties.isEmpty
            ? EmptyState(
                icon: Icons.assignment_outlined,
                title: 'Add a warranty first',
                message:
                    'Claim requests are built from a saved warranty, so add a product and its purchase details to get started.',
                actionLabel: 'Add Warranty',
                actionIcon: Icons.add_rounded,
                onAction: _openAddWarranty,
              )
            : SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (expired) ...<Widget>[
                        _ExpiredWarning(warranty: warranty),
                        const SizedBox(height: 14),
                      ],
                      const SectionHeader(
                        title: 'Build your claim request',
                        subtitle:
                            'Pick the product, describe the problem and choose where to send it.',
                      ),
                      const SizedBox(height: 16),
                      const _StepTitle(step: '1', title: 'Choose the product'),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        key: ValueKey<String>(
                          'warranty-${warranty?.id ?? 0}-${warranties.length}',
                        ),
                        initialValue: warranty?.id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Product under warranty *',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        items: warranties
                            .where((item) => item.id != null)
                            .map(
                              (item) => DropdownMenuItem<int>(
                                value: item.id!,
                                child: Text(
                                  '${item.productName}  •  ${item.brand}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Select a product for this claim' : null,
                        onChanged: (value) {
                          if (value == _warrantyId) return;
                          setState(() {
                            _warrantyId = value;
                            if (_generatedClaim != null) {
                              _generatedClaim = null;
                              _reference = ClaimBuilder.newReference();
                              _generatedAt = DateTime.now();
                            }
                          });
                        },
                      ),
                      if (warranty != null) ...<Widget>[
                        const SizedBox(height: 10),
                        _SelectedWarrantySummary(warranty: warranty),
                      ],
                      const SizedBox(height: 22),
                      const _StepTitle(step: '2', title: 'Describe the issue'),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _issueController,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 600,
                        decoration: const InputDecoration(
                          labelText: 'What went wrong? *',
                          hintText:
                              'e.g. The screen flickers and switches off after about 10 minutes of use.',
                          alignLabelWithHint: true,
                        ),
                        validator: _validateIssue,
                        onChanged: (_) => _onDraftChanged(),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 7,
                        runSpacing: 8,
                        children: _issueSuggestions
                            .map(
                              (suggestion) => ActionChip(
                                label: Text(suggestion),
                                onPressed: () => _appendSuggestion(suggestion),
                                backgroundColor: AppColors.surface,
                                side: const BorderSide(color: AppColors.border),
                                labelStyle: const TextStyle(
                                  color: AppColors.textDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 0,
                                ),
                                visualDensity: VisualDensity.compact,
                                shape: const StadiumBorder(),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 22),
                      const _StepTitle(
                        step: '3',
                        title: 'Send to a service centre (optional)',
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        key: ValueKey<String>(
                          'centre-${centre?.id ?? 0}-${appState.serviceCentres.length}',
                        ),
                        initialValue: centre?.id ?? 0,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Service centre',
                          prefixIcon: const Icon(Icons.support_agent_rounded),
                          helperText: appState.serviceCentres.isEmpty
                              ? 'No saved centres yet. Add them from the Service tab.'
                              : 'Saved centres are listed here. This is optional.',
                          helperMaxLines: 2,
                        ),
                        items: <DropdownMenuItem<int>>[
                          const DropdownMenuItem<int>(
                            value: 0,
                            child: Text('No specific service centre'),
                          ),
                          ...appState.serviceCentres
                              .where((item) => item.id != null)
                              .map(
                                (item) => DropdownMenuItem<int>(
                                  value: item.id!,
                                  child: Text(
                                    item.brand.trim().isEmpty
                                        ? item.name
                                        : '${item.name}  •  ${item.brand}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                        ],
                        onChanged: (value) {
                          final next = (value == null || value == 0) ? null : value;
                          if (next == _centreId) return;
                          setState(() {
                            _centreId = next;
                            if (_generatedClaim != null) {
                              _generatedClaim = null;
                              _reference = ClaimBuilder.newReference();
                              _generatedAt = DateTime.now();
                            }
                          });
                        },
                      ),
                      if (centre != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  centre.hasEmail
                                      ? 'The claim will be addressed to ${centre.name} and the Email button will open a message to ${centre.email.trim()}.'
                                      : 'The claim will be addressed to ${centre.name}. Add an email to this centre if you want the Email button to pre-fill the recipient.',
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
                      ],
                      const SizedBox(height: 22),
                      SectionHeader(
                        title: 'Claim request preview',
                        subtitle: 'Reference $_reference  •  live draft',
                        actionLabel: generatedClaim == null ? null : 'History',
                        onAction: generatedClaim == null ? null : _openHistory,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: generatedClaim == null
                                        ? AppColors.warning
                                        : AppColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  generatedClaim == null
                                      ? 'Draft preview — not saved yet'
                                      : 'Generated claim ${generatedClaim.claimNumber}',
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: AppColors.fieldFill,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: previewText.isEmpty
                                  ? const Text(
                                      'Choose a product to see the claim request.',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    )
                                  : SelectableText(
                                      previewText,
                                      style: const TextStyle(
                                        color: AppColors.textDark,
                                        fontSize: 12.2,
                                        height: 1.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (generatedClaim == null) ...<Widget>[
                        AppButton(
                          label: 'Generate Claim Request',
                          icon: Icons.assignment_turned_in_outlined,
                          loading: _generating,
                          onPressed: _generate,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Saving creates a claim request in your history with a unique reference number. You can then share it by email, WhatsApp or any app.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            height: 1.42,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ] else
                        _GeneratedPanel(
                          claim: generatedClaim,
                          busy: _sharing,
                          onShare: () => _shareClaim(generatedClaim),
                          onEmail: () => _emailClaim(generatedClaim),
                          onWhatsApp: () => _whatsappClaim(generatedClaim),
                          onCopy: () => _copyClaim(generatedClaim),
                          onAnother: _startAnother,
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _ExpiredWarning extends StatelessWidget {
  const _ExpiredWarning({required this.warranty});

  final Warranty warranty;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'This warranty expired on ${AppDates.formatDate(warranty.expiryDate)}. You can still generate a request, but the service centre may decline it as out of warranty.',
              style: const TextStyle(
                color: AppColors.warning,
                fontSize: 12.5,
                height: 1.42,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.step, required this.title});

  final String step;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 9),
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
      ],
    );
  }
}

class _SelectedWarrantySummary extends StatelessWidget {
  const _SelectedWarrantySummary({required this.warranty});

  final Warranty warranty;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final status = warranty.statusOn(now);
    final days = warranty.daysRemainingOn(now);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              CategoryVisuals.iconForWarranty(warranty),
              color: AppColors.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  warranty.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Expires ${AppDates.formatDate(warranty.expiryDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(status: status, daysRemaining: days, compact: true),
        ],
      ),
    );
  }
}

class _GeneratedPanel extends StatelessWidget {
  const _GeneratedPanel({
    required this.claim,
    required this.busy,
    required this.onShare,
    required this.onEmail,
    required this.onWhatsApp,
    required this.onCopy,
    required this.onAnother,
  });

  final WarrantyClaim claim;
  final bool busy;
  final VoidCallback onShare;
  final VoidCallback onEmail;
  final VoidCallback onWhatsApp;
  final VoidCallback onCopy;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) {
    final shared = claim.isShared;
    final color = shared ? AppColors.success : AppColors.primary;
    final background = shared ? AppColors.successBg : AppColors.primaryLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  shared
                      ? Icons.send_rounded
                      : Icons.check_circle_outline_rounded,
                  color: color,
                  size: 23,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      shared
                          ? 'Claim saved and marked as shared'
                          : 'Claim request generated',
                      style: TextStyle(
                        color: color,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${claim.claimNumber} is saved in Claim History.',
                      style: TextStyle(
                        color: color.withValues(alpha: 0.9),
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SoftChip(
                label: claim.status,
                icon: shared ? Icons.send_rounded : Icons.description_outlined,
                color: shared ? AppColors.success : AppColors.violet,
                background:
                    shared ? Colors.white : AppColors.violetBg,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Send your claim',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: <Widget>[
            Expanded(
              child: _ClaimActionButton(
                label: 'Share',
                icon: Icons.ios_share_rounded,
                primary: true,
                onPressed: busy ? null : onShare,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ClaimActionButton(
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                onPressed: busy ? null : onEmail,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: <Widget>[
            Expanded(
              child: _ClaimActionButton(
                label: 'WhatsApp',
                icon: Icons.chat_outlined,
                onPressed: busy ? null : onWhatsApp,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _ClaimActionButton(
                label: 'Copy text',
                icon: Icons.copy_rounded,
                onPressed: busy ? null : onCopy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Text(
          'Email, WhatsApp and Copy mark this claim as Shared. If a centre has a direct 10-digit phone number, WhatsApp opens a chat with them; otherwise it opens WhatsApp with the text ready to send.',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 11.8,
            height: 1.42,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            onPressed: busy ? null : onAnother,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Create another claim'),
          ),
        ),
      ],
    );
  }
}

class _ClaimActionButton extends StatelessWidget {
  const _ClaimActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final textStyle = const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
    );
    if (primary) {
      return FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: textStyle,
        ),
        icon: Icon(icon, size: 18),
        label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.primarySoft, width: 1.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
        ),
        textStyle: textStyle,
      ),
      icon: Icon(icon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
