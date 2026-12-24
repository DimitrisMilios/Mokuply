# Flutter Web Wasm/Skwasm with credentialless COEP

Status: accepted

Web builds target Flutter Web Wasm/Skwasm (`flutter build web --release --wasm`, with automatic JS/CanvasKit fallback) by migrating web service adapters from `dart:html` to `package:web` and `dart.library.js_interop` conditional imports. Hosting serves `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: credentialless` to unlock multithreaded Skwasm in Chromium browsers, paired with `Cross-Origin-Resource-Policy: cross-origin` on the local MCP bridge server so local AI imports continue to work, plus `immutable` caching for fingerprinted `/app/**` and `/canvaskit/**` assets.

## Consequences

- All conditional web imports must test `dart.library.js_interop` (never `dart.library.html`, which evaluates false under Dart2Wasm).
- `tools/fingerprint_web.mjs` must fingerprint `.wasm` and `.mjs` artifacts alongside `main.dart.js*`.
