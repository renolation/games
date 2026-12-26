package com.ryanheise.just_audio;

import android.content.Context;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.os.Build;
import androidx.media3.common.AudioAttributes;
import androidx.media3.common.C;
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
                    .build();
            }
        };
    }

    private static final class TrackProvider implements DefaultAudioSink.AudioTrackProvider {
        private final DefaultAudioTrackProvider standard = new DefaultAudioTrackProvider();

        @Override
        public AudioTrack getAudioTrack(
            AudioSink.AudioTrackConfig config, AudioAttributes attributes, int sessionId) {
            AudioTrack track = integerTrack(config, attributes, sessionId);
            if (track == null) track = standard.getAudioTrack(config, attributes, sessionId);
            lastTrack = new WeakReference<>(track);
            return track;
        }

        /** Null when the samples are not float or the device cannot take integers directly. */
        private static AudioTrack integerTrack(
            AudioSink.AudioTrackConfig config, AudioAttributes attributes, int sessionId) {
            if (Build.VERSION.SDK_INT < 31 || config.encoding != C.ENCODING_PCM_FLOAT) return null;
            android.media.AudioAttributes platform = attributes.getAudioAttributesV21().audioAttributes;
            try {
                AudioFormat format = new AudioFormat.Builder()
                    .setSampleRate(config.sampleRate)
                    .setChannelMask(config.channelConfig)
                    .setEncoding(AudioFormat.ENCODING_PCM_32BIT)
                    .build();
                if (!AudioTrack.isDirectPlaybackSupported(format, platform)) return null;
                AudioTrack track = new IntegerTrack(platform, format, config.bufferSize, sessionId);
                if (track.getState() == AudioTrack.STATE_INITIALIZED) return track;
                track.release();
            } catch (RuntimeException e) {
                // The standard track is used instead.
            }
            return null;
        }
    }

    /**
     * Takes float samples and plays them as integers. Direct outputs often accept integers only, and
     * float samples would go through the system mixer, which may resample them. Both formats use 4
     * bytes per sample, so ExoPlayer can keep counting in its own format.
     */
    private static final class IntegerTrack extends AudioTrack {
        private ByteBuffer converted = ByteBuffer.allocateDirect(0);
        private float[] floats = new float[0];
        private int[] integers = new int[0];

        IntegerTrack(android.media.AudioAttributes attributes, AudioFormat format, int bufferSize, int sessionId) {
            super(attributes, format, bufferSize, MODE_STREAM, sessionId);
        }

        @Override
        public int write(ByteBuffer samples, int size, int mode) {
            // The track takes at most one buffer at a time; converting more would be thrown away.
            size = Math.min(size, getBufferSizeInFrames() * getChannelCount() * 4);
            if (converted.capacity() < size) {
                converted = ByteBuffer.allocateDirect(size).order(ByteOrder.nativeOrder());
            }
            converted.clear();
            int start = samples.position();
            // Arrays are several times faster than reading buffers one value at a time.
            int count = size / 4;
            if (floats.length < count) {
                floats = new float[count];
                integers = new int[count];
            }
            samples.duplicate().order(ByteOrder.nativeOrder()).asFloatBuffer().get(floats, 0, count);
            for (int i = 0; i < count; i++) integers[i] = PcmConversion.floatToInteger(floats[i]);
            converted.asIntBuffer().put(integers, 0, count);
            converted.position(0);
            converted.limit(size);
            int written = super.write(converted, size, mode);
            // AudioTrack moves the position of the buffer it is given.
            if (written > 0) samples.position(start + written);
            return written;
        }
    }
}
