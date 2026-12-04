import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter_saver/flutter_saver_pigeon.dart';
import 'package:flutter_saver/flutter_saver_platform_interface.dart';
import 'package:flutter_saver/src/enums/save_directory.dart';
import 'package:flutter_saver/src/models/save_result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockFlutterSaverPlatform
    with MockPlatformInterfaceMixin
    implements FlutterSaverPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');

  @override
  Future<SaveResult> saveFile({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    return SaveResult.ok('/mock/path/$fileName');
  }

  @override
  Future<SaveResult> downloadFile({
    required String link,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    return SaveResult.ok('/mock/path/$fileName');
  }

  @override
  Future<SaveResult> saveXFile({
    required XFile file,
    required String? fileName,
    required SaveDirectory directory,
  }) async {
    return SaveResult.ok('/mock/path/${fileName ?? file.name}');
  }
}

void main() {
  final initialPlatform = FlutterSaverPlatform.instance;

  test('PigeonFlutterSaver is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonFlutterSaver>());
  });

  test('getPlatformVersion via the platform interface', () async {
    final fakePlatform = MockFlutterSaverPlatform();
    FlutterSaverPlatform.instance = fakePlatform;

    expect(await FlutterSaverPlatform.instance.getPlatformVersion(), '42');
  });

  test('saveFile via the platform interface', () async {
    final fakePlatform = MockFlutterSaverPlatform();
    FlutterSaverPlatform.instance = fakePlatform;

    final result = await FlutterSaverPlatform.instance.saveFile(
      bytes: Uint8List.fromList([1, 2, 3]),
      fileName: 'a.png',
      directory: SaveDirectory.downloads,
    );

    expect(result.success, true);
    expect(result.filePath, '/mock/path/a.png');
  });
}
