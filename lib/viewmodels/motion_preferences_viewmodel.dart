import 'package:flutter/foundation.dart';
import '../core/motion/clay_motion.dart';
import '../services/storage_service.dart';

typedef MotionPreferenceReader = Future<String?> Function(String key);
typedef MotionPreferenceWriter = Future<void> Function(String key, String value);

/// Stores and persists the user's Instant-motion preference.
///
/// When no explicit preference has been saved under [storageKey], it defaults
/// to the platform's reduced-motion setting (`MediaQuery.disableAnimations`).
class MotionPreferencesViewModel extends ChangeNotifier {
  static const String storageKey = 'mokuply_instant_motion';

  final MotionPreferenceReader _readString;
  final MotionPreferenceWriter _writeString;

  bool? _userOverride;
  bool _loaded = false;

  MotionPreferencesViewModel({
    MotionPreferenceReader? readString,
    MotionPreferenceWriter? writeString,
  }) : _readString = readString ?? StorageService.getString,
       _writeString = writeString ?? StorageService.setString;

  bool get isLoaded => _loaded;
  bool get hasOverride => _userOverride != null;
  bool? get userOverride => _userOverride;

  /// Effective Instant-motion value given the platform's reduced-motion flag.
  bool instantFor({required bool platformDisableAnimations}) =>
      _userOverride ?? platformDisableAnimations;

  /// Effective [ClayMotion] given the platform's reduced-motion flag.
  ClayMotion motionFor({required bool platformDisableAnimations}) =>
      ClayMotion(enabled: !instantFor(platformDisableAnimations: platformDisableAnimations));

  /// Loads any persisted Instant-motion override from client storage.
  Future<void> load() async {
    try {
      final raw = await _readString(storageKey);
      final parsed = switch (raw) {
        'true' => true,
        'false' => false,
        _ => null,
      };
      final changed = parsed != _userOverride || !_loaded;
      _userOverride = parsed;
      _loaded = true;
      if (changed) notifyListeners();
    } catch (e) {
      debugPrint('MotionPreferencesViewModel.load error: $e');
      if (!_loaded) {
        _loaded = true;
        notifyListeners();
      }
    }
  }

  /// Persists an explicit Instant-motion override (`true` = zero-duration UI).
  Future<void> setInstantMotion(bool value) async {
    if (_userOverride == value && _loaded) return;
    _userOverride = value;
    _loaded = true;
    notifyListeners();
    try {
      await _writeString(storageKey, value ? 'true' : 'false');
    } catch (e) {
      debugPrint('MotionPreferencesViewModel.setInstantMotion error: $e');
    }
  }

  /// Flips the current effective Instant-motion value and persists it.
  Future<void> toggle({bool platformDisableAnimations = false}) {
    final next = !instantFor(platformDisableAnimations: platformDisableAnimations);
    return setInstantMotion(next);
  }
}
