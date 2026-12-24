import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;

bool _isCssSpinnerRegistered = false;

bool ensureCssSpinnerRegistered() {
  if (!_isCssSpinnerRegistered) {
    try {
      if (web.document.getElementById('mockuply-spinner-style') == null) {
        final style = web.HTMLStyleElement()
          ..id = 'mockuply-spinner-style'
          ..textContent = '''
            @keyframes mockuplyGpuSpin {
              0% { transform: rotate(0deg); }
              100% { transform: rotate(360deg); }
            }
            .mockuply-gpu-spinner {
              width: 22px;
              height: 22px;
              box-sizing: border-box;
              border: 4px solid #CDE7D6;
              border-top: 4px solid #2D6A4F;
              border-radius: 50%;
              animation: mockuplyGpuSpin 0.7s linear infinite;
              will-change: transform;
            }
          ''';
        web.document.head?.appendChild(style);
      }

      ui_web.platformViewRegistry.registerViewFactory('mockuply-css-spinner', (int viewId) {
        final container = web.HTMLDivElement()
          ..style.width = '22px'
          ..style.height = '22px'
          ..style.display = 'flex'
          ..style.alignItems = 'center'
          ..style.justifyContent = 'center';
        final spinner = web.HTMLDivElement()..className = 'mockuply-gpu-spinner';
        container.appendChild(spinner);
        return container;
      });

      _isCssSpinnerRegistered = true;
    } catch (_) {
      _isCssSpinnerRegistered = true;
    }
  }
  return _isCssSpinnerRegistered;
}
