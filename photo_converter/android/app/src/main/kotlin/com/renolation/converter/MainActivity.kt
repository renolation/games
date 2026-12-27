package com.renolation.converter

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var photos: PhotoChannel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photo_converter/photos")
        photos = PhotoChannel(this, channel)
        channel.setMethodCallHandler(photos)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        photos.close()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("FlutterActivity is not a ComponentActivity, so activity result contracts are unavailable.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!photos.onActivityResult(requestCode, resultCode, data)) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (!photos.onPermissions(requestCode)) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }
}
