package com.renolation.converter

import android.Manifest
import android.app.Activity
import android.content.ClipData
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Log
import android.util.Size
import java.io.ByteArrayOutputStream

/** The ways to choose photos, each reduced to a list of address, name, type, size and system date. */
class PhotoSources(private val activity: Activity) {
    private val resolver = activity.contentResolver
    private val settings = activity.getSharedPreferences("photo_access", Context.MODE_PRIVATE)

    fun permissions(): Array<String> = buildList {
        if (Build.VERSION.SDK_INT >= 33) {
            add(Manifest.permission.READ_MEDIA_IMAGES)
        } else {
            add(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        if (Build.VERSION.SDK_INT >= 34) add(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)
        add(Manifest.permission.ACCESS_MEDIA_LOCATION)
    }.toTypedArray()

    /** The name of a `LibraryAccess` in Dart. */
    fun access(): String = when {
        granted(permissions().first()) -> "full"
        Build.VERSION.SDK_INT >= 34 && granted(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) -> "limited"
        // After the first refusal the system still asks once more, later only its settings help.
        settings.getBoolean(KEY_ASKED, false) &&
            !activity.shouldShowRequestPermissionRationale(permissions().first()) -> "denied"
        else -> "notAsked"
    }

    fun markAsked() = settings.edit().putBoolean(KEY_ASKED, true).apply()

    private fun granted(permission: String) =
        activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    fun library(): List<Map<String, Any?>> {
        val images = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val columns = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.MIME_TYPE,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_TAKEN,
            MediaStore.MediaColumns.DATE_MODIFIED,
        )
        val rows = mutableListOf<Map<String, Any?>>()
        resolver.query(images, columns, null, null, null)?.use { c ->
            while (c.moveToNext()) {
                val uri = ContentUris.withAppendedId(images, c.getLong(0))
                val date = if (c.isNull(4)) c.getLong(5) * 1000 else c.getLong(4)
                rows += row(uri, c.getString(1), c.getString(2), c.getLong(3), date)
            }
        }
        return rows.sortedByDescending { it["dateMs"] as Long }
    }

    private fun row(uri: Uri, name: String?, type: String?, size: Long, dateMs: Long?) = mapOf(
        "uri" to uri.toString(),
        "name" to (name ?: uri.lastPathSegment ?: "photo"),
        "mimeType" to type,
        "sizeBytes" to size,
        "dateMs" to dateMs,
    )

    /** Every image in the folder and the folders in it. */
    fun folder(tree: Uri): List<Map<String, Any?>> {
        resolver.takePersistableUriPermission(tree, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        val rows = mutableListOf<Map<String, Any?>>()
        val open = ArrayDeque(listOf(DocumentsContract.getTreeDocumentId(tree)))
        val columns = arrayOf(
            Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE, Document.COLUMN_LAST_MODIFIED,
        )
        while (open.isNotEmpty()) {
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, open.removeFirst())
            resolver.query(children, columns, null, null, null)?.use { c ->
                while (c.moveToNext()) {
                    val id = c.getString(0)
                    val type = c.getString(2).orEmpty()
                    if (type == Document.MIME_TYPE_DIR) {
                        open += id
                    } else {
                        // Files of an unknown type are passed on: Dart decides from the name.
                        rows += row(
                            DocumentsContract.buildDocumentUriUsingTree(tree, id),
                            c.getString(1), type, c.getLong(3), if (c.isNull(4)) null else c.getLong(4),
                        )
                    }
                }
            }
        }
        return rows.sortedBy { it["name"] as String }
    }

    /** Photos from the system picker or the file chooser. */
    fun picked(data: Intent): List<Map<String, Any?>> {
        val clip = data.clipData
        val uris = if (clip != null) List(clip.itemCount) { clip.getItemAt(it).uri } else listOfNotNull(data.data)
        return uris.map { uri ->
            try {
                resolver.query(uri, null, null, null, null)
            } catch (e: Exception) {
                null
            }.use { c ->
                val found = c?.takeIf { it.moveToFirst() }
                row(
                    uri,
                    found?.text(OpenableColumns.DISPLAY_NAME),
                    resolver.getType(uri),
                    found?.number(OpenableColumns.SIZE) ?: 0,
                    found?.number(MediaStore.MediaColumns.DATE_TAKEN) ?: found?.number(Document.COLUMN_LAST_MODIFIED),
                )
            }
        }
    }

    private fun Cursor.text(column: String): String? =
        getColumnIndex(column).takeIf { it >= 0 && !isNull(it) }?.let(::getString)

    private fun Cursor.number(column: String): Long? =
        getColumnIndex(column).takeIf { it >= 0 && !isNull(it) }?.let(::getLong)

    /** Null when the system cannot draw this format. */
    fun thumbnail(uri: Uri, pixels: Int): ByteArray? = try {
        val bitmap = resolver.loadThumbnail(uri, Size(pixels, pixels), null)
        val out = ByteArrayOutputStream()
        // PNG would keep transparency, but is far slower to pass on for a grid of photos.
        bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
        bitmap.recycle()
        out.toByteArray()
    } catch (e: Exception) {
        null
    }

    /** The MediaStore item behind a chosen photo, or null when the system will not say. */
    fun mediaUri(uri: Uri): Uri? = when {
        isPickerUri(uri) -> null
        uri.authority == MediaStore.AUTHORITY -> uri
        else -> try {
            MediaStore.getMediaUri(activity, uri)?.let(::imageUri)
        } catch (e: Exception) {
            null
        }
    }

    /**
     * For a file from a folder the system gives an address among all files, but its trash takes only photos
     * addressed as such. Files it does not count as photos, such as TGA, cannot go there at all.
     */
    private fun imageUri(file: Uri): Uri? {
        if (resolver.getType(file)?.startsWith("image/") != true) return null
        return ContentUris.withAppendedId(
            MediaStore.Images.Media.getContentUri(MediaStore.getVolumeName(file)), ContentUris.parseId(file),
        )
    }

    /**
     * Whether a photo is still outside the trash. Without photo access the system shows nothing about a photo
     * of another app, then its answer to the trash request has to do.
     */
    fun isLeft(uri: Uri): Boolean = try {
        resolver.query(uri, arrayOf(MediaStore.MediaColumns.IS_TRASHED), null, null, null)?.use {
            it.moveToFirst() && it.getInt(0) == 0
        } ?: false
    } catch (e: SecurityException) {
        Log.w(PhotoChannel.TAG, "trashed item not readable: ${e.message}")
        false
    }

    fun shareIntent(uris: List<Uri>, mimeType: String): Intent {
        val send = Intent(Intent.ACTION_SEND_MULTIPLE)
            .setType(mimeType)
            .putParcelableArrayListExtra(Intent.EXTRA_STREAM, ArrayList(uris))
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // Read access is only passed on for addresses in the clip data.
        send.clipData = ClipData.newRawUri(null, uris.first()).apply {
            uris.drop(1).forEach { addItem(ClipData.Item(it)) }
        }
        return Intent.createChooser(send, null)
    }

    fun folderIntents(folder: Uri?, path: String, photo: Uri?): List<Intent> = buildList {
        val document = if (folder == null) {
            DocumentsContract.buildDocumentUri(
                "com.android.externalstorage.documents",
                "primary:$path",
            )
        } else {
            DocumentsContract.buildDocumentUriUsingTree(folder, DocumentsContract.getTreeDocumentId(folder))
        }
        val open = Intent(Intent.ACTION_VIEW).setDataAndType(document, Document.MIME_TYPE_DIR)
        // Passing on access that the app does not have itself makes the system refuse the call.
        if (folder != null) open.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        add(open)
        // Not every phone opens folders. The first new photo leads to the gallery instead.
        if (photo != null) {
            add(
                Intent(Intent.ACTION_VIEW).setDataAndType(photo, "image/*")
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
            )
        }
    }

    companion object {
        private const val KEY_ASKED = "asked"

        fun isPickerUri(uri: Uri) =
            uri.authority == MediaStore.AUTHORITY && uri.pathSegments.firstOrNull()?.startsWith("picker") == true
    }
}
