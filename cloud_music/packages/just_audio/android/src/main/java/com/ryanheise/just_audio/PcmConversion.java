package com.ryanheise.just_audio;

/** Added to just_audio by Renolation Music. */
final class PcmConversion {
    private PcmConversion() {}

    private static final int MAX_24_BIT = 0x7FFFFF;

    /**
     * A 24-bit sample in the upper bits of a 32-bit integer. Rounding gives back exactly the samples
     * of 16-bit and 24-bit songs: a float holds 24 bits, but ExoPlayer scales by 2^31 - 1.
     */
    static int floatToInteger(float sample) {
        int value = Math.round(sample * 8388608f);
        return Math.max(-MAX_24_BIT - 1, Math.min(MAX_24_BIT, value)) << 8;
    }
}
