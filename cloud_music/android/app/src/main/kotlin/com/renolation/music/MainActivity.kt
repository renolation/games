package com.renolation.music

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // audio_service giữ engine sống lâu hơn màn hình, nên hàm này có thể
        // chạy lại trên cùng một engine.
        if (!flutterEngine.plugins.has(LocalMusicPlugin::class.java)) {
            flutterEngine.plugins.add(LocalMusicPlugin())
        }
        if (!flutterEngine.plugins.has(SoundPlugin::class.java)) {
            flutterEngine.plugins.add(SoundPlugin())
        }
    }
}
