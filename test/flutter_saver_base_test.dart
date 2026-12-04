import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_saver/flutter_saver.dart';
import 'package:flutter_saver/flutter_saver_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Platform-interface mock: records the dispatched save and returns a
/// deterministic path, so the façade flows can be asserted without any
/// native involvement.
class _RecordingMockPlatform
    with MockPlatformInterfaceMixin
    implements FlutterSaverPlatform {
  String? lastFileName;
  String? lastDirectory;

  @override
  Future<String?> getPlatformVersion() => Future.value('42');

  @override
  Future<SaveResult> saveFile({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    lastFileName = fileName;
    lastDirectory = directory.name;
    return SaveResult.ok('/mock/$fileName');
  }
}

void main() {
  final originalPlatform = FlutterSaverPlatform.instance;
  final originalClient = FlutterSaver.httpClient;

  late _RecordingMockPlatform mockPlatform;

  setUp(() {
    mockPlatform = _RecordingMockPlatform();
    FlutterSaverPlatform.instance = mockPlatform;
  });

  tearDown(() {
    final current = FlutterSaver.httpClient;
    FlutterSaverPlatform.instance = originalPlatform;
    FlutterSaver.httpClient = originalClient;
    if (!identical(current, originalClient)) {
      current.close();
    }
  });

  group('name inference', () {
    test('resolveNameForTest passes an explicit name through', () {
      expect(FlutterSaver.resolveNameForTest('photo.jpg', null), 'photo.jpg');
    });

    test('resolveNameForTest generates a random name with fallback ext', () {
      final name = FlutterSaver.resolveNameForTest(null, '.png');
      expect(name, matches(RegExp(r'^file_[a-z0-9]{10}\.png$')));
    });

    test('resolveNameForTest generates a random base name', () {
      final name = FlutterSaver.resolveNameForTest('', null);
      expect(name, matches(RegExp(r'^file_[a-z0-9]{10}$')));
    });

    test('buildNameFromUrlForTest uses the URL extension', () {
      expect(
        FlutterSaver.buildNameFromUrlForTest(
          'https://cdn.example.com/a/b/photo.jpg',
          '',
        ),
        'photo.jpg',
      );
    });

    test('buildNameFromUrlForTest derives the ext from Content-Type', () {
      expect(
        FlutterSaver.buildNameFromUrlForTest(
          'https://cdn.example.com/photo?id=12',
          'image/jpeg',
        ),
        'photo.jpg',
      );
    });

    test('buildNameFromUrlForTest keeps an extension-less segment', () {
      expect(
        FlutterSaver.buildNameFromUrlForTest(
          'https://cdn.example.com/items/abc',
          '',
        ),
        'abc',
      );
    });

    test('buildNameFromUrlForTest falls back to a random pdf name', () {
      final name = FlutterSaver.buildNameFromUrlForTest(
        'https://cdn.example.com',
        'application/pdf',
      );
      expect(name, matches(RegExp(r'^file_[a-z0-9]{10}\.pdf$')));
    });

    test('resolveXFileNameForTest prefers the requested name', () {
      final file = XFile.fromData(Uint8List.fromList([1, 2, 3]));
      expect(
        FlutterSaver.resolveXFileNameForTest(file, 'given.png'),
        'given.png',
      );
    });

    test('resolveXFileNameForTest takes the XFile path name', () {
      final path = ['C:', 'photos', 'cam.jpg'].join(Platform.pathSeparator);
      expect(
        FlutterSaver.resolveXFileNameForTest(XFile(path), null),
        'cam.jpg',
      );
    });

    test('resolveXFileNameForTest infers the ext from the MIME type', () {
      final file = XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        mimeType: 'image/jpeg',
      );
      expect(
        FlutterSaver.resolveXFileNameForTest(file, null),
        matches(RegExp(r'^file_[a-z0-9]{10}\.jpg$')),
      );
    });
  });

  group('downloadFile (native path)', () {
    test(
      'downloads over the injected client and dispatches the save',
      () async {
        FlutterSaver.httpClient = MockClient((request) async {
          return http.Response.bytes(
            Uint8List.fromList([1, 2, 3]),
            200,
            headers: {'content-type': 'image/png'},
          );
        });

        final result = await FlutterSaver.downloadFile(
          link: 'https://example.com/files/report.pdf',
        );

        expect(result.success, true);
        expect(result.filePath, '/mock/report.pdf');
        expect(mockPlatform.lastFileName, 'report.pdf');
        expect(mockPlatform.lastDirectory, 'downloads');
      },
    );

    test('explicit fileName wins over URL inference', () async {
      FlutterSaver.httpClient = MockClient((request) async {
        return http.Response.bytes(
          Uint8List.fromList([1, 2, 3]),
          200,
          headers: {'content-type': 'image/png'},
        );
      });

      final result = await FlutterSaver.downloadFile(
        link: 'https://example.com/files/report.pdf',
        fileName: 'renamed.bin',
      );

      expect(result.success, true);
      expect(result.filePath, '/mock/renamed.bin');
      expect(mockPlatform.lastFileName, 'renamed.bin');
    });

    test('non-200 status fails with the legacy error string', () async {
      FlutterSaver.httpClient = MockClient((request) async {
        return http.Response('missing', 404);
      });

      final result = await FlutterSaver.downloadFile(
        link: 'https://example.com/files/report.pdf',
      );

      expect(result.success, false);
      expect(
        result.error,
        'HTTP 404: failed to download https://example.com/files/report.pdf',
      );
    });

    test('a thrown network error becomes SaveResult.fail', () async {
      FlutterSaver.httpClient = MockClient((request) async {
        throw StateError('network down');
      });

      final result = await FlutterSaver.downloadFile(
        link: 'https://example.com/files/report.pdf',
      );

      expect(result.success, false);
      expect(result.error, contains('network down'));
    });
  });

  group('saveXFile', () {
    test('rejects an empty file with the legacy message', () async {
      final result = await FlutterSaver.saveXFile(XFile.fromData(Uint8List(0)));

      expect(result.success, false);
      expect(result.error, 'saveXFile: the file is empty.');
    });

    test('saves the bytes under the inferred name', () async {
      final result = await FlutterSaver.saveXFile(
        XFile.fromData(Uint8List.fromList([4, 5, 6]), mimeType: 'image/jpeg'),
      );

      expect(result.success, true);
      expect(
        result.filePath,
        matches(RegExp(r'^/mock/file_[a-z0-9]{10}\.jpg$')),
      );
    });
  });

  group('public API surface', () {
    test('compiles with the legacy static signatures', () {
      final saveFile = FlutterSaver.saveFile;
      final saveXFile = FlutterSaver.saveXFile;
      final downloadFile = FlutterSaver.downloadFile;

      expect(saveFile, isNotNull);
      expect(saveXFile, isNotNull);
      expect(downloadFile, isNotNull);
    });

    test('webCorsProxies keeps the legacy default chain', () {
      expect(FlutterSaver.webCorsProxies, isA<List<String>>());
      expect(FlutterSaver.webCorsProxies, [
        'https://cors.eu.org/{rawUrl}',
        'https://api.codetabs.com/v1/proxy?quest={url}',
        'https://api.allorigins.win/raw?url={url}',
      ]);
    });
  });
}
