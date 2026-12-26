package com.ryanheise.just_audio;

import static org.junit.Assert.assertArrayEquals;
import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import androidx.media3.common.C;
import androidx.media3.common.audio.AudioProcessor.AudioFormat;
import com.ryanheise.just_audio.ParametricEqualizer.Band;
import com.ryanheise.just_audio.ParametricEqualizer.Settings;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import org.junit.After;
import org.junit.Test;

public class EqualizerProcessorTest {
    private static final int RATE = 44100;

    private static short[] tone(double level) {
        short[] samples = new short[RATE * 2];
        for (int i = 0; i < RATE; i++) {
            short value = (short) Math.round(level * 32767 * Math.sin(2 * Math.PI * 1000 * i / RATE));
            samples[i * 2] = value;
            samples[i * 2 + 1] = value;
        }
        return samples;
    }

    private static EqualizerProcessor open() throws Exception {
        EqualizerProcessor processor = new EqualizerProcessor();
        processor.configure(new AudioFormat(RATE, 2, C.ENCODING_PCM_16BIT));
        processor.flush();
        assertTrue(processor.isActive());
        return processor;
    }

    private static short[] run(EqualizerProcessor processor, short[] samples) {
        short[] result = new short[samples.length];
        for (int at = 0; at < samples.length; at += 2000) {
            int count = Math.min(2000, samples.length - at);
            ByteBuffer input = ByteBuffer.allocateDirect(count * 2).order(ByteOrder.nativeOrder());
            input.asShortBuffer().put(samples, at, count);
            processor.queueInput(input);
            assertEquals(0, input.remaining());
            ByteBuffer output = processor.getOutput();
            assertEquals(count * 2, output.remaining());
            output.asShortBuffer().get(result, at, count);
        }
        return result;
    }

    private static int loudest(short[] samples) {
        int loudest = 0;
        for (int i = samples.length / 2; i < samples.length; i++) {
            loudest = Math.max(loudest, Math.abs(samples[i]));
        }
        return loudest;
    }

    @After
    public void turnOff() {
        Settings.wanted = Settings.FLAT;
    }

    @Test
    public void offLeavesEverySampleAlone() throws Exception {
        assertArrayEquals(tone(1), run(open(), tone(1)));
    }

    @Test
    public void changesWhilePlaying() throws Exception {
        EqualizerProcessor processor = open();
        run(processor, tone(0.25));
        Band[] bands = {new Band(ParametricEqualizer.PEAK, 1000, 6.0206, 1)};
        Settings.wanted = new Settings(bands, 0.0);
        assertEquals(0.5 * 32767, loudest(run(processor, tone(0.25))), 60);
        Settings.wanted = Settings.FLAT;
        run(processor, tone(0.25));
        assertArrayEquals(tone(0.25), run(processor, tone(0.25)));
    }

    @Test
    public void tooLoudStopsAtTheLimitInsteadOfWrapping() throws Exception {
        Band[] bands = {new Band(ParametricEqualizer.PEAK, 1000, 12, 1)};
        Settings.wanted = new Settings(bands, 0.0);
        short[] before = tone(0.9);
        short[] loud = run(open(), before);
        for (int i = RATE; i < loud.length; i++) {
            if (Math.abs(before[i]) > 9000) {
                assertEquals(Math.signum(before[i]), Math.signum(loud[i]), 0);
            }
        }
        Settings.wanted = new Settings(bands, null);
        assertEquals(0.9 * 32767, loudest(run(open(), tone(0.9))), 60);
    }

    @Test
    public void boostsSixteenBitSoundWhilePlaying() throws Exception {
        EqualizerProcessor processor = open();
        run(processor, tone(0.1));
        Settings.wanted = new Settings(new Band[0], 0.0, 10);
        assertEquals(0.1 * Math.pow(10, 0.5) * 32767, loudest(run(processor, tone(0.1))), 30);
        // Already as loud as it gets: louder still, but never cut off.
        int loudest = loudest(run(processor, tone(0.9)));
        assertTrue("" + loudest, loudest > 0.95 * 32767 && loudest < 32767);
        Settings.wanted = Settings.FLAT;
        run(processor, tone(0.9));
        assertArrayEquals(tone(0.9), run(processor, tone(0.9)));
    }
}
