import 'dart:convert';
import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_saver/flutter_saver_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;

import 'enums/save_directory.dart';
import 'models/save_result.dart';
import 'platform/web_saver_stub.dart'
    if (dart.library.js_interop) 'platform/web_saver.dart';
import 'utils/file_naming.dart';
import 'utils/mime_type_map.dart';

/// The main entry point for `flutter_saver`.
///
/// All methods are static and platform-agnostic; platform detection happens
/// transparently inside this class.
///
/// This is a port of the legacy 2.4.0 façade with exactly four deliberate
/// deviations (each marked with `// DEVIATION n` below):
/// 1. `_dispatch` routes through [FlutterSaverPlatform.instance] instead of
///    the five per-platform legacy channel classes (web included — on web
///    the registered instance is `FlutterSaverWeb`).
/// 2. The native HTTP download uses an injectable `httpClient` for testing.
/// 3. The imports point at the merged platform interface instead of the six
///    channel files.
/// 4. `@visibleForTesting` wrappers expose the private name helpers.
/// 5. `saveXFile` targets the cross_file 0.4.x API: `name()` is awaited, and
///    since `XFile` no longer carries `mimeType`, the extension fallback for
///    extension-less blobs sniffs the file's leading bytes via `package:mime`.
/// Everything else ports verbatim from before/lib/src/flutter_saver_base.dart.
class FlutterSaver {
  FlutterSaver._();

  /// **Web only:** CORS proxies tried (in order) when `downloadFile` hits a
  /// host that does not send `Access-Control-Allow-Origin` — in that case no
  /// JavaScript (this plugin or any other) can read the file bytes, so the
  /// URL is re-fetched through a proxy that re-serves it with CORS headers
  /// and downloaded as a Blob.
  ///
  /// - `{url}` is replaced with the URL-encoded target link.
  /// - `{rawUrl}` is replaced with the plain, unencoded link.
  ///
  /// Point it at your own proxy for production apps (privacy: public proxies
  /// see the fetched URLs), or set it to an empty list to disable proxy
  /// fallback entirely — non-CORS hosts then open in a new tab instead.
  static List<String> webCorsProxies = [
    'https://cors.eu.org/{rawUrl}',
    'https://api.codetabs.com/v1/proxy?quest={url}',
    'https://api.allorigins.win/raw?url={url}',
  ];

  // DEVIATION 2: injectable HTTP client (legacy used `http.get` directly).
  /// HTTP client used by [downloadFile]'s native path. Injectable for
  /// tests; production code never needs to touch it.
  @visibleForTesting
  static http.Client httpClient = http.Client();

  // ─────────────────────────────────────────────────────────────────────────
  // Public API
  // ─────────────────────────────────────────────────────────────────────────

  /// Saves a local file (provided as [bytes]) to device storage.
  ///
  /// - [bytes]      : Raw file content.
  /// - [fileName]   : Optional. If omitted a random name is generated.
  ///                  Should include the extension (e.g. `photo.jpg`).
  ///                  Path separators and characters that are illegal on any
  ///                  supported platform are sanitized automatically.
  /// - [directory]  : Target directory (default: [SaveDirectory.downloads]).
  ///
  /// Returns a [SaveResult] with [SaveResult.success] = `true` and
  /// [SaveResult.filePath] set on success; or [SaveResult.error] on failure.
  /// On Web, [SaveResult.filePath] is always `null` (browser handles saving).
  ///
  /// **Example:**
  ///
  /// ```dart
  /// final bytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
  /// final result = await FlutterSaver.saveFile(
  ///   bytes: bytes,
  ///   fileName: 'my_photo.jpg',
  ///   directory: SaveDirectory.pictures,
  /// );
  /// if (result.success) {
  ///   print('Saved to: ${result.filePath}');
  /// } else {
  ///   print('Error: ${result.error}');
  /// }
  /// ```
  static Future<SaveResult> saveFile({
    required Uint8List bytes,
    String? fileName,
    SaveDirectory directory = SaveDirectory.downloads,
  }) async {
    final name = _resolveName(fileName, null);
    return _dispatch(bytes: bytes, fileName: name, directory: directory);
  }

  /// Saves a file provided as an [XFile] to device storage — the natural
  /// companion to `image_picker`: feed the photo taken with the device
  /// camera (or picked from the gallery) straight into flutter_saver.
  ///
  /// Works on **every** platform: the bytes are read via
  /// `file.readAsBytes()` and handed to [saveFile].
  ///
  /// - [file]     : The picked/captured file (e.g. from `ImagePicker`).
  /// - [fileName] : Optional. Inferred from the XFile name/URI basename, or
  ///                from the file's leading bytes when those carry no
  ///                extension (cross_file 0.4.x has no MIME metadata).
  /// - [directory]: Target directory (default: [SaveDirectory.downloads]).
  ///
  /// Returns a [SaveResult] with the outcome of the operation.
  ///
  /// **Example:**
  ///
  /// ```dart
  /// final XFile? photo = await ImagePicker().pickImage(
  ///   source: ImageSource.camera,
  /// );
  /// if (photo != null) {
  ///   final result = await FlutterSaver.saveXFile(
  ///     photo,
  ///     directory: SaveDirectory.pictures,
  ///   );
  ///   print(result.success ? 'Saved: ${result.filePath}' : result.error);
  /// }
  /// ```
  static Future<SaveResult> saveXFile(
    XFile file, {
    String? fileName,
    SaveDirectory directory = SaveDirectory.downloads,
  }) async {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return SaveResult.fail('saveXFile: the file is empty.');
      }
      final name = await _resolveXFileName(file, fileName, bytes);
      return await _dispatch(
        bytes: bytes,
        fileName: name,
        directory: directory,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[flutter_saver] saveXFile error: $e');
      return SaveResult.fail(e.toString());
    }
  }

  /// Saves [text] as a text file to device storage.
  ///
  /// Convenience wrapper around [saveFile] that encodes the string.
  ///
  /// - [text]      : The content to write.
  /// - [fileName]  : Optional. Defaults to a random name with a `.txt`
  ///                 extension.
  /// - [directory] : Target directory (default: [SaveDirectory.downloads]).
  /// - [encoding]  : Character encoding (default: UTF-8).
  ///
  /// **Example:**
  ///
  /// ```dart
  /// await FlutterSaver.saveText(
  ///   'Hello, world!',
  ///   fileName: 'notes.txt',
  ///   directory: SaveDirectory.documents,
  /// );
  /// ```
  static Future<SaveResult> saveText(
    String text, {
    String? fileName,
    SaveDirectory directory = SaveDirectory.downloads,
    Encoding encoding = utf8,
  }) {
    return saveFile(
      bytes: Uint8List.fromList(encoding.encode(text)),
      fileName: _resolveName(fileName, '.txt'),
      directory: directory,
    );
  }

  /// Saves a bundled Flutter asset to device storage.
  ///
  /// - [assetKey]  : Asset key as declared in `pubspec.yaml`
  ///                 (e.g. `assets/logo.png`).
  /// - [fileName]  : Optional. Defaults to the asset's base name.
  /// - [directory] : Target directory (default: [SaveDirectory.downloads]).
  /// - [bundle]    : Optional asset bundle override (default: `rootBundle`);
  ///                 mainly useful in tests.
  ///
  /// **Example:**
  ///
  /// ```dart
  /// await FlutterSaver.saveAsset(
  ///   'assets/logo.png',
  ///   directory: SaveDirectory.pictures,
  /// );
  /// ```
  static Future<SaveResult> saveAsset(
    String assetKey, {
    String? fileName,
    SaveDirectory directory = SaveDirectory.downloads,
    AssetBundle? bundle,
  }) async {
    try {
      final data = await (bundle ?? rootBundle).load(assetKey);
      if (data.lengthInBytes == 0) {
        return SaveResult.fail('saveAsset: the asset is empty.');
      }
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      return await _dispatch(
        bytes: bytes,
        fileName: _resolveName(fileName ?? p.basename(assetKey), null),
        directory: directory,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[flutter_saver] saveAsset error: $e');
      return SaveResult.fail(e.toString());
    }
  }

  /// Returns the host platform's version string (e.g. `Android 14`,
  /// `iOS 17.2`, `Windows 10+`, or the browser user agent on Web).
  ///
  /// Returns `null` when the platform implementation does not provide one.
  ///
  /// **Example:**
  ///
  /// ```dart
  /// final String? version = await FlutterSaver.getPlatformVersion();
  /// print(version); // e.g. "Android 14", "iOS 17.2", "Windows 10+"
  /// ```
  static Future<String?> getPlatformVersion() =>
      FlutterSaverPlatform.instance.getPlatformVersion();

  /// Downloads a file from [link] and saves it to device storage.
  ///
  /// - [link]     : The URL of the remote file.
  /// - [fileName] : Optional. Inferred from URL path or `Content-Type` if
  ///                omitted.
  /// - [directory]: Target directory (default: [SaveDirectory.downloads]).
  /// - [onProgress]: Optional callback receiving the number of bytes
  ///                downloaded so far and the total expected size
  ///                (`-1` when the server does not send a
  ///                `Content-Length`). On Web it is called once after the
  ///                download completes.
  ///
  /// Returns a [SaveResult] with the outcome of the operation.
  ///
  /// **Web note:** The file is fetched and handed to the browser as a Blob,
  /// which downloads **every** format (image, video, audio, pdf, zip, …)
  /// with the suggested [fileName]. If the remote host does not allow CORS
  /// (`Access-Control-Allow-Origin`), the URL is re-fetched through the
  /// proxies in `FlutterSaver.webCorsProxies` so a real download still
  /// happens; only when every proxy fails does the link open in a new tab
  /// (where the user can save it manually with Ctrl+S / ⌘S).
  ///
  /// **Example:**
  ///
  /// ```dart
  /// final result = await FlutterSaver.downloadFile(
  ///   link: 'https://example.com/document.pdf',
  ///   fileName: 'document.pdf',
  ///   directory: SaveDirectory.documents,
  ///   onProgress: (received, total) {
  ///     print('$received / $total bytes');
  ///   },
  /// );
  /// if (result.success) {
  ///   print('Downloaded to: ${result.filePath}');
  /// }
  /// ```
  static Future<SaveResult> downloadFile({
    required String link,
    String? fileName,
    SaveDirectory directory = SaveDirectory.downloads,
    void Function(int received, int total)? onProgress,
  }) async {
    if (kIsWeb) {
      final resolvedName = _resolveName(
        fileName ?? _buildNameFromUrl(link, ''),
        null,
      );
      return WebSaver.downloadFile(
        link: link,
        fileName: resolvedName,
        directory: directory,
        corsProxies: webCorsProxies,
        onProgress: onProgress,
      );
    }

    // Native platforms: streamed HTTP fetch then save to disk. Streaming
    // keeps memory flat for big files and lets [onProgress] report as bytes
    // arrive.
    try {
      // DEVIATION 2: goes through the injectable client, not http.get.
      final request = http.Request('GET', Uri.parse(link));
      final response = await httpClient.send(request);

      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        return SaveResult.fail(
          'HTTP ${response.statusCode}: failed to download $link',
        );
      }

      final total = response.contentLength ?? -1;
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        builder.add(chunk);
        onProgress?.call(builder.length, total);
      }

      final contentType =
          response.headers['content-type']?.split(';').first.trim() ?? '';

      final resolvedName = _resolveName(
        fileName ?? _buildNameFromUrl(link, contentType),
        null,
      );

      return await _dispatch(
        bytes: builder.takeBytes(),
        fileName: resolvedName,
        directory: directory,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[flutter_saver] downloadFile error: $e');
      return SaveResult.fail(e.toString());
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Internal helpers
  // ─────────────────────────────────────────────────────────────────────────

  /// Dispatches the save operation to the correct platform implementation.
  ///
  /// DEVIATION 1: the legacy five per-platform channel branches (and the
  /// kIsWeb WebSaver branch) collapsed into a single call through
  /// [FlutterSaverPlatform.instance] — `PigeonFlutterSaver` (Pigeon host
  /// API) on native, `FlutterSaverWeb` (registered via `registerWith`) on
  /// web. The old null-checks existed because `invokeMethod<String>` can
  /// return null; the Pigeon API returns a non-null String or throws.
  static Future<SaveResult> _dispatch({
    required Uint8List bytes,
    required String fileName,
    required SaveDirectory directory,
  }) async {
    try {
      return await FlutterSaverPlatform.instance.saveFile(
        bytes: bytes,
        fileName: fileName,
        directory: directory,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[flutter_saver] _dispatch error: $e');
      return SaveResult.fail(e.toString());
    }
  }

  /// Returns a sanitized file name, generating a random one when [name] is
  /// null/empty or nothing usable is left after [sanitizeFileName].
  static String _resolveName(String? name, String? fallbackExt) {
    final sanitized = name == null ? '' : sanitizeFileName(name);
    if (sanitized.isNotEmpty) return sanitized;
    final base = generateRandomFileName();
    return fallbackExt != null ? '$base$fallbackExt' : base;
  }

  /// Builds a file name for an [XFile]: prefers [requested], then the XFile's
  /// own name/URI basename, and finally falls back to a random name with a
  /// MIME-derived extension sniffed from the file bytes (camera photos are
  /// often unnamed blobs).
  ///
  /// cross_file 0.4.x carries no MIME metadata, so the sniff uses the first
  /// bytes of the file.
  static Future<String> _resolveXFileName(
    XFile file,
    String? requested,
    Uint8List bytes,
  ) async {
    if (requested != null && requested.isNotEmpty) {
      return _resolveName(requested, null);
    }

    // `name()` returns the basename (real upload name) on path-backed
    // implementations. Accept it when it carries an extension.
    final xName = await file.name();
    for (final candidate in [xName ?? '', _uriBaseName(file.uri)]) {
      final sanitized = sanitizeFileName(candidate);
      if (sanitized.isNotEmpty && p.extension(sanitized).isNotEmpty) {
        return sanitized;
      }
    }

    // No usable name — sniff the leading bytes so extension-less blobs still
    // get a sensible extension.
    final header = bytes.length > 16
        ? Uint8List.sublistView(bytes, 0, 16)
        : bytes;
    final mime = lookupMimeType('', headerBytes: header);
    final ext = mime == null ? '' : extensionForMimeType(mime);
    return ext.isNotEmpty
        ? '${generateRandomFileName()}$ext'
        : generateRandomFileName();
  }

  /// Returns the last path segment of an [XFile.uri] string, percent-decoded.
  static String _uriBaseName(String uri) {
    final parsed = Uri.tryParse(uri);
    final segments = parsed?.pathSegments ?? const <String>[];
    return segments.isNotEmpty ? segments.last : '';
  }

  /// Builds a file name from the URL path, appending a MIME-derived extension
  /// if the URL itself carries no extension.
  ///
  /// The URL segment is percent-decoded by [Uri.pathSegments], so it may
  /// contain path separators (`.../a%2Fb`) or other unsafe characters; the
  /// name is sanitized before use.
  static String _buildNameFromUrl(String link, String contentType) {
    final uri = Uri.tryParse(link);
    final segments = uri?.pathSegments ?? [];
    final lastName = segments.isNotEmpty ? segments.last : '';
    final sanitized = sanitizeFileName(lastName);
    if (sanitized.isNotEmpty && p.extension(sanitized).isNotEmpty) {
      return sanitized;
    }
    final base = sanitized.isNotEmpty ? sanitized : generateRandomFileName();
    final ext = extensionForMimeType(contentType);
    return ext.isNotEmpty ? '$base$ext' : base;
  }

  // DEVIATION 4: test seams for the private name helpers above.
  /// @visibleForTesting wrapper for [_resolveName].
  @visibleForTesting
  static String resolveNameForTest(String? name, String? fallbackExt) =>
      _resolveName(name, fallbackExt);

  /// @visibleForTesting wrapper for [_resolveXFileName].
  @visibleForTesting
  static Future<String> resolveXFileNameForTest(
    XFile file,
    String? requested,
  ) async => _resolveXFileName(file, requested, await file.readAsBytes());

  /// @visibleForTesting wrapper for [_buildNameFromUrl].
  @visibleForTesting
  static String buildNameFromUrlForTest(String link, String contentType) =>
      _buildNameFromUrl(link, contentType);
}
