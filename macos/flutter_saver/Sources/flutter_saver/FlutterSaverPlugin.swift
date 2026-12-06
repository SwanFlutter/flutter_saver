import Cocoa
import FlutterMacOS

public class FlutterSaverPlugin: NSObject, FlutterPlugin, FlutterSaverPluginApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = FlutterSaverPlugin()
    FlutterSaverPluginApiSetup.setUp(binaryMessenger: registrar.messenger, api: instance)
  }

  public func getPlatformVersion() throws -> String {
    return "macOS " + ProcessInfo.processInfo.operatingSystemVersionString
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

  /// Maps a SaveDirectory key to a real macOS system folder. Keys without a
  /// native macOS equivalent fall back to Downloads (see NativeSaver.macosKeys
  /// on the Dart side).
  private static func resolveDirectory(_ key: String) throws -> URL {
    let search: FileManager.SearchPathDirectory
    switch key.lowercased() {
    case "pictures", "dcim":
      search = .picturesDirectory
    case "movies":
      search = .moviesDirectory
    case "documents":
      search = .documentDirectory
    case "music":
      search = .musicDirectory
    default:
      search = .downloadsDirectory
    }

    let base = FileManager.default.urls(for: search, in: .userDomainMask).first
      ?? FileManager.default.urls(for: .downloadsDirectory,
                                  in: .userDomainMask)[0]
    try FileManager.default.createDirectory(at: base,
                                            withIntermediateDirectories: true)
    return base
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
