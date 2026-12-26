package com.ryanheise.just_audio;

import androidx.media3.common.C;
import androidx.media3.common.audio.AudioProcessor;
import androidx.media3.common.audio.BaseAudioProcessor;
import java.nio.ByteBuffer;
import java.nio.ShortBuffer;

/** Added to just_audio by Renolation Music. Runs {@link ParametricEqualizer} on 16-bit samples. */
final class EqualizerProcessor extends BaseAudioProcessor {
    private ParametricEqualizer.Settings settings;
    private ParametricEqualizer equalizer;
    private short[] shorts = new short[0];
    private float[] floats = new float[0];

    @Override
    protected AudioProcessor.AudioFormat onConfigure(AudioProcessor.AudioFormat format)
        throws UnhandledAudioFormatException {
        if (format.encoding != C.ENCODING_PCM_16BIT) throw new UnhandledAudioFormatException(format);
        return format;
    }

    @Override
    public void queueInput(ByteBuffer input) {
        int size = input.remaining();
        if (size == 0) return;
        ByteBuffer output = replaceOutputBuffer(size);
        ParametricEqualizer.Settings wanted = ParametricEqualizer.Settings.wanted;
        if (wanted != settings) {
            settings = wanted;
            equalizer.apply(wanted);
        }
        if (equalizer.isIdle()) {
            output.put(input);
            output.flip();
            return;
        }
        int count = size / 2;
        if (shorts.length < count) {
            shorts = new short[count];
            floats = new float[count];
        }
        input.asShortBuffer().get(shorts, 0, count);
        for (int i = 0; i < count; i++) floats[i] = shorts[i] / 32768f;
        equalizer.process(floats, count);
        for (int i = 0; i < count; i++) {
            shorts[i] = (short) Math.max(-32768, Math.min(32767, Math.round(floats[i] * 32768f)));
        }
        ShortBuffer target = output.asShortBuffer();
        target.put(shorts, 0, count);
        input.position(input.limit());
        output.position(0);
        output.limit(size);
    }

    /** Also called before the first samples, and when the format changes. */
    @Override
    protected void onFlush() {
        settings = ParametricEqualizer.Settings.wanted;
        equalizer = new ParametricEqualizer(
            inputAudioFormat.sampleRate, inputAudioFormat.channelCount, settings);
    }

    @Override
    protected void onReset() {
        equalizer = null;
        shorts = new short[0];
        floats = new float[0];
    }
}
