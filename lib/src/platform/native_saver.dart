import '../enums/save_directory.dart';
import '../utils/platform_info.dart';

/// Per-platform directory-key vocabulary (pure data — no I/O, no channel).
///
/// The host API is called by `PigeonFlutterSaver`; this class never touches
/// a channel. The maps carry the exact vocabularies the legacy per-platform
/// channel classes used (Android uppercase `Environment` keys, everyone
/// else lowercase keys), including their documented fallbacks.
abstract final class NativeSaver {
  NativeSaver._();

  /// Android `Environment.DIRECTORY_*` keys, from the legacy
  /// `android_channel.dart` (podcasts/audiobooks → MUSIC and
  /// screenshots → PICTURES are fallbacks documented in the README).
  static const Map<SaveDirectory, String> androidKeys =
      <SaveDirectory, String>{
        SaveDirectory.downloads: 'DOWNLOADS',
        SaveDirectory.pictures: 'PICTURES',
        SaveDirectory.movies: 'MOVIES',
        SaveDirectory.dim: 'DCIM',
        SaveDirectory.documents: 'DOCUMENTS',
        SaveDirectory.music: 'MUSIC',
        SaveDirectory.ringtones: 'RINGTONES',
        SaveDirectory.alarms: 'ALARMS',
        SaveDirectory.notifications: 'NOTIFICATIONS',
        SaveDirectory.podcasts: 'MUSIC',
        SaveDirectory.audiobooks: 'MUSIC',
        SaveDirectory.screenshots: 'PICTURES',
      };

  /// iOS sandbox sub-folder keys, copied verbatim from the legacy
  /// `ios_channel.dart` (all 12 lowercase keys).
  static const Map<SaveDirectory, String> appleKeys =
      <SaveDirectory, String>{
        SaveDirectory.downloads: 'downloads',
        SaveDirectory.pictures: 'pictures',
        SaveDirectory.movies: 'movies',
        SaveDirectory.dim: 'dcim',
        SaveDirectory.documents: 'documents',
        SaveDirectory.music: 'music',
        SaveDirectory.podcasts: 'podcasts',
        SaveDirectory.ringtones: 'ringtones',
        SaveDirectory.alarms: 'alarms',
        SaveDirectory.notifications: 'notifications',
        SaveDirectory.screenshots: 'screenshots',
        SaveDirectory.audiobooks: 'audiobooks',
      };

  /// macOS `SearchPathDirectory` keys — only real system folders; every
  /// other value falls back to `downloads` (see [keyFor]).
  static const Map<SaveDirectory, String> macosKeys =
      <SaveDirectory, String>{
        SaveDirectory.downloads: 'downloads',
        SaveDirectory.pictures: 'pictures',
        SaveDirectory.movies: 'movies',
        SaveDirectory.dim: 'pictures',
        SaveDirectory.documents: 'documents',
        SaveDirectory.music: 'music',
      };

  /// XDG user-dir keys for Linux, from the legacy `linux_saver.dart`
  /// (dim/alarms/notifications → downloads, podcasts/ringtones/
  /// audiobooks → music, screenshots → pictures).
  static const Map<SaveDirectory, String> linuxKeys =
      <SaveDirectory, String>{
        SaveDirectory.downloads: 'downloads',
        SaveDirectory.pictures: 'pictures',
        SaveDirectory.movies: 'movies',
        SaveDirectory.dim: 'downloads',
        SaveDirectory.documents: 'documents',
        SaveDirectory.music: 'music',
        SaveDirectory.podcasts: 'music',
        SaveDirectory.ringtones: 'music',
        SaveDirectory.audiobooks: 'music',
        SaveDirectory.alarms: 'downloads',
        SaveDirectory.notifications: 'downloads',
        SaveDirectory.screenshots: 'pictures',
      };

  /// Resolves the native directory key for [directory] on the current
  /// (native) platform.
  ///
  /// Windows only supports Downloads natively; any other value triggers the
  /// legacy debug warning and falls back to `downloads`. Every platform
  /// carries the legacy `??` default for unmapped values.
  static String keyFor(SaveDirectory directory) {
    if (PlatformInfo.isWindows && directory != SaveDirectory.downloads) {
      assert(() {
        // ignore: avoid_print
        print(
          '[flutter_saver] Windows: SaveDirectory.$directory is not natively '
          'supported — falling back to Downloads.',
        );
        return true;
      }());
      return 'downloads';
    }
    if (PlatformInfo.isAndroid) return androidKeys[directory] ?? 'DOWNLOADS';
    if (PlatformInfo.isIOS) return appleKeys[directory] ?? 'downloads';
    if (PlatformInfo.isMacOS) return macosKeys[directory] ?? 'downloads';
    if (PlatformInfo.isLinux) return linuxKeys[directory] ?? 'downloads';
    return 'downloads';
  }
}
