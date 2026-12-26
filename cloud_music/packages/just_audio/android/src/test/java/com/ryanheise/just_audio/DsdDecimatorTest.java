package com.ryanheise.just_audio;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import org.junit.Test;

public class DsdDecimatorTest {
    private static final int OUTPUT_RATE = 176400;

    private static double[] decode(int multiple, double hertz, double level) {
        int rate = 44100 * multiple;
        byte[] dsd = DsdTone.tone(rate, hertz, level, rate / 8 / 4);
        DsdDecimator decimator = new DsdDecimator(rate, rate / OUTPUT_RATE, 1);
        int count = dsd.length - dsd.length % decimator.step;
        byte[] pcm = new byte[count / decimator.step * 3];
        decimator.process(0, dsd, 0, 1, count, pcm, 0, 3);
        // The first samples still hold the silence from before the song.
        double[] signal = new double[pcm.length / 3 - 200];
        for (int i = 0; i < signal.length; i++) signal[i] = DsdTone.sample(pcm, (i + 200) * 3);
        return signal;
    }

    @Test
    public void keepsFrequencyAndLevel() {
        for (int multiple : new int[] {64, 128, 256}) {
            for (double hertz : new double[] {100, 1000, 10000, 20000}) {
                double[] signal = decode(multiple, hertz, 0.5);
                double level = DsdTone.decibels(DsdTone.levelAt(signal, OUTPUT_RATE, hertz));
                assertEquals("DSD" + multiple + " " + hertz, -6.02, level, 0.05);
                double other = hertz < 5000 ? hertz * 3.5 : hertz / 3.5;
                double beside = DsdTone.decibels(DsdTone.levelAt(signal, OUTPUT_RATE, other));
                assertTrue("DSD" + multiple + " " + hertz + ": " + beside, beside < -80);
            }
        }
    }

    @Test
    public void doesNotClipTheLoudestTone() {
        for (double sample : decode(64, 1000, 0.7)) assertTrue(Math.abs(sample) < 0.72);
    }

    @Test
    public void removesTheNoiseAboveTheMusic() {
        double[] signal = decode(64, 1000, 0.5);
        for (double hertz = 56000; hertz < 88000; hertz += 1777) {
            assertTrue(DsdTone.decibels(DsdTone.levelAt(signal, OUTPUT_RATE, hertz)) < -110);
        }
    }

    @Test
    public void sameSoundWhenReadInPieces() {
        byte[] dsd = DsdTone.tone(2822400, 440, 0.5, 8192);
        byte[] whole = new byte[4096 * 3];
        new DsdDecimator(2822400, 16, 1).process(0, dsd, 0, 1, 8192, whole, 0, 3);
        byte[] pieces = new byte[4096 * 3];
        DsdDecimator decimator = new DsdDecimator(2822400, 16, 1);
        for (int i = 0; i < 8; i++) decimator.process(0, dsd, i * 1024, 1, 1024, pieces, i * 512 * 3, 3);
        org.junit.Assert.assertArrayEquals(whole, pieces);
    }

    @Test
    public void givesBackEvery16And24BitSample() {
        for (int value = -8388608; value <= 8388607; value += 7) {
            // How ExoPlayer turns a 24-bit file into float, and how Android decodes FLAC.
            float fromFile = (float) ((1.0 / 0x7FFFFFFF) * (value << 8));
            assertEquals(value << 8, PcmConversion.floatToInteger(fromFile));
            assertEquals(value << 8, PcmConversion.floatToInteger(value / 8388608f));
        }
        assertEquals(0x7FFFFF00, PcmConversion.floatToInteger(1.5f));
        assertEquals(Integer.MIN_VALUE, PcmConversion.floatToInteger(-1.5f));
    }
}
