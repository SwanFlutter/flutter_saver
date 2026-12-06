import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:cross_file/cross_file.dart';
import 'package:cross_file_platform_interface/cross_file_platform_interface.dart';
import 'package:flutter/services.dart';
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
  Uint8List? lastBytes;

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
    lastBytes = bytes;
    return SaveResult.ok('/mock/$fileName');
  }
}

/// Asset bundle serving a single in-memory asset, so `saveAsset` can be
/// exercised without the Flutter asset machinery.
class _FakeAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != 'assets/logo.png') {
      throw Exception('Unable to load asset: $key');
    }
    return ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
  }
}

/// Minimal cross_file platform backed by dart:io so `XFile.fileSystem`
/// instances behave like real files in unit tests (the endorsed
/// implementation packages only register themselves inside real apps).
final class _IoCrossFilePlatform extends CrossFilePlatform {
  @override
  PlatformFileSystemXFile createPlatformFileSystemXFile(
    PlatformFileSystemXFileCreationParams params,
  ) => _IoPlatformXFile(params);
}

final class _IoPlatformXFile extends PlatformFileSystemXFile {
  _IoPlatformXFile(super.params) : super.implementation();

  File get _file => File(params.path);

  @override
  Future<bool> exists() => _file.exists();

  @override
  Future<DateTime?> lastModified() async => _file.lastModifiedSync();

  @override
  Future<int?> length() async => _file.lengthSync();

  @override
  Future<String?> name() async =>
      params.path.split(Platform.pathSeparator).last;

  @override
  Stream<Uint8List> openRead([int? start, int? end]) =>
      _file.openRead(start, end).map(Uint8List.fromList);

  @override
  Future<Uint8List> readAsBytes() => _file.readAsBytes();

  @override
  Future<String> readAsString({Encoding encoding = utf8}) =>
      _file.readAsString(encoding: encoding);

  @override
  Future<PlatformFileSystemXFile> writeAsBytes(
    PlatformWriteAsBytesParams params,
  ) async {
    await _file.writeAsBytes(params.bytes);
    return this;
  }
}

/// HTTP client returning a fixed list of chunks as a streamed response.
class _ChunkedClient extends http.BaseClient {
  _ChunkedClient(this.chunks, {this.total});

  final List<Uint8List> chunks;
  final int? total;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream.fromIterable(chunks),
      200,
      contentLength: total,
      headers: {'content-type': 'application/octet-stream'},
    );
  }
}

/// Creates a real temp file for the dart:io-backed cross_file fake, deleting
/// its directory when the test finishes.
Future<File> _tempFile(String name, List<int> bytes) async {
  final dir = await Directory.systemTemp.createTemp('flutter_saver_test');
  addTearDown(() => dir.delete(recursive: true));
  return File('${dir.path}${Platform.pathSeparator}$name')
    ..writeAsBytesSync(bytes);
}

void main() {
  final originalPlatform = FlutterSaverPlatform.instance;
  final originalClient = FlutterSaver.httpClient;
  final originalCrossFile = CrossFilePlatform.instance;

  late _RecordingMockPlatform mockPlatform;

  setUp(() {
    mockPlatform = _RecordingMockPlatform();
    FlutterSaverPlatform.instance = mockPlatform;
  });

  setUpAll(() {
    CrossFilePlatform.instance = _IoCrossFilePlatform();
  });

  tearDownAll(() {
    CrossFilePlatform.instance = originalCrossFile;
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

    test('resolveXFileNameForTest prefers the requested name', () async {
      final file = XFile.fileSystem(
        path: (await _tempFile('any.dat', [1, 2, 3])).path,
      );
      expect(
        await FlutterSaver.resolveXFileNameForTest(file, 'given.png'),
        'given.png',
      );
    });

    test('resolveXFileNameForTest takes the XFile path name', () async {
      final file = XFile.fileSystem(
        path: (await _tempFile('cam.jpg', [1, 2, 3])).path,
      );
      expect(await FlutterSaver.resolveXFileNameForTest(file, null), 'cam.jpg');
    });

    test(
      'resolveXFileNameForTest sniffs the ext from the file bytes',
      () async {
        final file = XFile.fileSystem(
          path: (await _tempFile('blob', [
            0xFF,
            0xD8,
            0xFF,
            0xE0,
            1,
            2,
            3,
          ])).path,
        );
        expect(
          await FlutterSaver.resolveXFileNameForTest(file, null),
          matches(RegExp(r'^file_[a-z0-9]{10}\.jpg$')),
        );
      },
    );

    test('resolveNameForTest keeps only the last path segment', () {
      expect(FlutterSaver.resolveNameForTest('../etc/passwd', null), 'passwd');
      expect(FlutterSaver.resolveNameForTest('a/b\\c.txt', null), 'c.txt');
      expect(FlutterSaver.resolveNameForTest('C:\\tmp\\x.png', null), 'x.png');
    });

    test('resolveNameForTest replaces characters illegal on some OS', () {
      expect(
        FlutterSaver.resolveNameForTest('bad:name?.txt', null),
        'bad_name_.txt',
      );
    });

    test('resolveNameForTest falls back for unusable names', () {
      expect(
        FlutterSaver.resolveNameForTest('..', null),
        matches(RegExp(r'^file_[a-z0-9]{10}$')),
      );
      expect(
        FlutterSaver.resolveNameForTest('   ', '.bin'),
        matches(RegExp(r'^file_[a-z0-9]{10}\.bin$')),
      );
    });

    test('buildNameFromUrlForTest sanitizes percent-decoded segments', () {
      // Uri.pathSegments decodes %2F into a real separator.
      expect(
        FlutterSaver.buildNameFromUrlForTest(
          'https://cdn.example.com/a%2Fb%2Fevil.txt',
          '',
        ),
        'evil.txt',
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

    test('streams chunks and reports download progress', () async {
      FlutterSaver.httpClient = _ChunkedClient([
        Uint8List.fromList([1, 2]),
        Uint8List.fromList([3, 4]),
      ], total: 4);
      final progress = <List<int>>[];

      final result = await FlutterSaver.downloadFile(
        link: 'https://example.com/files/data.bin',
        onProgress: (received, total) => progress.add([received, total]),
      );

      expect(result.success, true);
      expect(progress, [
        [2, 4],
        [4, 4],
      ]);
      expect(mockPlatform.lastFileName, 'data.bin');
      expect(mockPlatform.lastBytes, [1, 2, 3, 4]);
    });

    test('reports -1 total when the server sends no Content-Length', () async {
      FlutterSaver.httpClient = _ChunkedClient([
        Uint8List.fromList([1, 2, 3]),
      ]);
      final totals = <int>[];

      await FlutterSaver.downloadFile(
        link: 'https://example.com/files/data.bin',
        onProgress: (received, total) => totals.add(total),
      );

      expect(totals, [-1]);
    });
  });

  group('saveText', () {
    test('encodes the text as UTF-8', () async {
      final result = await FlutterSaver.saveText('hello', fileName: 'a.txt');

      expect(result.success, true);
      expect(mockPlatform.lastFileName, 'a.txt');
      expect(mockPlatform.lastBytes, [104, 101, 108, 108, 111]);
    });

    test('defaults to a random .txt name', () async {
      await FlutterSaver.saveText('hello');

      expect(
        mockPlatform.lastFileName,
        matches(RegExp(r'^file_[a-z0-9]{10}\.txt$')),
      );
    });

    test('honours the requested encoding', () async {
      await FlutterSaver.saveText('é', fileName: 'e.txt', encoding: latin1);

      expect(mockPlatform.lastBytes, [233]);
    });
  });

  group('saveAsset', () {
    test('loads the asset and saves it under its base name', () async {
      final result = await FlutterSaver.saveAsset(
        'assets/logo.png',
        bundle: _FakeAssetBundle(),
      );

      expect(result.success, true);
      expect(mockPlatform.lastFileName, 'logo.png');
      expect(mockPlatform.lastBytes, [1, 2, 3]);
    });

    test('reports a missing asset as a failure', () async {
      final result = await FlutterSaver.saveAsset(
        'assets/missing.png',
        bundle: _FakeAssetBundle(),
      );

      expect(result.success, false);
      expect(result.error, contains('Unable to load asset'));
    });
  });

  group('getPlatformVersion', () {
    test('delegates to the platform implementation', () async {
      expect(await FlutterSaver.getPlatformVersion(), '42');
    });
  });

  group('saveXFile', () {
    test('rejects an empty file with the legacy message', () async {
      final file = XFile.fileSystem(
        path: (await _tempFile('empty.bin', [])).path,
      );
      final result = await FlutterSaver.saveXFile(file);

      expect(result.success, false);
      expect(result.error, 'saveXFile: the file is empty.');
    });

    test('saves the bytes under the inferred name', () async {
      final file = XFile.fileSystem(
        path: (await _tempFile('blob', [0xFF, 0xD8, 0xFF, 0xE0, 4, 5, 6])).path,
      );
      final result = await FlutterSaver.saveXFile(file);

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
      final saveText = FlutterSaver.saveText;
      final saveAsset = FlutterSaver.saveAsset;
      final getPlatformVersion = FlutterSaver.getPlatformVersion;

      expect(saveFile, isNotNull);
      expect(saveXFile, isNotNull);
      expect(downloadFile, isNotNull);
      expect(saveText, isNotNull);
      expect(saveAsset, isNotNull);
      expect(getPlatformVersion, isNotNull);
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
