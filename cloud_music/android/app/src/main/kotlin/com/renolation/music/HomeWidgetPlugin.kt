package com.renolation.music

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Các plugin viết riêng cho app, gắn vào cùng một engine dù app mở từ đâu. */
fun addAppPlugins(engine: FlutterEngine) {
    if (!engine.plugins.has(LocalMusicPlugin::class.java)) engine.plugins.add(LocalMusicPlugin())
    if (!engine.plugins.has(SoundPlugin::class.java)) engine.plugins.add(SoundPlugin())
    if (!engine.plugins.has(FilePickerPlugin::class.java)) engine.plugins.add(FilePickerPlugin())
    if (!engine.plugins.has(HomeWidgetPlugin::class.java)) engine.plugins.add(HomeWidgetPlugin())
}

/** Cầu nối cho HomeWidgetChannel ở phía Dart. */
class HomeWidgetPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var widgets: HomeWidgets
    private lateinit var drawing: ExecutorService
    private var isReady = false

    /** Nút bấm trong lúc phía Dart còn đang khởi động. */
    private val waiting = ArrayList<() -> Unit>()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        widgets = HomeWidgets(binding.applicationContext)
        drawing = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, "com.renolation.music/home_widget")
        channel.setMethodCallHandler(this)
        instance = this
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        instance = null
        drawing.execute { widgets.drawAll() }
        drawing.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ready" -> {
                isReady = true
                waiting.forEach { it() }
                waiting.clear()
            }
            "show" -> {
                val json = call.arguments as String
                drawing.execute {
                    widgets.save(json)
                    widgets.drawAll()
                }
            }
            "progress" -> {
                val progress = call.arguments as Int
                drawing.execute { widgets.drawProgress(progress) }
            }
            else -> return result.notImplemented()
        }
        result.success(null)
    }

    private fun press(action: String, argument: String, done: () -> Unit) {
        val send = {
            channel.invokeMethod(
                "press",
                listOf(action, argument),
                object : MethodChannel.Result {
                    override fun success(result: Any?) = done()
                    override fun error(code: String, message: String?, details: Any?) = done()
                    override fun notImplemented() = done()
                },
            )
        }
        if (isReady) send() else waiting.add(send)
    }

    companion object {
        private var instance: HomeWidgetPlugin? = null

        val isRunning: Boolean get() = instance != null

        fun press(context: Context, action: String, argument: String, done: () -> Unit) {
            // App chưa chạy thì dòng này khởi động phần Dart mà không mở màn hình.
            addAppPlugins(AudioServicePlugin.getFlutterEngine(context))
            instance!!.press(action, argument, done)
        }
    }
}

class WidgetButtonReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val address = intent.data ?: return
        val pending = goAsync()
        var isDone = false
        val finish = {
            if (!isDone) {
                isDone = true
                pending.finish()
            }
        }
        HomeWidgetPlugin.press(
            context.applicationContext,
            address.authority.orEmpty(),
            address.lastPathSegment.orEmpty(),
            finish,
        )
        // Hệ thống báo app treo nếu giữ quá 10 giây.
        Handler(Looper.getMainLooper()).postDelayed(finish, 8000)
    }
}
