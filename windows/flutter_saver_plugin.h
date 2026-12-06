#ifndef FLUTTER_PLUGIN_FLUTTER_SAVER_PLUGIN_H_
#define FLUTTER_PLUGIN_FLUTTER_SAVER_PLUGIN_H_

// Prevent Windows.h min/max macros from conflicting with std::min / std::max
#define NOMINMAX

#include <flutter/plugin_registrar_windows.h>

#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <vector>
#include <windows.h>

#include "messages.g.h"

namespace flutter_saver {

class FlutterSaverPlugin : public flutter::Plugin, public FlutterSaverPluginApi {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  FlutterSaverPlugin();
  virtual ~FlutterSaverPlugin();

  // Disallow copy and assign.
  FlutterSaverPlugin(const FlutterSaverPlugin&) = delete;
  FlutterSaverPlugin& operator=(const FlutterSaverPlugin&) = delete;

  ErrorOr<std::string> GetPlatformVersion() override;

  void SaveFile(
    const std::vector<uint8_t>& bytes,
    const std::string& file_name,
    const std::string& directory,
    std::function<void(ErrorOr<std::string> reply)> result) override;

  // Thread marshalling — used by background threads to post work back to
  // the platform (UI) thread.
  void PostToMainThread(std::function<void()> fn);

  // Accessible from the dispatch window procedure.
  std::mutex pending_mutex_;
  std::vector<std::function<void()>> pending_callbacks_;

 private:
  // Message-only window for platform-thread dispatch from background threads.
  HWND dispatch_hwnd_ = nullptr;

  // Resolves the Windows Downloads folder path.
  std::wstring GetDownloadsPath() const;

  // Returns a unique file path, appending _1, _2, … to avoid overwrites.
  std::wstring ResolveUniqueFilePath(const std::wstring& dir,
                                     const std::wstring& filename) const;
};

}  // namespace flutter_saver

#endif  // FLUTTER_PLUGIN_FLUTTER_SAVER_PLUGIN_H_
