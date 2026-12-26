package com.ryanheise.just_audio;

/**
 * Added to just_audio by Renolation Music. Turns 1-bit DSD into PCM with one low-pass FIR filter.
 * Eight DSD samples share a byte, so the filter is stored as sums for every byte value and costs one
 * addition per byte instead of eight multiplications.
 *
 * <p>Full modulation becomes full scale, so nothing can clip. DSD music is mastered to peak around
 * half modulation and therefore sounds about 6 dB quieter than a loud CD.
 */
final class DsdDecimator {
    /** Kept flat up to here, and silent from {@link #STOP_HZ}: above it DSD holds only noise. */
    private static final double PASS_HZ = 22000;
    private static final double STOP_HZ = 55000;
    private static final double ATTENUATION_DB = 110;

    /** The DSD pattern for silence. */
    private static final byte IDLE = 0x69;

    /** DSD bytes per PCM sample. */
    final int step;
    private final int taps;
    private final float[] sums;
    private final byte[][] history;

    DsdDecimator(int dsdRate, int decimation, int channels) {
        step = decimation / 8;
        double width = 2 * Math.PI * (STOP_HZ - PASS_HZ) / dsdRate;
        int length = (int) Math.ceil((ATTENUATION_DB - 8) / (2.285 * width)) + 1;
        taps = (length + 7) / 8;
        sums = byteSums(lowPass(taps * 8, (PASS_HZ + STOP_HZ) / 2 / dsdRate));
        history = new byte[channels][taps];
        reset();
    }

    void reset() {
        for (byte[] channel : history) java.util.Arrays.fill(channel, IDLE);
    }

    /**
     * Reads {@code count} bytes of one channel, oldest sample in the highest bit, starting at
     * {@code offset} with {@code stride} between them. {@code count} must be a multiple of
     * {@link #step}. Writes one 24-bit little-endian sample per step.
     */
    void process(int channel, byte[] input, int offset, int stride, int count,
            byte[] output, int outputOffset, int outputStride) {
        byte[] past = history[channel];
        byte[] line = new byte[taps + count];
        System.arraycopy(past, 0, line, 0, taps);
        for (int i = 0; i < count; i++) line[taps + i] = input[offset + i * stride];
        final float[] sums = this.sums;
        final int taps = this.taps;
        int out = outputOffset;
        for (int end = step; end <= count; end += step) {
            float sum = 0;
            int row = 0;
            for (int i = end, last = end + taps; i < last; i++) {
                sum += sums[row + (line[i] & 0xFF)];
                row += 256;
            }
            int value = PcmConversion.floatToInteger(sum);
            output[out] = (byte) (value >> 8);
            output[out + 1] = (byte) (value >> 16);
            output[out + 2] = (byte) (value >> 24);
            out += outputStride;
        }
        System.arraycopy(line, count, past, 0, taps);
    }

    private static float[] byteSums(double[] filter) {
        float[] sums = new float[filter.length / 8 * 256];
        for (int position = 0; position < filter.length / 8; position++) {
            for (int value = 0; value < 256; value++) {
                double sum = 0;
                for (int bit = 0; bit < 8; bit++) {
                    boolean isOne = (value >> (7 - bit) & 1) == 1;
                    sum += isOne ? filter[position * 8 + bit] : -filter[position * 8 + bit];
                }
                sums[position * 256 + value] = (float) sum;
            }
        }
        return sums;
    }

    /** A Kaiser-windowed sinc with a gain of 1 at 0 Hz. {@code cutoff} is in cycles per sample. */
    private static double[] lowPass(int length, double cutoff) {
        double beta = 0.1102 * (ATTENUATION_DB - 8.7);
        double[] filter = new double[length];
        double total = 0;
        for (int i = 0; i < length; i++) {
            double x = i - (length - 1) / 2.0;
            double position = 2 * x / (length - 1);
            double sinc = x == 0 ? 2 * cutoff : Math.sin(2 * Math.PI * cutoff * x) / (Math.PI * x);
            filter[i] = sinc * bessel(beta * Math.sqrt(Math.max(0, 1 - position * position)));
            total += filter[i];
        }
        for (int i = 0; i < length; i++) filter[i] /= total;
        return filter;
    }

    /** The modified Bessel function of the first kind, order 0. */
    private static double bessel(double x) {
        double sum = 1;
        double term = 1;
        for (int k = 1; term > sum * 1e-12; k++) {
            term *= (x / (2 * k)) * (x / (2 * k));
            sum += term;
        }
        return sum;
    }
}
