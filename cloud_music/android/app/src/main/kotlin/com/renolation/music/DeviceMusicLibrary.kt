package com.renolation.music

import android.content.ContentUris
import android.content.Context
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException

/** Đọc danh sách nhạc từ MediaStore. Chỉ đọc. */
class DeviceMusicLibrary(private val context: Context) {
    private val songsUri: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

    // Tên cột viết thẳng: hằng số tương ứng chỉ có từ API ghi bên cạnh, dù cột
    // "duration" đã có từ API 1.
    private val basicColumns = arrayOf(
        "_id", "title", "artist", "album", "album_id", "track", "year", "duration",
        "_size", "_display_name", "_data", "date_added", "date_modified",
    )
    private val columns = buildList {
        addAll(basicColumns)
        if (Build.VERSION.SDK_INT >= 30) addAll(listOf("album_artist", "disc_number", "bitrate"))
        if (Build.VERSION.SDK_INT >= 36) addAll(listOf("samplerate", "bits_per_sample"))
    }.toTypedArray()

    fun songs(after: Long?, limit: Int, minDurationMs: Long): List<Map<String, Any?>> =
        try {
            songs(columns, after, limit, minDurationMs)
        } catch (error: IllegalArgumentException) {
            // Có máy báo API mới nhưng MediaStore của hãng thiếu cột. Mất vài
            // thông tin phụ còn hơn không có bài nào.
            songs(basicColumns, after, limit, minDurationMs)
        }

    private fun songs(
        projection: Array<String>,
        after: Long?,
        limit: Int,
        minDurationMs: Long,
    ): List<Map<String, Any?>> =
        query(projection, after, minDurationMs) { cursor ->
            val songs = ArrayList<Map<String, Any?>>()
            while (songs.size < limit && cursor.moveToNext()) songs.add(songOf(cursor))
            songs
        }

    /** Gồm id và giờ sửa của mọi bài, nên thêm, xóa hay sửa tag đều làm nó đổi. */
    fun fingerprint(minDurationMs: Long): String {
        val stamp = if (Build.VERSION.SDK_INT >= 30) "generation_modified" else "date_modified"
        return query(arrayOf("_id", stamp), null, minDurationMs) { cursor ->
            var hash = 17L
            while (cursor.moveToNext()) {
                hash = (hash * 31 + cursor.getLong(0)) * 31 + cursor.getLong(1)
            }
            "${cursor.count}:$hash:${MediaStore.getVersion(context)}"
        }
    }

    private fun <T> query(
        projection: Array<String>,
        after: Long?,
        minDurationMs: Long,
        read: (Cursor) -> T,
    ): T {
        val cursor = context.contentResolver.query(
            songsUri,
            projection,
            "is_music != 0 AND duration >= ? AND _id > ?",
            arrayOf("$minDurationMs", "${after ?: -1}"),
            "_id ASC",
        ) ?: throw IOException("MediaStore is not available")
        return cursor.use(read)
    }

    private fun songOf(cursor: Cursor): Map<String, Any?> {
        val name = cursor.text("_display_name")
        return mapOf(
            "id" to cursor.number("_id").toString(),
            "title" to (cursor.text("title") ?: name?.substringBeforeLast('.')),
            "artist" to cursor.text("artist"),
            "album" to cursor.text("album"),
            "albumArtist" to cursor.text("album_artist"),
            "albumId" to cursor.number("album_id")?.toString(),
            "folder" to cursor.text("_data")?.let { File(it).parentFile?.name },
            "disc" to cursor.text("disc_number"),
            "track" to cursor.number("track"),
            "year" to cursor.number("year"),
            "durationMs" to cursor.number("duration"),
            "suffix" to name?.substringAfterLast('.', ""),
            "sizeBytes" to cursor.number("_size"),
            "bitRate" to cursor.number("bitrate"),
            "sampleRate" to cursor.number("samplerate"),
            "bitDepth" to cursor.number("bits_per_sample"),
            "addedAtMs" to cursor.number("date_added")?.times(1000),
            "modifiedAtMs" to cursor.number("date_modified")?.times(1000),
        )
    }

    private fun Cursor.text(column: String): String? {
        val index = getColumnIndex(column)
        return if (index < 0 || isNull(index)) null else getString(index)
    }

    private fun Cursor.number(column: String): Long? {
        val index = getColumnIndex(column)
        return if (index < 0 || isNull(index)) null else getLong(index)
    }

    /** Ảnh JPEG, hoặc null khi bài không có ảnh. */
    fun cover(id: Long, pixels: Int): ByteArray? {
        val uri = ContentUris.withAppendedId(songsUri, id)
        val bitmap = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                context.contentResolver.loadThumbnail(uri, Size(pixels, pixels), null)
            } else {
                embeddedPicture(uri, pixels)
            }
        } catch (error: IOException) {
            null
        } ?: return null
        return ByteArrayOutputStream().use { output ->
            bitmap.compress(Bitmap.CompressFormat.JPEG, 88, output)
            bitmap.recycle()
            output.toByteArray()
        }
    }

    private fun embeddedPicture(uri: Uri, pixels: Int): Bitmap? {
        val retriever = MediaMetadataRetriever()
        val data = try {
            retriever.setDataSource(context, uri)
            retriever.embeddedPicture
        } catch (error: RuntimeException) {
            // File hỏng hoặc không đọc được.
            null
        } finally {
            retriever.release()
        } ?: return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(data, 0, data.size, bounds)
        // Giảm theo lũy thừa của 2 nhưng không nhỏ hơn cỡ cần dùng.
        var sample = 1
        while (minOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= pixels) sample *= 2
        return BitmapFactory.decodeByteArray(
            data,
            0,
            data.size,
            BitmapFactory.Options().apply { inSampleSize = sample },
        )
    }
}
