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
}
