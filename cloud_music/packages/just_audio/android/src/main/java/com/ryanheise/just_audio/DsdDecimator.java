package com.ryanheise.just_audio;

/**
 * Added to just_audio by Renolation Music. Turns 1-bit DSD into PCM with two low-pass FIR filters.
 *
 * <p>The first goes down to twice the output rate. Eight DSD samples share a byte, so it is stored as
 * sums for every byte value and costs one addition per byte instead of eight multiplications. It only
 * has to remove what would fold back onto the music, which keeps it short and its table small enough
 * for the processor's fastest cache. The second is the sharp one. One sharp filter straight from DSD
 * is simpler, but too slow for DSD128 on a small music player.
 *
 * <p>Full modulation becomes full scale, so nothing can clip. DSD music is mastered to peak around
 * half modulation and therefore sounds about 6 dB quieter than a loud CD.
 */
final class DsdDecimator {
    /** Kept flat up to here, and silent from {@link #STOP_HZ}: above it DSD holds only noise. */
    private static final double PASS_HZ = 22000;
    private static final double STOP_HZ = 55000;
    private static final double ATTENUATION_DB = 116;

    /** The DSD pattern for silence. */
    private static final byte IDLE = 0x69;

    /** DSD bytes per PCM sample. */
    final int step;
    /** DSD bytes per sample between the two filters. */
    private final int middleStep;
    private final int firstTaps;
    private final float[] sums;
    /** The first half of the second filter; the other half mirrors it. */
    private final float[] half;
    private final byte[][] firstHistory;
    private final float[][] secondHistory;
    private byte[] line = new byte[0];
    private float[] middle = new float[0];

    DsdDecimator(int dsdRate, int decimation, int channels) {
        step = decimation / 8;
        middleStep = step / 2;
        double middleRate = dsdRate / 8.0 / middleStep;
        double foldsBack = middleRate - STOP_HZ;
        // Both filters add up in four separate sums, so that no addition waits for the one before it.
        firstTaps = roundUp(lengthOf(PASS_HZ, foldsBack, dsdRate), 32) / 8;
        sums = byteSums(lowPass(firstTaps * 8, (PASS_HZ + foldsBack) / 2 / dsdRate));
        int length = lengthOf(PASS_HZ, STOP_HZ, middleRate);
        double[] second = lowPass(roundUp(length, 8), (PASS_HZ + STOP_HZ) / 2 / middleRate);
        half = new float[second.length / 2];
        for (int i = 0; i < half.length; i++) half[i] = (float) second[i];
        firstHistory = new byte[channels][firstTaps];
        secondHistory = new float[channels][second.length];
        reset();
    }

    void reset() {
        for (byte[] channel : firstHistory) java.util.Arrays.fill(channel, IDLE);
        for (float[] channel : secondHistory) java.util.Arrays.fill(channel, 0);
    }

    /**
     * Reads {@code count} bytes of one channel, oldest sample in the highest bit, starting at
     * {@code offset} with {@code stride} between them. {@code count} must be a multiple of
     * {@link #step}. Writes one 24-bit little-endian sample per step.
     */
    void process(int channel, byte[] input, int offset, int stride, int count,
            byte[] output, int outputOffset, int outputStride) {
        filterBytes(firstHistory[channel], input, offset, stride, count);
        float[] past = secondHistory[channel];
        int produced = count / middleStep;
        final float[] middle = this.middle;
        System.arraycopy(past, 0, middle, 0, past.length);
        final float[] half = this.half;
        final int last = half.length * 2 - 1;
        int out = outputOffset;
        for (int start = 2; start <= produced; start += 2) {
            float a = 0;
            float b = 0;
            float c = 0;
            float d = 0;
            for (int i = 0, low = start, high = start + last; i < half.length; i += 4, low += 4, high -= 4) {
                a += half[i] * (middle[low] + middle[high]);
                b += half[i + 1] * (middle[low + 1] + middle[high - 1]);
                c += half[i + 2] * (middle[low + 2] + middle[high - 2]);
                d += half[i + 3] * (middle[low + 3] + middle[high - 3]);
            }
            int value = PcmConversion.floatToInteger(a + b + c + d);
            output[out] = (byte) (value >> 8);
            output[out + 1] = (byte) (value >> 16);
            output[out + 2] = (byte) (value >> 24);
            out += outputStride;
        }
        System.arraycopy(middle, produced, past, 0, past.length);
    }

    /** Fills {@link #middle} behind the room for the history of the second filter. */
    private void filterBytes(byte[] past, byte[] input, int offset, int stride, int count) {
        final int taps = firstTaps;
        int room = half.length * 2;
        if (line.length < taps + count) line = new byte[taps + count];
        if (middle.length < room + count / middleStep) middle = new float[room + count / middleStep];
        final byte[] line = this.line;
        final float[] middle = this.middle;
        final float[] sums = this.sums;
        System.arraycopy(past, 0, line, 0, taps);
        if (stride == 1) {
            System.arraycopy(input, offset, line, taps, count);
        } else {
            for (int i = 0; i < count; i++) line[taps + i] = input[offset + i * stride];
        }
        int out = room;
        for (int start = middleStep; start <= count; start += middleStep) {
            float a = 0;
            float b = 0;
            float c = 0;
            float d = 0;
            for (int i = 0, row = 0, at = start; i < taps; i += 4, row += 1024, at += 4) {
                a += sums[row + (line[at] & 0xFF)];
                b += sums[row + 256 + (line[at + 1] & 0xFF)];
                c += sums[row + 512 + (line[at + 2] & 0xFF)];
                d += sums[row + 768 + (line[at + 3] & 0xFF)];
            }
            middle[out++] = a + b + c + d;
        }
        System.arraycopy(line, count, past, 0, taps);
    }

    private static int roundUp(int value, int multiple) {
        return (value + multiple - 1) / multiple * multiple;
    }

    /** Kaiser's estimate of the filter length for a transition between two frequencies. */
    private static int lengthOf(double passHz, double stopHz, double rate) {
        double width = 2 * Math.PI * (stopHz - passHz) / rate;
        return (int) Math.ceil((ATTENUATION_DB - 8) / (2.285 * width)) + 1;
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
