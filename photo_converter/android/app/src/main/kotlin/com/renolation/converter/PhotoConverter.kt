package com.renolation.converter

import android.Manifest
import android.app.ActivityManager
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Log
import androidx.exifinterface.media.ExifInterface
import androidx.heifwriter.HeifWriter
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import kotlin.math.abs

/** Decodes and encodes with the codecs of the phone. Formats of the Dart side pass through as raw pixels. */
class PhotoConverter(private val context: Context, private val files: PhotoFiles) {
    private val resolver = context.contentResolver

    /** First bytes of a photo and the largest picture this phone has memory for. */
    fun inspect(source: Uri): Map<String, Any?> {
        val head = ByteArray(64)
        var length = 0
        open(source).use { input ->
            while (length < head.size) {
                val read = input.read(head, length, head.size - length)
                if (read < 0) break
                length += read
            }
        }
        // Decoding in Dart holds the file, the decoded picture and the raw pixels at once.
        return mapOf("head" to head.copyOf(length), "maxPixels" to spareMemory() / 16)
    }

    /** Copies a photo into the cache, for a decoder in Dart. */
    fun cacheSource(source: Uri): String {
        val file = files.scratchFile("source.bin")
        open(withLocation(source)).use { input -> file.outputStream().use { input.copyTo(it) } }
        return file.path
    }

    /** Decodes to upright sRGB pixels, for an encoder in Dart. */
    fun decodeRaw(source: Uri, keep: KeepRules): Map<String, Any?> {
        val readable = withLocation(source)
        val exif = readExif(readable)
        val decoded = decode(readable, srgb = true, unmultiplied = true)
        val file = files.scratchFile("pixels.rgba")
        val bitmap = decoded.bitmap
        try {
            RandomAccessFile(file, "rw").use { out ->
                val size = bitmap.width.toLong() * bitmap.height * 4
                out.setLength(size)
                if (bitmap.rowBytes != bitmap.width * 4) throw ConversionException("unknown", "Padded rows")
                bitmap.copyPixelsToBuffer(out.channel.map(FileChannel.MapMode.READ_WRITE, 0, size))
            }
            return mapOf(
                "path" to file.path,
                "width" to bitmap.width,
                "height" to bitmap.height,
                "animated" to decoded.animated,
                "hadDate" to (exif?.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL) != null),
                "hadLocation" to (ExifData.place(exif) != null || ExifData.placeHidden(exif)),
                "metadata" to ExifData.toMap(exif, keep),
            )
        } finally {
            bitmap.recycle()
        }
    }

    class Target(val format: String, val mimeType: String, val name: String, val quality: Int, val folder: Uri?, val path: String)

    /** Pixels and facts from a Dart decoder. */
    class Raw(val path: String, val width: Int, val height: Int, val metadata: Map<String, Any?>)

    fun convert(source: Uri, raw: Raw?, target: Target, keep: KeepRules): Map<String, Any?> {
        val readable = withLocation(source)
        val exif = if (raw == null) readExif(readable) else null
        val decoded = if (raw != null) {
            Decoded(fromRaw(raw), animated = false)
        } else {
            // HeifWriter stores no color profile, so wide colors must be brought to sRGB first.
            decode(readable, srgb = target.format == "heic", unmultiplied = false)
        }
        val file = files.scratchFile("result.${target.format}")
        val width = decoded.bitmap.width
        val height = decoded.bitmap.height
        val fill = { to: ExifInterface ->
            if (raw != null) ExifData.apply(raw.metadata, to, keep)
            ExifData.copy(exif, to, keep)
        }
        try {
            encode(decoded.bitmap, target, file, fill)
        } finally {
            decoded.bitmap.recycle()
        }
        if (target.format != "heic") ExifInterface(file).apply(fill).saveAttributes()
        verify(file, width, height)
        val facts = kept(ExifInterface(file), exif, raw, keep)
        return publish(file, target) + facts + mapOf("animated" to decoded.animated)
    }

    /** Copies a photo as it is. Returns null when it has no date and none can be added without encoding. */
    fun copyUnchanged(source: Uri, target: Target, keep: KeepRules): Map<String, Any?>? {
        val file = files.scratchFile("result.${target.format}")
        open(withLocation(source)).use { input -> file.outputStream().use { input.copyTo(it) } }
        val exif = ExifInterface(file)
        val location = ExifData.place(exif)
        val hidden = ExifData.placeHidden(exif)
        val needsDate = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL) == null && keep.fallbackDateMs != null
        if (needsDate || hidden) {
            if (target.format == "heic") return null
            if (needsDate) ExifData.addMissingDate(exif, keep.fallbackDateMs)
            if (hidden) ExifData.removePlace(exif)
            exif.saveAttributes()
        }
        val saved = ExifInterface(file)
        return publish(file, target) + mapOf(
            "dateKept" to (saved.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL) != null),
            "locationKept" to (!hidden && samePlace(location, ExifData.place(saved))),
            "animated" to false,
        )
    }

    fun publish(file: File, target: Target): Map<String, Any?> {
        val saved = files.publish(file, target.name, target.mimeType, target.folder, target.path)
        file.delete()
        return mapOf("uri" to saved.uri.toString(), "name" to saved.name, "sizeBytes" to saved.size)
    }

    private fun encode(bitmap: Bitmap, target: Target, file: File, fill: (ExifInterface) -> Unit) {
        // Neither format stores transparency. Left alone, the clear parts would turn black.
        val opaque = if (target.format in listOf("jpg", "heic") && bitmap.hasAlpha()) onWhite(bitmap) else bitmap
        try {
            if (target.format == "heic") {
                writeHeic(opaque, target.quality, file, ExifData.block(files.scratchFile("exif.jpg"), fill))
            } else {
                compress(opaque, target, file)
            }
        } finally {
            if (opaque !== bitmap) opaque.recycle()
        }
    }

    private fun compress(bitmap: Bitmap, target: Target, file: File) {
        val format = when (target.format) {
            "jpg" -> Bitmap.CompressFormat.JPEG
            "png" -> Bitmap.CompressFormat.PNG
            "webp" -> webp(lossless = target.quality >= 100)
            else -> throw ConversionException("unsupported", "Cannot write ${target.format}")
        }
        file.outputStream().use { out ->
            if (!bitmap.compress(format, target.quality, out)) {
                // The encoder hides the reason. A full phone is the usual one.
                val full = context.cacheDir.usableSpace < MIN_FREE_BYTES
                throw ConversionException(if (full) "storageFull" else "unknown", "The encoder failed")
            }
            out.fd.sync()
        }
    }

    private fun webp(lossless: Boolean) = when {
        Build.VERSION.SDK_INT < Build.VERSION_CODES.R -> {
            // Before Android 11, quality 100 means lossless.
            @Suppress("DEPRECATION")
            Bitmap.CompressFormat.WEBP
        }
        lossless -> Bitmap.CompressFormat.WEBP_LOSSLESS
        else -> Bitmap.CompressFormat.WEBP_LOSSY
    }

    private fun onWhite(bitmap: Bitmap): Bitmap {
        val space = bitmap.colorSpace ?: ColorSpace.get(ColorSpace.Named.SRGB)
        val result = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888, false, space)
        if (bitmap.isPremultiplied) {
            Canvas(result).apply {
                drawColor(Color.WHITE)
                drawBitmap(bitmap, 0f, 0f, null)
            }
            return result
        }
        // A canvas refuses the pixels of a Dart decoder, which are not premultiplied.
        val row = IntArray(bitmap.width)
        for (y in 0 until bitmap.height) {
            bitmap.getPixels(row, 0, row.size, 0, y, row.size, 1)
            for (x in row.indices) row[x] = overWhite(row[x])
            result.setPixels(row, 0, row.size, 0, y, row.size, 1)
        }
        return result
    }

    private fun overWhite(pixel: Int): Int {
        val alpha = pixel ushr 24
        if (alpha == 255) return pixel
        fun blend(shift: Int) = ((pixel ushr shift and 0xFF) * alpha + 255 * (255 - alpha) + 127) / 255 shl shift
        return (0xFF shl 24) or blend(16) or blend(8) or blend(0)
    }

    private fun writeHeic(bitmap: Bitmap, quality: Int, file: File, exif: ByteArray) {
        file.delete()
        HeifWriter.Builder(file.path, bitmap.width, bitmap.height, HeifWriter.INPUT_MODE_BITMAP)
            .setQuality(quality)
            .build()
            .use { writer ->
                writer.start()
                writer.addBitmap(bitmap)
                writer.addExifData(0, exif, 0, exif.size)
                writer.stop(HEIC_TIMEOUT_US)
            }
    }

    /** Tries a small picture, because a listed encoder does not have to work. */
    val canWriteHeic: Boolean by lazy {
        val listed = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.any { codec ->
            codec.isEncoder && codec.supportedTypes.any { type ->
                type.equals(MediaFormat.MIMETYPE_IMAGE_ANDROID_HEIC, ignoreCase = true) ||
                    type.equals(MediaFormat.MIMETYPE_VIDEO_HEVC, ignoreCase = true) &&
                    codec.getCapabilitiesForType(type).encoderCapabilities
                        .isBitrateModeSupported(MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CQ)
            }
        }
        listed && try {
            val file = files.scratchFile("probe.heic")
            val bitmap = Bitmap.createBitmap(640, 480, Bitmap.Config.ARGB_8888)
            writeHeic(bitmap, 90, file, ExifData.block(files.scratchFile("probe.jpg")) {})
            verify(file, 640, 480)
            file.delete()
        } catch (e: Exception) {
            Log.w(PhotoChannel.TAG, "HEIC encoder does not work: $e")
            false
        }
    }

    private fun fromRaw(raw: Raw): Bitmap {
        val bitmap = Bitmap.createBitmap(raw.width, raw.height, Bitmap.Config.ARGB_8888)
        // Set first, so that the pixels are taken as they are.
        bitmap.isPremultiplied = false
        RandomAccessFile(raw.path, "r").use { input ->
            val pixels: ByteBuffer = input.channel.map(FileChannel.MapMode.READ_ONLY, 0, input.length())
            bitmap.copyPixelsFromBuffer(pixels)
        }
        return bitmap
    }

    private class Decoded(val bitmap: Bitmap, val animated: Boolean)

    private fun decode(uri: Uri, srgb: Boolean, unmultiplied: Boolean): Decoded {
        var animated = false
        try {
            val bitmap = ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver, uri)) { decoder, info, _ ->
                animated = info.isAnimated
                if (info.size.width.toLong() * info.size.height * 4 > spareMemory() / 2) {
                    throw ConversionException("tooLarge", "${info.size}")
                }
                // A hardware bitmap cannot be read back by the encoder.
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.isUnpremultipliedRequired = unmultiplied
                if (srgb) decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            }
            if (!unmultiplied || bitmap.config == Bitmap.Config.ARGB_8888) return Decoded(bitmap, animated)
            // 10-bit photos come as half floats, the raw file holds 8 bits.
            val converted = bitmap.copy(Bitmap.Config.ARGB_8888, false)
            bitmap.recycle()
            return Decoded(converted, animated)
        } catch (e: ImageDecoder.DecodeException) {
            val code = if (e.error == ImageDecoder.DecodeException.SOURCE_EXCEPTION) "notOnPhone" else "damaged"
            throw ConversionException(code, "${e.message}")
        } catch (e: IOException) {
            // A HEIC that was cut off passes the header check and fails here, without a type of its own.
            if (e.message?.contains("invalid input") != true) throw e
            throw ConversionException("damaged", "${e.message}")
        }
    }

    private fun spareMemory(): Long {
        val memory = ActivityManager.MemoryInfo()
        context.getSystemService(ActivityManager::class.java).getMemoryInfo(memory)
        return (memory.availMem - memory.threshold).coerceAtLeast(0)
    }

    private fun open(uri: Uri) = resolver.openInputStream(uri) ?: throw FileNotFoundException("$uri")

    /** Asks MediaStore for the file with its location when the user allowed that. */
    private fun withLocation(uri: Uri): Uri {
        val allowed = context.checkSelfPermission(Manifest.permission.ACCESS_MEDIA_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        if (!allowed || PhotoSources.isPickerUri(uri)) return uri
        val media = when (uri.authority) {
            MediaStore.AUTHORITY -> uri
            // A photo from a folder has no location either, but the matching item in MediaStore does.
            else -> try {
                MediaStore.getMediaUri(context, uri)
            } catch (e: Exception) {
                null
            }
        } ?: return uri
        val full = MediaStore.setRequireOriginal(media)
        return try {
            open(full).close()
            full
        } catch (e: Exception) {
            uri
        }
    }

    private fun readExif(uri: Uri): ExifInterface? = try {
        open(uri).use { ExifInterface(it) }
    } catch (e: FileNotFoundException) {
        throw e
    } catch (e: IOException) {
        // BMP and GIF have no EXIF. A broken file is found by the decoder.
        null
    }

    private fun verify(file: File, width: Int, height: Int) {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        if (bounds.outWidth != width || bounds.outHeight != height) {
            throw ConversionException("notSaved", "The new file has the wrong size")
        }
        if (file.extension != "jpg") return
        // Every complete JPG ends with this marker.
        val end = ByteArray(2)
        RandomAccessFile(file, "r").use {
            it.seek(it.length() - 2)
            it.readFully(end)
        }
        if (end[0] != 0xFF.toByte() || end[1] != 0xD9.toByte()) {
            throw ConversionException("notSaved", "The new file is incomplete")
        }
    }

    /** Compares with the new file as read back, so the report says what is really in it. */
    private fun kept(saved: ExifInterface, exif: ExifInterface?, raw: Raw?, keep: KeepRules): Map<String, Any?> {
        val wantedDate = exif?.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            ?: raw?.metadata?.get("dateTimeOriginal") as? String
        val savedDate = saved.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
        val place = ExifData.place(exif) ?: raw?.metadata?.let {
            val latitude = it["latitude"] as? Double
            val longitude = it["longitude"] as? Double
            if (latitude != null && longitude != null) doubleArrayOf(latitude, longitude) else null
        }
        return mapOf(
            "dateKept" to (savedDate != null && (wantedDate == null || wantedDate == savedDate)),
            "locationKept" to (keep.location && !ExifData.placeHidden(exif) && samePlace(place, ExifData.place(saved))),
        )
    }

    private fun samePlace(a: DoubleArray?, b: DoubleArray?): Boolean {
        if (a == null) return true
        return b != null && abs(a[0] - b[0]) < 1e-4 && abs(a[1] - b[1]) < 1e-4
    }

    private companion object {
        const val HEIC_TIMEOUT_US = 60_000_000L
        const val MIN_FREE_BYTES = 20L * 1024 * 1024
    }
}
