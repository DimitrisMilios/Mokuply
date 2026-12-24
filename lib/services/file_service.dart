import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Injectable interface for selecting image and Template files from the user's device.
abstract interface class FilePickerService {
  Future<Uint8List?> pickImageBytes();
  Future<Uint8List?> pickTemplateFileBytes();
}

/// Default [FilePickerService] backed by [FilePicker].
class PlatformFilePickerService implements FilePickerService {
  const PlatformFilePickerService();

  @override
  Future<Uint8List?> pickImageBytes() => FileService.pickImageBytes();

  @override
  Future<Uint8List?> pickTemplateFileBytes() => FileService.pickTemplateFileBytes();
}

/// Abstraction over file picking for testability.
class FileService {
  /// Opens the platform file picker for images and returns raw bytes.
  /// Returns null if the user cancels or no data is available.
  static Future<Uint8List?> pickImageBytes() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        return result.files.single.bytes;
      }
    } catch (e) {
      debugPrint('FileService.pickImageBytes error: $e');
    }
    return null;
  }

  /// Opens the platform file picker for template files (.zip, or the older
  /// .mokuply / .json) and returns their raw bytes.
  static Future<Uint8List?> pickTemplateFileBytes() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'mokuply', 'json'],
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        return result.files.single.bytes;
      }
    } catch (e) {
      debugPrint('FileService.pickTemplateFileBytes error: $e');
    }
    return null;
  }
}
