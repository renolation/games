package com.renolation.music

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.PluginRegistry

/** Quyền đọc nhạc. Tên trả về trùng với enum MusicAccess bên Dart. */
class MusicAccess(private val context: Context) : PluginRegistry.RequestPermissionsResultListener {
    private val permission =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
    private val memory = context.getSharedPreferences("local_music", Context.MODE_PRIVATE)
    private var pending: ((String) -> Unit)? = null
    private var activity: Activity? = null
    private var couldAskBefore = false

    val isGranted: Boolean
        get() = context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    fun current(activity: Activity?): String {
        if (isGranted) {
            remember(REFUSALS, 0)
            return GRANTED
        }
        // Hệ điều hành khuyên nên giải thích thì chắc chắn còn hỏi được.
        if (activity?.shouldShowRequestPermissionRationale(permission) == true) {
            remember(REFUSALS, 0)
            return DENIED
        }
        return if (memory.getInt(REFUSALS, 0) >= BLOCKED_AFTER) BLOCKED else DENIED
    }

    fun request(activity: Activity?, done: (String) -> Unit) {
        if (isGranted || activity == null || pending != null) {
            done(current(activity))
            return
        }
        pending = done
        this.activity = activity
        couldAskBefore = activity.shouldShowRequestPermissionRationale(permission)
        activity.requestPermissions(arrayOf(permission), REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val canAskAgain = activity?.shouldShowRequestPermissionRationale(permission) == true
        if (!isGranted && !canAskAgain) {
            // Android không nói thẳng là đã chặn hẳn. Trước đó còn được khuyên
            // giải thích mà giờ thì không: chắc chắn đã chặn. Còn lại có thể
            // người dùng chỉ chạm ra ngoài hộp hỏi, nên đợi tới lần thứ hai.
            val refusals = if (couldAskBefore) BLOCKED_AFTER else memory.getInt(REFUSALS, 0) + 1
            remember(REFUSALS, refusals)
        }
        finish()
        return true
    }

    /** Màn hình bị hủy khi hộp hỏi đang mở: trả lời để phía Dart không chờ mãi. */
    fun cancel() = finish()

    private fun finish() {
        val done = pending ?: return
        val asked = activity
        pending = null
        activity = null
        done(current(asked))
    }

    fun openSettings() {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", context.packageName, null),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (error: ActivityNotFoundException) {
            // Máy không có trang này thì không còn chỗ nào khác để mở.
        }
    }

    private fun remember(key: String, value: Int) = memory.edit().putInt(key, value).apply()

    private companion object {
        const val GRANTED = "granted"
        const val DENIED = "denied"
        const val BLOCKED = "blocked"
        const val REFUSALS = "refusals"
        const val BLOCKED_AFTER = 2
        const val REQUEST_CODE = 4107
    }
}
