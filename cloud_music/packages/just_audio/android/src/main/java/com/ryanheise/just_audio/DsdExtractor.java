package com.ryanheise.just_audio;

import androidx.media3.common.C;
import androidx.media3.common.Format;
import androidx.media3.common.MimeTypes;
import androidx.media3.common.ParserException;
import androidx.media3.common.util.ParsableByteArray;
import androidx.media3.extractor.Extractor;
import androidx.media3.extractor.ExtractorInput;
import androidx.media3.extractor.ExtractorOutput;
import androidx.media3.extractor.PositionHolder;
import androidx.media3.extractor.SeekMap;
import androidx.media3.extractor.SeekPoint;
import androidx.media3.extractor.TrackOutput;
import java.io.IOException;

/**
 * Added to just_audio by Renolation Music. Reads DSF and uncompressed DFF files and hands out 24-bit
 * PCM at 176.4 or 192 kHz, so the rest of the player needs to know nothing about DSD.
 *
 * <p>DSF: https://dsd-guide.com/sites/default/files/white-papers/DSFFileFormatSpec_E.pdf. DFF:
 * https://www.sonicstudio.com/pdf/dsd/DSDIFF_1.5_Spec.pdf.
 */
final class DsdExtractor implements Extractor {
    /** Marks the track's label, followed by the DSD rate, for whoever describes the file. */
    static final String LABEL = "DSD ";

    private static final int DSF_MARK = 0x44534420; // "DSD "
    private static final int DFF_MARK = 0x46524D38; // "FRM8"
    private static final int DFF_BLOCK = 4096;
    private static final int BYTES_PER_SAMPLE = 3;

    private ExtractorOutput output;
    private TrackOutput track;
    private boolean isReady;

    private int channels;
    private int dsdRate;
    private int outputRate;
    private boolean isLowestBitFirst;
    /** DSF keeps a whole block per channel, DFF one byte. */
    private boolean isPlanar;
    /** Bytes of one channel in a group of blocks. */
    private int blockSize;
    private long dataStart;
    /** Valid DSD bytes of one channel. */
    private long bytesPerChannel;
    private long durationUs;

    private DsdDecimator decimator;
    private long group;
    private byte[] input;
    private byte[] pcm;

    @Override
    public boolean sniff(ExtractorInput input) throws IOException {
        ParsableByteArray head = new ParsableByteArray(16);
        if (!input.peekFully(head.getData(), 0, 16, true)) return false;
        int mark = head.readInt();
        if (mark == DSF_MARK) return head.readLittleEndianLong() == 28;
        head.setPosition(12);
        return mark == DFF_MARK && head.readInt() == DSF_MARK;
    }

    @Override
    public void init(ExtractorOutput output) {
        this.output = output;
        track = output.track(0, C.TRACK_TYPE_AUDIO);
        output.endTracks();
    }

    @Override
    public void seek(long position, long timeUs) {
        if (!isReady) return;
        group = Math.max(0, position - dataStart) / groupSize();
        decimator.reset();
    }

    @Override
    public void release() {}

    @Override
    public int read(ExtractorInput source, PositionHolder seekPosition) throws IOException {
        if (!isReady) {
            readHeader(source);
            start(source.getLength());
            return RESULT_CONTINUE;
        }
        long done = group * blockSize;
        int count = (int) Math.min(blockSize, bytesPerChannel - done);
        count -= count % decimator.step;
        if (count <= 0) return RESULT_END_OF_INPUT;
        long position = dataStart + group * groupSize();
        if (source.getPosition() != position) {
            long ahead = position - source.getPosition();
            if (ahead < 0 || ahead > 1 << 18) {
                seekPosition.position = position;
                return RESULT_SEEK;
            }
            source.skipFully((int) ahead);
        }
        // The last DSF block is padded to its full size, the last DFF one is not.
        source.readFully(input, 0, (isPlanar ? blockSize : count) * channels);
        if (isLowestBitFirst) {
            for (int i = 0; i < input.length; i++) {
                input[i] = (byte) (Integer.reverse(input[i]) >>> 24);
            }
        }
        for (int channel = 0; channel < channels; channel++) {
            decimator.process(
                channel, input, isPlanar ? channel * blockSize : channel, isPlanar ? 1 : channels, count,
                pcm, channel * BYTES_PER_SAMPLE, channels * BYTES_PER_SAMPLE);
        }
        int size = count / decimator.step * channels * BYTES_PER_SAMPLE;
        track.sampleData(new ParsableByteArray(pcm, size), size);
        track.sampleMetadata(timeUs(done), C.BUFFER_FLAG_KEY_FRAME, size, 0, null);
        group++;
        return RESULT_CONTINUE;
    }

    private long groupSize() {
        return (long) blockSize * channels;
    }

    private long timeUs(long bytes) {
        return bytes * 8 * C.MICROS_PER_SECOND / dsdRate;
    }

    private void readHeader(ExtractorInput source) throws IOException {
        ParsableByteArray mark = read(source, 4);
        if (mark.readInt() == DSF_MARK) {
            readDsf(source);
        } else {
            readDff(source);
        }
    }

    private void readDsf(ExtractorInput source) throws IOException {
        skip(source, 24);
        ParsableByteArray format = read(source, 52);
        if (format.readInt() != 0x666D7420) throw broken("no fmt chunk"); // "fmt "
        long formatSize = format.readLittleEndianLong();
        format.skipBytes(4);
        if (format.readLittleEndianInt() != 0) throw new DsdUnsupportedException("DSF format id");
        format.skipBytes(4);
        channels = format.readLittleEndianInt();
        dsdRate = format.readLittleEndianInt();
        isLowestBitFirst = format.readLittleEndianInt() == 1;
        long samples = format.readLittleEndianLong();
        blockSize = format.readLittleEndianInt();
        if (formatSize < 52 || samples <= 0) throw broken("fmt chunk");
        if (blockSize <= 0 || blockSize > 1 << 20 || blockSize % 64 != 0) throw broken("block size");
        skip(source, formatSize - 52);
        ParsableByteArray data = read(source, 12);
        if (data.readInt() != 0x64617461) throw broken("no data chunk"); // "data"
        long stored = data.readLittleEndianLong() - 12;
        isPlanar = true;
        dataStart = source.getPosition();
        checkChannels();
        bytesPerChannel = Math.min(samples / 8, stored / channels);
    }

    private void readDff(ExtractorInput source) throws IOException {
        skip(source, 12);
        while (true) {
            ParsableByteArray chunk = read(source, 12);
            int id = chunk.readInt();
            long size = chunk.readLong();
            if (size < 0) throw broken("chunk size");
            if (id == 0x50524F50) { // "PROP"
                if (size < 4 || size > 1 << 20) throw broken("PROP chunk");
                readProperties(read(source, (int) (size + (size & 1))));
            } else if (id == 0x44535420) { // "DST "
                throw new DsdUnsupportedException("DST compression");
            } else if (id == DSF_MARK) {
                blockSize = DFF_BLOCK;
                dataStart = source.getPosition();
                checkChannels();
                bytesPerChannel = size / channels;
                return;
            } else {
                skip(source, size + (size & 1));
            }
        }
    }

    private void readProperties(ParsableByteArray chunk) throws IOException {
        if (chunk.readInt() != 0x534E4420) return; // "SND "
        while (chunk.bytesLeft() >= 12) {
            int id = chunk.readInt();
            long size = chunk.readLong();
            int start = chunk.getPosition();
            if (size < 0 || size > chunk.bytesLeft()) throw broken("property size");
            if (id == 0x46532020 && size >= 4) { // "FS  "
                dsdRate = chunk.readInt();
            } else if (id == 0x43484E4C && size >= 2) { // "CHNL"
                channels = chunk.readUnsignedShort();
            } else if (id == 0x434D5052 && size >= 4 && chunk.readInt() != DSF_MARK) { // "CMPR"
                throw new DsdUnsupportedException("DFF compression");
            }
            chunk.setPosition((int) Math.min(chunk.limit(), start + size + (size & 1)));
        }
    }

    private void checkChannels() throws IOException {
        if (channels < 1) throw broken("channel count");
        if (channels > 2) throw new DsdUnsupportedException("more than two channels");
    }

    /** Works out the output once the header is known. */
    private void start(long fileLength) throws IOException {
        // DSD64, DSD128 and DSD256, and the less common ones based on 48 kHz.
        int base = dsdRate % 44100 == 0 ? 44100 : 48000;
        int multiple = dsdRate / base;
        if (dsdRate % base != 0 || (multiple != 64 && multiple != 128 && multiple != 256)) {
            throw new DsdUnsupportedException("DSD rate " + dsdRate);
        }
        outputRate = base * 4;
        decimator = new DsdDecimator(dsdRate, dsdRate / outputRate, channels);
        if (fileLength != C.LENGTH_UNSET) {
            // A file that was cut short: play what is there.
            long there = Math.max(0, fileLength - dataStart);
            bytesPerChannel = Math.min(
                bytesPerChannel, isPlanar ? there / groupSize() * blockSize : there / channels);
        }
        durationUs = timeUs(bytesPerChannel);
        input = new byte[(int) groupSize()];
        pcm = new byte[blockSize / decimator.step * channels * BYTES_PER_SAMPLE];
        track.format(new Format.Builder()
            .setContainerMimeType("audio/x-dsd")
            .setSampleMimeType(MimeTypes.AUDIO_RAW)
            .setLabel(LABEL + dsdRate)
            .setAverageBitrate(dsdRate * channels)
            .setPeakBitrate(outputRate * channels * BYTES_PER_SAMPLE * 8)
            .setMaxInputSize(pcm.length)
            .setChannelCount(channels)
            .setSampleRate(outputRate)
            .setPcmEncoding(C.ENCODING_PCM_24BIT)
            .build());
        output.seekMap(new Map());
        group = 0;
        isReady = true;
    }

    private final class Map implements SeekMap {
        @Override
        public boolean isSeekable() {
            return true;
        }

        @Override
        public long getDurationUs() {
            return durationUs;
        }

        @Override
        public SeekPoints getSeekPoints(long timeUs) {
            long last = Math.max(0, (bytesPerChannel - 1) / blockSize);
            long bytes = Math.max(0, timeUs) * dsdRate / 8 / C.MICROS_PER_SECOND;
            long index = Math.min(last, bytes / blockSize);
            SeekPoint point = pointOf(index);
            return point.timeUs >= timeUs || index == last
                ? new SeekPoints(point)
                : new SeekPoints(point, pointOf(index + 1));
        }

        private SeekPoint pointOf(long index) {
            return new SeekPoint(timeUs(index * blockSize), dataStart + index * groupSize());
        }
    }

    private static ParsableByteArray read(ExtractorInput source, int size) throws IOException {
        ParsableByteArray data = new ParsableByteArray(size);
        source.readFully(data.getData(), 0, size);
        return data;
    }

    private static void skip(ExtractorInput source, long size) throws IOException {
        while (size > 0) {
            int part = (int) Math.min(size, 1 << 30);
            source.skipFully(part);
            size -= part;
        }
    }

    private static ParserException broken(String what) {
        return ParserException.createForMalformedContainer("Broken DSD file: " + what, null);
    }
}
