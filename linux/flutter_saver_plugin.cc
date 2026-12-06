#include "include/flutter_saver/flutter_saver_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <glib/gstdio.h>
#include <gtk/gtk.h>
#include <string.h>
#include <sys/utsname.h>

#include <cstring>

#include "messages.g.h"
#include "flutter_saver_plugin_private.h"

#define FLUTTER_SAVER_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), flutter_saver_plugin_get_type(), \
                              FlutterSaverPlugin))

struct _FlutterSaverPlugin {
  GObject parent_instance;
};

G_DEFINE_TYPE(FlutterSaverPlugin, flutter_saver_plugin, g_object_get_type())

gchar* flutter_saver_plugin_get_platform_version() {
  struct utsname uname_data = {};
  uname(&uname_data);
  return g_strdup_printf("Linux %s", uname_data.version);
}

// Maps a SaveDirectory key (see NativeSaver.linuxKeys in Dart) to the XDG
// user directory. Mirrors the documented legacy fallbacks.
static GUserDirectory user_directory_for_key(const gchar* directory) {
  g_autofree gchar* key =
      g_ascii_strdown(directory != nullptr ? directory : "", -1);

  if (g_strcmp0(key, "pictures") == 0 || g_strcmp0(key, "screenshots") == 0) {
    return G_USER_DIRECTORY_PICTURES;
  }
  if (g_strcmp0(key, "movies") == 0) {
    return G_USER_DIRECTORY_VIDEOS;
  }
  if (g_strcmp0(key, "documents") == 0) {
    return G_USER_DIRECTORY_DOCUMENTS;
  }
  if (g_strcmp0(key, "music") == 0 || g_strcmp0(key, "podcasts") == 0 ||
      g_strcmp0(key, "ringtones") == 0 || g_strcmp0(key, "audiobooks") == 0) {
    return G_USER_DIRECTORY_MUSIC;
  }
  return G_USER_DIRECTORY_DOWNLOAD;
}

gchar* flutter_saver_plugin_resolve_directory(const gchar* directory) {
  const gchar* path = g_get_user_special_dir(user_directory_for_key(directory));
  if (path != nullptr) {
    return g_strdup(path);
  }
  // XDG user dirs are not configured: use ~/Downloads.
  return g_build_filename(g_get_home_dir(), "Downloads", nullptr);
}

// Returns a path that does not exist yet, appending _1, _2, … (before the
// extension) when [file_name] is already taken.
static gchar* resolve_unique_path(const gchar* dir, const gchar* file_name) {
  gchar* candidate = g_build_filename(dir, file_name, nullptr);
  if (!g_file_test(candidate, G_FILE_TEST_EXISTS)) {
    return candidate;
  }

  const gchar* dot = strrchr(file_name, '.');
  g_autofree gchar* stem = dot != nullptr
                              ? g_strndup(file_name, dot - file_name)
                              : g_strdup(file_name);
  const gchar* ext = dot != nullptr ? dot : "";

  for (guint counter = 1;; counter++) {
    g_free(candidate);
    g_autofree gchar* numbered =
        g_strdup_printf("%s_(%u)%s", stem, counter, ext);
    candidate = g_build_filename(dir, numbered, nullptr);
    if (!g_file_test(candidate, G_FILE_TEST_EXISTS)) {
      break;
    }
  }
  return candidate;
}

static void handle_save_file(
    const uint8_t* bytes, size_t bytes_length, const gchar* file_name,
    const gchar* directory,
    FlutterSaverFlutterSaverPluginApiResponseHandle* response_handle,
    gpointer user_data) {
  if (file_name == nullptr || *file_name == '\0' ||
      strchr(file_name, '/') != nullptr || strchr(file_name, '\\') != nullptr) {
    flutter_saver_flutter_saver_plugin_api_respond_error_save_file(
        response_handle, "INVALID_ARGS",
        "fileName must be non-empty and contain no path separators", nullptr);
    return;
  }

  g_autofree gchar* dir = flutter_saver_plugin_resolve_directory(directory);
  if (g_mkdir_with_parents(dir, 0755) != 0) {
    flutter_saver_flutter_saver_plugin_api_respond_error_save_file(
        response_handle, "DIR_ERROR", "Could not create the target directory",
        nullptr);
    return;
  }

  g_autofree gchar* path = resolve_unique_path(dir, file_name);
  g_autoptr(GError) error = nullptr;
  if (!g_file_set_contents(path, reinterpret_cast<const gchar*>(bytes),
                           static_cast<gssize>(bytes_length), &error)) {
    flutter_saver_flutter_saver_plugin_api_respond_error_save_file(
        response_handle, "SAVE_FAILED",
        error != nullptr ? error->message : "Could not write the file",
        nullptr);
    return;
  }

  flutter_saver_flutter_saver_plugin_api_respond_save_file(response_handle,
                                                           path);
}

static FlutterSaverFlutterSaverPluginApiGetPlatformVersionResponse *handle_get_platform_version(gpointer user_data) {
  // The plugin instance is unused in this simple example, but more complex
  // plugins may have plugin state to access here.
  // FlutterSaverPlugin* self = FLUTTER_SAVER_PLUGIN(user_data);

  g_autofree gchar *version = flutter_saver_plugin_get_platform_version();
  return flutter_saver_flutter_saver_plugin_api_get_platform_version_response_new(version);
}

static void flutter_saver_plugin_dispose(GObject* object) {
  G_OBJECT_CLASS(flutter_saver_plugin_parent_class)->dispose(object);
}

static void flutter_saver_plugin_class_init(FlutterSaverPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = flutter_saver_plugin_dispose;
}

static void flutter_saver_plugin_init(FlutterSaverPlugin* self) {}

void flutter_saver_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  FlutterSaverPlugin* plugin = FLUTTER_SAVER_PLUGIN(
      g_object_new(flutter_saver_plugin_get_type(), nullptr));

  static FlutterSaverFlutterSaverPluginApiVTable api_vtable = {
    .get_platform_version = handle_get_platform_version,
    .save_file = handle_save_file
  };
  flutter_saver_flutter_saver_plugin_api_set_method_handlers(
    fl_plugin_registrar_get_messenger(registrar), nullptr,
    &api_vtable, g_object_ref(plugin), g_object_unref);

  g_object_unref(plugin);
}
