import 'package:pigeon/pigeon.dart';

// This file is where you define the interface between Dart code and host
// platform code. After editing this file, run
//   dart run pigeon --input pigeon/messages.dart
// to re-generate all of the output files.
//
// If you add new platforms to your plugin, add the corresponding output
// options in the PigeonOptions below.
//
// To learn more about Pigeon, see https://pub.dev/packages/pigeon.

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_saver',
    dartOut: 'lib/src/messages.g.dart',
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'flutter_saver'),
    gobjectHeaderOut: 'linux/messages.g.h',
    gobjectSourceOut: 'linux/messages.g.cc',
    kotlinOut:
        'android/src/main/kotlin/com/example/flutter_saver/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.example.flutter_saver'),
    swiftOut: [
      'ios/flutter_saver/Sources/flutter_saver/Messages.g.swift',
      'macos/flutter_saver/Sources/flutter_saver/Messages.g.swift',
    ],
  ),
)
@HostApi()
abstract class FlutterSaverPluginApi {
  /// Returns the system version of the host platform.
  String getPlatformVersion();

  /// Saves [bytes] as [fileName] into the platform directory named [directory].
  /// Returns the absolute path of the saved file.
  @asyncCallback
  String saveFile(Uint8List bytes, String fileName, String directory);
}
