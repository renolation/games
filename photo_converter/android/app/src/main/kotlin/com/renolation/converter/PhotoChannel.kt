package com.renolation.converter

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Routes calls from Dart. Conversions run on one background thread, so photos are handled one by one. */
class PhotoChannel(private val activity: Activity, private val channel: MethodChannel) :
    MethodChannel.MethodCallHandler {
    private val worker = Executors.newSingleThreadExecutor()
    private val viewer = Executors.newFixedThreadPool(3)
    private val main = Handler(Looper.getMainLooper())
    private val sources = PhotoSources(activity)
    private val files = PhotoFiles(activity)
    private val converter = PhotoConverter(activity, files)
    private var pending: MethodChannel.Result? = null
    private var trashCandidates: List<Uri> = emptyList()

    init {
        ConversionService.stopRequested = { main.post { channel.invokeMethod("stopRequested", null) } }
    }

    fun close() {
        ConversionService.stopRequested = null
        ConversionService.stop(activity)
        worker.shutdown()
        viewer.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "access" -> result.success(sources.access())
            "requestAccess" -> if (claim(result)) {
                sources.markAsked()
                activity.requestPermissions(sources.permissions(), REQUEST_LIBRARY)
            }
            "openSettings" -> open(
                result,
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null)),
            )
            "library" -> background(viewer, result) { sources.library() }
            "pick" -> pick(call.argument<String>("source")!!, result)
            "thumbnail" -> background(viewer, result) {
                sources.thumbnail(call.uri("uri")!!, call.argument<Int>("pixels")!!)
            }
            "canWriteHeic" -> background(worker, result) { converter.canWriteHeic }
            "existingNames" -> background(worker, result) { files.names(call.uri("folder"), call.argument<String>("folderPath")!!) }
            "inspect" -> background(worker, result) { converter.inspect(call.uri("uri")!!) }
            "cacheSource" -> background(worker, result) { converter.cacheSource(call.uri("uri")!!) }
            "decodeRaw" -> background(worker, result) { converter.decodeRaw(call.uri("uri")!!, call.keep()) }
            "copyUnchanged" -> background(worker, result) {
                converter.copyUnchanged(call.uri("uri")!!, call.target(), call.keep())
            }
            "convert" -> background(worker, result) {
                converter.convert(call.uri("uri")!!, call.raw(), call.target(), call.keep())
            }
            "publish" -> background(worker, result) {
                converter.publish(File(call.argument<String>("path")!!), call.target())
            }
            "cleanUp" -> background(worker, result) { files.cleanUp() }
            "chooseSaveFolder" -> if (claim(result)) {
                start(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), REQUEST_SAVE_FOLDER)
            }
            "startService" -> startService(call, result)
            "serviceProgress" -> {
                ConversionService.progress(
                    activity, call.argument("title")!!, call.argument("stopLabel")!!,
                    call.argument("done")!!, call.argument("total")!!,
                )
                result.success(null)
            }
            "stopService" -> {
                ConversionService.stop(activity)
                result.success(null)
            }
            "trashable" -> background(viewer, result) {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                    emptyList()
                } else {
                    call.argument<List<String>>("uris")!!.filter { sources.mediaUri(Uri.parse(it)) != null }
                }
            }
            "moveToTrash" -> moveToTrash(call.argument<List<String>>("uris")!!.map(Uri::parse), result)
            "share" -> open(
                result,
                sources.shareIntent(call.argument<List<String>>("uris")!!.map(Uri::parse), call.argument("mimeType")!!),
            )
            "openFolder" -> open(result, *sources.folderIntents(
                call.uri("folder"), call.argument<String>("folderPath")!!, call.uri("photo"),
            ).toTypedArray())
            "openLink" -> open(result, Intent(Intent.ACTION_VIEW, call.uri("link")))
            else -> result.notImplemented()
        }
    }

    private fun MethodCall.uri(name: String): Uri? = argument<String>(name)?.let(Uri::parse)

    private fun MethodCall.keep() = KeepRules(
        date = argument<Boolean>("keepDate")!!,
        location = argument<Boolean>("keepLocation")!!,
        fallbackDateMs = argument<Number>("fallbackDateMs")?.toLong(),
    )

    private fun MethodCall.target() = PhotoConverter.Target(
        format = argument<String>("format")!!,
        mimeType = argument<String>("mimeType")!!,
        name = argument<String>("outputName")!!,
        quality = argument<Int>("quality")!!,
        folder = uri("folder"),
        path = argument<String>("folderPath")!!,
    )

    private fun MethodCall.raw(): PhotoConverter.Raw? {
        val raw = argument<Map<String, Any?>>("raw") ?: return null
        @Suppress("UNCHECKED_CAST")
        return PhotoConverter.Raw(
            raw["path"] as String, raw["width"] as Int, raw["height"] as Int, raw["metadata"] as Map<String, Any?>,
        )
    }

    private fun pick(source: String, result: MethodChannel.Result) {
        if (!claim(result)) return
        when {
            source == "folder" -> start(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), REQUEST_FOLDER)
            source == "picker" && Build.VERSION.SDK_INT >= 33 -> start(
                Intent(MediaStore.ACTION_PICK_IMAGES)
                    .setType("image/*")
                    .putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, MediaStore.getPickImagesMaxLimit()),
                REQUEST_PHOTOS,
            )
            // Some formats have no image type, so the file chooser shows every file.
            else -> start(
                Intent(Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType(if (source == "picker") "image/*" else "*/*")
                    .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true),
                REQUEST_PHOTOS,
            )
        }
    }

    private fun startService(call: MethodCall, result: MethodChannel.Result) {
        val started = ConversionService.start(
            activity, call.argument("title")!!, call.argument("channelName")!!,
            call.argument("stopLabel")!!, call.argument("total")!!,
        )
        // Without this permission the batch still runs, only the notification is missing.
        if (Build.VERSION.SDK_INT >= 33 && call.argument<Boolean>("askToNotify") == true &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFY)
        }
        result.success(started)
    }

    fun onPermissions(requestCode: Int): Boolean {
        if (requestCode == REQUEST_NOTIFY) return true
        if (requestCode != REQUEST_LIBRARY) return false
        finish { sources.access() }
        return true
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        val ok = resultCode == Activity.RESULT_OK
        val chosen = data?.takeIf { ok }
        when (requestCode) {
            REQUEST_FOLDER -> finish { chosen?.data?.let(sources::folder) }
            REQUEST_PHOTOS -> finish { chosen?.let(sources::picked) }
            REQUEST_SAVE_FOLDER -> finish { chosen?.data?.let(files::describeFolder) }
            REQUEST_TRASH -> finish {
                when {
                    !ok -> "declined"
                    trashCandidates.any(sources::isLeft) -> "failed"
                    else -> "moved"
                }
            }
            else -> return false
        }
        return true
    }

    private fun moveToTrash(uris: List<Uri>, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.success("failed")
            return
        }
        if (!claim(result)) return
        viewer.execute {
            try {
                trashCandidates = uris.mapNotNull(sources::mediaUri)
                // createDeleteRequest would delete for good, so it is never used.
                val request = MediaStore.createTrashRequest(activity.contentResolver, trashCandidates, true)
                main.post {
                    @Suppress("DEPRECATION")
                    activity.startIntentSenderForResult(request.intentSender, REQUEST_TRASH, null, 0, 0, 0)
                }
            } catch (e: Exception) {
                Log.w(TAG, "trash request failed", e)
                finish { "failed" }
            }
        }
    }

    /** Opens the first screen the phone has. */
    private fun open(result: MethodChannel.Result, vararg intents: Intent) {
        for (intent in intents) {
            try {
                activity.startActivity(intent)
                result.success(true)
                return
            } catch (e: RuntimeException) {
                // No app for it, not allowed, or a list of photos too long to pass on.
                Log.w(TAG, "not opened: $e")
            }
        }
        result.success(false)
    }

    private fun start(intent: Intent, code: Int) {
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, code)
        } catch (e: Exception) {
            finish { throw e }
        }
    }

    private fun claim(result: MethodChannel.Result): Boolean {
        if (pending != null) {
            result.error("busy", "Another request is open", null)
            return false
        }
        pending = result
        return true
    }

    private fun finish(block: () -> Any?) {
        val result = pending ?: return
        pending = null
        background(viewer, result, block)
    }

    private fun background(executor: ExecutorService, result: MethodChannel.Result, block: () -> Any?) {
        executor.execute {
            try {
                val value = block().takeUnless { it == Unit }
                main.post { result.success(value) }
            } catch (e: Throwable) {
                // OutOfMemoryError must also end as one failed photo.
                Log.w(TAG, "call failed", e)
                main.post { result.error(Failures.codeOf(e), "${e.javaClass.simpleName}: ${e.message}", null) }
            }
        }
    }

    companion object {
        const val TAG = "PhotoConverter"
        private const val REQUEST_LIBRARY = 41
        private const val REQUEST_FOLDER = 42
        private const val REQUEST_PHOTOS = 43
        private const val REQUEST_TRASH = 44
        private const val REQUEST_SAVE_FOLDER = 45
        private const val REQUEST_NOTIFY = 46
    }
}
