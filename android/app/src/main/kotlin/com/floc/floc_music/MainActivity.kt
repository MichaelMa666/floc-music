package com.floc.floc_music

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Must extend AudioServiceActivity (not bare FlutterActivity), otherwise
// audio_service throws "The Activity class declared in your AndroidManifest
// .xml is wrong or has not provided the correct FlutterEngine" at init.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // System-back at root should push the app into the background (keep
        // playing + allow notification controls) instead of calling finish().
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "floc_music/app")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "moveToBackground" -> {
                        moveTaskToBack(true)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
