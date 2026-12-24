# MVVM ViewModel split and per-screen ValueListenable isolation

Status: accepted

State management remains on `provider` (no additional state framework) and splits the monolithic editor state into focused, dependency-injected ViewModels: `AppNavigationViewModel` (home/editor routing), `LibraryViewModel` (Templates, Drafts, import/export), `EditorViewModel` (Project Screens, immutable edits, autosave, and per-screen `ValueListenable<MockupScreen>` notifiers), `EditorWorkspaceViewModel` (selection, active Store, dual-row toggle, preview mode, inspector chrome, and text-focus signal), and `ExportViewModel` (decoupled from `BuildContext` via an injected `ScreenCaptureService`). All ViewModels depend on injectable service abstractions rather than static singletons.

## Consequences

- Editing a single Screen notifies only that Screen's listener instead of broadcasting across all Screens and unrelated panels.
- Switching the active Store no longer mutates or rebuilds every `MockupScreen` model.
- ViewModels never accept `BuildContext` and can be unit-tested without mounting a widget tree.
