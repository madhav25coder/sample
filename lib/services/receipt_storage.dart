import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Copies receipt images into the app's private documents folder and resolves
/// stored file names back to absolute paths.
class ReceiptStorage {
  Directory? _directory;

  /// Creates the `receipts` folder. Safe to call more than once.
  Future<void> initialize() async {
    if (_directory != null) return;
    try {
      final documents = await getApplicationDocumentsDirectory();
      final directory = Directory(p.join(documents.path, 'receipts'));
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      _directory = directory;
    } catch (_) {
      // Path provider is unavailable in some test/desktop environments.
      _directory = null;
    }
  }

  bool get isReady => _directory != null;

  Future<Directory> _ensureDirectory() async {
    if (_directory == null) await initialize();
    final directory = _directory;
    if (directory == null) {
      throw StateError('Receipt storage is not available on this device.');
    }
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  /// Copies [sourcePath] into private storage and returns the stored file name.
  Future<String> importImage(String sourcePath) async {
    final directory = await _ensureDirectory();
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const FileSystemException('The selected image could not be read.');
    }

    var extension = p.extension(sourcePath).toLowerCase();
    if (extension != '.jpg' &&
        extension != '.jpeg' &&
        extension != '.png' &&
        extension != '.webp') {
      extension = '.jpg';
    }
    final random = Random().nextInt(0xFFFFFF).toRadixString(16);
    final fileName =
        'receipt_${DateTime.now().millisecondsSinceEpoch}_$random$extension';
    final destination = p.join(directory.path, fileName);
    await source.copy(destination);
    return fileName;
  }

  /// Absolute path for a stored receipt file name. Returns an empty string
  /// when storage has not been initialised.
  String pathFor(String fileName) {
    final directory = _directory;
    if (directory == null) return '';
    final safeName = p.basename(fileName);
    return p.join(directory.path, safeName);
  }

  File? fileFor(String? fileName) {
    if (fileName == null || fileName.trim().isEmpty) return null;
    final path = pathFor(fileName);
    if (path.isEmpty) return null;
    return File(path);
  }

  Future<bool> exists(String? fileName) async {
    final file = fileFor(fileName);
    if (file == null) return false;
    try {
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  Future<void> delete(String? fileName) async {
    final file = fileFor(fileName);
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Cleanup failure should never break the user's flow.
    }
  }
}
