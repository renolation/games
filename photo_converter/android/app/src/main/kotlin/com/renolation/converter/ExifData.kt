package com.renolation.converter

import android.graphics.Bitmap
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/** What the user wants to keep, and the date to use when a photo has none of its own. */
class KeepRules(val date: Boolean, val location: Boolean, val fallbackDateMs: Long?)

/** Copies the EXIF fields that still hold after the pixels were decoded and turned upright. */
object ExifData {
    private val dates = listOf(
        ExifInterface.TAG_DATETIME, ExifInterface.TAG_DATETIME_ORIGINAL, ExifInterface.TAG_DATETIME_DIGITIZED,
        ExifInterface.TAG_OFFSET_TIME, ExifInterface.TAG_OFFSET_TIME_ORIGINAL, ExifInterface.TAG_OFFSET_TIME_DIGITIZED,
        ExifInterface.TAG_SUBSEC_TIME, ExifInterface.TAG_SUBSEC_TIME_ORIGINAL, ExifInterface.TAG_SUBSEC_TIME_DIGITIZED,
    )
    private val location = listOf(
        ExifInterface.TAG_GPS_LATITUDE, ExifInterface.TAG_GPS_LATITUDE_REF, ExifInterface.TAG_GPS_LONGITUDE,
        ExifInterface.TAG_GPS_LONGITUDE_REF, ExifInterface.TAG_GPS_ALTITUDE, ExifInterface.TAG_GPS_ALTITUDE_REF,
        ExifInterface.TAG_GPS_SPEED, ExifInterface.TAG_GPS_SPEED_REF, ExifInterface.TAG_GPS_IMG_DIRECTION,
        ExifInterface.TAG_GPS_IMG_DIRECTION_REF, ExifInterface.TAG_GPS_DEST_BEARING,
        ExifInterface.TAG_GPS_DEST_BEARING_REF, ExifInterface.TAG_GPS_H_POSITIONING_ERROR,
        ExifInterface.TAG_GPS_PROCESSING_METHOD,
    )

    /** The GPS block also has its own clock, which is a date as well as a trace of a place. */
    private val locationTime = listOf(ExifInterface.TAG_GPS_TIMESTAMP, ExifInterface.TAG_GPS_DATESTAMP)
    private val camera = listOf(
        ExifInterface.TAG_MAKE, ExifInterface.TAG_MODEL, ExifInterface.TAG_SOFTWARE, ExifInterface.TAG_ARTIST,
        ExifInterface.TAG_COPYRIGHT, ExifInterface.TAG_IMAGE_DESCRIPTION, ExifInterface.TAG_USER_COMMENT,
        ExifInterface.TAG_LENS_MAKE, ExifInterface.TAG_LENS_MODEL, ExifInterface.TAG_LENS_SPECIFICATION,
        ExifInterface.TAG_EXPOSURE_TIME, ExifInterface.TAG_F_NUMBER, ExifInterface.TAG_PHOTOGRAPHIC_SENSITIVITY,
        ExifInterface.TAG_EXPOSURE_PROGRAM, ExifInterface.TAG_EXPOSURE_BIAS_VALUE, ExifInterface.TAG_EXPOSURE_MODE,
        ExifInterface.TAG_SHUTTER_SPEED_VALUE, ExifInterface.TAG_APERTURE_VALUE, ExifInterface.TAG_BRIGHTNESS_VALUE,
        ExifInterface.TAG_FOCAL_LENGTH, ExifInterface.TAG_FOCAL_LENGTH_IN_35MM_FILM, ExifInterface.TAG_METERING_MODE,
        ExifInterface.TAG_FLASH, ExifInterface.TAG_WHITE_BALANCE, ExifInterface.TAG_SCENE_CAPTURE_TYPE,
        ExifInterface.TAG_DIGITAL_ZOOM_RATIO, ExifInterface.TAG_SENSING_METHOD,
    )
    private val format = DateTimeFormatter.ofPattern("yyyy:MM:dd HH:mm:ss")

    /**
     * The place in a photo. Android zeroes the coordinates for an app that may not see them, and
     * 0, 0 is a spot in the sea, so that counts as no place.
     */
    fun place(exif: ExifInterface?): DoubleArray? =
        exif?.latLong?.takeIf { p -> p.all { it.isFinite() } && p.any { it != 0.0 } }

    /** The photo has a place, but Android did not pass it on. */
    fun placeHidden(exif: ExifInterface?): Boolean =
        exif?.getAttribute(ExifInterface.TAG_GPS_LATITUDE) != null && place(exif) == null

    fun removePlace(exif: ExifInterface) = (location + locationTime).forEach { exif.setAttribute(it, null) }

    fun copy(from: ExifInterface?, to: ExifInterface, keep: KeepRules) {
        val hasPlace = place(from) != null
        val tags = buildList {
            addAll(camera)
            if (keep.date) addAll(dates)
            if (keep.location && hasPlace) addAll(location)
            if (keep.date && keep.location && hasPlace) addAll(locationTime)
        }
        if (from != null) for (tag in tags) from.getAttribute(tag)?.let { to.setAttribute(tag, it) }
        if (keep.date) addMissingDate(to, keep.fallbackDateMs)
        // The decoder already turned the pixels, so a second turn must not be asked for.
        to.setAttribute(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL.toString())
    }

    /** Uses the date the system keeps when the photo has no capture date of its own. */
    fun addMissingDate(exif: ExifInterface, fallbackDateMs: Long?) {
        if (exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL) != null || fallbackDateMs == null) return
        val (date, offset) = exifDate(fallbackDateMs)
        exif.setAttribute(ExifInterface.TAG_DATETIME_ORIGINAL, date)
        exif.setAttribute(ExifInterface.TAG_OFFSET_TIME_ORIGINAL, offset)
    }

    private fun exifDate(ms: Long): Pair<String, String> {
        val date = Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault())
        return format.format(date) to if (date.offset.totalSeconds == 0) "+00:00" else date.offset.id
    }

    /** Fields read by a Dart decoder, for photos ExifInterface cannot open. */
    fun apply(map: Map<String, Any?>, to: ExifInterface, keep: KeepRules) {
        if (keep.date) {
            (map["dateTimeOriginal"] as? String)?.let { to.setAttribute(ExifInterface.TAG_DATETIME_ORIGINAL, it) }
            (map["offsetTimeOriginal"] as? String)?.let { to.setAttribute(ExifInterface.TAG_OFFSET_TIME_ORIGINAL, it) }
        }
        (map["make"] as? String)?.let { to.setAttribute(ExifInterface.TAG_MAKE, it) }
        (map["model"] as? String)?.let { to.setAttribute(ExifInterface.TAG_MODEL, it) }
        if (!keep.location) return
        val latitude = map["latitude"] as? Double
        val longitude = map["longitude"] as? Double
        if (latitude != null && longitude != null) to.setLatLong(latitude, longitude)
        (map["altitude"] as? Double)?.let(to::setAltitude)
    }

    /** Fields a Dart encoder can store, after the rules were applied. */
    fun toMap(exif: ExifInterface?, keep: KeepRules): Map<String, Any?> {
        val place = if (keep.location) place(exif) else null
        var date: String? = null
        var offset: String? = null
        if (keep.date) {
            date = exif?.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            offset = exif?.getAttribute(ExifInterface.TAG_OFFSET_TIME_ORIGINAL)
            if (date == null && keep.fallbackDateMs != null) {
                exifDate(keep.fallbackDateMs).let { (d, o) -> date = d; offset = o }
            }
        }
        val hasAltitude = place != null && exif?.getAttribute(ExifInterface.TAG_GPS_ALTITUDE) != null
        return mapOf(
            "dateTimeOriginal" to date,
            "offsetTimeOriginal" to offset,
            "latitude" to place?.get(0),
            "longitude" to place?.get(1),
            "altitude" to if (hasAltitude) exif?.getAltitude(0.0) else null,
            "make" to exif?.getAttribute(ExifInterface.TAG_MAKE),
            "model" to exif?.getAttribute(ExifInterface.TAG_MODEL),
        )
    }

    /** HeifWriter takes a raw EXIF block, so one is borrowed from a tiny JPG written to [scratch]. */
    fun block(scratch: File, fill: (ExifInterface) -> Unit): ByteArray {
        val tiny = Bitmap.createBitmap(8, 8, Bitmap.Config.ARGB_8888)
        scratch.outputStream().use { tiny.compress(Bitmap.CompressFormat.JPEG, 50, it) }
        ExifInterface(scratch).apply(fill).saveAttributes()
        val bytes = scratch.readBytes()
        scratch.delete()
        var at = 2
        while (at + 8 < bytes.size && bytes[at] == 0xFF.toByte()) {
            val length = (bytes[at + 2].toInt() and 0xFF shl 8) or (bytes[at + 3].toInt() and 0xFF)
            val isExif = bytes[at + 1] == 0xE1.toByte() && String(bytes, at + 4, 4, Charsets.US_ASCII) == "Exif"
            if (isExif) return bytes.copyOfRange(at + 4, at + 2 + length)
            at += 2 + length
        }
        throw ConversionException("unknown", "No EXIF block")
    }
}
