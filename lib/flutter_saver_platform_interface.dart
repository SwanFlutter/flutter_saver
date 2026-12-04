import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_saver/src/enums/save_directory.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'flutter_saver_pigeon.dart';
import 'src/models/save_result.dart';

abstract class FlutterSaverPlatform extends PlatformInterface {
  FlutterSaverPlatform() : super(token: _token);

  static final Object _token = Object();

  static FlutterSaverPlatform _instance = PigeonFlutterSaver();

  static FlutterSaverPlatform get instance => _instance;

  static set instance(FlutterSaverPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion();

  Future<SaveResult> saveFile({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    throw UnimplementedError('saveFile() has not been implemented.');
  }

  Future<SaveResult> downloadFile({
    required String link,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    throw UnimplementedError('downloadFile() has not been implemented.');
  }

  Future<SaveResult> saveXFile({
    required XFile file,
    required String? fileName,
    required SaveDirectory directory,
  }) async {
    throw UnimplementedError('saveXFile() has not been implemented.');
  }
}
