package com.ryanheise.just_audio;

import java.util.Arrays;

/**
 * Added to just_audio by Renolation Music. An equalizer and volume boost on float samples. The effects
 * of Android are not used: they silence or crash the direct outputs of some players. Filters are the
 * usual peaking and shelving biquads (RBJ cookbook).
 */
final class ParametricEqualizer {
    static final int PEAK = 0;
    static final int LOW_SHELF = 1;
    static final int HIGH_SHELF = 2;

    /** One filter. {@code q} is the usual quality factor. */
    static final class Band {
        final int type;
        final double hertz;
        final double decibels;
        final double q;

        Band(int type, double hertz, double decibels, double q) {
            this.type = type;
            this.hertz = hertz;
            this.decibels = decibels;
            this.q = q;
        }
    }

    /** All filters, how much the song is turned down (or up) before them, and the boost after them. */
    static final class Settings {
        static final Settings FLAT = new Settings(new Band[0], null);

        /** What the user asked for. Heard once the sound already waiting has played, within half a second. */
        static volatile Settings wanted = FLAT;

        final Band[] bands;
        /** Null turns the song down by the largest boost, so nothing clips. */
        final Double preampDecibels;
        /** Above 0 the {@link Limiter} runs too, so the song gets louder without clipping. */
        final double boostDecibels;

        Settings(Band[] bands, Double preampDecibels) {
            this(bands, preampDecibels, 0);
        }

        Settings(Band[] bands, Double preampDecibels, double boostDecibels) {
            this.bands = bands;
            this.preampDecibels = preampDecibels;
            this.boostDecibels = Math.max(0, boostDecibels);
        }
    }

    /** Long enough to hide the step when a band changes, short enough to feel immediate. */
    private static final double FADE_SECONDS = 0.02;

    private final int sampleRate;
    private final int channels;
    private Filters current;
    private Filters next;
    private int faded;
    private final int fadeFrames;

    ParametricEqualizer(int sampleRate, int channels, Band[] bands) {
        this(sampleRate, channels, new Settings(bands, null));
    }

    ParametricEqualizer(int sampleRate, int channels, Settings settings) {
        this.sampleRate = sampleRate;
        this.channels = channels;
        fadeFrames = Math.max(1, (int) (sampleRate * FADE_SECONDS));
        current = new Filters(settings);
    }

    /** Takes effect with the next samples. Both settings run for a moment, so nothing clicks. */
    void setBands(Band[] bands) {
        apply(new Settings(bands, null));
    }

    void apply(Settings settings) {
        if (next != null) current = next;
        next = new Filters(settings);
        next.continueFrom(current);
        faded = 0;
    }

    /** True when every sample would leave as it came. */
    boolean isIdle() {
        return next == null && current.isIdle();
    }

    void reset() {
        if (next != null) current = next;
        next = null;
        current.reset();
    }

    /** The change in level at one frequency, including preamp and boost, for sounds the limiter leaves alone. */
    double decibelsAt(double hertz) {
        Filters filters = next != null ? next : current;
        return 20 * Math.log10(filters.preamp * filters.gainAt(hertz) * filters.boost);
    }

    void process(float[] samples, int count) {
        int done = 0;
        if (next != null) {
            int frames = Math.min(count / channels, fadeFrames - faded);
            float[] target = Arrays.copyOf(samples, frames * channels);
            next.process(target, 0, target.length);
            current.process(samples, 0, target.length);
            for (int frame = 0, i = 0; frame < frames; frame++) {
                float part = (faded + frame + 1f) / fadeFrames;
                for (int c = 0; c < channels; c++, i++) samples[i] += (target[i] - samples[i]) * part;
            }
            faded += frames;
            done = target.length;
            if (faded >= fadeFrames) {
                current = next;
                next = null;
            }
        }
        if (done < count) current.process(samples, done, count);
    }

    private final class Filters {
        private final double[] b0;
        private final double[] b1;
        private final double[] b2;
        private final double[] a1;
        private final double[] a2;
        /** Two values per filter and channel. */
        private final double[] state;
        final double preamp;
        final double boost;
        /** Null without a boost: the song is then left as it is. */
        private final Limiter limiter;

        Filters(Settings settings) {
            Band[] bands = settings.bands;
            int count = 0;
            for (Band band : bands) if (isUsed(band)) count++;
            b0 = new double[count];
            b1 = new double[count];
            b2 = new double[count];
            a1 = new double[count];
            a2 = new double[count];
            state = new double[count * channels * 2];
            int i = 0;
            for (Band band : bands) if (isUsed(band)) design(band, i++);
            preamp = settings.preampDecibels == null
                ? 1 / highestGain(bands)
                : Math.pow(10, settings.preampDecibels / 20);
            boost = Math.pow(10, settings.boostDecibels / 20);
            limiter = boost == 1 ? null : new Limiter(sampleRate, channels, boost);
        }

        /** Filters that start from silence are heard as a bump in the bass. */
        void continueFrom(Filters old) {
            if (limiter != null && old.limiter != null) limiter.continueFrom(old.limiter);
            if (preamp == old.preamp && Arrays.equals(b0, old.b0) && Arrays.equals(b1, old.b1)
                && Arrays.equals(b2, old.b2) && Arrays.equals(a1, old.a1) && Arrays.equals(a2, old.a2)) {
                System.arraycopy(old.state, 0, state, 0, state.length);
            }
        }

        boolean isIdle() {
            return b0.length == 0 && preamp == 1 && limiter == null;
        }

        private boolean isUsed(Band band) {
            return band.decibels != 0 && band.hertz < sampleRate * 0.49;
        }

        private void design(Band band, int i) {
            double gain = Math.pow(10, band.decibels / 40);
            double angle = 2 * Math.PI * band.hertz / sampleRate;
            double cos = Math.cos(angle);
            double alpha = Math.sin(angle) / (2 * band.q);
            double a0;
            if (band.type == PEAK) {
                a0 = 1 + alpha / gain;
                b0[i] = 1 + alpha * gain;
                b1[i] = -2 * cos;
                b2[i] = 1 - alpha * gain;
                a1[i] = -2 * cos;
                a2[i] = 1 - alpha / gain;
            } else {
                // A high shelf is a low shelf seen from the other end of the spectrum.
                double sign = band.type == LOW_SHELF ? 1 : -1;
                double c = sign * cos;
                double root = 2 * Math.sqrt(gain) * alpha;
                a0 = gain + 1 + (gain - 1) * c + root;
                b0[i] = gain * (gain + 1 - (gain - 1) * c + root);
                b1[i] = sign * 2 * gain * (gain - 1 - (gain + 1) * c);
                b2[i] = gain * (gain + 1 - (gain - 1) * c - root);
                a1[i] = sign * -2 * (gain - 1 + (gain + 1) * c);
                a2[i] = gain + 1 + (gain - 1) * c - root;
            }
            b0[i] /= a0;
            b1[i] /= a0;
            b2[i] /= a0;
            a1[i] /= a0;
            a2[i] /= a0;
        }

        double gainAt(double hertz) {
            double angle = 2 * Math.PI * hertz / sampleRate;
            double c1 = Math.cos(angle), s1 = Math.sin(angle), c2 = Math.cos(2 * angle), s2 = Math.sin(2 * angle);
            double power = 1;
            for (int i = 0; i < b0.length; i++) {
                double topReal = b0[i] + b1[i] * c1 + b2[i] * c2, topImaginary = b1[i] * s1 + b2[i] * s2;
                double real = 1 + a1[i] * c1 + a2[i] * c2, imaginary = a1[i] * s1 + a2[i] * s2;
                power *= (topReal * topReal + topImaginary * topImaginary) / (real * real + imaginary * imaginary);
            }
            return Math.sqrt(power);
        }

        /** Turning the song down by the largest boost keeps loud songs from clipping. */
        private double highestGain(Band[] bands) {
            double highest = 1;
            for (double hertz = 10; hertz < Math.min(24000, sampleRate / 2.0); hertz *= 1.02) {
                highest = Math.max(highest, gainAt(hertz));
            }
            for (Band band : bands) if (isUsed(band)) highest = Math.max(highest, gainAt(band.hertz));
            return highest;
        }

        void reset() {
            Arrays.fill(state, 0);
            if (limiter != null) limiter.reset();
        }

        void process(float[] samples, int from, int to) {
            if (b0.length != 0 || preamp != 1) filter(samples, from, to);
            if (limiter != null) limiter.process(samples, from, to);
        }

        private void filter(float[] samples, int from, int to) {
            int filters = b0.length;
            for (int c = 0; c < channels; c++) {
                // One filter at a time over a short block: the loop stays small and in the cache.
                for (int start = from; start < to; start += BLOCK * channels) {
                    int frames = Math.min(BLOCK, (to - start) / channels);
                    for (int n = 0; n < frames; n++) block[n] = samples[start + n * channels + c] * preamp;
                    for (int i = 0; i < filters; i++) run(i, (i * channels + c) * 2, frames);
                    for (int n = 0; n < frames; n++) samples[start + n * channels + c] = (float) block[n];
                }
            }
        }

        private void run(int i, int at, int frames) {
            final double p0 = b0[i], p1 = b1[i], p2 = b2[i], q1 = a1[i], q2 = a2[i];
            double s1 = state[at], s2 = state[at + 1];
            for (int n = 0; n < frames; n++) {
                double in = block[n];
                double out = p0 * in + s1;
                s1 = p1 * in - q1 * out + s2;
                s2 = p2 * in - q2 * out;
                block[n] = out;
            }
            state[at] = s1;
            state[at + 1] = s2;
        }
    }

    private static final int BLOCK = 512;
    private final double[] block = new double[BLOCK];
}
