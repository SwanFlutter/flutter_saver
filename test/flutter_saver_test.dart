import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_saver/flutter_saver.dart';
import 'package:flutter_saver/flutter_saver_pigeon.dart';
import 'package:flutter_saver/flutter_saver_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockFlutterSaverPlatform
    with MockPlatformInterfaceMixin
    implements FlutterSaverPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final initialPlatform = FlutterSaverPlatform.instance;

  test('PigeonFlutterSaver is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonFlutterSaver>());
  });

  test('getPlatformVersion', () async {
    FlutterSaver flutterSaverPlugin = FlutterSaver();
    MockFlutterSaverPlatform fakePlatform = MockFlutterSaverPlatform();
    FlutterSaverPlatform.instance = fakePlatform;

    expect(await flutterSaverPlugin.getPlatformVersion(), '42');
  });
}
