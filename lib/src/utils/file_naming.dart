import 'dart:math';

/// Longest file name (in characters) kept by [sanitizeFileName].
///
/// Most file systems cap a single path component at 255 bytes; staying well
/// below that leaves room for the extension and for multi-byte characters.
const int maxFileNameLength = 200;

/// Windows device names that cannot be used as a file stem.
const Set<String> _reservedWindowsNames = {
  'CON',
  'PRN',
  'AUX',
  'NUL',
  'COM1',
  'COM2',
  'COM3',
  'COM4',
  'COM5',
  'COM6',
  'COM7',
  'COM8',
  'COM9',
  'LPT1',
  'LPT2',
  'LPT3',
  'LPT4',
  'LPT5',
  'LPT6',
  'LPT7',
  'LPT8',
  'LPT9',
};

/// Generates a random alphanumeric string of [length] characters.
String _randomString(int length) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final rng = Random.secure();
  return List.generate(length, (_) => chars[rng.nextInt(chars.length)]).join();
}

/// Returns a random file name (without extension).
String generateRandomFileName() => 'file_${_randomString(10)}';

/// Makes [name] safe to use as a single file name on every platform.
///
/// - Path separators are treated as path separators: only the last segment
///   is kept (`../a/b.txt` → `b.txt`), so a caller-supplied name can never
///   escape the target directory.
/// - Characters that are illegal on Windows/macOS/Linux
///   (`< > : " | ? *` and control characters) become `_`.
/// - `.` / `..`, empty names and names that Windows would strip
///   (trailing dots/spaces) return an empty string, so callers fall back to
///   a generated name.
/// - Reserved Windows device names (`CON`, `NUL`, `COM1`, …) are prefixed
///   with `_`.
/// - Overly long names are truncated, keeping the extension.
///
/// Returns an empty string when nothing usable is left.
String sanitizeFileName(String name) {
  var result = name.trim();

  // Normalize separators and keep only the last path segment.
  result = result.replaceAll('\\', '/');
  final lastSlash = result.lastIndexOf('/');
  if (lastSlash >= 0) result = result.substring(lastSlash + 1);

  // Control characters and characters illegal on at least one platform.
  result = result.replaceAll(RegExp(r'[\x00-\x1f\x7f<>:"|?*]'), '_');

  // "." / ".." / "" are not usable file names.
  if (result.isEmpty || RegExp(r'^\.+$').hasMatch(result)) return '';

  // Windows silently strips trailing dots and spaces.
  result = result.replaceAll(RegExp(r'[. ]+$'), '');
  if (result.isEmpty) return '';

  // Reserved device names (CON, NUL, COM1, …) on Windows.
  final stem = result.split('.').first.toUpperCase();
  if (_reservedWindowsNames.contains(stem)) result = '_$result';

  // Truncate long names but keep the extension.
  if (result.length > maxFileNameLength) {
    final dot = result.lastIndexOf('.');
    final ext = (dot > 0 && result.length - dot <= 10)
        ? result.substring(dot)
        : '';
    final keep = maxFileNameLength - ext.length;
    result = result.substring(0, keep) + ext;
  }

  return result;
}
