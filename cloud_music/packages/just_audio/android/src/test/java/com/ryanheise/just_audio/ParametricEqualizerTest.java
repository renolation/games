package com.ryanheise.just_audio;

import static org.junit.Assert.assertArrayEquals;
import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import com.ryanheise.just_audio.ParametricEqualizer.Band;
import java.util.Random;
import org.junit.Test;

public class ParametricEqualizerTest {
    private static final Band[] TEN = new Band[10];

    static {
        for (int i = 0; i < 10; i++) {
            TEN[i] = new Band(ParametricEqualizer.PEAK, 31.25 * (1 << i), i % 2 == 0 ? 6 : -4, 1.41);
        }
    }

    /** Stereo: the tone on the left, silence on the right. */
    private static float[] tone(int rate, double hertz, double level, int frames) {
        float[] samples = new float[frames * 2];
        for (int i = 0; i < frames; i++) {
            samples[i * 2] = (float) (level * Math.sin(2 * Math.PI * hertz * i / rate));
        }
        return samples;
    }

    private static double[] left(float[] samples, int skippedFrames) {
        double[] signal = new double[samples.length / 2 - skippedFrames];
        for (int i = 0; i < signal.length; i++) signal[i] = samples[(i + skippedFrames) * 2];
        return signal;
    }

    @Test
    public void boostsByTheAskedAmountAndTurnsTheRestDown() {
        for (int rate : new int[] {44100, 96000, 176400, 192000}) {
            Band[] bands = {new Band(ParametricEqualizer.PEAK, 1000, 6, 1)};
            for (double[] expected : new double[][] {{1000, 0}, {60, -6}, {16000, -6}}) {
                ParametricEqualizer equalizer = new ParametricEqualizer(rate, 2, bands);
                float[] samples = tone(rate, expected[0], 0.5, rate);
                equalizer.process(samples, samples.length);
                double level = DsdTone.decibels(
                    DsdTone.levelAt(left(samples, rate / 2), rate, expected[0]) / 0.5);
                assertEquals(rate + " " + expected[0], expected[1], level, 0.15);
                assertEquals(equalizer.decibelsAt(expected[0]), level, 0.02);
                for (int i = 1; i < samples.length; i += 2) assertEquals(0, samples[i], 0);
            }
        }
    }

    @Test
    public void shelves() {
        ParametricEqualizer low = new ParametricEqualizer(
            96000, 2, new Band[] {new Band(ParametricEqualizer.LOW_SHELF, 105, -5, 0.7)});
        assertEquals(-5, low.decibelsAt(20), 0.1);
        assertEquals(-2.5, low.decibelsAt(105), 0.1);
        assertEquals(0, low.decibelsAt(5000), 0.01);
        ParametricEqualizer high = new ParametricEqualizer(
            96000, 2, new Band[] {new Band(ParametricEqualizer.HIGH_SHELF, 8000, 4, 0.7)});
        assertEquals(0, high.decibelsAt(22000), 0.2);
        assertEquals(-2, high.decibelsAt(8000), 0.2);
        assertEquals(-4, high.decibelsAt(100), 0.05);
    }

    @Test
    public void flatLeavesEverySampleAlone() {
        float[] samples = tone(96000, 997, 1, 9600);
        float[] before = samples.clone();
        new ParametricEqualizer(96000, 2, new Band[] {new Band(ParametricEqualizer.PEAK, 1000, 0, 1)})
            .process(samples, samples.length);
        assertArrayEquals(before, samples, 0);
    }

    @Test
    public void noiseStaysFarBelow24Bits() {
        // With exact zero gain in total: +6 dB and -6 dB at the same place cancel out.
        Band[] bands = {
            new Band(ParametricEqualizer.PEAK, 40, 6, 1), new Band(ParametricEqualizer.PEAK, 40, -6, 1)};
        float[] samples = tone(192000, 997, 0.9, 192000);
        float[] before = samples.clone();
        new ParametricEqualizer(192000, 2, bands).process(samples, samples.length);
        for (int i = 0; i < samples.length; i++) assertEquals(before[i], samples[i], 1.0 / (1 << 23));
    }

    @Test
    public void fullScaleTonesDoNotClip() {
        for (double hertz : new double[] {31.25, 125, 500, 1000, 2000, 8000, 15000}) {
            float[] samples = tone(96000, hertz, 1, 96000);
            new ParametricEqualizer(96000, 2, TEN).process(samples, samples.length);
            for (double value : left(samples, 24000)) assertTrue(hertz + ": " + value, Math.abs(value) <= 1.0001);
        }
    }

    @Test
    public void sameSoundInPieces() {
        float[] whole = tone(96000, 440, 0.5, 10000);
        float[] rest = whole.clone();
        new ParametricEqualizer(96000, 2, TEN).process(whole, whole.length);
        ParametricEqualizer equalizer = new ParametricEqualizer(96000, 2, TEN);
        Random random = new Random(1);
        for (int at = 0; at < rest.length; ) {
            int count = Math.min(rest.length - at, 2 * (1 + random.nextInt(900)));
            float[] piece = java.util.Arrays.copyOfRange(rest, at, at + count);
            equalizer.process(piece, count);
            System.arraycopy(piece, 0, rest, at, count);
            at += count;
        }
        assertArrayEquals(whole, rest, 0);
    }

    @Test
    public void changingABandDoesNotClick() {
        ParametricEqualizer equalizer = new ParametricEqualizer(96000, 2, new Band[0]);
        float[] samples = tone(96000, 200, 0.5, 96000);
        double largest = 0;
        float last = 0;
        for (int at = 0, step = 0; at + 1920 <= samples.length; at += 1920, step++) {
            if (step == 40) equalizer.setBands(new Band[] {new Band(ParametricEqualizer.PEAK, 200, 12, 1)});
            if (step == 70) equalizer.setBands(new Band[] {new Band(ParametricEqualizer.PEAK, 200, -12, 1)});
            float[] piece = java.util.Arrays.copyOfRange(samples, at, at + 1920);
            equalizer.process(piece, 1920);
            for (int i = 0; i < 1920; i += 2) {
                largest = Math.max(largest, Math.abs(piece[i] - last));
                last = piece[i];
            }
        }
        // The steepest step of the tone itself is 0.0065.
        assertTrue("" + largest, largest < 0.0085);
    }

    @Test
    public void ownPreampReplacesTheAutomaticOne() {
        Band[] bands = {new Band(ParametricEqualizer.PEAK, 1000, 6, 1)};
        assertEquals(6, equalizer(bands, 0.0).decibelsAt(1000), 0.01);
        assertEquals(2, equalizer(bands, -4.0).decibelsAt(1000), 0.01);
        assertEquals(0, equalizer(bands, null).decibelsAt(1000), 0.01);
        // A preamp without filters still turns the song down.
        float[] samples = {0.5f, -0.5f};
        ParametricEqualizer quieter = equalizer(new Band[0], -6.0206);
        assertTrue(!quieter.isIdle());
        quieter.process(samples, 2);
        assertArrayEquals(new float[] {0.25f, -0.25f}, samples, 1e-5f);
        assertTrue(equalizer(new Band[0], null).isIdle());
    }

    private static ParametricEqualizer equalizer(Band[] bands, Double preamp) {
        return new ParametricEqualizer(96000, 2, new ParametricEqualizer.Settings(bands, preamp));
    }

    @Test
    public void speed() {
        ParametricEqualizer equalizer = new ParametricEqualizer(176400, 2, TEN);
        float[] samples = tone(176400, 440, 0.5, 17640);
        for (int i = 0; i < 100; i++) equalizer.process(samples.clone(), samples.length);
        long start = System.nanoTime();
        for (int i = 0; i < 100; i++) equalizer.process(samples.clone(), samples.length);
        System.out.println("EQ 10 bands, 176.4 kHz: " + (System.nanoTime() - start) / 1e8 + "% of one core");
    }
}
