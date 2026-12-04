import 'package:flutter/services.dart';
import 'package:flutter_saver/flutter_saver_pigeon.dart';
import 'package:flutter_saver/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('getPlatformVersion', () async {
    final api = FakeFlutterSaverPluginApi(platformVersion: '42');
    final plugin = PigeonFlutterSaver(api: api);

    expect(await plugin.getPlatformVersion(), '42');
  });

  test('fake saveFile round-trips the preset path', () async {
    final api = FakeFlutterSaverPluginApi(
      platformVersion: '42',
      savePath: '/storage/emulated/0/Download/a.png',
    );

    final path = await api.saveFile(
      Uint8List.fromList([1, 2, 3]),
      'a.png',
      'DOWNLOADS',
    );

    expect(path, '/storage/emulated/0/Download/a.png');
  });

  test('fake saveFile throws the preset PlatformException', () async {
    final api = FakeFlutterSaverPluginApi(
      platformVersion: '42',
      error: 'bad directory key',
    );

    await expectLater(
      api.saveFile(Uint8List.fromList([1, 2, 3]), 'a.png', 'NOPE'),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'INVALID_ARGS')
            .having((e) => e.message, 'message', 'bad directory key'),
      ),
    );
  });
}

/// Fake implementation of the Pigeon API that provides pre-set responses.
class FakeFlutterSaverPluginApi implements FlutterSaverPluginApi {
  FakeFlutterSaverPluginApi({
    required this.platformVersion,
    this.savePath = '/fake/save/path',
    this.error,
  });

  final String platformVersion;

  /// Path returned by [saveFile] when [error] is null.
  final String savePath;

  /// When non-null, [saveFile] throws instead of returning [savePath].
  final String? error;

  @override
  Future<String> getPlatformVersion() async {
    return platformVersion;
  }

  @override
  Future<String> saveFile(
    Uint8List bytes,
    String fileName,
    String directory,
  ) async {
    if (error != null) {
      throw PlatformException(code: 'INVALID_ARGS', message: error);
    }
    return savePath;
  }

  @override
  // ignore: non_constant_identifier_names
  BinaryMessenger? get pigeonVar_binaryMessenger => null;

  @override
  // ignore: non_constant_identifier_names
  String get pigeonVar_messageChannelSuffix => '';
}
