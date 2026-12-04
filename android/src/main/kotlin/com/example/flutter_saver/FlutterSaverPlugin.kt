package com.example.flutter_saver

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** FlutterSaverPlugin */
class FlutterSaverPlugin :
    FlutterPlugin,
    FlutterSaverPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        FlutterSaverPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        FlutterSaverPluginApi.setUp(binding.binaryMessenger, null)
    }
}
