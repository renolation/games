package com.ryanheise.just_audio;

import android.content.Context;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.os.Build;
import androidx.media3.common.AudioAttributes;
import androidx.media3.common.C;
import androidx.media3.common.audio.AudioProcessor;
import androidx.media3.exoplayer.DefaultRenderersFactory;
import androidx.media3.exoplayer.audio.AudioSink;
import androidx.media3.exoplayer.audio.DefaultAudioSink;
import androidx.media3.exoplayer.audio.DefaultAudioTrackProvider;
import java.lang.ref.WeakReference;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.HashMap;
import java.util.Map;

/**
 * Added to just_audio by Renolation Music. Plays 24-bit songs without cutting them down to 16 bits
 * when asked to, and tells which format is really sent to the system.
 */
final class HighResolutionOutput {
    private HighResolutionOutput() {}

    /** Read when a player is created, so a change needs a new player. */
    static volatile boolean isEnabled = false;

    private static final android.media.AudioAttributes MUSIC = new android.media.AudioAttributes.Builder()
        .setUsage(android.media.AudioAttributes.USAGE_MEDIA)
        .setContentType(android.media.AudioAttributes.CONTENT_TYPE_MUSIC)
        .build();

    private static volatile WeakReference<AudioTrack> lastTrack = new WeakReference<>(null);

    /**
     * The format that leaves for the device, or null when nothing is open. Without a direct output
     * the system mixes the sound at its own rate, and the final bit depth is unknown.
     */
    static Map<String, Object> describe() {
        AudioTrack track = lastTrack.get();
        if (track == null || track.getState() != AudioTrack.STATE_INITIALIZED) return null;
        Map<String, Object> answer = new HashMap<>();
        int mixerRate = AudioTrack.getNativeOutputSampleRate(AudioManager.STREAM_MUSIC);
        // Android uses a direct output only for rates the mixer cannot reach, even when the device
        // would take the format directly.
        if (track.getSampleRate() <= mixerRate || !isDirect(track)) {
            answer.put("sampleRate", mixerRate);
            return answer;
        }
        answer.put("sampleRate", track.getSampleRate());
        answer.put("isFloat", track.getAudioFormat() == AudioFormat.ENCODING_PCM_FLOAT);
        switch (track.getAudioFormat()) {
        case AudioFormat.ENCODING_PCM_16BIT:
            answer.put("bits", 16);
            break;
        case AudioFormat.ENCODING_PCM_FLOAT:
            answer.put("bits", 32);
            break;
        case AudioFormat.ENCODING_PCM_32BIT:
            // See IntegerTrack: the lowest 8 bits are always zero.
            answer.put("bits", 24);
            break;
        default:
            return null;
        }
        return answer;
    }

    private static boolean isDirect(AudioTrack track) {
        if (Build.VERSION.SDK_INT < 29) return false;
        AudioFormat format = new AudioFormat.Builder()
            .setSampleRate(track.getSampleRate())
            .setChannelMask(track.getChannelConfiguration())
            .setEncoding(track.getAudioFormat())
            .build();
        try {
            return AudioTrack.isDirectPlaybackSupported(format, MUSIC);
        } catch (RuntimeException e) {
            return false;
        }
    }

    static DefaultRenderersFactory renderersFactory(Context context) {
        final boolean isHighResolution = isEnabled;
        return new DefaultRenderersFactory(context) {
            @Override
            protected AudioSink buildAudioSink(Context context, boolean floatOutput, boolean playbackParams) {
                return new DefaultAudioSink.Builder(context)
                    .setEnableFloatOutput(isHighResolution)
                    .setEnableAudioTrackPlaybackParams(playbackParams)
                    .setAudioTrackProvider(new TrackProvider())
                    // ExoPlayer skips these when it sends float samples. FloatTrack does the same
                    // work there, so a song never goes through the equalizer twice.
                    .setAudioProcessors(new AudioProcessor[] {new EqualizerProcessor()})
                    .build();
            }
        };
    }

    private static final class TrackProvider implements DefaultAudioSink.AudioTrackProvider {
        private final DefaultAudioTrackProvider standard = new DefaultAudioTrackProvider();

        @Override
        public AudioTrack getAudioTrack(
            AudioSink.AudioTrackConfig config, AudioAttributes attributes, int sessionId) {
            AudioTrack track = floatTrack(config, attributes, sessionId);
            if (track == null) track = standard.getAudioTrack(config, attributes, sessionId);
            lastTrack = new WeakReference<>(track);
            return track;
        }

        /** Null when the samples are not float. */
        private static AudioTrack floatTrack(
            AudioSink.AudioTrackConfig config, AudioAttributes attributes, int sessionId) {
            if (config.encoding != C.ENCODING_PCM_FLOAT || config.tunneling || config.offload) return null;
            android.media.AudioAttributes platform = attributes.getAudioAttributesV21().audioAttributes;
            if (Build.VERSION.SDK_INT >= 31) {
                AudioFormat integers = formatOf(config, AudioFormat.ENCODING_PCM_32BIT);
                try {
                    if (AudioTrack.isDirectPlaybackSupported(integers, platform)) {
                        AudioTrack track = new FloatTrack(platform, integers, config.bufferSize, sessionId);
                        if (track.getState() == AudioTrack.STATE_INITIALIZED) return track;
                        track.release();
                    }
                } catch (RuntimeException e) {
                    // The device mixes the sound instead.
                }
            }
            try {
                AudioFormat floats = formatOf(config, AudioFormat.ENCODING_PCM_FLOAT);
                AudioTrack track = new FloatTrack(platform, floats, config.bufferSize, sessionId);
                if (track.getState() == AudioTrack.STATE_INITIALIZED) return track;
                track.release();
            } catch (RuntimeException e) {
                // The standard track is used instead, and reports why it cannot open.
            }
            return null;
        }

        private static AudioFormat formatOf(AudioSink.AudioTrackConfig config, int encoding) {
            return new AudioFormat.Builder()
                .setSampleRate(config.sampleRate)
                .setChannelMask(config.channelConfig)
                .setEncoding(encoding)
                .build();
        }
    }

    /**
     * Takes float samples, runs the equalizer and plays the result. Direct outputs often accept
     * integers only, and float samples would go through the system mixer, which may resample them.
     * Both formats use 4 bytes per sample, so ExoPlayer can keep counting in its own format.
     */
    private static final class FloatTrack extends AudioTrack {
        private final boolean isInteger;
        private ParametricEqualizer.Settings settings = ParametricEqualizer.Settings.wanted;
        private final ParametricEqualizer equalizer;
        /** Finished sound that the track had no room for yet. The filters must not see it twice. */
        private ByteBuffer waiting = ByteBuffer.allocateDirect(0);
        private float[] floats = new float[0];
        private int[] integers = new int[0];

        FloatTrack(android.media.AudioAttributes attributes, AudioFormat format, int bufferSize, int sessionId) {
            super(attributes, format, bufferSize, MODE_STREAM, sessionId);
            isInteger = format.getEncoding() == AudioFormat.ENCODING_PCM_32BIT;
            equalizer = new ParametricEqualizer(format.getSampleRate(), format.getChannelCount(), settings);
        }

        @Override
        public int write(ByteBuffer samples, int size, int mode) {
            int start = samples.position();
            if (!waiting.hasRemaining()) {
                // The track takes at most one buffer at a time.
                prepare(samples, Math.min(size, getBufferSizeInFrames() * getChannelCount() * 4));
            }
            // AudioTrack moves the position of the buffer it is given.
            int written = super.write(waiting, Math.min(size, waiting.remaining()), mode);
            if (written > 0) samples.position(start + written);
            return written;
        }

        private void prepare(ByteBuffer samples, int size) {
            if (waiting.capacity() < size) {
                waiting = ByteBuffer.allocateDirect(size).order(ByteOrder.nativeOrder());
            }
            waiting.clear();
            // Arrays are several times faster than reading buffers one value at a time.
            int count = size / 4;
            if (floats.length < count) {
                floats = new float[count];
                integers = new int[count];
            }
            samples.duplicate().order(ByteOrder.nativeOrder()).asFloatBuffer().get(floats, 0, count);
            ParametricEqualizer.Settings wanted = ParametricEqualizer.Settings.wanted;
            if (wanted != settings) {
                settings = wanted;
                equalizer.apply(wanted);
            }
            equalizer.process(floats, count);
            if (isInteger) {
                for (int i = 0; i < count; i++) integers[i] = PcmConversion.floatToInteger(floats[i]);
                waiting.asIntBuffer().put(integers, 0, count);
            } else {
                waiting.asFloatBuffer().put(floats, 0, count);
            }
            waiting.limit(size);
        }

        @Override
        public void flush() {
            super.flush();
            waiting.position(waiting.limit());
            equalizer.reset();
        }
    }
}
