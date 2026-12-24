import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Web platform Wasm/Skwasm contract (#22)', () {
    test('lib/ contains zero dart:html or dart.library.html imports', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final offenders = <String>[];
      final importPattern = RegExp(
        r"""import\s+['"]dart:html['"]|if\s*\(\s*dart\.library\.html\s*\)""",
      );

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final lines = entity.readAsLinesSync();
          for (var i = 0; i < lines.length; i++) {
            final line = lines[i].trimLeft();
            if (line.startsWith('//')) continue;
            if (importPattern.hasMatch(line)) {
              offenders.add('${entity.path}:${i + 1}: ${lines[i].trim()}');
            }
          }
        }
      }

      expect(offenders, isEmpty, reason: 'Found legacy dart:html usage:\n${offenders.join('\n')}');
    });

    test('all five conditional web imports check dart.library.js_interop', () {
      const files = <String>[
        'lib/services/bridge_fetcher.dart',
        'lib/services/css_spinner.dart',
        'lib/services/link_opener.dart',
        'lib/services/storage_service.dart',
        'lib/services/export_service.dart',
      ];

      for (final path in files) {
        final content = File(path).readAsStringSync();
        expect(
          content,
          contains('dart.library.js_interop'),
          reason: '$path must switch conditional import to dart.library.js_interop',
        );
      }
    });

    test('firebase.json sets immutable cache on /app/** and /canvaskit/** and COOP/COEP headers', () {
      final json = jsonDecode(File('firebase.json').readAsStringSync()) as Map<String, dynamic>;
      final hosting = json['hosting'] as Map<String, dynamic>;
      final rules = (hosting['headers'] as List).cast<Map<String, dynamic>>();

      String? resolveHeader(String path, String headerName) {
        String? value;
        for (final rule in rules) {
          final source = rule['source'] as String;
          if (_matchesFirebaseGlob(source, path)) {
            for (final h in (rule['headers'] as List).cast<Map<String, dynamic>>()) {
              if ((h['key'] as String).toLowerCase() == headerName.toLowerCase()) {
                value = h['value'] as String;
              }
            }
          }
        }
        return value;
      }

      // Fingerprinted app artifacts (JS, Wasm, MJS, assets) & engine files are immutable.
      expect(resolveHeader('/app/abc123def456/main.dart.wasm', 'Cache-Control'),
          'public, max-age=31536000, immutable');
      expect(resolveHeader('/app/abc123def456/main.dart.mjs', 'Cache-Control'),
          'public, max-age=31536000, immutable');
      expect(resolveHeader('/app/abc123def456/main.dart.js', 'Cache-Control'),
          'public, max-age=31536000, immutable');
      expect(resolveHeader('/app/abc123def456/assets/AssetManifest.bin.json', 'Cache-Control'),
          'public, max-age=31536000, immutable');
      expect(resolveHeader('/canvaskit/skwasm.wasm', 'Cache-Control'),
          'public, max-age=31536000, immutable');
      expect(resolveHeader('/canvaskit/chromium/canvaskit.wasm', 'Cache-Control'),
          'public, max-age=31536000, immutable');

      // Unhashed entrypoints remain uncached.
      for (final entry in [
        '/index.html',
        '/flutter_bootstrap.js',
        '/flutter_service_worker.js',
        '/flutter.js',
        '/version.json',
        '/manifest.json',
      ]) {
        expect(resolveHeader(entry, 'Cache-Control'), 'no-cache, no-store, must-revalidate',
            reason: '$entry must remain uncached');
      }

      // Cross-origin isolation headers for multithreaded Skwasm.
      expect(resolveHeader('/index.html', 'Cross-Origin-Opener-Policy'), 'same-origin');
      expect(resolveHeader('/index.html', 'Cross-Origin-Embedder-Policy'), 'credentialless');
    });

    test('release workflow builds web with --wasm and runs fingerprint script', () {
      final yml = File('.github/workflows/release.yml').readAsStringSync();
      expect(yml, contains('flutter build web --release --wasm'));
      expect(yml, contains('node tools/fingerprint_web.mjs build/web'));
    });

    test('MCP bridge server sends Cross-Origin-Resource-Policy: cross-origin', () async {
      final src = File('tools/mcp-server/src/bridge/server.ts').readAsStringSync();
      expect(src, contains("res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin');"));

      // Bind a free loopback port, release it, and exercise the compiled server.
      final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = probe.port;
      await probe.close();

      final script = '''
import { getOrStartBridgeServer } from './tools/mcp-server/dist/bridge/server.js';
const srv = await getOrStartBridgeServer($port);
try {
  const health = await fetch(srv.url + '/health');
  const preflight = await fetch(srv.url + '/api/session.zip', { method: 'OPTIONS' });
  console.log(JSON.stringify({
    healthStatus: health.status,
    healthCorp: health.headers.get('cross-origin-resource-policy'),
    preflightStatus: preflight.status,
    preflightCorp: preflight.headers.get('cross-origin-resource-policy'),
  }));
} finally {
  await srv.close();
}
''';
      final result = await Process.run('node', ['--input-type=module', '-e', script]);
      expect(result.exitCode, 0, reason: 'stderr: ${result.stderr}');
      final payload = jsonDecode((result.stdout as String).trim()) as Map<String, dynamic>;
      expect(payload['healthStatus'], 200);
      expect(payload['healthCorp'], 'cross-origin');
      expect(payload['preflightStatus'], 204);
      expect(payload['preflightCorp'], 'cross-origin');
    });

    test('fingerprint_web.mjs relocates .wasm, .mjs, .js, deferred parts, and patches bootstrap paths', () async {
      final tmp = await Directory.systemTemp.createTemp('mokuply_fp_');
      try {
        File('${tmp.path}/main.dart.js').writeAsStringSync('js');
        File('${tmp.path}/main.dart.js_1.part.js').writeAsStringSync('part-js');
        File('${tmp.path}/main.dart.wasm').writeAsStringSync('wasm');
        File('${tmp.path}/main.dart.mjs').writeAsStringSync('mjs');
        Directory('${tmp.path}/assets').createSync();
        File('${tmp.path}/assets/AssetManifest.bin.json').writeAsStringSync('{}');
        File('${tmp.path}/flutter_bootstrap.js').writeAsStringSync(
          '_flutter.buildConfig = {"builds":[{"compileTarget":"dart2wasm","renderer":"skwasm","mainWasmPath":"main.dart.wasm","jsSupportRuntimePath":"main.dart.mjs"},{"compileTarget":"dart2js","renderer":"canvaskit","mainJsPath":"main.dart.js"}]};\n'
          '_flutter.loader.load({\n});\n',
        );

        final res = await Process.run('node', ['tools/fingerprint_web.mjs', tmp.path]);
        expect(res.exitCode, 0, reason: 'stderr: ${res.stderr}');

        final bootstrap = File('${tmp.path}/flutter_bootstrap.js').readAsStringSync();
        final wasmMatch = RegExp(r'"mainWasmPath":"(app/[a-f0-9]{12}/main\.dart\.wasm)"').firstMatch(bootstrap);
        final mjsMatch = RegExp(r'"jsSupportRuntimePath":"(app/[a-f0-9]{12}/main\.dart\.mjs)"').firstMatch(bootstrap);
        final jsMatch = RegExp(r'"mainJsPath":"(app/[a-f0-9]{12}/main\.dart\.js)"').firstMatch(bootstrap);
        final assetMatch = RegExp(r'assetBase:\s*"(app/[a-f0-9]{12}/)"').firstMatch(bootstrap);

        expect(wasmMatch, isNotNull, reason: bootstrap);
        expect(mjsMatch, isNotNull, reason: bootstrap);
        expect(jsMatch, isNotNull, reason: bootstrap);
        expect(assetMatch, isNotNull, reason: bootstrap);

        final appDir = assetMatch!.group(1)!;
        expect(File('${tmp.path}/${wasmMatch!.group(1)!}').existsSync(), isTrue);
        expect(File('${tmp.path}/${mjsMatch!.group(1)!}').existsSync(), isTrue);
        expect(File('${tmp.path}/${jsMatch!.group(1)!}').existsSync(), isTrue);
        expect(File('${tmp.path}/${appDir}main.dart.js_1.part.js').existsSync(), isTrue);
        expect(File('${tmp.path}/${appDir}assets/AssetManifest.bin.json').existsSync(), isTrue);
        expect(File('${tmp.path}/main.dart.wasm').existsSync(), isFalse);
        expect(File('${tmp.path}/main.dart.mjs').existsSync(), isFalse);
        expect(File('${tmp.path}/main.dart.js').existsSync(), isFalse);
      } finally {
        await tmp.delete(recursive: true);
      }
    });
  });
}

bool _matchesFirebaseGlob(String pattern, String path) {
  if (pattern == '**') return true;
  if (pattern.endsWith('/**')) {
    final prefix = pattern.substring(0, pattern.length - 3);
    return path.startsWith('$prefix/');
  }
  if (pattern.startsWith('**/*.@(') && pattern.endsWith(')')) {
    final exts = pattern.substring('**/*.@('.length, pattern.length - 1).split('|');
    return exts.any((ext) => path.endsWith('.$ext'));
  }
  if (pattern.startsWith('/@(') && pattern.endsWith(')')) {
    final names = pattern.substring('/@('.length, pattern.length - 1).split('|');
    return names.any((name) => path == '/$name');
  }
  return pattern == path;
}
