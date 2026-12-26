package com.renolation.music

import android.content.Context
import android.media.AudioManager
import android.media.audiofx.Equalizer
import android.media.audiofx.LoudnessEnhancer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Trả lời probeSound ở phía Dart: thử tạo bộ chỉnh âm trên một phiên âm thanh
 * riêng, đọc số dải rồi thả ra ngay. Không đụng tới nhạc đang phát.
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
                "equalizer" to attempt { equalizer(session) },
                "canBoost" to (attempt { boost(session) } ?: false),
            )
            main.post { result.success(answer) }
        }
    }

    private fun equalizer(session: Int): Map<String, Any> {
        val equalizer = Equalizer(0, session)
        try {
            equalizer.enabled = true
            val range = equalizer.bandLevelRange
            return mapOf(
                // Máy trả milihertz và phần trăm của dB.
                "frequencies" to (0 until equalizer.numberOfBands).map {
                    equalizer.getCenterFreq(it.toShort()) / 1000.0
                },
                "minDb" to range[0] / 100.0,
                "maxDb" to range[1] / 100.0,
            )
        } finally {
            equalizer.release()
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
