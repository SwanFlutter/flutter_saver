import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_saver/flutter_saver_platform_interface.dart';
import 'package:flutter_saver/src/enums/save_directory.dart';
import 'package:flutter_saver/src/messages.g.dart';
import 'package:flutter_saver/src/models/save_result.dart';
import 'package:flutter_saver/src/platform/native_saver.dart';

/// An implementation of [FlutterSaverPlatform] that uses the Pigeon host
/// API, for non-web platforms.
class PigeonFlutterSaver extends FlutterSaverPlatform {
  /// Creates a new plugin implementation instance.
  PigeonFlutterSaver({@visibleForTesting FlutterSaverPluginApi? api})
    : _hostApi = api ?? FlutterSaverPluginApi();

  final FlutterSaverPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }

  @override
  Future<SaveResult> saveFile({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    try {
      final key = NativeSaver.keyFor(directory);
      final path = await _hostApi.saveFile(bytes, fileName, key);
      return SaveResult.ok(path);
    } on PlatformException catch (e) {
      return SaveResult.fail('${e.code}: ${e.message}');
    } catch (e) {
      return SaveResult.fail(e.toString());
    }
  }
}
