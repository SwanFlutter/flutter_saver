// In order to *not* need this ignore, consider extracting the "web" version
// of your plugin as a separate package, instead of inlining it in the same
// package as the core of your plugin.
// ignore: avoid_web_libraries_in_flutter

import 'dart:typed_data';

import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

import 'flutter_saver_platform_interface.dart';
import 'src/enums/save_directory.dart';
import 'src/models/save_result.dart';
import 'src/platform/web_saver.dart';

/// A web implementation of the FlutterSaverPlatform of the FlutterSaver plugin.
class FlutterSaverWeb extends FlutterSaverPlatform {
  /// Constructs a FlutterSaverWeb
  FlutterSaverWeb();

  static void registerWith(Registrar registrar) {
    FlutterSaverPlatform.instance = FlutterSaverWeb();
  }

  /// Returns a [String] containing the version of the platform.
  @override
  Future<String?> getPlatformVersion() async {
    final version = web.window.navigator.userAgent;
    return version;
  }

  @override
  Future<SaveResult> saveFile({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) =>
      WebSaver.saveFile(bytes: bytes, fileName: fileName, directory: directory);
}
