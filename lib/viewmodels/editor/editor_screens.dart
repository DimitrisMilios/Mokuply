part of 'editor_viewmodel.dart';

/// Adding, naming, ordering and removing the Screens of the Project.
mixin _ScreenManagement on _EditorState {
  /// Display name of Screen [index] (falls back to its number).
  String screenNameAt(int index) {
    if (!_validIndex(index)) return '';
    final name = _screens[index].name.trim();
    return name.isEmpty ? 'Screen ${index + 1}' : name;
  }

  /// Appends a Screen that inherits the look of [sourceIndex], with
  /// placeholder words and no screenshots, and returns its index.
  int addScreenshot({int sourceIndex = 0}) {
    final safeSource = sourceIndex.clamp(0, _screens.length - 1);
    _screens.add(_screens[safeSource].asNewScreen());
    _syncNotifiers();
    _structureChanged();
    return _screens.length - 1;
  }

  /// Removes Screen [index] (keeping at least one) and returns the clamped
  /// index that callers should select.
  int removeScreenshot(int index, {int currentSelectedIndex = 0}) {
    if (_screens.length <= 1 || !_validIndex(index)) return currentSelectedIndex.clamp(0, _screens.length - 1);
    _screens.removeAt(index);
    _syncNotifiers();
    _structureChanged();
    return currentSelectedIndex.clamp(0, _screens.length - 1);
  }

  /// Inserts a copy of Screen [index] after it and returns the copy's index.
  int duplicateScreenshot(int index) {
    if (!_validIndex(index)) return index;
    final source = _screens[index];
    _screens.insert(index + 1, source.copyWith(name: source.name.isEmpty ? '' : '${source.name} copy'));
    _syncNotifiers();
    _structureChanged();
    return index + 1;
  }

  void setScreenName(int index, String name) {
    if (!_validIndex(index)) return;
    _replaceScreen(index, _screens[index].copyWith(name: name.trim()));
  }

  /// Moves Screen [from] to position [to].
  void moveScreenshot(int from, int to) {
    if (!_validIndex(from) || !_validIndex(to) || from == to) return;
    _screens.insert(to, _screens.removeAt(from));
    _syncNotifiers();
    _structureChanged();
  }

  /// Copies the look of Screen [sourceIndex] onto every other Screen. Each
  /// Screen keeps its own words, screenshots, images and extra text.
  void applyStyleToAllScreens(int sourceIndex) {
    if (!_validIndex(sourceIndex)) return;
    final source = _screens[sourceIndex];
    bool anyChanged = false;
    for (int i = 0; i < _screens.length; i++) {
      if (i == sourceIndex) continue;
      final updated = _screens[i].withStyleOf(source);
      if (identical(updated, _screens[i])) continue;
      _screens[i] = updated;
      if (i < _screenNotifiers.length) _screenNotifiers[i].value = updated;
      anyChanged = true;
    }
    if (anyChanged) _autosaver.schedule(() => _screens);
  }

  /// Replaces the Project with the "Reset set" starter.
  void resetToDefaults() {
    _screens = List.of(BuiltInTemplates.resetSet.initialScreenshots);
    _syncNotifiers();
    _structureChanged();
  }
}
