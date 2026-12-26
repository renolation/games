package com.ryanheise.just_audio;

import static org.junit.Assert.assertArrayEquals;
import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import com.ryanheise.just_audio.ParametricEqualizer.Band;
import com.ryanheise.just_audio.ParametricEqualizer.Settings;
import java.util.Random;
import org.junit.Test;

/** Volume boost as {@link ParametricEqualizer} runs it, for the 16-bit and the 24-bit output. */
public class VolumeBoostTest {
    private static final Band[] NONE = {};
    private static final Band[] BASS = {new Band(ParametricEqualizer.PEAK, 60, 6, 1)};

    private static float[] tone(int rate, int channels, double hertz, double level, int frames) {
        float[] samples = new float[frames * channels];
        for (int i = 0; i < samples.length; i++) {
            samples[i] = (float) (level * Math.sin(2 * Math.PI * hertz * (i / channels) / rate));
        }
        return samples;
    }

    private static float[] noise(int bits, int count) {
        Random random = new Random(1);
        float[] samples = new float[count];
        double steps = Math.pow(2, bits - 1);
        for (int i = 0; i < count; i++) samples[i] = (float) (Math.floor((random.nextDouble() * 2 - 1) * steps) / steps);
        return samples;
    }

    private static double[] channel(float[] samples, int channels, int channel) {
        double[] signal = new double[samples.length / channels / 2];
        int from = samples.length / channels - signal.length;
        for (int i = 0; i < signal.length; i++) signal[i] = samples[(from + i) * channels + channel];
        return signal;
    }

    private static float loudest(float[] samples) {
        float loudest = 0;
        for (float sample : samples) loudest = Math.max(loudest, Math.abs(sample));
        return loudest;
    }

    private static float[] run(ParametricEqualizer equalizer, float[] samples, int block) {
        float[] result = new float[samples.length];
        for (int at = 0; at < samples.length; at += block) {
            int count = Math.min(block, samples.length - at);
            float[] part = java.util.Arrays.copyOfRange(samples, at, at + count);
            equalizer.process(part, count);
            System.arraycopy(part, 0, result, at, count);
        }
        return result;
    }

    @Test
    public void quietSoundGetsExactlyTheAskedGain() {
        for (int channels : new int[] {1, 2}) {
            for (int rate : new int[] {44100, 96000, 176400}) {
                for (int boost = 1; boost <= 10; boost += 3) {
                    ParametricEqualizer equalizer = new ParametricEqualizer(rate, channels, new Settings(NONE, 0.0, boost));
                    float[] result = run(equalizer, tone(rate, channels, 1000, 0.1, rate), 4096);
                    for (int c = 0; c < channels; c++) {
                        double level = DsdTone.levelAt(channel(result, channels, c), rate, 1000);
                        assertEquals(boost, DsdTone.decibels(level / 0.1), 0.01);
                    }
                    assertEquals(boost, equalizer.decibelsAt(1000), 1e-9);
                }
            }
        }
    }

    @Test
    public void addsToTheEqualizerAndItsHeadroom() {
        ParametricEqualizer equalizer = new ParametricEqualizer(48000, 2, new Settings(BASS, null, 4));
        assertEquals(4, equalizer.decibelsAt(60), 0.05);
        assertEquals(-2, equalizer.decibelsAt(8000), 0.05);
        float[] result = run(equalizer, tone(48000, 2, 8000, 0.1, 48000), 4096);
        assertEquals(-2, DsdTone.decibels(DsdTone.levelAt(channel(result, 2, 0), 48000, 8000) / 0.1), 0.05);
    }

    @Test
    public void neverClips() {
        for (int channels : new int[] {1, 2}) {
            for (Band[] bands : new Band[][] {NONE, BASS}) {
                Settings settings = new Settings(bands, 0.0, 10);
                float[] loud = run(new ParametricEqualizer(44100, channels, settings), noise(24, 88200), 1000);
                assertTrue(loudest(loud) <= 1);
                assertTrue(loudest(run(new ParametricEqualizer(44100, channels, settings),
                    tone(44100, channels, 60, 1, 44100), 1000)) <= 1);
            }
        }
    }

    @Test
    public void louderSettingsAndLouderSongsStayLouder() {
        double before = 0;
        for (int boost = 0; boost <= 10; boost++) {
            float[] result = run(new ParametricEqualizer(48000, 1, new Settings(NONE, 0.0, boost)),
                tone(48000, 1, 1000, 0.5, 48000), 4096);
            double level = DsdTone.levelAt(channel(result, 1, 0), 48000, 1000);
            assertTrue(boost + " dB", level > before);
            before = level;
        }
        before = 0;
        for (double song = 0.05; song <= 1; song += 0.05) {
            float[] result = run(new ParametricEqualizer(48000, 1, new Settings(NONE, 0.0, 10)),
                tone(48000, 1, 1000, song, 48000), 4096);
            double level = DsdTone.levelAt(channel(result, 1, 0), 48000, 1000);
            assertTrue("song " + song, level > before);
            before = level;
        }
    }

    /** Hard clipping of the same tone leaves about 40% of other tones. */
    @Test
    public void turnsDownInsteadOfDistorting() {
        for (double hertz : new double[] {50, 1000}) {
            double[] signal = channel(run(new ParametricEqualizer(48000, 1, new Settings(NONE, 0.0, 10)),
                tone(48000, 1, hertz, 0.9, 96000), 4096), 1, 0);
            double wanted = DsdTone.levelAt(signal, 48000, hertz);
            for (int harmonic = 2; harmonic <= 9; harmonic++) {
                double other = DsdTone.levelAt(signal, 48000, hertz * harmonic);
                assertTrue(hertz + " x" + harmonic + ": " + other / wanted, other / wanted < 0.02);
            }
        }
    }

    @Test
    public void bothChannelsAreTurnedDownTogether() {
        float[] samples = tone(48000, 2, 1000, 1, 48000);
        for (int i = 1; i < samples.length; i += 2) samples[i] *= 0.25f;
        float[] result = run(new ParametricEqualizer(48000, 2, new Settings(NONE, 0.0, 10)), samples, 4096);
        for (int i = 0; i < result.length; i += 2) assertEquals(result[i] * 0.25, result[i + 1], 1e-6);
    }

    @Test
    public void allAtZeroKeepsEveryBit() {
        for (int bits : new int[] {16, 24}) {
            for (int channels : new int[] {1, 2}) {
                float[] before = noise(bits, 9600);
                ParametricEqualizer equalizer = new ParametricEqualizer(48000, channels, new Settings(NONE, 0.0, 0));
                assertTrue(equalizer.isIdle());
                float[] after = run(equalizer, before, 960);
                assertArrayEquals(before, after, 0);
                for (int i = 0; i < before.length; i++) {
                    assertEquals((int) (before[i] * 8388608f) << 8, PcmConversion.floatToInteger(after[i]));
                }
            }
        }
    }

    @Test
    public void thirtyTwoBitOutputNeverWraps() {
        float[] before = noise(24, 96000);
        float[] after = run(new ParametricEqualizer(96000, 2, new Settings(NONE, 0.0, 10)), before, 4096);
        for (int i = 0; i < after.length; i++) {
            int value = PcmConversion.floatToInteger(after[i]);
            if (Math.abs(before[i]) > 0.01) assertEquals(before[i] > 0, value > 0);
        }
    }

    @Test
    public void draggingTheSliderMakesNoClicks() {
        for (Band[] bands : new Band[][] {NONE, BASS}) {
            ParametricEqualizer equalizer = new ParametricEqualizer(48000, 1, new Settings(bands, null, 0));
            float[] samples = tone(48000, 1, 60, 0.3, 48000);
            float[] result = new float[samples.length];
            for (int at = 0, boost = 0; at < samples.length; at += 2000, boost = (boost + 1) % 11) {
                equalizer.apply(new Settings(bands.clone(), null, boost));
                float[] part = java.util.Arrays.copyOfRange(samples, at, at + 2000);
                equalizer.process(part, 2000);
                System.arraycopy(part, 0, result, at, 2000);
            }
            // The steepest step of this tone at the largest boost, plus a little for the change itself.
            double steepest = 2 * Math.PI * 60 / 48000 + 0.004;
            for (int i = 1; i < result.length; i++) {
                assertTrue(i + ": " + (result[i] - result[i - 1]), Math.abs(result[i] - result[i - 1]) < steepest);
            }
        }
    }

    @Test
    public void backToZeroLeavesTheSongAloneAgain() {
        ParametricEqualizer equalizer = new ParametricEqualizer(48000, 2, new Settings(NONE, 0.0, 6));
        run(equalizer, noise(24, 9600), 960);
        equalizer.apply(Settings.FLAT);
        run(equalizer, noise(24, 9600), 960);
        assertTrue(equalizer.isIdle());
        assertArrayEquals(noise(24, 9600), run(equalizer, noise(24, 9600), 960), 0);
    }
}
