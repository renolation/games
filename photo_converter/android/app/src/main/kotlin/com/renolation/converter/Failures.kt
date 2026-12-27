package com.renolation.converter

import android.system.ErrnoException
import android.system.OsConstants
import java.io.FileNotFoundException

/** A photo that cannot be converted. [code] is the name of a `FailureReason` in Dart. */
class ConversionException(val code: String, message: String) : Exception(message)

object Failures {
    /** Turns any error into a code that Dart knows. */
    fun codeOf(error: Throwable): String = when {
        error is ConversionException -> error.code
        isStorageFull(error) -> "storageFull"
        error is OutOfMemoryError -> "tooLarge"
        error is SecurityException -> "noAccess"
        error is FileNotFoundException -> "notOnPhone"
        else -> "unknown"
    }

    fun isStorageFull(error: Throwable): Boolean = generateSequence(error) { it.cause }.any {
        (it is ErrnoException && it.errno == OsConstants.ENOSPC) || it.message?.contains("ENOSPC") == true
    }
}
