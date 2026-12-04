import 'dart:typed_data';

import 'package:flutter_saver/flutter_saver_pigeon.dart';
import 'package:flutter_saver/src/enums/save_directory.dart';
import 'package:flutter_saver/src/models/save_result.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// The platform-facing interface the plugin façade dispatches through.
///
/// Only the operations that must reach platform code live here:
/// [getPlatformVersion] (host info) and [saveFile] (the single native save
/// path, implemented by [PigeonFlutterSaver] via the Pigeon host API and by
/// `FlutterSaverWeb` via the browser). `downloadFile` and `saveXFile` are
/// pure-Dart façade flows and are therefore not part of this interface.
abstract class FlutterSaverPlatform extends PlatformInterface {
  /// Constructs a FlutterSaverPlatform.
  FlutterSaverPlatform() : super(token: _token);

  static final Object _token = Object();

  static FlutterSaverPlatform _instance = PigeonFlutterSaver();

  /// The instance of [FlutterSaverPlatform] to use.
  ///
  /// Defaults to [PigeonFlutterSaver].
  static FlutterSaverPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [FlutterSaverPlatform] when
  /// they register themselves.
  static set instance(FlutterSaverPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Returns the system version of the host platform.
  Future<String?> getPlatformVersion();

  /// Saves [bytes] as [fileName] into the platform directory [directory]
  /// and returns a [SaveResult] carrying the saved path or an error.
  Future<SaveResult> saveFile({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) {
    throw UnimplementedError('saveFile() has not been implemented.');
  }
}
