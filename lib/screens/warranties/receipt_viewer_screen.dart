import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/empty_state.dart';
import '../../state/app_state.dart';

/// Full-screen zoomable receipt viewer. The receipt file name is resolved
/// against the app's private receipts directory.
class ReceiptViewerScreen extends StatelessWidget {
  const ReceiptViewerScreen({
    super.key,
    required this.receiptFile,
    this.title = 'Receipt',
  });

  final String? receiptFile;
  final String title;

  @override
  Widget build(BuildContext context) {
    final receipts = context.read<AppState>().receipts;
    final path = receiptFile == null ? '' : receipts.pathFor(receiptFile!);
    final file = path.isEmpty ? null : File(path);
    final exists = file != null && file.existsSync();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF0B1220),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1220),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
        body: exists
            ? Column(
                children: <Widget>[
                  Expanded(
                    child: InteractiveViewer(
                      minScale: 1,
                      maxScale: 5,
                      child: Center(
                        child: Image.file(
                          file,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const _MissingReceipt(
                                message:
                                    'This receipt image could not be loaded.',
                              ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.pinch_rounded,
                            color: Colors.white.withValues(alpha: 0.6),
                            size: 17,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Pinch to zoom  •  Drag to pan',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : const _MissingReceipt(
                message:
                    'The receipt image is no longer on this device. Edit the warranty to attach a new one.',
              ),
      ),
    );
  }
}

class _MissingReceipt extends StatelessWidget {
  const _MissingReceipt({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.receipt_long_outlined,
      title: 'Receipt not available',
      message: message,
    );
  }
}
