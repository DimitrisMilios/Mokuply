import 'package:web/web.dart' as web;

/// Opens [url] in a new browser tab, without giving it a handle on this one.
void openExternalLink(String url) {
  web.window.open(url, '_blank', 'noopener,noreferrer');
}
