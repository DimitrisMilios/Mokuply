part of 'editor_viewmodel.dart';

/// Screen-wide look edits: layout preset and Backdrop.
mixin _Styling on _EditorState {
  /// Applies a layout preset (headline anchors and phone placement).
  void setLayoutMode(int screenIndex, LayoutMode mode) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].withLayout(mode));
  }

  /// Puts frames and headlines back at their default position, size and tilt.
  void resetCanvasOffsets(int screenIndex) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].withResetPositions());
  }

  // --- Backdrop ---

  void setGradientIndex(int screenIndex, int index) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].withGradientPreset(index));
  }

  void setCustomBackgroundColor(int screenIndex, Color color) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].withSolidBackground(color));
  }

  void setCustomBackgroundImage(int screenIndex, Uint8List? bytes) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].copyWith(customBackgroundImageBytes: () => bytes));
  }

  /// Picks a gradient preset, dropping any Backdrop image.
  void chooseGradient(int screenIndex, int index) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(
      screenIndex,
      _screens[screenIndex].copyWith(customBackgroundImageBytes: () => null).withGradientPreset(index),
    );
  }

  /// Picks a solid colour, dropping any Backdrop image.
  void chooseSolidColor(int screenIndex, Color color) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(
      screenIndex,
      _screens[screenIndex].copyWith(customBackgroundImageBytes: () => null).withSolidBackground(color),
    );
  }

  Future<void> pickCustomBackgroundImage(int screenIndex) async {
    final bytes = await _filePicker.pickImageBytes();
    if (bytes != null) setCustomBackgroundImage(screenIndex, bytes);
  }
}
