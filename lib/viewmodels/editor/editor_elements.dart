part of 'editor_viewmodel.dart';

/// Adding, editing and removing the Elements of a Screen.
/// Pure geometry/text edits live in `ScreenElementEdits`.
mixin _ElementEditing on _EditorState {
  /// Phone frame [id] on Screen [screenIndex], or null.
  CanvasDeviceItem? deviceById(int screenIndex, String id) =>
      _validIndex(screenIndex) ? _screens[screenIndex].deviceById(id) : null;

  /// Custom image [id] on Screen [screenIndex], or null.
  CanvasImageItem? imageById(int screenIndex, String id) =>
      _validIndex(screenIndex) ? _screens[screenIndex].imageById(id) : null;

  /// True when [id] is an Element of Screen [screenIndex].
  bool elementExistsAt(int screenIndex, String id) =>
      _validIndex(screenIndex) && _screens[screenIndex].hasElement(id);

  /// Stored offset of Element [id] on Screen [screenIndex], or null if gone.
  Offset? elementOffsetAt(int screenIndex, String id) =>
      _validIndex(screenIndex) ? _screens[screenIndex].elementOffset(id) : null;

  /// Any text Element of Screen [screenIndex] in one shape, or null.
  TextElement? textElementAt(int screenIndex, String id) =>
      _validIndex(screenIndex) ? _screens[screenIndex].textElement(id) : null;

  // --- Geometry (any Screen, any Element) ---

  /// Moves Element [id] of Screen [index]; positions are shared by both Stores.
  void moveElement(int index, String id, double offsetX, double offsetY) {
    if (!_validIndex(index)) return;
    _replaceScreen(index, _screens[index].moveElement(id, offsetX, offsetY));
  }

  /// Phone frames and images take a scale factor, text a font size in export px.
  void resizeElement(int index, String id, double value) {
    if (!_validIndex(index)) return;
    _replaceScreen(index, _screens[index].resizeElement(id, value));
  }

  /// Rotates a phone frame, image or extra text. Headlines cannot rotate.
  void rotateElement(int index, String id, double degrees) {
    if (!_validIndex(index)) return;
    _replaceScreen(index, _screens[index].rotateElement(id, degrees));
  }

  /// Moves Element [id] on Screen [index] by ([dx], [dy]) offset units.
  void nudgeElement(int index, String id, double dx, double dy) {
    final current = elementOffsetAt(index, id);
    if (current == null) return;
    moveElement(index, id, current.dx + dx, current.dy + dy);
  }

  // --- Duplicate and remove (any Element type) ---

  /// Copies a phone frame, image or extra text next to the original on Screen
  /// [screenIndex] and returns the new Element id (or null if unsupported).
  String? duplicateElement(int screenIndex, String id) {
    if (!_validIndex(screenIndex)) return null;
    final kind = ElementKind.of(id);
    if (kind == null || !kind.isFreeform) return null;
    final current = _screens[screenIndex];
    final newId = kind.newId();
    final updated = current.duplicateElement(id, newId);
    if (identical(updated, current)) return null;
    _replaceScreen(screenIndex, updated);
    return newId;
  }

  /// Removes any Element on Screen [screenIndex]. Headline and subtitle are
  /// cleared instead; the last phone frame is kept. Returns true if removed
  /// (not merely cleared).
  bool removeElement(int screenIndex, String id) {
    if (!_validIndex(screenIndex)) return false;
    final current = _screens[screenIndex];
    final kind = ElementKind.of(id);
    if (kind == null) return false;
    if (kind.isHeadline) {
      _replaceScreen(screenIndex, current.editText(id, text: ''));
      return false;
    }
    if (kind == ElementKind.device && current.effectiveDevices.length <= 1) return false;
    final updated = current.removeElement(id);
    if (identical(updated, current)) return false;
    _replaceScreen(screenIndex, updated);
    return true;
  }

  // --- Phone frames ---

  String addDeviceFrame(int screenIndex, [DeviceFrameStyle? style]) {
    final current = _screens[screenIndex];
    final devices = current.effectiveDevices;
    final id = ElementKind.device.newId();
    final frame = CanvasDeviceItem(
      id: id,
      frameStyle: style ?? DeviceFrameStyle.realistic,
      scale: 0.75,
      offsetX: devices.length * 90.0 - 45.0,
    );
    _replaceScreen(screenIndex, current.copyWith(devices: [...devices, frame]));
    return id;
  }

  /// Removes a frame (never the last one) and returns the updated Screen.
  MockupScreen removeDeviceFrame(int screenIndex, String deviceId) {
    final current = _screens[screenIndex];
    final updated = current.removeElement(deviceId);
    if (!identical(updated, current)) _replaceScreen(screenIndex, updated);
    return updated;
  }

  void setDeviceFrameStyle(int screenIndex, String id, DeviceFrameStyle style) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateDevice(id, (d) => d.copyWith(frameStyle: style)));
  }

  void setDeviceFrameScale(int screenIndex, String id, double scale) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateDevice(id, (d) => d.copyWith(scale: scale)));
  }

  void setDeviceFrameRotation(int screenIndex, String id, double rotation) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateDevice(id, (d) => d.copyWith(rotation: rotation)));
  }

  void setDeviceFrameShadow(int screenIndex, String id, bool hasShadow) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateDevice(id, (d) => d.copyWith(hasShadow: hasShadow)));
  }

  /// Stores the App Screenshot shown inside [deviceId] for [target].
  void setDeviceScreenshot(int screenIndex, String deviceId, StoreTarget target, Uint8List? bytes) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(
      screenIndex,
      _screens[screenIndex].updateDevice(deviceId, (d) => d.withScreenshotFor(target, bytes)),
    );
  }

  Future<void> pickDeviceScreenshot(int screenIndex, String deviceId, StoreTarget target) async {
    final bytes = await _filePicker.pickImageBytes();
    if (bytes != null) setDeviceScreenshot(screenIndex, deviceId, target, bytes);
  }

  // --- Images ---

  Future<String?> pickAndAddCustomImageItem(int screenIndex) async {
    final bytes = await _filePicker.pickImageBytes();
    if (bytes == null) return null;
    return addCustomImageItem(screenIndex, bytes);
  }

  String addCustomImageItem(int screenIndex, Uint8List bytes) {
    final current = _screens[screenIndex];
    final id = ElementKind.image.newId();
    final image = CanvasImageItem(id: id, imageBytes: bytes);
    _replaceScreen(screenIndex, current.copyWith(customImageItems: [...current.customImageItems, image]));
    return id;
  }

  MockupScreen removeCustomImageItem(int screenIndex, String imageId) {
    final current = _screens[screenIndex];
    final updated = current.removeElement(imageId);
    if (!identical(updated, current)) _replaceScreen(screenIndex, updated);
    return updated;
  }

  void setCustomImageScale(int screenIndex, String id, double scale) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateImage(id, (i) => i.copyWith(scale: scale)));
  }

  void setCustomImageRotation(int screenIndex, String id, double rotation) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateImage(id, (i) => i.copyWith(rotation: rotation)));
  }

  void setCustomImageOpacity(int screenIndex, String id, double opacity) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateImage(id, (i) => i.copyWith(opacity: opacity)));
  }

  void setCustomImageShadow(int screenIndex, String id, bool hasShadow) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(screenIndex, _screens[screenIndex].updateImage(id, (i) => i.copyWith(hasShadow: hasShadow)));
  }

  // --- Text ---

  String addCustomTextElement(int screenIndex) {
    final current = _screens[screenIndex];
    final id = ElementKind.text.newId();
    final text = CanvasTextItem(id: id, text: 'New Text Element', fontSize: 28.0, offsetY: 80.0);
    _replaceScreen(screenIndex, current.copyWith(customTextItems: [...current.customTextItems, text]));
    return id;
  }

  MockupScreen removeCustomTextElement(int screenIndex, String id) {
    final current = _screens[screenIndex];
    final updated = current.removeElement(id);
    if (!identical(updated, current)) _replaceScreen(screenIndex, updated);
    return updated;
  }

  /// Edits the headline, the subtitle or an extra text on Screen [screenIndex].
  void editText(
    int screenIndex,
    String id, {
    String? text,
    String? font,
    double? fontSize,
    FontWeight? weight,
    Color? color,
    TextAlign? alignment,
    double? rotation,
  }) {
    if (!_validIndex(screenIndex)) return;
    _replaceScreen(
      screenIndex,
      _screens[screenIndex].editText(
        id,
        text: text,
        font: font,
        fontSize: fontSize,
        weight: weight,
        color: color,
        alignment: alignment,
        rotation: rotation,
      ),
    );
  }

  void setTitleText(int screenIndex, String text) => editText(screenIndex, ElementKind.titleId, text: text);
  void setSubtitleText(int screenIndex, String text) => editText(screenIndex, ElementKind.subtitleId, text: text);
  void setTitleFont(int screenIndex, String font) => editText(screenIndex, ElementKind.titleId, font: font);
  void setTitleSize(int screenIndex, double size) => editText(screenIndex, ElementKind.titleId, fontSize: size);
}
