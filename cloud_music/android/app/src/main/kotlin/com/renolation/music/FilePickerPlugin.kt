package com.renolation.music

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import kotlin.concurrent.thread

/**
 * Cầu nối cho ChannelProfileFilePicker ở phía Dart: mở hộp chọn file của hệ
 * thống rồi đọc một file chữ nhỏ. Không cần quyền nào.
 */
class FilePickerPlugin :
    FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler, PluginRegistry.ActivityResultListener {
    private lateinit var channel: MethodChannel
    private val main = Handler(Looper.getMainLooper())
    private var binding: ActivityPluginBinding? = null
    private var waiting: MethodChannel.Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "com.renolation.music/file_picker")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "pickText") return result.notImplemented()
        val activity = binding?.activity ?: return result.error("unavailable", null, null)
        if (waiting != null) return result.error("busy", null, null)
        // Máy không nhận ra file .txt tải từ trình duyệt thì ghi loại khác, nên
        // không lọc theo loại; nội dung sai thì phía Dart từ chối.
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
        waiting = result
        try {
            activity.startActivityForResult(intent, REQUEST)
        } catch (error: RuntimeException) {
            // Máy không có ứng dụng chọn file.
            waiting = null
            result.error("unavailable", null, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST) return false
        val result = waiting ?: return true
        waiting = null
        val uri = data?.data
        val activity = binding?.activity
        if (resultCode != Activity.RESULT_OK || uri == null || activity == null) {
            result.success(null)
            return true
        }
        val resolver = activity.applicationContext.contentResolver
        thread {
            val answer = try {
                val bytes = resolver.openInputStream(uri)!!.use { input ->
                    val buffer = ByteArray(MAX_BYTES + 1)
                    var size = 0
                    while (size < buffer.size) {
                        val read = input.read(buffer, size, buffer.size - size)
                        if (read < 0) break
                        size += read
                    }
                    buffer.copyOf(size)
                }
                val name = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                    ?.use { if (it.moveToFirst()) it.getString(0) else null }
                // Quá lớn thì không phải file cần tìm: trả rỗng để bị từ chối.
                mapOf("name" to (name ?: ""), "bytes" to if (bytes.size > MAX_BYTES) ByteArray(0) else bytes)
            } catch (error: Exception) {
                null
            }
            main.post { if (answer == null) result.error("unreadable", null, null) else result.success(answer) }
        }
        return true
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivity() {
        binding?.removeActivityResultListener(this)
        binding = null
        waiting?.success(null)
        waiting = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    /** Kết quả vẫn tới màn hình mới, nên giữ lời gọi đang chờ. */
    override fun onDetachedFromActivityForConfigChanges() {
        binding?.removeActivityResultListener(this)
        binding = null
    }

    private companion object {
        const val REQUEST = 7301
        const val MAX_BYTES = 64 * 1024
    }
}
