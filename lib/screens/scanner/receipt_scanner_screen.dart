import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/section_header.dart';
import '../../models/parsed_receipt.dart';
import '../../models/warranty.dart';
import '../../services/ocr_service.dart';
import '../../services/receipt_parser.dart';
import '../../state/app_state.dart';
import '../warranties/add_warranty_screen.dart';
import '../warranties/warranty_details_screen.dart';

/// Receipt scanner: captures or picks a receipt photo, runs offline ML Kit
/// text recognition and opens a pre-filled review form.
class ReceiptScannerScreen extends StatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final OcrService _ocr = const OcrService();

  bool _processing = false;
  String _stage = '';
  ImageSource? _activeSource;
  String? _previewPath;

  Future<void> _pickAndScan(ImageSource source) async {
    if (_processing) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final appState = context.read<AppState>();
    setState(() {
      _processing = true;
      _activeSource = source;
      _stage = source == ImageSource.camera
          ? 'Opening camera…'
          : 'Opening gallery…';
    });

    String? storedFile;
    var handedOff = false;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2200,
        requestFullMetadata: false,
      );
      if (picked == null) {
        if (mounted) {
          setState(() {
            _processing = false;
            _activeSource = null;
            _stage = '';
          });
        }
        return;
      }
      if (!mounted) return;

      setState(() => _stage = 'Saving the receipt securely…');
      storedFile = await appState.receipts.importImage(picked.path);
      if (!mounted) {
        unawaited(appState.receipts.delete(storedFile));
        return;
      }

      final storedPath = appState.receipts.pathFor(storedFile);
      setState(() {
        _previewPath = storedPath;
        _stage = 'Reading text on your device…';
      });

      String? rawText;
      String? ocrError;
      try {
        rawText = await _ocr.recognizeText(storedPath);
      } catch (_) {
        ocrError = 'Text recognition failed.';
      }
      if (!mounted) {
        unawaited(appState.receipts.delete(storedFile));
        return;
      }
      if (rawText != null && rawText.trim().isEmpty) {
        rawText = null;
        ocrError ??= 'No readable text was found.';
      }

      final parsed = rawText == null
          ? const ParsedReceipt()
          : ReceiptParser.parse(rawText);

      setState(() {
        _processing = false;
        _activeSource = null;
        _stage = '';
      });

      handedOff = true;
      final saved = await Navigator.of(context).push<Warranty>(
        MaterialPageRoute<Warranty>(
          builder: (_) => AddWarrantyScreen(
            prefill: parsed,
            initialReceiptFile: storedFile,
            rawReceiptText: rawText,
            ocrError: ocrError,
          ),
        ),
      );
      if (!mounted) return;
      setState(() => _previewPath = null);
      if (saved != null) {
        await _openSaved(saved);
      }
    } on PlatformException catch (error) {
      if (storedFile != null && !handedOff) {
        unawaited(appState.receipts.delete(storedFile));
      }
      if (!mounted) return;
      setState(() {
        _processing = false;
        _activeSource = null;
        _stage = '';
      });
      showAppSnackBar(
        context,
        error.message ?? 'Could not open the camera or gallery.',
        isError: true,
      );
    } catch (_) {
      if (storedFile != null && !handedOff) {
        unawaited(appState.receipts.delete(storedFile));
      }
      if (!mounted) return;
      setState(() {
        _processing = false;
        _activeSource = null;
        _stage = '';
      });
      showAppSnackBar(
        context,
        'Something went wrong while reading that receipt. Please try again or add the warranty manually.',
        isError: true,
      );
    }
  }

  Future<void> _openSaved(Warranty saved) async {
    final remindersOn = context.read<AppState>().remindersEnabled;
    showAppSnackBar(
      context,
      remindersOn
          ? '${saved.productName} saved. Expiry reminders are set.'
          : '${saved.productName} saved. Expiry reminders are currently off.',
      isSuccess: true,
    );
    final id = saved.id;
    if (id == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WarrantyDetailsScreen(warrantyId: id),
      ),
    );
  }

  Future<void> _openManualForm() async {
    if (_processing) return;
    final saved = await Navigator.of(context).push<Warranty>(
      MaterialPageRoute<Warranty>(builder: (_) => const AddWarrantyScreen()),
    );
    if (saved == null || !mounted) return;
    await _openSaved(saved);
  }

  @override
  Widget build(BuildContext context) {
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
        appBar: AppBar(
          title: const Text('Receipt Scanner'),
          actions: <Widget>[
            IconButton(
              tooltip: 'Scanning tips',
              onPressed: _processing ? null : _showTips,
              icon: const Icon(Icons.help_outline_rounded),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _ScannerHero(hasPreview: _previewPath != null),
                const SizedBox(height: 14),
                _PreviewCard(
                  previewPath: _previewPath,
                  processing: _processing,
                  stage: _stage,
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: _processing && _activeSource == ImageSource.camera
                      ? 'Scanning receipt…'
                      : 'Take Photo',
                  icon: Icons.photo_camera_outlined,
                  loading: _processing && _activeSource == ImageSource.camera,
                  onPressed: _processing
                      ? null
                      : () => _pickAndScan(ImageSource.camera),
                ),
                const SizedBox(height: 11),
                AppOutlinedButton(
                  label: _processing && _activeSource == ImageSource.gallery
                      ? 'Scanning receipt…'
                      : 'Choose from Gallery',
                  icon: Icons.photo_library_outlined,
                  onPressed: _processing
                      ? null
                      : () => _pickAndScan(ImageSource.gallery),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _processing ? null : _openManualForm,
                  child: const Text('Enter warranty details manually'),
                ),
                const SizedBox(height: 14),
                const _HowItWorksCard(),
                const SizedBox(height: 12),
                const _PrivacyNote(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTips() {
    showAppInfoDialog(
      context,
      title: 'Tips for a clean scan',
      message:
          '• Place the receipt on a flat, dark surface in good light.\n'
          '• Keep the whole bill inside the frame, including the store name, date, total and warranty line.\n'
          '• Flatten folds and avoid shadows or glare.\n'
          '• You can always correct any field on the review screen before saving.',
      icon: Icons.tips_and_updates_outlined,
      buttonLabel: 'Got it',
    );
  }
}

class _ScannerHero extends StatelessWidget {
  const _ScannerHero({required this.hasPreview});

  final bool hasPreview;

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
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            child: const Icon(
              Icons.document_scanner_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Scan your purchase receipt',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'On-device text recognition fills product, price, date and warranty details — even offline.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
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

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.previewPath,
    required this.processing,
    required this.stage,
  });

  final String? previewPath;
  final bool processing;
  final String stage;

  @override
  Widget build(BuildContext context) {
    final path = previewPath;
    return Container(
      height: 214,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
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
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (path == null)
            const _PreviewPlaceholder()
          else
            Image.file(
              File(path),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const _PreviewPlaceholder(),
            ),
          if (processing)
            Container(
              color: AppColors.textDark.withValues(alpha: 0.62),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      stage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'This usually takes a few seconds.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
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

class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFEDF4FD), Color(0xFFE3EEFB)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: 13),
          const Text(
            'Your receipt preview appears here',
            style: TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Take a photo or pick one from your gallery',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            title: 'How scanning works',
            subtitle: 'Three quick steps, fully offline',
          ),
          const SizedBox(height: 12),
          const _StepRow(
            number: '1',
            title: 'Capture the receipt',
            description: 'Take a photo or choose one from your gallery.',
          ),
          const _StepRow(
            number: '2',
            title: 'We read it on your device',
            description:
                'ML Kit extracts the text, then we look for the product, brand, date, total, store and warranty period.',
          ),
          const _StepRow(
            number: '3',
            title: 'Review and save',
            description:
                'Check the suggested details, fix anything that looks off, and save it with the receipt attached.',
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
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

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.tealBg.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.lock_outline_rounded, color: AppColors.teal, size: 18),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Receipt photos are read on your phone by Google ML Kit and saved only in this app\'s private storage. Nothing is uploaded.',
              style: TextStyle(
                color: AppColors.teal,
                fontSize: 12,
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
