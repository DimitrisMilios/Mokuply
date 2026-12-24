# Mockuply · Complete User Guide & Feature Manual

Welcome to the official documentation for **Mockuply**, the 100% client-side, open-source mobile mockup studio for the Apple App Store and Google Play Store.

This comprehensive guide covers every tool, layout mode, design system detail, keyboard shortcut, and workflow trick in Mockuply.

---

## Table of Contents

1. [Core Philosophy & Architecture](#1-core-philosophy--architecture)
2. [Getting Started](#2-getting-started)
3. [The Mockuply Interface](#3-the-mockuply-interface)
4. [The Dual-Store Workflow & Unified Canvas](#4-the-dual-store-workflow--unified-canvas)
5. [Managing Screens & The Strip](#5-managing-screens--the-strip)
6. [Canvas Elements & Manipulation](#6-canvas-elements--manipulation)
   - [Phone Frames](#phone-frames)
   - [Typography & Google Fonts](#typography--google-fonts)
   - [Custom Image Overlays](#custom-image-overlays)
   - [Backdrops & Gradients](#backdrops--gradients)
   - [Direct Canvas Handles & Magnetic Snapping](#direct-canvas-handles--magnetic-snapping)
7. [Template System & Portability](#7-template-system--portability)
   - [Saving to Browser Gallery](#saving-to-browser-gallery)
   - [Exporting & Importing `.zip` Template Packages](#exporting--importing-zip-template-packages)
   - [Contributor Dart Code Generator](#contributor-dart-code-generator)
8. [Draft Autosave & Session Recovery](#8-draft-autosave--session-recovery)
9. [Export Pipeline & Technical Specifications](#9-export-pipeline--technical-specifications)
10. [App Store Optimization (ASO) Playbook](#10-app-store-optimization-aso-playbook)
11. [Complete Keyboard Shortcuts](#11-complete-keyboard-shortcuts)
12. [Troubleshooting & FAQ](#12-troubleshooting--faq)
13. [AI Agent & MCP Automation (Claude & Antigravity)](#13-ai-agent--mcp-automation-claude--antigravity)

---

## 1. Core Philosophy & Architecture

### 100% In-Browser & Private
Unlike traditional design web-apps that upload your mockups, unreleased App Screenshots, and confidential graphics to cloud servers, **Mockuply processes everything locally inside your browser memory**.
- **No telemetry or tracker scripts**: No third-party analytics watching your canvas.
- **Zero remote uploads**: App Screenshots, image Elements, Backdrop images, and Templates stay within your machine's sandbox.
- **Wasm / Skwasm Engine**: Built with `flutter build web --release --wasm`, delivering hardware-accelerated rendering via Skwasm (with automatic CanvasKit/JS fallback).
- **Zero-Blur Clay & Fast Defaults**: Clay surfaces use zero-blur inner bevels and lightweight shadows, the workspace defaults to a single active **Store** row for fast editing, and an **Instant motion** toggle disables transition durations when preferred.

### The "Design Once, Publish Everywhere" Model
Publishing to both Stores traditionally requires opening two design files, manually resizing frames, and coping with mismatched dimensions. Mockuply solves this through a **Unified Design Space of 1320×2868**:
- You compose typography, device tilts, and badges once per **Screen**.
- When switching between App Store and Google Play, Mockuply keeps the footprint identical while swapping the hardware chassis (iPhone 16 Pro Max Dynamic Island ↔ Galaxy S26 Ultra hole-punch).

---

## 2. Getting Started

### The Home Portal
When opening Mockuply, you arrive at the home view:
- **Hero Area**: Instant access to jump into the editor or browse Templates.
- **Saved Draft Banner**: If you previously worked on a Project, Mockuply detects your local **Draft** and displays a quick-resume banner.
- **Starter Template Gallery**: Pre-crafted design sets categorized for different app styles, rendered lazily as you scroll.
- **Import Button**: Load any **`.zip` Template package** (or legacy **`.mokuply` JSON** file) from your computer.

### Creating Your First Project
1. Choose any Template card from the gallery (e.g. *Team Organize* or *SaaS Modern*), or start fresh.
2. The interactive editor workspace loads immediately with pre-configured **Screens**.
3. Replace the placeholder images with your real **App Screenshots** by selecting a Phone Frame and uploading.

---

## 3. The Mockuply Interface

The editor interface is crafted with a soft, tactile **Claymorphism design system**:

```
+-----------------------------------------------------------------------------------+
|  [< Home]  (Logo) Mockuply         [App Store | Google Play]  [Reset] [Save] [Download] |
+-----------------------------------------------------------------------------------+
| [Frame  ] |                                                |                    |
| [Text   ] |   SCREEN 1 TAB       SCREEN 2 TAB      (+)     |  INSPECTOR PANEL   |
| [Image  ] |  +--------------+   +--------------+           |                    |
| [Shot   ] |  |              |   |              |           |  • Layers          |
|           |  | Active Store |   | Active Store |           |  • Frame Styling   |
| [Layout ] |  |  Row (def.)  |   |  Row (def.)  |           |  • Typography      |
| [Backdrop]|  +--------------+   +--------------+           |  • Backdrop        |
| [One/Both]|  (Toggle "Both" to stack App Store + Google Play)                   |
| [Reset  ] |                                                |                    |
+-----------+------------------------------------------------+--------------------+
|                              [ - ] ====[Zoom 35%]==== [ + ] [Fit] [100%]        |
+-----------------------------------------------------------------------------------+
```

### 1. Floating Header Navbar
- **Back Button**: Saves the active **Draft** and returns to the home portal.
- **Store Switcher**: Toggle the active **Store** (`App Store` vs `Google Play`) without mutating Screen models.
- **Reset Set**: Restores the starter reset set for a clean slate.
- **Save Template**: Opens the Template dialog to save to your browser gallery, download a `.zip` Template package, or copy the Dart snippet.
- **Download**: Opens the high-resolution batch export dialog.

### 2. Left Action Rail
A vertical clay bar hosting fast creation and navigation tools:
- **Frame**: Adds an additional Phone Frame Element to the active Screen.
- **Text**: Adds a freeform text Element (callouts, feature tags, prices).
- **Image**: Opens the native file picker to place a logo, sticker, or badge Element.
- **Shot (Upload)**: Prompts for an **App Screenshot** to insert into the selected Phone Frame for the active Store.
- **Layout**: Opens the Layout presets section of the Screen Inspector.
- **Backdrop**: Opens the **Backdrop** section (preset gradients, solid colors, Backdrop images).
- **One / Both**: Defaults to showing **One** active Store row for responsiveness; click to stack **Both** App Store and Google Play rows simultaneously.
- **Reset**: Resets all Element positions, scales, and rotations on the active Screen back to baseline.

### 3. Screen Strip Canvas
Screens sit side by side as a horizontal strip with interactive tabs above each Screen. Each Screen updates via its own isolated state notifier, so editing one Screen never rebuilds untouched Screens. The canvas supports smooth panning and zooming.

### 4. Contextual Inspector Panel
The right panel lists **Layers** for the active Screen and adapts based on which Element you select:
- Nothing selected → **Screen Inspector** (`Layout` presets and `Backdrop` controls).
- Phone Frame selected → **Frame Inspector** (App Screenshot slots, chassis style, scale, tilt angle, shadow).
- Text Element selected → **Text Inspector** (font family, size, weight, color, alignment).
- Image Element selected → **Image Inspector** (scale, opacity, rotation).

### 5. Canvas Zoom Bar
Located at the bottom:
- Zoom slider (`15%` to `150%`).
- `Fit`: Automatically calculates scale to fit your entire Project strip onto your display.
- `100%`: Zooms to true 1:1 pixel rendering.

---

## 4. The Store Workflow & Unified Canvas

### The 1320×2868 Design Space
Apple App Store 6.9" displays require a resolution of **1320×2868 pixels**. Google Play accepts flexible portrait resolutions up to 4K.

Mockuply standardizes on **1320×2868** as the unified coordinate space:
1. Every Element's position, font size, and frame scale is calculated relative to this reference frame.
2. When exporting for App Store, it outputs a pristine 1320×2868 PNG.
3. When exporting for Google Play, it renders the exact same proportional layout with Galaxy hardware, guaranteeing consistency across both Stores.

### Store-Aware Chassis Swapping
When you toggle between Stores or enable both rows:
- **App Store**: Renders the **iPhone 16 Pro Max** with precision Dynamic Island cutout, rounded screen corners, and metallic rim.
- **Google Play**: Renders the **Samsung Galaxy S26 Ultra** with centered front camera punch-hole and edge radius.
- Both frames occupy the exact same outer bounding box, so text below or above never needs manual readjustment!

### Independent App Screenshot Slots
A realistic mockup often features an iOS-specific UI and an Android-specific UI.

Mockuply Phone Frames hold **two App Screenshot buffers simultaneously**:
- Upload an iPhone App Screenshot when targeting App Store.
- Upload an Android App Screenshot when targeting Google Play.
- Mockuply remembers both (and falls back to the other slot when one is empty), automatically displaying the matching App Screenshot for each Store!

---

## 5. Managing Screens & The Strip

### Adding & Deleting Screens
- Click the **`+` (Add Screen)** tab at the end of the strip to add a screen.
- To delete, right-click the screen tab (or click the `…` menu) and select **Delete screen**. (Projects must retain at least 1 screen).

### Renaming Screens
- Double-click the tab label directly on the canvas, type the new name (e.g. *01_Onboarding*, *02_Analytics*), and press `Enter`.

### Reordering Screens
- Open the tab menu (`…`) and choose **Move left** or **Move right** to re-sequence your story strip.

### ✨ The "Apply Style to All Screens" Magic Button
Tuning gradients and typography across 6 Screens one-by-one is tedious. Mockuply includes a batch styling feature:
1. Customize Screen 1 with your chosen gradient, font family, headline color, and subtitle styling.
2. Click the `…` menu on Screen 1's tab.
3. Select **"Apply this style to all screens"**.
4. Every screen in your project instantly adopts the same background theme and typography styles while preserving its unique text content and device screenshots!

---

## 6. Canvas Elements & Manipulation

### Phone Frames
- **Styles**:
  - `Realistic Phone`: Automatically displays iPhone 16 Pro Max or Galaxy S26 Ultra.
  - `Minimal Dark Frame`: A sleek, universally recognizable neutral device chassis.
  - `Raw Screenshot`: Clean borderless screenshot with soft drop shadow.
- **Scale**: Adjust scale from `0.3×` (compact preview) to `1.6×` (oversized hero bleed).
- **Rotation**: Tilt from `-45°` to `+45°`. Use `-15°` or `+15°` for modern App Store angled hero designs.
- **Shadow**: High-fidelity dual-layer shadow with diffuse ambient glow and deep ground occlusion.
- **Multi-Device Mockups**: Click **Add Frame** on the left rail to add a second or third device to the same screen (ideal for showing chat between two users or iPad/iPhone side-by-side).

### Typography & Google Fonts
Mockuply provides three levels of text:
1. **Title**: The primary hook (e.g. *"Track Expenses with AI"*).
2. **Subtitle**: The supporting value proposition (e.g. *"Instant receipt scanning in 40+ currencies"*).
3. **Custom Text Layers**: Freeform floating labels, badges, or review testimonials.

#### Google Fonts Integration
- Access hundreds of Google Fonts directly.
- **Lazy Loading**: Fonts are only fetched from the network when previewed or exported, keeping the editor blazing fast.
- Popular presets: *Inter, Outfit, Poppins, Montserrat, DM Sans, Plus Jakarta Sans, Space Grotesk, Sora, Playfair Display, Bebas Neue*.

### Custom Image Overlays
- Click **Image** on the Action Rail to upload PNG, JPEG, or WebP graphics.
- Great for:
  - *"App of the Day"* or award badges.
  - Social proof icons (e.g. 5-star rating stars).
  - Floating UI cards, stickers, or brand logos.
- Supports resizing, free rotation, opacity adjustment, and layer reordering.

### Backdrops & Gradients
Under the **Backdrop** rail button or inspector:
- **Gradient Presets**:
  - *Midnight Cyber*: Deep obsidian blue to cyan.
  - *Aurora Borealis*: Emerald teal to vibrant cobalt.
  - *Sunset Glow*: Warm plum to radiant amber.
  - *Neon Violet*: Electric purple to vivid magenta.
  - *Titanium Dark*: Minimalist carbon gray monochrome.
  - *Clean Studio Light*: Crisp white-to-pearl soft studio look.
- **Custom Color**: Pick any solid color using the hex or HSV color picker.
- **Custom Gradient**: Create custom multi-stop gradients with custom start/end alignment angles.
- **Custom Image Background**: Upload high-resolution background photos, textures, or branded artwork.

### Direct Canvas Handles & Magnetic Snapping
When an element is selected on the canvas:
- **Corner Handles**: Drag any of the four corner pills to scale the element proportionally.
- **Rotation Stem**: Drag the circular handle extending from the top to rotate smoothly.
- **Magnetic Snap Guides**:
  - As you drag elements near the horizontal center of the phone screen, a vibrant pink snap line appears.
  - Helps keep device frames and headlines aligned across your entire strip.

---

## 7. Template System & Portability

### Saving to Browser Gallery
1. Click **Save template** in the top navbar.
2. Enter a template name, category (e.g. *Finance*, *Health*, *Social*), and brief description.
3. Click **Save to gallery**.
4. The template is saved in your browser's local database and will appear in your Home template grid permanently.

### Exporting & Importing `.zip` Template Packages
- In the **Save template** dialog, click **Download `.zip` template**.
- This generates a self-contained **`.zip` Template package** containing `template.json` plus all **App Screenshots**, **Backdrop** images, and custom image Elements under `assets/`.
- Anyone can click **Import template** on the Home screen to load your `.zip` Template package and continue editing.
- **Legacy `.mokuply` JSON files** are still accepted when importing (text and layout metadata only).

### Contributor Dart Code Generator
For developers and open-source contributors wanting to contribute built-in Templates to the Mockuply repository:
1. Design your Template in the editor.
2. Open **Save template** > switch to the **Contributor Dart Snippet** tab.
3. Click **Copy Dart Code**.
4. Paste the generated code directly into `lib/data/templates/` and submit a Pull Request!

---

## 8. Draft Autosave & Session Recovery

Mockuply features an automated **Draft** persistence engine that survives browser reloads **with all images intact**:
- Every change (moving an Element, editing text, switching Backdrops, or uploading images) is debounced and saved locally.
- JSON text and layout metadata are stored in `localStorage` (`mokuply_active_draft_v1`), while binary assets (**App Screenshots**, **Backdrop** images, and custom image Elements) are stored as a zip bundle in **IndexedDB** (`mokuply_active_draft_assets_v1`).
- Returning to Mockuply displays a **"Resume your previous draft"** banner. Legacy JSON-only Drafts saved by earlier versions continue to load gracefully.
- Click **Resume Draft** to restore your exact Project with all images and coordinates intact.

---

## 9. Export Pipeline & Technical Specifications

### High-Resolution Render Pipeline
Unlike browser screen-capture extensions that take blurry screenshots of the DOM:
1. Mockuply spins up an offscreen Flutter repaint boundary at the true native target resolution (**1320×2868**).
2. It re-evaluates all vector paths, text kerning, and image textures at 100% pixel density.
3. Images are exported as pristine, uncompressed 32-bit PNGs.

### Export Dialog Options
Click **Download** in the top navbar to open the export modal:
- **Both Stores (ZIP Bundle)**:
  - Generates a single `.zip` file containing two subfolders:
    - `/Apple_App_Store_1320x2868/`
    - `/Google_Play_Store_1320x2868/`
  - Ready for immediate drag-and-drop into App Store Connect and Google Play Console.
- **App Store Only (ZIP)**: Exports just the iPhone 16 Pro Max 6.9" set.
- **Google Play Only (ZIP)**: Exports just the Galaxy S26 Ultra set.

---

## 10. App Store Optimization (ASO) Playbook

High-converting screenshots can increase app downloads by over 30%. Follow these proven guidelines when designing with Mockuply:

1. **The 3-Second Hook on Screen 1**:
   - 80% of users never swipe past the second screenshot.
   - Screen 1 must answer: *"What is the primary benefit of this app?"*
   - Avoid generic phrases like *"Welcome to the best app"*. Use action verbs like *"Budget smarter in seconds"*.
2. **Readability on Small Displays**:
   - Remember that users view screenshots on mobile search result lists.
   - Keep headlines short (3 to 6 words).
   - Use bold weights (FontWeight 700 to 900) and high contrast with the background.
3. **Show Real UI**:
   - Highlight the most visually striking screens of your app (charts, clean cards, attractive feeds).
   - Zoom in or crop unnecessary empty margins using the frame scale slider.
4. **Visual Strip Continuity**:
   - Use the **"Apply style to all screens"** feature to ensure consistent background hues and typography throughout the 5–8 screenshots in your set.

---

## 11. Complete Keyboard Shortcuts

| Shortcut | Description |
| :--- | :--- |
| `Click + Drag` | Translate element across canvas |
| `Arrow Keys` (`↑` `↓` `←` `→`) | Nudge selection by **1 pixel** |
| `Shift` + `Arrow Keys` | Nudge selection by **10 pixels** |
| `Ctrl` + `D` / `Cmd` + `D` | Duplicate active element (or active screen) |
| `Delete` / `Backspace` | Delete selected element |
| `Esc` | Deselect element / exit full-screen preview |
| `+` / `=` | Zoom in canvas viewport |
| `-` | Zoom out canvas viewport |
| `0` | Fit whole project strip to window |
| `1` | Zoom to 100% actual size (1:1 pixels) |
| `Double Click` (Text) | Direct text editing |
| `Double Click` (Tab) | Rename screen tab |

---

## 12. Troubleshooting & FAQ

### Q: Why do my fonts not load when offline?
> Mockuply utilizes Google Fonts, which fetches web font binaries on first use inside the deferred editor. Once a font is loaded, your browser caches it locally. The app UI itself uses bundled local Nunito font assets.

### Q: What is the exact screenshot size I should capture from my simulator?
> Any portrait screenshot works! Mockuply automatically scales and centers your screenshot inside the phone chassis bezel with high-quality bicubic resampling. For best results, use standard high-res simulator screenshots (e.g. 1290×2796 or 1179×2556).

### Q: Will Mockuply ever add iPad or Android Tablet mockups?
> Tablet support is planned on our public roadmap! Because Mockuply's layout architecture is built on flexible `DesignSpace` fractions, tablet frame specs will integrate smoothly into the existing multi-canvas workspace.

### Q: Where are my Drafts and custom Templates stored?
> In your browser's `localStorage` (JSON metadata) and **IndexedDB** (binary **App Screenshots**, **Backdrop** images, and custom image Elements). Clearing browser site data resets local storage, so download important Projects as **`.zip` Template packages**.

---

## 13. AI Agent & MCP Automation (Claude & Antigravity)

Mockuply includes a dedicated **Model Context Protocol (MCP)** server (`tools/mcp-server`) that enables AI assistants like **Antigravity**, **Claude (Desktop & Code)**, and Cursor to design, screenshot, and manage mockups automatically:

- **Simulator Screen Capture**: Automatically grab screenshots from running iOS Simulators (`xcrun simctl`) and Android Emulators (`adb`).
- **Cross-Platform**: Full support across **macOS**, **Linux**, and **Windows**.
- **Automated ASO Copy & Layouts**: AI generates high-converting marketing copy and packages dual-Store Templates.
- **Instant Browser Studio Launch**: Opens Mockuply Web with your mockups pre-loaded via the local bridge (`http://127.0.0.1:4004`, served with `Cross-Origin-Resource-Policy: cross-origin` so imports work under credentialless COEP).

👉 **Read the complete guide: [MCP & AI Agent Guide](MCP_AI_AGENT_GUIDE.md)**

---

<div align="center">
  <sub>Mockuply is built for the global developer community under the MIT License.</sub>
</div>
