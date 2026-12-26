package com.renolation.music

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Cầu nối cho ChannelLocalMusicDevice ở phía Dart. */
class LocalMusicPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var access: MusicAccess
    private lateinit var library: DeviceMusicLibrary
    private lateinit var scanning: ExecutorService
    private lateinit var covers: ExecutorService
    private lateinit var files: ExecutorService
    private val main = Handler(Looper.getMainLooper())
    private var activity: ActivityPluginBinding? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context: Context = binding.applicationContext
        access = MusicAccess(context)
        library = DeviceMusicLibrary(context)
        scanning = Executors.newSingleThreadExecutor()
        // Tách riêng để ảnh bìa vẫn hiện trong lúc đang quét.
        covers = Executors.newFixedThreadPool(3)
        files = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, "com.renolation.music/local_music")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        scanning.shutdown()
        covers.shutdown()
        files.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "access" -> result.success(access.current(activity?.activity))
            "requestAccess" -> access.request(activity?.activity) { result.success(it) }
            "openSettings" -> {
                access.openSettings()
                result.success(null)
            }
            // Riêng Android 10 không cho đọc file .lrc bằng quyền đọc nhạc.
            "canReadSidecars" -> result.success(Build.VERSION.SDK_INT != Build.VERSION_CODES.Q)
            "songs" -> scan(result) {
                library.songs(
                    after = call.argument<String>("after")?.toLong(),
                    limit = call.argument<Int>("limit")!!,
                    minDurationMs = call.argument<Number>("minDurationMs")!!.toLong(),
                )
            }
            "fingerprint" -> scan(result) {
                library.fingerprint(call.argument<Number>("minDurationMs")!!.toLong())
            }
            "cover" -> run(covers, result) {
                library.cover(call.argument<String>("id")!!.toLong(), call.argument<Int>("pixels")!!)
            }
            "read" -> run(files, result) {
                library.read(
                    call.argument<String>("id")!!.toLong(),
                    call.argument<Number>("offset")!!.toLong(),
                    call.argument<Int>("length")!!,
                )
            }
            "sidecarLyrics" -> run(files, result) {
                library.sidecarLyrics(call.argument<String>("id")!!.toLong())
            }
            else -> result.notImplemented()
        }
    }

    /** Thiếu quyền, MediaStore trả về rỗng chứ không báo lỗi, nên phải hỏi trước. */
    private fun scan(result: MethodChannel.Result, body: () -> Any?) {
        if (!access.isGranted) {
            result.error("no_access", null, null)
        } else {
            run(scanning, result, body)
        }
    }

    private fun run(executor: ExecutorService, result: MethodChannel.Result, body: () -> Any?) {
        executor.execute {
            try {
                val value = body()
                main.post { result.success(value) }
            } catch (error: SecurityException) {
                main.post { result.error("no_access", null, null) }
            } catch (error: Exception) {
                // Không gửi nội dung lỗi: trong đó có thể có đường dẫn file của người dùng.
                main.post { result.error("failed", error.javaClass.simpleName, null) }
            }
        }
    }

    private fun attach(binding: ActivityPluginBinding) {
        activity = binding
        binding.addRequestPermissionsResultListener(access)
    }

    private fun detach() {
        activity?.removeRequestPermissionsResultListener(access)
        activity = null
        access.cancel()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) = attach(binding)
    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = attach(binding)
    override fun onDetachedFromActivity() = detach()
    override fun onDetachedFromActivityForConfigChanges() = detach()
}
