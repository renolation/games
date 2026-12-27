package com.renolation.converter

import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.util.Log
import android.webkit.MimeTypeMap
import java.io.File
import java.io.FileNotFoundException

/**
 * Puts finished files where the user sees them.
 *
 * A photo is first written completely to the cache of the app and checked there. Only then is it
 * copied out, as a pending item, so a half written photo is never visible.
 */
class PhotoFiles(private val context: Context) {
    private val resolver = context.contentResolver
    private val journal = context.getSharedPreferences("unfinished_files", Context.MODE_PRIVATE)
    private val scratch = File(context.cacheDir, "conversion")

    fun scratchFile(name: String): File {
        scratch.mkdirs()
        return File(scratch, name)
    }

    class Saved(val uri: Uri, val name: String, val size: Long)

    fun publish(file: File, name: String, mimeType: String, folder: Uri?, path: String): Saved =
        if (folder == null) toMediaStore(file, name, mimeType, path) else toFolder(file, name, mimeType, folder)

    private fun toMediaStore(file: File, name: String, mimeType: String, path: String): Saved {
        val target = resolver.insert(
            collection(path),
            ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                put(MediaStore.MediaColumns.MIME_TYPE, systemMimeType(name, mimeType))
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$path/")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            },
        ) ?: throw ConversionException("notSaved", "The system did not create the new file")
        return finish(target, file) {
            resolver.update(target, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
        }
    }

    /** The photo collection accepts only the image types Android knows, Download accepts every file. */
    private fun collection(path: String): Uri =
        if (path.startsWith(Environment.DIRECTORY_DOWNLOADS)) {
            MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        } else {
            MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        }

    /** Folders outside MediaStore have no pending state, so the file is noted down until it is complete. */
    private fun toFolder(file: File, name: String, mimeType: String, tree: Uri): Saved {
        val parent = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        val target = try {
            DocumentsContract.createDocument(resolver, parent, systemMimeType(name, mimeType), name)
        } catch (e: Exception) {
            throw ConversionException("notSaved", "The chosen folder cannot be used: $e")
        } ?: throw ConversionException("notSaved", "The folder did not accept the new file")
        journal.edit().putString(JOURNAL_KEY, target.toString()).commit()
        return finish(target, file) { journal.edit().remove(JOURNAL_KEY).commit() }
    }

    private fun finish(target: Uri, file: File, complete: () -> Unit): Saved {
        try {
            val output = resolver.openOutputStream(target, "w")
                ?: throw ConversionException("notSaved", "The new file could not be opened")
            output.use { out -> file.inputStream().use { it.copyTo(out, 256 * 1024) } }
            val size = resolver.openFileDescriptor(target, "r")?.use { it.statSize } ?: -1
            if (size != file.length()) throw ConversionException("notSaved", "The new file is incomplete")
            complete()
            return Saved(target, displayName(target), size)
        } catch (e: Throwable) {
            // Only the unfinished new file is removed. The original is never touched.
            remove(target)
            journal.edit().remove(JOURNAL_KEY).commit()
            throw if (e is FileNotFoundException && !Failures.isStorageFull(e)) {
                ConversionException("notSaved", "The new file could not be opened: ${e.message}")
            } else {
                e
            }
        }
    }

    private fun remove(target: Uri) {
        try {
            if (target.authority == MediaStore.AUTHORITY) {
                resolver.delete(target, null, null)
            } else {
                DocumentsContract.deleteDocument(resolver, target)
            }
        } catch (e: Exception) {
            Log.w(PhotoChannel.TAG, "unfinished file not removed: $e")
        }
    }

    /**
     * MediaStore changes a file name when the extension does not fit the type, so the type is taken
     * from the same table the system uses.
     */
    private fun systemMimeType(name: String, fallback: String): String =
        MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substringAfterLast('.').lowercase())
            ?.takeIf { it.startsWith("image/") } ?: fallback

    private fun displayName(uri: Uri): String =
        resolver.query(uri, arrayOf(MediaStore.MediaColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        } ?: uri.lastPathSegment.orEmpty()

    fun names(folder: Uri?, path: String): List<String> {
        val cursor = if (folder == null) {
            resolver.query(
                collection(path),
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                "${MediaStore.MediaColumns.RELATIVE_PATH} = ?",
                arrayOf("$path/"),
                null,
            )
        } else {
            val id = DocumentsContract.getTreeDocumentId(folder)
            resolver.query(
                DocumentsContract.buildChildDocumentsUriUsingTree(folder, id),
                arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                null, null, null,
            )
        }
        return cursor?.use { c -> buildList { while (c.moveToNext()) c.getString(0)?.let(::add) } } ?: emptyList()
    }

    /** Removes what a closed app left behind: cache files, pending items and a file noted in the journal. */
    fun cleanUp() {
        scratch.deleteRecursively()
        journal.getString(JOURNAL_KEY, null)?.let { remove(Uri.parse(it)) }
        journal.edit().remove(JOURNAL_KEY).commit()
        val shared = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val where = "${MediaStore.MediaColumns.IS_PENDING} = 1 AND ${MediaStore.MediaColumns.OWNER_PACKAGE_NAME} = ?"
        val columns = arrayOf(MediaStore.MediaColumns._ID)
        val cursor = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val query = Bundle().apply {
                putInt(MediaStore.QUERY_ARG_MATCH_PENDING, MediaStore.MATCH_INCLUDE)
                putString(ContentResolver.QUERY_ARG_SQL_SELECTION, where)
                putStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS, arrayOf(context.packageName))
            }
            resolver.query(shared, columns, query, null)
        } else {
            @Suppress("DEPRECATION")
            resolver.query(MediaStore.setIncludePending(shared), columns, where, arrayOf(context.packageName), null)
        }
        val left = cursor?.use { c -> buildList { while (c.moveToNext()) add(c.getLong(0)) } } ?: emptyList()
        left.forEach { remove(ContentUris.withAppendedId(shared, it)) }
        if (left.isNotEmpty()) Log.i(PhotoChannel.TAG, "removed ${left.size} unfinished photos")
    }

    /** Remembers a folder chosen for saving and describes it. */
    fun describeFolder(tree: Uri): Map<String, String> {
        resolver.takePersistableUriPermission(
            tree,
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
        val id = DocumentsContract.getTreeDocumentId(tree)
        return mapOf("uri" to tree.toString(), "label" to id.substringAfter(':').ifEmpty { id })
    }

    companion object {
        private const val JOURNAL_KEY = "document"
    }
}
