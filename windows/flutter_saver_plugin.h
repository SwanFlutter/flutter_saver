#ifndef FLUTTER_PLUGIN_FLUTTER_SAVER_PLUGIN_H_
#define FLUTTER_PLUGIN_FLUTTER_SAVER_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

#include "messages.g.h"

namespace flutter_saver {

class FlutterSaverPlugin : public flutter::Plugin, public FlutterSaverPluginApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  FlutterSaverPlugin();

  virtual ~FlutterSaverPlugin();

  // Disallow copy and assign.
  FlutterSaverPlugin(const FlutterSaverPlugin&) = delete;
  FlutterSaverPlugin& operator=(const FlutterSaverPlugin&) = delete;

  ErrorOr<std::string> GetPlatformVersion() override;
};

}  // namespace flutter_saver

#endif  // FLUTTER_PLUGIN_FLUTTER_SAVER_PLUGIN_H_
