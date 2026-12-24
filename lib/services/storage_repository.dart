import 'dart:typed_data';

/// Low-level key/value store for UTF-8 text and binary blobs.
///
/// Implementations preserve existing `mokuply_*` and `template_*` keys.
abstract interface class StorageRepository {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> removeString(String key);

  Future<Uint8List?> getBytes(String key);
  Future<void> setBytes(String key, Uint8List value);
  Future<void> removeBytes(String key);
}
