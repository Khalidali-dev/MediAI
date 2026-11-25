import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Zero-Cost Local Media Storage Service.
///
/// Ensures high-resolution clinical lesion images remain strictly on the local
/// physical device (via [path_provider]), avoiding any Firebase Cloud Storage
/// upload or cloud billing ($0 cloud cost).
class LocalMediaStorageService {
  LocalMediaStorageService._();
  static final LocalMediaStorageService instance = LocalMediaStorageService._();

  static const String _subDirectory = 'mediscan_local_media';

  /// Returns the persistent directory where clinical images are stored locally.
  Future<Directory> get _localMediaDirectory async {
    final docsDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory('${docsDir.path}/$_subDirectory');
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    return mediaDir;
  }

  /// Copies a captured or cropped image from temporary cache to permanent local storage.
  ///
  /// Returns the persistent local file path.
  Future<String> saveImagePermanently({
    required String sourcePath,
    required String encounterId,
  }) async {
    try {
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) {
        debugPrint('[LocalMediaStorage] Source file not found: $sourcePath');
        return sourcePath;
      }

      final mediaDir = await _localMediaDirectory;
      final fileExtension = sourcePath.contains('.')
          ? sourcePath.substring(sourcePath.lastIndexOf('.'))
          : '.jpg';

      final cleanEncounterId = encounterId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final targetFileName = 'lesion_${cleanEncounterId}_${DateTime.now().millisecondsSinceEpoch}$fileExtension';
      final targetPath = '${mediaDir.path}/$targetFileName';

      // Copy file to persistent local storage
      final savedFile = await sourceFile.copy(targetPath);
      debugPrint(
          '[LocalMediaStorage] Image persisted locally (\$0 Cloud Storage): ${savedFile.path}');
      return savedFile.path;
    } catch (e) {
      debugPrint('[LocalMediaStorage] Error copying image to permanent storage: $e');
      return sourcePath;
    }
  }

  /// Checks if a local file exists on the device.
  bool fileExistsLocally(String? path) {
    if (path == null || path.isEmpty) return false;
    return File(path).existsSync();
  }

  /// Deletes a local image when a record is deleted.
  Future<void> deleteLocalMedia(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        debugPrint('[LocalMediaStorage] Deleted local media: $path');
      }
    } catch (e) {
      debugPrint('[LocalMediaStorage] Error deleting local media: $e');
    }
  }
}
