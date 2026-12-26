package com.ryanheise.just_audio;

import android.net.Uri;
import androidx.media3.extractor.Extractor;
import androidx.media3.extractor.ExtractorsFactory;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

/** Added to just_audio by Renolation Music. Puts DSD in front of the formats ExoPlayer knows. */
final class DsdExtractorsFactory implements ExtractorsFactory {
    private final ExtractorsFactory others;

    DsdExtractorsFactory(ExtractorsFactory others) {
        this.others = others;
    }

    @Override
    public Extractor[] createExtractors() {
        return withDsd(others.createExtractors());
    }

    @Override
    public Extractor[] createExtractors(Uri uri, Map<String, List<String>> headers) {
        return withDsd(others.createExtractors(uri, headers));
    }

    private static Extractor[] withDsd(Extractor[] others) {
        Extractor[] all = Arrays.copyOf(others, others.length + 1);
        System.arraycopy(others, 0, all, 1, others.length);
        all[0] = new DsdExtractor();
        return all;
    }
}
