import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

/// Opens phone, email, WhatsApp or web links in an external app and shows a
/// helpful snack bar when no app can handle the request.
Future<bool> launchExternal(
  BuildContext context,
  Uri uri, {
  String failureMessage = 'No app is available to open this link.',
}) async {
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      _showFailure(context, failureMessage);
    }
    return launched;
  } catch (_) {
    if (context.mounted) _showFailure(context, failureMessage);
    return false;
  }
}

void _showFailure(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: const Color(0xFFB91C1C),
      content: Row(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}

/// Shows a modal dialog with the receipt image pinned to the top. Falls back
/// to an icon if the stored file is missing.
class ReceiptImageView extends StatelessWidget {
  const ReceiptImageView({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.borderRadius = 14,
    this.height,
    this.backgroundColor = AppColors.primaryLight,
  });

  final String path;
  final BoxFit fit;
  final double borderRadius;
  final double? height;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (path.isEmpty) {
      image = _placeholder();
    } else {
      image = Image.file(
        File(path),
        fit: fit,
        height: height,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        width: double.infinity,
        color: backgroundColor,
        child: image,
      ),
    );
  }

  Widget _placeholder() {
    return Center(
      child: Icon(
        Icons.receipt_long_rounded,
        color: AppColors.primary.withValues(alpha: 0.5),
        size: 42,
      ),
    );
  }
}
