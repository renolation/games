package com.ryanheise.just_audio;

import androidx.media3.common.C;
import androidx.media3.common.ParserException;

/** Added to just_audio by Renolation Music. The file is fine, but this kind of DSD is not played. */
final class DsdUnsupportedException extends ParserException {
    DsdUnsupportedException(String message) {
        super(message, null, false, C.DATA_TYPE_MEDIA);
    }
}
