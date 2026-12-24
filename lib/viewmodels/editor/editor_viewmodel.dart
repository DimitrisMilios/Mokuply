import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/constants/store_specs.dart';
import '../../data/templates/builtin_templates.dart';
import '../../models/canvas_device_item.dart';
import '../../models/canvas_image_item.dart';
import '../../models/canvas_text_item.dart';
import '../../models/element_kind.dart';
import '../../models/mockup_screen.dart';
import '../../models/screen_element_edits.dart';
import '../../models/screen_layout_edits.dart';
import '../../models/text_element.dart';
import '../../services/draft_autosaver.dart';
import '../../services/file_service.dart';

part 'editor_elements.dart';
part 'editor_screens.dart';
part 'editor_styling.dart';

/// Owns the active Project's [MockupScreen] models, immutable edits,
/// injected [FilePickerService], and debounced [DraftAutosaver] (ADR-0003).
///
/// Single-Screen edits notify ONLY that Screen's [screenListenable] so other
/// Screens and the workspace strip never rebuild. [ChangeNotifier] listeners
/// on [EditorViewModel] itself are notified ONLY on structural changes
/// (project load, add, remove, duplicate, reorder, reset).
class EditorViewModel extends _EditorState with _ElementEditing, _ScreenManagement, _Styling {
  EditorViewModel({super.autosaver, super.filePicker});

  /// Replaces the Project's Screens (a template, a restored Draft…).
  void openProject(List<MockupScreen> screens) {
    _screens = List.of(screens);
    _syncNotifiers();
    _structureChanged();
  }

  /// Flushes any pending Draft save immediately (e.g., when leaving the editor).
  Future<void> flushDraft() {
    _autosaver.schedule(() => _screens);
    return _autosaver.flush();
  }
}

/// State shared by the editor mixins.
abstract class _EditorState extends ChangeNotifier {
  _EditorState({
    DraftAutosaver? autosaver,
    FilePickerService? filePicker,
  })  : _autosaver = autosaver ?? DraftAutosaver(),
        _filePicker = filePicker ?? const PlatformFilePickerService() {
    _screens = List.of(BuiltInTemplates.starter.initialScreenshots);
    _screenNotifiers = [for (final s in _screens) ValueNotifier<MockupScreen>(s)];
  }

  final DraftAutosaver _autosaver;
  final FilePickerService _filePicker;
  late List<MockupScreen> _screens;
  late List<ValueNotifier<MockupScreen>> _screenNotifiers;

  /// All Screens, read-only.
  List<MockupScreen> get screenshots => List.unmodifiable(_screens);
  int get screenshotsCount => _screens.length;

  /// Screen [index] without copying the list (cheap for selectors).
  MockupScreen screenAt(int index) => _screens[index];

  /// Isolated listenable for Screen [index]. Editing Screen `i` notifies ONLY
  /// listeners attached to `screenListenable(i)`.
  ValueListenable<MockupScreen> screenListenable(int index) {
    while (_screenNotifiers.length <= index) {
      final fallback = _screens.isEmpty ? const MockupScreen() : _screens.last;
      _screenNotifiers.add(ValueNotifier<MockupScreen>(fallback));
    }
    return _screenNotifiers[index];
  }

  bool _validIndex(int index) => index >= 0 && index < _screens.length;

  /// Replaces Screen [index] with [updated], schedules Draft autosave, and
  /// notifies ONLY Screen [index]'s [ValueListenable].
  void _replaceScreen(int index, MockupScreen updated) {
    if (!_validIndex(index)) return;
    if (identical(_screens[index], updated)) return;
    _screens[index] = updated;
    if (index < _screenNotifiers.length) {
      _screenNotifiers[index].value = updated;
    }
    _autosaver.schedule(() => _screens);
  }

  /// Syncs per-screen notifier values in place without disposing active
  /// notifiers mid-frame (excess notifiers are disposed when this VM disposes).
  void _syncNotifiers() {
    for (int i = 0; i < _screens.length; i++) {
      if (i < _screenNotifiers.length) {
        _screenNotifiers[i].value = _screens[i];
      } else {
        _screenNotifiers.add(ValueNotifier<MockupScreen>(_screens[i]));
      }
    }
  }

  /// Schedules Draft autosave and notifies structural listeners.
  void _structureChanged() {
    _autosaver.schedule(() => _screens);
    notifyListeners();
  }

  @override
  void dispose() {
    _autosaver.dispose();
    for (final notifier in _screenNotifiers) {
      notifier.dispose();
    }
    super.dispose();
  }
}
