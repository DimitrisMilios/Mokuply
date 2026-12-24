import 'package:flutter/foundation.dart';

import '../../core/constants/store_specs.dart';
import '../../models/canvas_device_item.dart';
import '../../models/canvas_image_item.dart';
import '../../models/element_kind.dart';
import '../../models/mockup_screen.dart';

/// Sections of the screen inspector shown when no element is selected.
enum ScreenInspectorSection { layout, background }

/// Whether Ctrl+D duplicates the selected freeform element or the whole screen.
enum DuplicateTarget { element, screen }

/// Pure domain projection for one row of the Inspector Layers list.
@immutable
class LayerItemSpec {
  final String id;
  final ElementKind kind;
  final String name;
  final String detail;
  final bool muted;
  final bool canDelete;
  final String deleteTooltip;
  final Uint8List? thumbnail;

  const LayerItemSpec({
    required this.id,
    required this.kind,
    required this.name,
    required this.detail,
    this.muted = false,
    this.canDelete = true,
    required this.deleteTooltip,
    this.thumbnail,
  });
}

/// View-level editor workspace state (ADR-0003).
///
/// Owns which Screen is selected, which Element is active, the active Store,
/// dual-row toggle (`showBothStores`, defaulting to `false`), preview mode,
/// Inspector collapse/layers chrome, Screen Inspector section, and an
/// isolated consumable text-focus signal.
///
/// Switching [activeStore] or selection never mutates `MockupScreen` models.
class EditorWorkspaceViewModel extends ChangeNotifier {
  EditorWorkspaceViewModel({
    StoreTarget initialStore = StoreTarget.appStore,
    bool showBothStores = false,
  })  : _activeStore = initialStore,
        _showBothStores = showBothStores;

  int _selectedIndex = 0;
  String? _selectedElementId;
  String? _selectedDeviceId;
  String? _selectedImageId;
  String? _selectedTextId;
  StoreTarget _activeStore;
  bool _showBothStores;
  bool _previewing = false;
  bool _inspectorCollapsed = false;
  bool _layersOpen = true;
  ScreenInspectorSection _screenSection = ScreenInspectorSection.layout;

  final ValueNotifier<int> _textFocusSignal = ValueNotifier<int>(0);
  bool _pendingTextFocus = false;

  int get selectedIndex => _selectedIndex;

  /// 'title', 'subtitle', or a `dev_` / `img_` / `txt_` id; null for the screen itself.
  String? get selectedElementId => _selectedElementId;

  /// The last phone frame, image and extra text that were selected. They
  /// survive selecting something else, so "Shot" still knows its frame.
  String? get selectedDeviceId => _selectedDeviceId;
  String? get selectedImageId => _selectedImageId;
  String? get selectedTextId => _selectedTextId;

  /// Active Store: uploads and single-store downloads target it.
  StoreTarget get activeStore => _activeStore;

  /// Canvas rows: both Stores stacked, or only the active Store (default).
  bool get showBothStores => _showBothStores;

  /// Preview mode hides menus, selection chrome, and editing panels.
  bool get previewing => _previewing;

  bool get inspectorCollapsed => _inspectorCollapsed;
  bool get layersOpen => _layersOpen;

  /// Inspector section shown while nothing on the canvas is selected.
  ScreenInspectorSection get screenSection => _screenSection;

  /// Store rows drawn on the canvas, top to bottom.
  List<StoreTarget> get visibleStores =>
      _showBothStores ? const [StoreTarget.appStore, StoreTarget.googlePlay] : [_activeStore];

  /// Event signal fired when double-clicking a text element requests focus.
  /// Listeners should call [consumeTextFocus] so each request fires once.
  ValueListenable<int> get textFocusListenable => _textFocusSignal;

  /// Element highlighted on [screenIndex], or null when another Screen is active.
  String? selectedElementOn(int screenIndex) => screenIndex == _selectedIndex ? _selectedElementId : null;

  /// Whether Ctrl+D duplicates the selected freeform Element or the Screen.
  DuplicateTarget get duplicateTarget =>
      (ElementKind.of(_selectedElementId)?.isFreeform ?? false) ? DuplicateTarget.element : DuplicateTarget.screen;

  /// Selected phone frame on [screen] (falls back to the first one).
  CanvasDeviceItem? resolveSelectedDevice(MockupScreen screen) {
    final devices = screen.effectiveDevices;
    if (devices.isEmpty) return null;
    final id = _selectedDeviceId;
    if (id != null) {
      for (final d in devices) {
        if (d.id == id) return d;
      }
    }
    return devices.first;
  }

  /// Selected custom image on [screen] (falls back to the first one).
  CanvasImageItem? resolveSelectedImage(MockupScreen screen) {
    final images = screen.customImageItems;
    if (images.isEmpty) return null;
    final id = _selectedImageId;
    if (id != null) {
      for (final i in images) {
        if (i.id == id) return i;
      }
    }
    return images.first;
  }

  /// Projects every Element of [screen] into Inspector Layer rows for [store].
  List<LayerItemSpec> layerSpecsFor(MockupScreen screen, {StoreTarget? store}) {
    final effectiveStore = store ?? _activeStore;
    final devices = screen.effectiveDevices;
    return [
      LayerItemSpec(
        id: ElementKind.titleId,
        kind: ElementKind.title,
        name: 'Headline',
        detail: screen.titleText.isEmpty ? 'Empty' : screen.titleText,
        muted: screen.titleText.isEmpty,
        canDelete: screen.titleText.isNotEmpty,
        deleteTooltip: 'Clear headline',
      ),
      LayerItemSpec(
        id: ElementKind.subtitleId,
        kind: ElementKind.subtitle,
        name: 'Subtitle',
        detail: screen.subtitleText.isEmpty ? 'Empty' : screen.subtitleText,
        muted: screen.subtitleText.isEmpty,
        canDelete: screen.subtitleText.isNotEmpty,
        deleteTooltip: 'Clear subtitle',
      ),
      for (final (i, d) in devices.indexed)
        LayerItemSpec(
          id: d.id,
          kind: ElementKind.device,
          name: 'Phone frame #${i + 1}',
          detail: d.hasAnyScreenshot ? d.frameStyle.labelFor(effectiveStore) : 'No screenshot yet',
          muted: !d.hasAnyScreenshot,
          canDelete: devices.length > 1,
          deleteTooltip: 'Remove frame',
        ),
      for (final (i, img) in screen.customImageItems.indexed)
        LayerItemSpec(
          id: img.id,
          kind: ElementKind.image,
          name: 'Image #${i + 1}',
          detail: '${(img.scale * 100).toInt()}% · ${img.rotation.toInt()}°',
          deleteTooltip: 'Delete image',
          thumbnail: img.imageBytes,
        ),
      for (final (i, t) in screen.customTextItems.indexed)
        LayerItemSpec(
          id: t.id,
          kind: ElementKind.text,
          name: 'Text #${i + 1}',
          detail: t.text,
          deleteTooltip: 'Delete text',
        ),
    ];
  }

  /// Atomically activates Screen [index], [store], and Element [elementId]
  /// with a single `notifyListeners()` call (or 0 if unchanged).
  void activateScreenElement(int index, StoreTarget store, String? elementId) {
    final prevIndex = _selectedIndex;
    final prevStore = _activeStore;
    final prevElement = _selectedElementId;
    final prevDevice = _selectedDeviceId;
    final prevImage = _selectedImageId;
    final prevText = _selectedTextId;

    if (index >= 0 && index != _selectedIndex) {
      _selectedIndex = index;
      _clearSelection();
    }
    _activeStore = store;
    _select(elementId);

    final changed = prevIndex != _selectedIndex ||
        prevStore != _activeStore ||
        prevElement != _selectedElementId ||
        prevDevice != _selectedDeviceId ||
        prevImage != _selectedImageId ||
        prevText != _selectedTextId;
    if (changed) notifyListeners();
  }

  void selectElement(String? id) {
    final prevElement = _selectedElementId;
    final prevDevice = _selectedDeviceId;
    final prevImage = _selectedImageId;
    final prevText = _selectedTextId;
    _select(id);
    if (prevElement != _selectedElementId ||
        prevDevice != _selectedDeviceId ||
        prevImage != _selectedImageId ||
        prevText != _selectedTextId) {
      notifyListeners();
    }
  }

  void selectElementOn(int index, String? id) => activateScreenElement(index, _activeStore, id);

  void selectScreenshot(int index, {int? maxCount}) {
    if (index < 0 || (maxCount != null && index >= maxCount) || index == _selectedIndex) return;
    _selectedIndex = index;
    _clearSelection();
    notifyListeners();
  }

  void setActiveStore(StoreTarget store) {
    if (_activeStore == store) return;
    _activeStore = store;
    notifyListeners();
  }

  void setShowBothStores(bool value) {
    if (_showBothStores == value) return;
    _showBothStores = value;
    notifyListeners();
  }

  void setPreviewing(bool value) {
    if (_previewing == value) return;
    _previewing = value;
    notifyListeners();
  }

  void setInspectorCollapsed(bool value) {
    if (_inspectorCollapsed == value) return;
    _inspectorCollapsed = value;
    notifyListeners();
  }

  void setLayersOpen(bool value) {
    if (_layersOpen == value) return;
    _layersOpen = value;
    notifyListeners();
  }

  void toggleLayersOpen() {
    _layersOpen = !_layersOpen;
    notifyListeners();
  }

  /// Deselects everything and opens [section] of the screen inspector.
  void showScreenSection(ScreenInspectorSection section) {
    final hadSelection = _selectedElementId != null ||
        _selectedDeviceId != null ||
        _selectedImageId != null ||
        _selectedTextId != null;
    final changed = _screenSection != section || hadSelection;
    _screenSection = section;
    _clearSelection();
    if (changed) notifyListeners();
  }

  /// Resets selection and transient workspace flags for a freshly opened Project.
  void resetForProject({StoreTarget? initialStore}) {
    _selectedIndex = 0;
    _clearSelection();
    _previewing = false;
    if (initialStore != null) _activeStore = initialStore;
    _pendingTextFocus = false;
    notifyListeners();
  }

  /// Adjusts selection after removing a phone frame from the active Screen.
  void onDeviceRemoved(String deviceId, MockupScreen updated) {
    if (_selectedDeviceId != deviceId) return;
    final fallback = updated.effectiveDevices.firstOrNull?.id;
    _select(fallback);
    notifyListeners();
  }

  /// Adjusts selection after removing a custom image from the active Screen.
  void onImageRemoved(String imageId, MockupScreen updated) {
    if (_selectedImageId != imageId) return;
    final next = updated.customImageItems.firstOrNull?.id;
    _selectedImageId = next;
    _selectedElementId = next;
    notifyListeners();
  }

  /// Adjusts selection after removing a custom text element from the active Screen.
  void onTextRemoved(String textId, MockupScreen updated) {
    if (_selectedTextId != textId) return;
    final next = updated.customTextItems.firstOrNull?.id;
    _selectedTextId = next;
    _selectedElementId = next;
    notifyListeners();
  }

  /// Clears selection if [id] was removed.
  void onElementRemoved(String id) {
    if (_selectedElementId != id) return;
    _select(null);
    notifyListeners();
  }

  /// Requests the text inspector to focus and select-all the selected text field.
  void requestTextFocus() {
    _pendingTextFocus = true;
    _textFocusSignal.value++;
  }

  /// Returns true once for each pending [requestTextFocus] call.
  bool consumeTextFocus() {
    if (!_pendingTextFocus) return false;
    _pendingTextFocus = false;
    return true;
  }

  void _select(String? id) {
    _selectedElementId = id;
    switch (ElementKind.of(id)) {
      case ElementKind.device:
        _selectedDeviceId = id;
      case ElementKind.image:
        _selectedImageId = id;
      case ElementKind.text:
        _selectedTextId = id;
      case ElementKind.title || ElementKind.subtitle:
        break;
      case null:
        _clearSelection();
    }
  }

  void _clearSelection() {
    _selectedElementId = null;
    _selectedDeviceId = null;
    _selectedImageId = null;
    _selectedTextId = null;
  }

  @override
  void dispose() {
    _textFocusSignal.dispose();
    super.dispose();
  }
}
