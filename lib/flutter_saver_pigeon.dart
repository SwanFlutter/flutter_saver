import 'package:flutter/foundation.dart';

import 'flutter_saver_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [FlutterSaverPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonFlutterSaver extends FlutterSaverPlatform {
  /// Creates a new plugin implementation instance.
  PigeonFlutterSaver({@visibleForTesting FlutterSaverPluginApi? api})
    : _hostApi = api ?? FlutterSaverPluginApi();

  final FlutterSaverPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
