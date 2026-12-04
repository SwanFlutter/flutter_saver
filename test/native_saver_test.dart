import 'dart:io' show Platform;

import 'package:flutter_saver/src/enums/save_directory.dart';
import 'package:flutter_saver/src/platform/native_saver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('androidKeys', () {
    test('covers every SaveDirectory value with a non-empty key', () {
      for (final directory in SaveDirectory.values) {
        final key = NativeSaver.androidKeys[directory];
        expect(key, isNotNull,
            reason: 'androidKeys is missing $directory');
        expect(key, isNotEmpty);
      }
    });

    test('uses uppercase Environment vocabulary with legacy fallbacks', () {
      expect(NativeSaver.androidKeys[SaveDirectory.downloads], 'DOWNLOADS');
      expect(NativeSaver.androidKeys[SaveDirectory.dim], 'DCIM');
      expect(NativeSaver.androidKeys[SaveDirectory.podcasts], 'MUSIC');
      expect(NativeSaver.androidKeys[SaveDirectory.audiobooks], 'MUSIC');
      expect(NativeSaver.androidKeys[SaveDirectory.screenshots], 'PICTURES');
    });
  });

  group('appleKeys', () {
    test('covers every SaveDirectory value with a non-empty key', () {
      for (final directory in SaveDirectory.values) {
        final key = NativeSaver.appleKeys[directory];
        expect(key, isNotNull, reason: 'appleKeys is missing $directory');
        expect(key, isNotEmpty);
      }
    });

    test('uses the legacy lowercase sandbox sub-folder keys', () {
      expect(NativeSaver.appleKeys[SaveDirectory.downloads], 'downloads');
      expect(NativeSaver.appleKeys[SaveDirectory.dim], 'dcim');
      expect(NativeSaver.appleKeys[SaveDirectory.audiobooks], 'audiobooks');
    });
  });

  group('macosKeys', () {
    test('mapped entries are non-empty', () {
      for (final entry in NativeSaver.macosKeys.entries) {
        expect(entry.value, isNotEmpty,
            reason: 'macosKeys[${entry.key}] is empty');
      }
    });

    test('supports only real system folders; the rest fall back', () {
      expect(NativeSaver.macosKeys.containsKey(SaveDirectory.downloads), true);
      expect(NativeSaver.macosKeys.containsKey(SaveDirectory.pictures), true);
      expect(NativeSaver.macosKeys.containsKey(SaveDirectory.movies), true);
      expect(NativeSaver.macosKeys.containsKey(SaveDirectory.documents), true);
      expect(NativeSaver.macosKeys.containsKey(SaveDirectory.music), true);
      expect(NativeSaver.macosKeys[SaveDirectory.dim], 'pictures');
      // Everything else is handled by keyFor's ?? 'downloads' default.
      expect(
        NativeSaver.macosKeys.containsKey(SaveDirectory.podcasts),
        false,
      );
      expect(
        NativeSaver.macosKeys.containsKey(SaveDirectory.audiobooks),
        false,
      );
    });
  });

  group('linuxKeys', () {
    test('covers every SaveDirectory value with a non-empty key', () {
      for (final directory in SaveDirectory.values) {
        final key = NativeSaver.linuxKeys[directory];
        expect(key, isNotNull, reason: 'linuxKeys is missing $directory');
        expect(key, isNotEmpty);
      }
    });

    test('uses the legacy XDG fallbacks', () {
      expect(NativeSaver.linuxKeys[SaveDirectory.dim], 'downloads');
      expect(NativeSaver.linuxKeys[SaveDirectory.podcasts], 'music');
      expect(NativeSaver.linuxKeys[SaveDirectory.alarms], 'downloads');
      expect(NativeSaver.linuxKeys[SaveDirectory.screenshots], 'pictures');
    });
  });

  group('keyFor', () {
    test('never returns an empty key for any directory', () {
      for (final directory in SaveDirectory.values) {
        expect(NativeSaver.keyFor(directory), isNotEmpty);
      }
    });

    test('falls back per the current host platform', () {
      if (Platform.isWindows) {
        // Windows supports only Downloads; every other value falls back
        // (with the legacy debug warning).
        expect(NativeSaver.keyFor(SaveDirectory.downloads), 'downloads');
        expect(NativeSaver.keyFor(SaveDirectory.pictures), 'downloads');
        expect(NativeSaver.keyFor(SaveDirectory.music), 'downloads');
      } else if (Platform.isAndroid) {
        expect(NativeSaver.keyFor(SaveDirectory.podcasts), 'MUSIC');
        expect(NativeSaver.keyFor(SaveDirectory.screenshots), 'PICTURES');
      } else if (Platform.isLinux) {
        expect(NativeSaver.keyFor(SaveDirectory.dim), 'downloads');
      } else {
        expect(NativeSaver.keyFor(SaveDirectory.downloads), isNotEmpty);
      }
    });
  });
}
