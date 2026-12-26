package com.renolation.music

import android.content.Context
import android.media.AudioManager
import android.media.audiofx.LoudnessEnhancer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Trả lời probeSound ở phía Dart: thử tạo hiệu ứng tăng âm lượng trên một phiên
 * âm thanh riêng rồi thả ra ngay. Không đụng tới nhạc đang phát.
 */
class SoundPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.renolation.music/sound")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "capabilities") return result.notImplemented()
        thread {
            val session = context.getSystemService(AudioManager::class.java).generateAudioSessionId()
            val answer = mapOf(
                "canBoost" to (attempt { boost(session) } ?: false),
            )
            main.post { result.success(answer) }
        }
    }

    private fun boost(session: Int): Boolean {
        val enhancer = LoudnessEnhancer(session)
        try {
            enhancer.setTargetGain(100)
            enhancer.enabled = true
            return true
        } finally {
            enhancer.release()
        }
    }

    /** Máy không hỗ trợ thì lớp của Android ném đủ loại lỗi, kể cả Error. */
    private fun <T> attempt(body: () -> T): T? = try {
        body()
    } catch (error: Throwable) {
        null
    }
}
