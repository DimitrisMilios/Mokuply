import 'dart:typed_data';
import 'bridge_fetcher_stub.dart' if (dart.library.js_interop) 'bridge_fetcher_web.dart';

/// Injectable interface for fetching a Template package from a local bridge URL.
abstract interface class BridgeService {
  Future<Uint8List?> fetch(String url);
}

/// Default [BridgeService] delegating to the platform adapter.
class PlatformBridgeService implements BridgeService {
  const PlatformBridgeService();

  @override
  Future<Uint8List?> fetch(String url) => fetchBridgePackagePlatform(url);
}

/// Fetches a Mokuply template bundle from an external bridge URL
class BridgeFetcher {
  static Future<Uint8List?> fetch(String url) => fetchBridgePackagePlatform(url);
}
