import 'package:cloud_music/core/core_di.dart';
import 'package:cloud_music/core/storage/key_value_store.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/sound/domain/equalizer.dart';
import 'package:cloud_music/features/sound/domain/sound_format.dart';
import 'package:cloud_music/features/sound/domain/sound_settings.dart';
import 'package:cloud_music/features/sound/presentation/sound_labels.dart';
import 'package:cloud_music/features/sound/sound_di.dart';
import 'package:cloud_music/features/sound/domain/equalizer_filter.dart';
import 'package:cloud_music/features/sound/domain/headphone_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

const _five = EqualizerLayout(
  frequencies: [60, 230, 910, 3600, 14000],
  minDb: -15,
  maxDb: 15,
);
const _bands = EqualizerLayout.tenBands;
const _ten = EqualizerLayout(
  frequencies: [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000],
  minDb: -3,
  maxDb: 3,
);

void main() {
  group('đường chỉnh âm', () {
    test('ra đúng số dải của máy, nằm trong mức máy cho phép', () {
      for (final preset in EqualizerPreset.values) {
        expect(preset.curve.gainsFor(_five), hasLength(5));
        final gains = preset.curve.gainsFor(_ten);
        expect(gains, hasLength(10));
        expect(gains.every((g) => g >= -3 && g <= 3), isTrue);
      }
    });

    test('Flat là 0 ở mọi dải, Bass chỉ nâng tiếng trầm', () {
      expect(EqualizerPreset.flat.curve.gainsFor(_five), [0, 0, 0, 0, 0]);
      final bass = EqualizerPreset.bass.curve.gainsFor(_five);
      expect(bass.first, 6);
      expect(bass[1], inExclusiveRange(1.5, 4.5));
      expect(bass.last, 0);
    });

    test('giữa hai điểm nội suy theo log, ngoài hai đầu giữ mức cuối', () {
      const curve = EqualizerCurve({100: 0, 10000: 10});
      const layout = EqualizerLayout(
        frequencies: [50, 1000, 20000],
        minDb: -15,
        maxDb: 15,
      );
      final gains = curve.gainsFor(layout);
      expect(gains[0], 0);
      expect(gains[1], closeTo(5, 1e-9));
      expect(gains[2], 10);
    });

    test('lưu rồi đọc lại y hệt; dữ liệu hỏng thì phẳng', () {
      const curve = EqualizerCurve({60: 5, 230: -1.5});
      expect(EqualizerCurve.decode(curve.encode()).points, curve.points);
      for (final bad in [null, '', 'x', '60', '60:a', '-5:1', '60:NaN']) {
        expect(EqualizerCurve.decode(bad).points, isEmpty, reason: '$bad');
      }
    });
  });

  test('làm đều âm lượng chỉ hạ xuống, không nâng lên', () {
    expect(volumeForGain(null), 1);
    expect(volumeForGain(3), 1);
    expect(volumeForGain(-6), closeTo(0.501, 0.001));
  });

  group('cài đặt', () {
    late MemoryStore store;
    late FakeSoundOutput output;

    ProviderContainer open({
      SoundCapabilities sound = const SoundCapabilities(
        equalizer: EqualizerLayout.tenBands,
        canBoost: true,
        canSkipSilence: true,
        canUseHighResolution: true,
      ),
      double? gain,
    }) => ProviderContainer.test(
      overrides: [
        keyValueStoreProvider.overrideWithValue(store),
        soundCapabilitiesProvider.overrideWithValue(sound),
        soundOutputProvider.overrideWithValue(output),
        currentTrackProvider.overrideWithValue(track('1', gain: gain)),
      ],
    )..listen(soundSyncProvider, (_, _) {});

    setUp(() {
      store = MemoryStore();
      output = FakeSoundOutput();
    });

    test('mặc định không đụng gì tới tiếng', () {
      open();
      expect(output.last.filters, isEmpty);
      expect(output.last.boostDb, 0);
      expect(output.last.volume, 1);
      expect(output.last.skipSilence, isFalse);
    });

    test(
      'kéo một dải thì thành Custom, giữ các dải khác, còn sau khi mở lại',
      () async {
        final container = open();
        final notifier = container.read(soundProvider.notifier)
          ..selectPreset(EqualizerPreset.bass)
          ..setBand(9, 40, save: false);
        final bass = EqualizerPreset.bass.curve.gainsFor(_bands);
        final expected = [...bass.take(9), 15.0];
        expect(
          container.read(soundProvider).curve.gainsFor(_bands),
          expected.map((g) => closeTo(g, 1e-9)),
        );
        notifier
          ..setBoost(25, save: true)
          ..setSkipSilence(enabled: true)
          ..setEvenOut(enabled: true);
        await container.pump();
        expect(output.last.filters.last.hertz, 16000);
        expect(output.last.filters.last.gain, 15);
        expect(output.last.boostDb, 10);

        final again = open().read(soundProvider);
        expect(again.preset, EqualizerPreset.custom);
        expect(again.isEqualizerOn, isTrue);
        expect(
          again.curve.gainsFor(_bands),
          expected.map((g) => closeTo(g, 1e-9)),
        );
        expect(
          (again.boostDb, again.skipSilence, again.evenOut),
          (10, true, true),
        );
      },
    );

    test('tắt bộ chỉnh âm thì tiếng đi thẳng, bật lại còn nguyên', () async {
      final container = open();
      final notifier = container.read(soundProvider.notifier)
        ..selectPreset(EqualizerPreset.rock);
      await container.pump();
      expect(output.last.filters, isNotEmpty);
      expect(output.last.preampDb, isNull);
      notifier.setEqualizerOn(enabled: false);
      await container.pump();
      expect(output.last.filters, isEmpty);
      expect(container.read(soundProvider).preset, EqualizerPreset.rock);
    });

    test('Reset về phẳng và âm lượng gốc, cũng được lưu', () {
      open().read(soundProvider.notifier)
        ..setBand(0, 9, save: true)
        ..setBoost(4, save: true)
        ..reset();
      final again = open().read(soundProvider);
      expect(again.curve.gainsFor(_bands), everyElement(0));
      expect(again.boostDb, 0);
    });

    test('làm đều âm lượng theo số liệu của bài đang phát', () async {
      final container = open(gain: -6);
      container.read(soundProvider.notifier).setEvenOut(enabled: true);
      await container.pump();
      expect(output.last.volume, closeTo(0.501, 0.001));
    });

    test(
      '24-bit tắt sẵn; bật thì bộ chỉnh âm vẫn chạy, phần khác tạm dừng',
      () async {
        final container = open(gain: -6);
        final notifier = container.read(soundProvider.notifier)
          ..selectPreset(EqualizerPreset.rock)
          ..setBoost(5, save: true)
          ..setSkipSilence(enabled: true);
        await container.pump();
        expect(output.last.highResolution, isFalse);
        final before = output.last;

        notifier.setHighResolution(enabled: true);
        await container.pump();
        expect(output.last.highResolution, isTrue);
        expect(output.last.filters, before.filters);
        expect(output.last.boostDb, 0);
        expect(output.last.skipSilence, isFalse);
        expect(open().read(soundProvider).highResolution, isTrue);

        notifier.setHighResolution(enabled: false);
        await container.pump();
        expect(output.last.filters, before.filters);
        expect(output.last.boostDb, 5);
        expect(output.last.skipSilence, isTrue);
      },
    );

    test('máy không có tiếng ra 24-bit thì cài đặt cũ không bật nó', () {
      store = MemoryStore({'sound.highResolution': true});
      open(sound: SoundCapabilities.none);
      expect(output.last.highResolution, isFalse);
    });

    test('máy không có bộ chỉnh âm: cài đặt cũ không gây lỗi', () {
      store = MemoryStore({'sound.equalizer': true, 'sound.preset': 'rock'});
      final container = open(sound: SoundCapabilities.none);
      container.read(soundProvider.notifier).setBand(0, 3, save: true);
      expect(output.last.filters, isEmpty);
      expect(
        soundSummary(
          container.read(soundProvider),
          SoundCapabilities.none,
          hasGain: false,
        ),
        'Off',
      );
    });
  });

  group('nâng cấp từ bộ chỉnh âm năm dải', () {
    test('kiểu, công tắc và đường tự chỉnh còn nguyên', () {
      final store = MemoryStore({
        'sound.equalizer': true,
        'sound.preset': 'custom',
        'sound.custom': '60:6.0,230:3.0,910:0.0,3600:-2.0,14000:15.0',
      });
      final container = ProviderContainer.test(
        overrides: [
          keyValueStoreProvider.overrideWithValue(store),
          soundCapabilitiesProvider.overrideWithValue(
            const SoundCapabilities(equalizer: _bands),
          ),
        ],
      );
      final settings = container.read(soundProvider);
      expect(settings.isEqualizerOn, isTrue);
      expect(settings.preventClipping, isTrue);
      final gains = settings.curve.gainsFor(_bands);
      expect(gains[0], 6);
      expect(gains[1], closeTo(6, 0.1));
      expect(gains[3], closeTo(2.8, 0.2));
      expect(gains[5], closeTo(-0.1, 0.2));
      expect(gains[7], greaterThan(-2));
      expect(gains[9], 15);
    });
  });

  group('chừa chỗ để không vỡ tiếng', () {
    test('một bộ lọc thì đúng bằng mức nâng của nó', () {
      const peak = EqualizerFilter(FilterShape.peak, 1000, 6, 1);
      expect(highestGainOf([peak]), closeTo(6, 0.01));
      expect(
        highestGainOf([
          const EqualizerFilter(FilterShape.lowShelf, 105, 4, 0.7),
        ]),
        closeTo(4, 0.1),
      );
      expect(
        highestGainOf([
          const EqualizerFilter(FilterShape.highShelf, 8e3, 5, 0.7),
        ]),
        closeTo(5, 0.2),
      );
    });

    test('hai dải cạnh nhau cộng vào nhau, chỉ hạ thì là 0', () {
      final both = _bands.filtersFor([0, 0, 0, 0, 6, 6, 0, 0, 0, 0]);
      expect(both, hasLength(2));
      expect(highestGainOf(both), inExclusiveRange(6.5, 9));
      expect(highestGainOf(_bands.filtersFor(List.filled(10, -3))), 0);
      expect(highestGainOf([]), 0);
    });
  });

  group('cấu hình tai nghe', () {
    const file =
        'Preamp: -6.1 dB\r\n'
        'Filter 1: ON LSC Fc 105 Hz Gain -2.5 dB Q 0.70\r\n'
        'Filter 2: ON PK Fc 2750 Hz Gain 5,5 dB Q 1.41\r\n'
        'Filter 3: OFF PK Fc 100 Hz Gain 9.0 dB Q 1.00\r\n'
        'Filter 4: ON HSC Fc 10000 Hz Gain +1.0 dB Q 0.70\r\n';

    test('đọc file của AutoEq', () {
      final profile = HeadphoneProfile.parse(
        'Mira One (2024) ParametricEQ.txt',
        '\uFEFF$file',
      );
      expect(profile.name, 'Mira One (2024)');
      expect(profile.preampDb, -6.1);
      expect(profile.filters.map((f) => f.toNumbers()), [
        [1, 105, -2.5, 0.7],
        [0, 2750, 5.5, 1.41],
        [2, 10000, 1, 0.7],
      ]);
      final again = HeadphoneProfile.decodeAll(
        HeadphoneProfile.encodeAll([profile]),
      ).single;
      expect(again.name, profile.name);
      expect(again.filters.last.toNumbers(), [2, 10000, 1, 0.7]);
    });

    test('file lạ, bộ lọc không hiểu hay số vô lý thì từ chối cả file', () {
      for (final bad in [
        '',
        'hello',
        'Preamp: -6 dB',
        'GraphicEQ: 20 -1.0; 30 -2',
        'Filter 1: ON LP Fc 100 Hz',
        'Filter 1: ON PK Fc 100 Hz Gain 3 dB',
        'Filter 1: ON PK Fc 0 Hz Gain 3 dB Q 1',
        'Filter 1: ON PK Fc 100 Hz Gain 300 dB Q 1',
        'Filter 1: ON PK Fc 100 Hz Gain 3 dB Q 0',
        '${file}Filter 5: ON BP Fc 100 Hz Q 1',
        for (final _ in [1]) file * 11,
      ]) {
        expect(
          () => HeadphoneProfile.parse('x.txt', bad),
          throwsFormatException,
          reason: bad,
        );
      }
    });

    test('dữ liệu đã lưu bị hỏng thì bỏ qua', () {
      expect(HeadphoneProfile.decodeAll('{'), isEmpty);
      expect(HeadphoneProfile.decodeAll('[1, {"name": "x"}]'), isEmpty);
    });

    test(
      'nhập, dùng cùng đường tự chỉnh, còn sau khi mở lại, rồi xóa',
      () async {
        final store = MemoryStore();
        final output = FakeSoundOutput();
        final picker = FakeProfilePicker()..answer('A ParametricEQ.txt', file);
        ProviderContainer open() => ProviderContainer.test(
          overrides: [
            keyValueStoreProvider.overrideWithValue(store),
            soundCapabilitiesProvider.overrideWithValue(
              const SoundCapabilities(equalizer: _bands),
            ),
            soundOutputProvider.overrideWithValue(output),
            profileFilePickerProvider.overrideWithValue(picker),
            currentTrackProvider.overrideWithValue(null),
          ],
        )..listen(soundSyncProvider, (_, _) {});

        final container = open();
        final sound = container.read(soundProvider.notifier)
          ..setBand(0, 4, save: true);
        await container.read(headphoneProfilesProvider.notifier).import();
        await container.pump();
        expect(output.last.filters, hasLength(4));
        expect(output.last.filters.last.hertz, 31);
        expect(output.last.preampDb, isNull);
        sound.setPreventClipping(enabled: false);
        await container.pump();
        expect(output.last.preampDb, -6.1);

        // Nhập lại cùng tên thì thay, không thành hai.
        await container.read(headphoneProfilesProvider.notifier).import();
        final again = open();
        expect(again.read(headphoneProfileProvider)?.name, 'A');
        final profile = again.read(headphoneProfilesProvider).single;
        again.read(headphoneProfilesProvider.notifier).remove(profile);
        await again.pump();
        expect(output.last.filters, hasLength(1));
        expect(output.last.preampDb, 0);
        expect(open().read(headphoneProfilesProvider), isEmpty);

        picker.cancel();
        expect(
          await again.read(headphoneProfilesProvider.notifier).import(),
          isNull,
        );
      },
    );
  });

  group('dòng File và Output', () {
    final song = track('1', suffix: 'flac', bitDepth: 16, sampleRate: 44100);

    test('số đọc từ file thắng số của thư viện', () {
      expect(
        describeFile(song, const SoundFormat(sampleRate: 96000, bits: 24)),
        startsWith('FLAC, 96 kHz, 24-bit'),
      );
      expect(describeFile(song, null), startsWith('FLAC, 44.1 kHz, 16-bit'));
    });

    test('DSD đo bằng MHz', () {
      expect(describeRate(2822400), '2.8 MHz');
      expect(describeRate(5644800), '5.6 MHz');
    });

    test('không biết đủ thì không ghi gì về tiếng ra', () {
      expect(describeOutput(null), isNull);
      expect(describeOutput(const SoundFormat(bits: 24)), isNull);
      expect(describeOutput(const SoundFormat(sampleRate: 48000)), '48 kHz');
      expect(
        describeOutput(const SoundFormat(sampleRate: 48000, bits: 24)),
        '48 kHz, 24-bit',
      );
    });
  });
}
