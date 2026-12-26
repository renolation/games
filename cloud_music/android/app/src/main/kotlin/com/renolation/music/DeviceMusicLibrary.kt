package com.renolation.music

import android.content.ContentUris
import android.content.Context
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.util.Size
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.nio.ByteBuffer

/** Đọc danh sách nhạc từ MediaStore. Chỉ đọc. */
class DeviceMusicLibrary(private val context: Context) {
    private val songsUri: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

    @Suppress("DEPRECATION") // Chỉ dùng để nhận ra bộ nhớ của máy, không mở file.
    private val phoneRoot = Environment.getExternalStorageDirectory().path

    // Tên cột viết thẳng: hằng số tương ứng chỉ có từ API ghi bên cạnh, dù cột
    // "duration" đã có từ API 1.
    private val basicColumns = arrayOf(
        "_id", "title", "artist", "album", "album_id", "track", "year", "duration",
        "_size", "_display_name", "_data", "date_added", "date_modified",
    )
    private val columns = buildList {
        addAll(basicColumns)
        if (Build.VERSION.SDK_INT >= 30) addAll(listOf("album_artist", "disc_number", "bitrate", "genre"))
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
            "path" to cursor.text("_data")?.let(::volumePath),
            "disc" to cursor.text("disc_number"),
            "track" to cursor.number("track"),
            "year" to cursor.number("year"),
            "genre" to cursor.text("genre"),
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

    /** "phone/Music/a.flac", hoặc "9C33-6BBD/Music/a.flac" với thẻ nhớ. */
    private fun volumePath(path: String): String {
        val name = path.removePrefix("$phoneRoot/")
        return when {
            name != path -> "phone/$name"
            path.startsWith("/storage/") -> path.removePrefix("/storage/")
            else -> "phone$path"
        }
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
        } ?: folderPicture(uri, pixels) ?: return null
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
        return decode(pixels) { BitmapFactory.decodeByteArray(data, 0, data.size, it) }
    }

    /**
     * Ảnh bìa để cạnh file nhạc. Android tự tìm rồi, nhưng nó vấp ở file rác
     * "._cover.png" do macOS để lại, và không tìm trong thư mục con.
     *
     * Chỉ chạy được tới Android 12: từ Android 13, quyền đọc nhạc không cho xem
     * file ảnh, danh sách trả về rỗng.
     */
    private fun folderPicture(uri: Uri, pixels: Int): Bitmap? {
        val folder = fileOf(uri)?.parentFile ?: return null
        // Thư mục tải về chứa đủ thứ, ảnh ở đó thường không phải bìa.
        if (folder.name.equals("Download", ignoreCase = true)) return null
        val folders = listOf(folder) + folder.listFiles().orEmpty()
            .filter { it.name.lowercase() in artworkFolders && it.isDirectory }
        return folders.asSequence()
            .flatMap { it.listFiles().orEmpty().filter { file -> coverRank(file.name) != null }.sortedBy { file -> coverRank(file.name) } }
            .firstNotNullOfOrNull { file -> decode(pixels) { BitmapFactory.decodeFile(file.path, it) } }
    }

    private fun fileOf(uri: Uri): File? =
        context.contentResolver.query(uri, arrayOf("_data"), null, null, null)
            ?.use { if (it.moveToFirst()) it.text("_data") else null }
            ?.let(::File)

    /** Ngắn hơn [length] khi hết file. */
    fun read(id: Long, offset: Long, length: Int): ByteArray {
        val uri = ContentUris.withAppendedId(songsUri, id)
        val descriptor = context.contentResolver.openFileDescriptor(uri, "r")
            ?: throw IOException("The song cannot be opened")
        return descriptor.use {
            FileInputStream(it.fileDescriptor).use { input ->
                // Độ dài có thể lấy từ một file hỏng: không cấp bộ nhớ quá phần còn lại.
                val rest = (input.channel.size() - offset).coerceIn(0, length.toLong()).toInt()
                val buffer = ByteBuffer.allocate(rest)
                while (buffer.hasRemaining()) {
                    if (input.channel.read(buffer, offset + buffer.position()) < 0) break
                }
                buffer.array().copyOf(buffer.position())
            }
        }
    }

    /** File .lrc cùng tên với bài hát, hoặc null khi không có hay không được đọc. */
    fun sidecarLyrics(id: Long): ByteArray? {
        val song = fileOf(ContentUris.withAppendedId(songsUri, id)) ?: return null
        return listOf("lrc", "LRC")
            .map { File(song.parentFile, "${song.nameWithoutExtension}.$it") }
            .firstOrNull { it.canRead() && it.length() in 1..MAX_LYRICS_BYTES }
            ?.readBytes()
    }

    /** Số nhỏ là giống ảnh bìa hơn, null là không phải. */
    private fun coverRank(fileName: String): Int? {
        val name = fileName.lowercase()
        if (name.startsWith(".") || name.substringAfterLast('.') !in imageTypes) return null
        val base = name.substringBeforeLast('.')
        return when {
            base in listOf("cover", "folder", "front", "albumart") -> 0
            "back" in base -> null
            "front" in base -> 1
            "cover" in base -> 2
            else -> null
        }
    }

    private fun decode(pixels: Int, read: (BitmapFactory.Options) -> Bitmap?): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        read(bounds)
        // Giảm theo lũy thừa của 2 nhưng không nhỏ hơn cỡ cần dùng.
        var sample = 1
        while (minOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= pixels) sample *= 2
        return read(BitmapFactory.Options().apply { inSampleSize = sample })
    }

    private companion object {
        const val MAX_LYRICS_BYTES = 1024 * 1024L
        val artworkFolders = setOf("artwork", "cover", "covers", "scans", "images")
        val imageTypes = setOf("jpg", "jpeg", "png", "webp")
    }
}
