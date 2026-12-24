<div align="center">

  <img src="assets/branding/mockuply_logo.png" alt="Mockuply Logo" width="128" height="128" />

  # Mockuply

  ### Craft High-Resolution App Store & Google Play Screenshots Directly in Your Browser

  **100% Free · Fully Client-Side · Zero Tracking · Open Source**

  <p align="center">
    <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.41+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
    <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.11+-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" /></a>
    <a href="#"><img src="https://img.shields.io/badge/Platform-Web-02569B?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Platform" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2D6A4F?style=for-the-badge" alt="License" /></a>
    <a href="#"><img src="https://img.shields.io/badge/Privacy-100%25_Client--Side-E8C464?style=for-the-badge" alt="Privacy" /></a>
  </p>

  <p align="center">
    <b><a href="#-quick-tour">Quick Tour</a></b> •
    <b><a href="#-key-features">Key Features</a></b> •
    <b><a href="#-keyboard-shortcuts">Shortcuts</a></b> •
    <b><a href="#-local-development">Run Locally</a></b> •
    <b><a href="docs/GUIDE.md">Full User Guide 📖</a></b>
  </p>

</div>

---

## 🌟 Overview

**Mockuply** is a tactile, browser-based mockup studio engineered specifically for mobile app developers and designers. It solves the biggest headache in app store publishing: **keeping Apple App Store and Google Play Store Screens in sync without designing everything twice.**

With Mockuply's **Unified Design Space (1320×2868)**, every **Screen** is authored once. When you export or preview, Mockuply automatically swaps chassis hardware (iPhone 16 Pro Max for App Store, Galaxy S26 Ultra for Google Play) with identical footprints, preserving perfect alignment, typography, and visual balance across both **Stores**.

Best of all: **Mockuply is 100% client-side.** Everything is rendered in-memory via Flutter WebAssembly (**Skwasm** with automatic CanvasKit/JS fallback). Your confidential unreleased App Screenshots, assets, and branding never touch an external server or analytics tracker.

---

## ✨ Why Mockuply?

| Feature | Mockuply | Traditional Design Tools (Figma/Canva) | Other Screenshot SaaS |
| :--- | :---: | :---: | :---: |
| **Privacy & Security** | 🔒 **100% In-Browser (Zero Uploads)** | ☁️ Cloud Synced | ☁️ Cloud Synced / Logged |
| **Unified Store Canvas** | ⚡ **One design, auto-swaps iPhone & Galaxy** | ❌ Manual re-layout | ❌ Requires separate projects |
| **Cost** | 💸 **Free Forever (MIT)** | 💳 Subscriptions / Seat limits | 💳 \$19–\$49/month paywalls |
| **Output Quality** | 🎯 **1320×2868 Lossless PNGs** | Manual export setup | Often compressed or watermarked |
| **Offline-Capable Drafts** | 💾 **Local metadata + IndexedDB images** | ❌ Requires internet | ❌ Requires login & internet |
| **Template Portability** | 📦 **Self-contained `.zip` Templates** | Proprietary files | Locked to service |

---

## 🚀 Key Features

### 📐 Unified Design Space (1320×2868)
- Author your Project once in the high-fidelity **1320×2868** coordinate system (matching the 6.9" App Store display standard).
- Preview the active **Store** row by default for fast editing, or toggle **Both** to inspect App Store and Google Play rows side-by-side in real time.
- Uniform scaling ensures Google Play renders are pixel-accurate without distortion.

### 📱 Store-Aware Chassis Swapping
- **Apple App Store**: Renders realistic **iPhone 16 Pro Max** with precision Dynamic Island cutout and titanium rim.
- **Google Play Store**: Renders realistic **Samsung Galaxy S26 Ultra** with centered hole-punch display and flagship chassis.
- Both devices share identical bounding boxes so your typography, angles, and graphic overlays never shift when switching Stores.
- Also supports **Minimal Dark Frame** and **Raw Screenshot** styles.

### 🎨 Tactile Claymorphism Design System
- Built from the ground up with a soft, warm claymorphism aesthetic using zero-blur inner bevels and lightweight shadows so editing stays responsive on integrated graphics.
- Bundled local Nunito UI font weights eliminate cold-start font requests.
- Includes an **Instant motion** toggle (persisted locally) that removes UI transition durations when preferred or when OS reduced motion is active.
- Interactive canvas with fluid rotation stems, corner scaling handles, and horizontal/vertical magnetic snap lines.

### 🔤 Rich Typography & Smart Font Catalog
- Independent styling for Headlines, Subtitles, and freeform text Elements.
- Full access to the **Google Fonts** library with a zero-bloat, debounced lazy loader inside the deferred editor (only loads fonts as you browse).
- Font size, weight, letter spacing, alignment, and color controls.

### 🖼️ Multi-Layer Canvas Elements
- Add multiple Phone Frames, custom images, badges, logos, or stickers per Screen.
- Move, scale, tilt, duplicate, or manage Layers directly on the canvas or via the contextual Inspector panel.
- Right-click or use keyboard shortcuts for rapid workflows.

### 🎨 Flexible Backdrops & Gradients
- Curated high-contrast studio presets (*Midnight Cyber*, *Sunset Glow*, *Aurora Borealis*, *Titanium Dark*, etc.).
- Custom solid colors, dynamic gradients, and full-bleed Backdrop image uploads.

### ⚡ Batch Management & "Apply Style to All"
- Design a look on Screen 1 and click **"Apply style to all screens"** to propagate Backdrops, fonts, and layouts across your entire Project.
- Reorder Screens, duplicate Screen configurations, or rename individual Screen tabs.

### 💾 Browser Autosave (with Images) & Portable `.zip` Templates
- Active **Drafts** autosave to your browser: text/layout metadata goes to `localStorage` and binary images (**App Screenshots**, **Backdrop** images, and custom image layers) persist across browser reloads in **IndexedDB**.
- Export and import self-contained **`.zip` Template packages** (including all images) to share with teammates. Legacy **`.mokuply` JSON** files remain supported for import.
- Built-in **Dart Code Generator** so open-source contributors can turn custom designs into native built-in Templates!

### 📦 Lossless High-Res Packaging
- Offscreen Flutter repaint boundary rendering produces lossless 1320×2868 PNGs with full-quality dual shadows.
- Export App Store bundle (`.zip`), Google Play bundle (`.zip`), or both simultaneously with organized folder structures.

### 🤖 AI Agent & MCP Integration (Antigravity & Claude)
- **Model Context Protocol (MCP)** server included in `tools/mcp-server`.
- Cross-platform support for **macOS**, **Linux**, and **Windows**.
- Ask your AI assistant to capture running iOS Simulators (`xcrun simctl`) or Android Emulators (`adb`), write high-converting headlines, choose themes, and launch Mockuply with your mockups pre-loaded!
- See the [MCP Server Guide](tools/mcp-server/README.md) for quick setup.

---

## ⌨️ Keyboard Shortcuts

Speed up your design process with intuitive hotkeys:

| Shortcut | Action |
| :--- | :--- |
| `Click + Drag` | Move element across canvas |
| `Arrow Keys` (`↑` `↓` `←` `→`) | Nudge selected element by **1px** |
| `Shift` + `Arrow Keys` | Nudge selected element by **10px** |
| `Ctrl` / `Cmd` + `D` | Duplicate selected element (or duplicate active screen) |
| `Delete` / `Backspace` | Delete selected element |
| `Esc` | Deselect element / exit preview mode / close popover |
| `+` / `=` | Zoom in canvas viewport |
| `-` | Zoom out canvas viewport |
| `0` | Fit entire screenshot strip to screen |
| `1` | Zoom to 100% actual size |
| `Double Click` (Text) | Edit headline / subtitle inline |
| `Double Click` (Tab) | Rename screen tab |

---

## 💻 Local Development & Building

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.41.0`)
- [Dart SDK](https://dart.dev/get-dart) (`>= 3.11.5`)
- Google Chrome (or any modern Chromium browser)

### 1. Clone the repository
```bash
git clone https://github.com/DimitrisMilios/Mokuply.git
cd Mokuply
```

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Run in Chrome (with DevTools & Hot Reload)
```bash
flutter run -d chrome
```

### 4. Or serve locally with CanvasKit
```bash
flutter run -d web-server --web-port 8765
```
Then navigate to `http://localhost:8765` in your browser.

### 5. Run tests & static analysis
```bash
flutter analyze
flutter test
```

### 6. Build production web bundle (Wasm/Skwasm + JS/CanvasKit fallback)
```bash
flutter build web --release --wasm
node tools/fingerprint_web.mjs build/web
```

---

## 🛠️ Architecture & Tech Stack

Mockuply is built on Flutter Web targeting **WebAssembly (Skwasm)** with automatic CanvasKit/JS fallback, using **Provider** and focused, dependency-injected MVVM ViewModels:

```
lib/
├── core/
│   ├── constants/       # Store specs (StoreTarget), design space, colors & dimensions
│   ├── layout/          # CanvasGeometry, drag math & alignment snap anchors
│   ├── motion/          # ClayMotion durations/curves & motion preferences
│   └── theme/           # Bundled Nunito typography & clay token hierarchy
├── data/
│   └── templates/       # Built-in starter Templates
├── models/              # MockupScreen, CanvasDeviceItem, CanvasTextItem, ProjectTemplate
├── services/            # Injectable interfaces & web/stub adapters (package:web)
├── viewmodels/          # AppNavigation, Library, Export, MotionPreferences + editor/
│   └── editor/          # EditorViewModel (per-Screen ValueListenable) & EditorWorkspaceViewModel
├── views/
│   ├── home/            # Welcome portal, hero render & lazy Template gallery
│   └── editor/          # Store workspace, action rail, Inspector panels & export dialog
└── widgets/
    ├── clay/            # Zero-blur claymorphism UI kit (buttons, panels, dialogs, sliders)
    ├── canvas/          # DeviceFrameWidget, selection chrome, handles & snap overlays
    └── shared/          # Google Fonts lazy picker catalog, color swatches & brand assets
```

---

## 📖 Complete Documentation

Looking for an in-depth walkthrough of every feature, layout mode, device setting, and ASO tips?

👉 **Read the [Complete Mockuply User Guide & Feature Manual](docs/GUIDE.md)**

---

## 🤝 Contributing

Contributions, bug reports, and template designs are welcome!

1. **Fork the repository**
2. **Create your feature branch** (`git checkout -b feat/amazing-feature`)
3. **Commit your changes** (`git commit -m 'feat: Add amazing feature'`)
4. **Verify formatting & tests** (`flutter analyze && flutter test`)
5. **Push to the branch** (`git push origin feat/amazing-feature`)
6. **Open a Pull Request**

> **Tip for Designers & Developers:** Want to submit a built-in template? Use the in-app **"Save Template > Contributor Snippet"** dialog to generate ready-to-merge Dart code!

---

## 📄 License

Mockuply is distributed under the **MIT License**. See [LICENSE](LICENSE) for details.

---

<div align="center">
  <sub>Crafted with precision for app creators worldwide. If you find Mockuply useful, consider giving it a ⭐ on GitHub!</sub>
</div>
