package com.ryanheise.just_audio;

/** Makes DSD test tones with a second-order sigma-delta modulator, and measures PCM. */
final class DsdTone {
    private DsdTone() {}

    /** One channel, oldest sample in the highest bit. */
    static byte[] tone(int dsdRate, double hertz, double level, int bytes) {
        byte[] out = new byte[bytes];
        double first = 0;
        double second = 0;
        double last = 0;
        for (int i = 0; i < bytes * 8; i++) {
            double x = level * Math.sin(2 * Math.PI * hertz * i / dsdRate);
            first += x - last;
            second += first - 2 * last;
            last = second >= 0 ? 1 : -1;
            if (last > 0) out[i / 8] |= (byte) (0x80 >> (i % 8));
        }
        return out;
    }

    static double sample(byte[] pcm, int offset) {
        int value = (pcm[offset] & 0xFF) | (pcm[offset + 1] & 0xFF) << 8 | pcm[offset + 2] << 16;
        return value / 8388608.0;
    }

    /** The level of one frequency, using a Hann window. */
    static double levelAt(double[] signal, double rate, double hertz) {
        double re = 0;
        double im = 0;
        double total = 0;
        for (int i = 0; i < signal.length; i++) {
            double window = 0.5 - 0.5 * Math.cos(2 * Math.PI * i / signal.length);
            double angle = 2 * Math.PI * hertz * i / rate;
            re += window * signal[i] * Math.cos(angle);
            im += window * signal[i] * Math.sin(angle);
            total += window;
        }
        return 2 * Math.hypot(re, im) / total;
    }

    static double decibels(double level) {
        return 20 * Math.log10(level);
    }
}
