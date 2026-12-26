package com.ryanheise.just_audio;

import android.content.Context;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import androidx.media3.common.C;
import androidx.media3.common.Format;
import androidx.media3.common.MediaItem;
import androidx.media3.common.MimeTypes;
import androidx.media3.datasource.DefaultDataSource;
import androidx.media3.exoplayer.MetadataRetriever;
import androidx.media3.exoplayer.source.ProgressiveMediaSource;
import androidx.media3.exoplayer.source.TrackGroupArray;
import androidx.media3.extractor.DefaultExtractorsFactory;
import com.google.common.util.concurrent.FutureCallback;
import com.google.common.util.concurrent.Futures;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Added to just_audio by Renolation Music. A channel of its own, so the Dart side of just_audio stays
 * as published.
 */
final class SoundFormatHandler implements MethodChannel.MethodCallHandler {
    static final String CHANNEL = "com.renolation.music/sound_format";

    private final Context context;

    SoundFormatHandler(Context context) {
        this.context = context;
    }

    @Override
    public void onMethodCall(MethodCall call, MethodChannel.Result result) {
        switch (call.method) {
        case "setHighResolution":
            HighResolutionOutput.isEnabled = Boolean.TRUE.equals(call.arguments);
            result.success(null);
            break;
        case "setEqualizer":
            ParametricEqualizer.Settings.wanted = new ParametricEqualizer.Settings(
                bandsOf((List<?>) call.argument("filters")),
                (Double) call.argument("preamp"),
                ((Number) call.argument("boost")).doubleValue());
            result.success(null);
            break;
        case "output":
            result.success(HighResolutionOutput.describe());
            break;
        case "file":
            describeFile(Uri.parse((String) call.arguments), result);
            break;
        default:
            result.notImplemented();
        }
    }

    /** Four numbers for each band: type, hertz, decibels, q. */
    private static ParametricEqualizer.Band[] bandsOf(List<?> values) {
        ParametricEqualizer.Band[] bands = new ParametricEqualizer.Band[values.size() / 4];
        for (int i = 0; i < bands.length; i++) {
            bands[i] = new ParametricEqualizer.Band(
                ((Number) values.get(i * 4)).intValue(),
                ((Number) values.get(i * 4 + 1)).doubleValue(),
                ((Number) values.get(i * 4 + 2)).doubleValue(),
                ((Number) values.get(i * 4 + 3)).doubleValue());
        }
        return bands;
    }

    /** Reads the header only. Answers null when the file cannot be read. */
    private void describeFile(Uri uri, MethodChannel.Result result) {
        ProgressiveMediaSource.Factory sources = new ProgressiveMediaSource.Factory(
            new DefaultDataSource.Factory(context),
            new DsdExtractorsFactory(new DefaultExtractorsFactory()));
        Futures.addCallback(
            MetadataRetriever.retrieveMetadata(sources, MediaItem.fromUri(uri)),
            new FutureCallback<TrackGroupArray>() {
                @Override
                public void onSuccess(TrackGroupArray groups) {
                    for (int i = 0; i < groups.length; i++) {
                        Format format = groups.get(i).getFormat(0);
                        if (MimeTypes.isAudio(format.sampleMimeType)) {
                            result.success(answerOf(format));
                            return;
                        }
                    }
                    result.success(null);
                }

                @Override
                public void onFailure(Throwable error) {
                    result.success(null);
                }
            },
            new Handler(Looper.getMainLooper())::post);
    }

    private static Map<String, Object> answerOf(Format format) {
        Map<String, Object> answer = new HashMap<>();
        if (format.label != null && format.label.startsWith(DsdExtractor.LABEL)) {
            answer.put("sampleRate", Integer.parseInt(format.label.substring(DsdExtractor.LABEL.length())));
            answer.put("bits", 1);
            return answer;
        }
        if (format.sampleRate != Format.NO_VALUE) answer.put("sampleRate", format.sampleRate);
        switch (format.pcmEncoding) {
        case C.ENCODING_PCM_16BIT:
        case C.ENCODING_PCM_16BIT_BIG_ENDIAN:
            answer.put("bits", 16);
            break;
        case C.ENCODING_PCM_24BIT:
        case C.ENCODING_PCM_24BIT_BIG_ENDIAN:
            answer.put("bits", 24);
            break;
        case C.ENCODING_PCM_32BIT:
        case C.ENCODING_PCM_32BIT_BIG_ENDIAN:
        case C.ENCODING_PCM_FLOAT:
            answer.put("bits", 32);
            break;
        default:
            break;
        }
        return answer;
    }
}
