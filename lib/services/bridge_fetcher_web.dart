import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// Web implementation using the browser Fetch API.
Future<Uint8List?> fetchBridgePackagePlatform(String url) async {
  try {
    final response = await web.window.fetch(url.toJS).toDart;
    if (response.status == 200) {
      final buffer = await response.arrayBuffer().toDart;
      return buffer.toDart.asUint8List();
    }
  } catch (e) {
    debugPrint('Bridge fetch error: $e');
  }
  return null;
}
