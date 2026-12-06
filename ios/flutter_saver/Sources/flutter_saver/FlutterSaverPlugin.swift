import Flutter
import UIKit

public class FlutterSaverPlugin: NSObject, FlutterPlugin, FlutterSaverPluginApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = FlutterSaverPlugin()
    FlutterSaverPluginApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  public func getPlatformVersion() throws -> String {
    return "iOS " + UIDevice.current.systemVersion
  }

  public func saveFile(bytes: FlutterStandardTypedData,
                       fileName: String,
                       directory: String,
                       completion: @escaping (Result<String, Error>) -> Void) {
    do {
      let dir = try FlutterSaverPlugin.resolveDirectory(directory)
      let fileURL = FlutterSaverPlugin.uniqueURL(in: dir, fileName: fileName)
      try bytes.data.write(to: fileURL, options: .atomic)
      completion(.success(fileURL.path))
    } catch {
      completion(.failure(error))
    }
  }

  // MARK: - Helpers

  /// Folder names inside the app sandbox Documents directory. Mirrors the
  /// keys sent by NativeSaver.appleKeys on the Dart side.
  private static let directoryNames: [String: String] = [
    "downloads": "Downloads",
    "pictures": "Pictures",
    "movies": "Movies",
    "dcim": "DCIM",
    "documents": "Documents",
    "music": "Music",
    "podcasts": "Podcasts",
    "ringtones": "Ringtones",
    "alarms": "Alarms",
    "notifications": "Notifications",
    "screenshots": "Screenshots",
    "audiobooks": "Audiobooks",
  ]

  private static func resolveDirectory(_ key: String) throws -> URL {
    let base = FileManager.default.urls(for: .documentDirectory,
                                       in: .userDomainMask)[0]
    let name = directoryNames[key.lowercased()] ?? "Downloads"
    let dir = base.appendingPathComponent(name, isDirectory: true)
    try FileManager.default.createDirectory(at: dir,
                                            withIntermediateDirectories: true)
    return dir
  }

  /// Returns a URL that does not exist yet, appending _1, _2, …
  /// (before the extension) when the name is already taken.
  private static func uniqueURL(in dir: URL, fileName: String) -> URL {
    // Never trust the caller: keep only the last path component.
    let baseName = (fileName as NSString).lastPathComponent
    let name = baseName.isEmpty ? "file" : baseName

    var candidate = dir.appendingPathComponent(name)
    if !FileManager.default.fileExists(atPath: candidate.path) {
      return candidate
    }

    let ext = candidate.pathExtension
    let stem = candidate.deletingPathExtension().lastPathComponent
    var counter = 1
    repeat {
      let numbered = ext.isEmpty
        ? "\(stem)_(\(counter))"
        : "\(stem)_(\(counter)).\(ext)"
      candidate = dir.appendingPathComponent(numbered)
      counter += 1
    } while FileManager.default.fileExists(atPath: candidate.path)
    return candidate
  }
}
