package com.ryanheise.just_audio;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertThrows;
import static org.junit.Assert.assertTrue;

import androidx.media3.common.C;
import androidx.media3.common.DataReader;
import androidx.media3.common.Format;
import androidx.media3.common.util.ParsableByteArray;
import androidx.media3.extractor.DefaultExtractorInput;
import androidx.media3.extractor.Extractor;
import androidx.media3.extractor.ExtractorOutput;
import androidx.media3.extractor.PositionHolder;
import androidx.media3.extractor.SeekMap;
import androidx.media3.extractor.TrackOutput;
import java.io.ByteArrayOutputStream;
import java.io.EOFException;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import org.junit.Test;

public class DsdExtractorTest {
    private static final int DSD64 = 2822400;
    /** Not a whole number of DSF blocks. */
    private static final int BYTES = 40000;

    private static final class Song implements ExtractorOutput, TrackOutput {
        Format format;
        SeekMap seekMap;
        final ByteArrayOutputStream pcm = new ByteArrayOutputStream();
        long firstTimeUs = C.TIME_UNSET;

        @Override
        public TrackOutput track(int id, int type) {
            return this;
        }

        @Override
        public void endTracks() {}

        @Override
        public void seekMap(SeekMap seekMap) {
            this.seekMap = seekMap;
        }

        @Override
        public void format(Format format) {
            this.format = format;
        }

        @Override
        public int sampleData(DataReader input, int length, boolean allowEnd, int part) {
            throw new UnsupportedOperationException();
        }

        @Override
        public void sampleData(ParsableByteArray data, int length, int part) {
            pcm.write(data.getData(), data.getPosition(), length);
            data.skipBytes(length);
        }

        @Override
        public void sampleMetadata(long timeUs, int flags, int size, int offset, CryptoData crypto) {
            if (firstTimeUs == C.TIME_UNSET) firstTimeUs = timeUs;
        }

        double[] channel(int channel) {
            byte[] bytes = pcm.toByteArray();
            int frame = 3 * format.channelCount;
            double[] signal = new double[bytes.length / frame];
            for (int i = 0; i < signal.length; i++) signal[i] = DsdTone.sample(bytes, i * frame + channel * 3);
            return signal;
        }
    }

    private static DefaultExtractorInput inputAt(byte[] file, long position) {
        int[] at = {(int) position};
        return new DefaultExtractorInput((target, offset, length) -> {
            if (at[0] >= file.length) return C.RESULT_END_OF_INPUT;
            int count = Math.min(Math.min(length, 1000), file.length - at[0]);
            System.arraycopy(file, at[0], target, offset, count);
            at[0] += count;
            return count;
        }, position, file.length);
    }

    private static void readAll(Extractor extractor, byte[] file, long position) throws IOException {
        DefaultExtractorInput input = inputAt(file, position);
        PositionHolder holder = new PositionHolder();
        int result;
        while ((result = extractor.read(input, holder)) != Extractor.RESULT_END_OF_INPUT) {
            if (result == Extractor.RESULT_SEEK) input = inputAt(file, holder.position);
        }
    }

    private static Song play(byte[] file) throws IOException {
        Song song = new Song();
        DsdExtractor extractor = new DsdExtractor();
        assertTrue(extractor.sniff(inputAt(file, 0)));
        extractor.init(song);
        readAll(extractor, file, 0);
        return song;
    }

    private static byte[] dsf(byte[] left, byte[] right, int rate, int channels, boolean lowestBitFirst) {
        int block = 4096;
        int blocks = (left.length + block - 1) / block;
        ByteBuffer file = ByteBuffer.allocate(92 + blocks * block * channels + 10).order(ByteOrder.LITTLE_ENDIAN);
        file.put("DSD ".getBytes()).putLong(28).putLong(file.capacity()).putLong(file.capacity() - 10);
        file.put("fmt ".getBytes()).putLong(52).putInt(1).putInt(0).putInt(2).putInt(channels).putInt(rate)
            .putInt(lowestBitFirst ? 1 : 8).putLong(left.length * 8L).putInt(block).putInt(0);
        file.put("data".getBytes()).putLong(12L + blocks * block * channels);
        for (int i = 0; i < blocks; i++) {
            for (int channel = 0; channel < channels; channel++) {
                for (int j = 0; j < block; j++) {
                    int at = i * block + j;
                    byte value = at < left.length ? (channel == 0 ? left : right)[at] : 0;
                    file.put(lowestBitFirst ? (byte) (Integer.reverse(value) >>> 24) : value);
                }
            }
        }
        file.put("ID3 tag...".getBytes());
        return file.array();
    }

    private static byte[] dff(byte[] left, byte[] right, String compression) {
        ByteBuffer file = ByteBuffer.allocate(200 + left.length * 2);
        file.put("FRM8".getBytes()).putLong(file.capacity() - 12).put("DSD ".getBytes());
        file.put("FVER".getBytes()).putLong(4).putInt(0x01050000);
        file.put("PROP".getBytes()).putLong(4 + 16 + 22 + 18 + 2).put("SND ".getBytes());
        file.put("FS  ".getBytes()).putLong(4).putInt(DSD64);
        file.put("CHNL".getBytes()).putLong(10).putShort((short) 2).put("SLFTSRGT".getBytes());
        file.put("CMPR".getBytes()).putLong(7).put(compression.getBytes()).put(new byte[] {2, 'o', 'k', 0});
        file.put((compression.equals("DST ") ? "DST " : "DSD ").getBytes()).putLong(left.length * 2L);
        for (int i = 0; i < left.length; i++) file.put(left[i]).put(right[i]);
        return java.util.Arrays.copyOf(file.array(), file.position());
    }

    private static void checkTones(Song song) {
        assertEquals(176400, song.format.sampleRate);
        assertEquals(2, song.format.channelCount);
        assertEquals(C.ENCODING_PCM_24BIT, song.format.pcmEncoding);
        assertEquals(BYTES * 8 * 1000000L / DSD64, song.seekMap.getDurationUs());
        double[] left = song.channel(0);
        double[] right = song.channel(1);
        assertEquals(BYTES / 2, left.length);
        assertEquals(-6.02, DsdTone.decibels(DsdTone.levelAt(left, 176400, 1000)), 0.1);
        assertEquals(-12.04, DsdTone.decibels(DsdTone.levelAt(right, 176400, 3000)), 0.1);
        assertTrue(DsdTone.decibels(DsdTone.levelAt(left, 176400, 3000)) < -60);
        assertTrue(DsdTone.decibels(DsdTone.levelAt(right, 176400, 1000)) < -60);
    }

    private final byte[] left = DsdTone.tone(DSD64, 1000, 0.5, BYTES);
    private final byte[] right = DsdTone.tone(DSD64, 3000, 0.25, BYTES);

    @Test
    public void playsBothKindsOfFile() throws IOException {
        checkTones(play(dsf(left, right, DSD64, 2, true)));
        checkTones(play(dsf(left, right, DSD64, 2, false)));
        checkTones(play(dff(left, right, "DSD ")));
    }

    @Test
    public void playsMono() throws IOException {
        Song song = play(dsf(left, left, DSD64, 1, true));
        assertEquals(1, song.format.channelCount);
        assertEquals(-6.02, DsdTone.decibels(DsdTone.levelAt(song.channel(0), 176400, 1000)), 0.1);
    }

    @Test
    public void seekLandsOnTheSameSound() throws IOException {
        for (byte[] file : new byte[][] {dsf(left, right, DSD64, 2, true), dff(left, right, "DSD ")}) {
            Song song = new Song();
            DsdExtractor extractor = new DsdExtractor();
            extractor.init(song);
            readAll(extractor, file, 0);
            double[] whole = song.channel(0);

            SeekMap.SeekPoints points = song.seekMap.getSeekPoints(50000);
            assertTrue(points.first.timeUs <= 50000 && points.second.timeUs > 50000);
            song.pcm.reset();
            song.firstTimeUs = C.TIME_UNSET;
            extractor.seek(points.first.position, points.first.timeUs);
            readAll(extractor, file, points.first.position);
            assertEquals(points.first.timeUs, song.firstTimeUs);
            double[] rest = song.channel(0);
            int skipped = whole.length - rest.length;
            assertEquals(points.first.timeUs, skipped * 1000000L / 176400, 1);
            // The filter needs a moment to fill.
            for (int i = 100; i < rest.length; i++) assertEquals(whole[skipped + i], rest[i], 1e-7);

            song.pcm.reset();
            extractor.seek(0, 0);
            readAll(extractor, file, 0);
            assertEquals(whole.length, song.channel(0).length);
        }
    }

    @Test
    public void playsWhatIsLeftOfACutFile() throws IOException {
        byte[] file = dsf(left, right, DSD64, 2, true);
        Song song = play(java.util.Arrays.copyOf(file, 92 + 8192 * 3 + 500));
        assertEquals(3 * 2048, song.channel(0).length);
    }

    @Test
    public void saysWhatItCannotPlay() {
        assertThrows(DsdUnsupportedException.class, () -> play(dff(left, right, "DST ")));
        assertThrows(DsdUnsupportedException.class, () -> play(dsf(left, right, DSD64 * 8, 2, true)));
        assertThrows(DsdUnsupportedException.class, () -> play(dsf(left, right, DSD64, 6, true)));
    }

    @Test
    public void leavesOtherFilesAlone() throws IOException {
        assertFalse(new DsdExtractor().sniff(inputAt("RIFF....WAVEfmt ".getBytes(), 0)));
        // ExoPlayer takes this as a no.
        assertThrows(EOFException.class, () -> new DsdExtractor().sniff(inputAt("short".getBytes(), 0)));
    }
}
