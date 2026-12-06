#include <flutter_linux/flutter_linux.h>
#include <gmock/gmock.h>
#include <gtest/gtest.h>

#include <cstring>

#include "include/flutter_saver/flutter_saver_plugin.h"
#include "flutter_saver_plugin_private.h"

// This demonstrates a simple unit test of the C portion of this plugin's
// implementation.
//
// Once you have built the plugin's example app, you can run these tests
// from the command line. For instance, for an x64 debug build, run
// $ build/linux/x64/debug/plugins/flutter_saver/flutter_saver_test

namespace flutter_saver {
namespace test {

TEST(FlutterSaverPlugin, GetPlatformVersion) {
  g_autofree gchar* result = flutter_saver_plugin_get_platform_version();
  ASSERT_NE(result, nullptr);
  // The full string varies, so just validate that it has the right format.
  EXPECT_THAT(result, testing::StartsWith("Linux "));
}

TEST(FlutterSaverPlugin, ResolveDirectoryReturnsAbsolutePath) {
  const gchar* keys[] = {"downloads", "pictures", "movies", "documents",
                         "music",     "dcim",     "unknown"};
  for (const gchar* key : keys) {
    g_autofree gchar* path = flutter_saver_plugin_resolve_directory(key);
    ASSERT_NE(path, nullptr) << "key: " << key;
    EXPECT_GT(strlen(path), 0u) << "key: " << key;
    // XDG paths are absolute.
    EXPECT_EQ(path[0], '/') << "key: " << key;
  }
}

TEST(FlutterSaverPlugin, ResolveDirectoryHandlesNull) {
  g_autofree gchar* path = flutter_saver_plugin_resolve_directory(nullptr);
  ASSERT_NE(path, nullptr);
  EXPECT_GT(strlen(path), 0u);
}

}  // namespace test
}  // namespace flutter_saver
