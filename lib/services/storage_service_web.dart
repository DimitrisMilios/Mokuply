import 'dart:async';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

class PlatformStorage {
  static Future<void> setString(String key, String value) async {
    try {
      web.window.localStorage.setItem(key, value);
    } catch (e) {
      debugPrint('localStorage set error: $e');
    }
  }

  static Future<String?> getString(String key) async {
    try {
      return web.window.localStorage.getItem(key);
    } catch (e) {
      debugPrint('localStorage get error: $e');
      return null;
    }
  }

  static Future<void> remove(String key) async {
    try {
      web.window.localStorage.removeItem(key);
    } catch (e) {
      debugPrint('localStorage remove error: $e');
    }
  }

  // --- Binary data (IndexedDB) ---
  //
  // localStorage holds about 5 MB of text; IndexedDB stores bytes as they
  // are, with room for many screenshots.

  static const String _dbName = 'mokuply';
  static const String _store = 'files';
  static Future<web.IDBDatabase>? _db;

  static Future<web.IDBDatabase> _open() {
    return _db ??= () async {
      final request = web.window.indexedDB.open(_dbName, 1);
      request.onupgradeneeded = ((web.Event _) {
        final db = request.result as web.IDBDatabase;
        if (!db.objectStoreNames.contains(_store)) db.createObjectStore(_store);
      }).toJS;
      return await _result(request) as web.IDBDatabase;
    }();
  }

  static Future<void> setBytes(String key, Uint8List value) async {
    try {
      final tx = (await _open()).transaction(_store.toJS, 'readwrite');
      tx.objectStore(_store).put(value.toJS, key.toJS);
      await _completed(tx);
    } catch (e) {
      debugPrint('IndexedDB set error: $e');
    }
  }

  static Future<Uint8List?> getBytes(String key) async {
    try {
      final tx = (await _open()).transaction(_store.toJS, 'readonly');
      final value = await _result(tx.objectStore(_store).get(key.toJS));
      return value != null && value.isA<JSUint8Array>() ? (value as JSUint8Array).toDart : null;
    } catch (e) {
      debugPrint('IndexedDB get error: $e');
      return null;
    }
  }

  static Future<void> removeBytes(String key) async {
    try {
      final tx = (await _open()).transaction(_store.toJS, 'readwrite');
      tx.objectStore(_store).delete(key.toJS);
      await _completed(tx);
    } catch (e) {
      debugPrint('IndexedDB remove error: $e');
    }
  }

  static Future<JSAny?> _result(web.IDBRequest request) {
    final done = Completer<JSAny?>();
    request.onsuccess = ((web.Event _) => done.complete(request.result)).toJS;
    request.onerror = ((web.Event _) => done.completeError(StateError('${request.error}'))).toJS;
    return done.future;
  }

  static Future<void> _completed(web.IDBTransaction tx) {
    final done = Completer<void>();
    tx.oncomplete = ((web.Event _) => done.complete()).toJS;
    tx.onerror = ((web.Event _) => done.completeError(StateError('${tx.error}'))).toJS;
    tx.onabort = ((web.Event _) {
      if (!done.isCompleted) done.completeError(StateError('IndexedDB transaction aborted'));
    }).toJS;
    return done.future;
  }
}
