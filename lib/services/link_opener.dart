import 'link_opener_stub.dart' if (dart.library.js_interop) 'link_opener_web.dart';

/// Injectable interface for opening external URLs (GitHub, docs, policies).
abstract interface class ExternalLinkService {
  void open(String url);
}

/// Default [ExternalLinkService] delegating to the platform adapter.
class PlatformExternalLinkService implements ExternalLinkService {
  const PlatformExternalLinkService();

  @override
  void open(String url) => openExternalLink(url);
}

/// Opens external pages (GitHub, docs, policies) in a new browser tab.
class LinkOpener {
  LinkOpener._();

  static void open(String url) => openExternalLink(url);
}
