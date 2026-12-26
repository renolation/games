package com.ryanheise.just_audio;

/**
 * Added to just_audio by Renolation Music. Makes a song louder and turns down only the moments that
 * would clip. All channels are turned down together, so voices stay where they are. It answers to a
 * peak at once and lets go slowly, which needs no delay.
 */
final class Limiter {
    /** Below this level the full boost is heard. Above it, less and less, and never up to 1. */
    static final double KNEE = 0.7;
    /** Shorter follows the waves of the bass and distorts them. */
    private static final double RELEASE_SECONDS = 0.3;

    private final int channels;
    private final double boost;
    private final double release;
    /** The level of the loudest channel after the boost, falling slowly after each peak. */
    private double level;

    Limiter(int sampleRate, int channels, double boost) {
        this.channels = channels;
        this.boost = boost;
        release = Math.exp(-1 / (sampleRate * RELEASE_SECONDS));
    }

    void continueFrom(Limiter old) {
        level = old.level * boost / old.boost;
    }

    void reset() {
        level = 0;
    }

    void process(float[] samples, int from, int to) {
        double level = this.level;
        for (int start = from; start < to; start += channels) {
            double peak = 0;
            for (int c = 0; c < channels; c++) peak = Math.max(peak, Math.abs(samples[start + c]));
            level *= release;
            if (peak * boost > level) level = peak * boost;
            double gain = level <= KNEE ? boost : boost * soften(level) / level;
            for (int c = 0; c < channels; c++) samples[start + c] = (float) (samples[start + c] * gain);
        }
        this.level = level;
    }

    private static double soften(double level) {
        return 1 - (1 - KNEE) * Math.exp((KNEE - level) / (1 - KNEE));
    }
}
