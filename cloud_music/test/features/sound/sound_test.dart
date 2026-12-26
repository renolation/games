import 'package:cloud_music/core/core_di.dart';
import 'package:cloud_music/core/storage/key_value_store.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/sound/data/channel_sound_probe.dart';
import 'package:cloud_music/features/sound/domain/equalizer.dart';
import 'package:cloud_music/features/sound/domain/sound_output.dart';
import 'package:cloud_music/features/sound/domain/sound_settings.dart';
import 'package:cloud_music/features/sound/presentation/sound_labels.dart';
import 'package:cloud_music/features/sound/sound_di.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

const _five = EqualizerLayout(
  frequencies: [60, 230, 910, 3600, 14000],
  minDb: -15,
  maxDb: 15,
);
const _ten = EqualizerLayout(
  frequencies: [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000],
  minDb: -3,
  maxDb: 3,
);

class _Output implements SoundOutput {
  final profiles = <SoundProfile>[];
  SoundProfile get last => profiles.last;

  @override
  Future<void> applySound(SoundProfile profile) async => profiles.add(profile);
}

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

  test('đọc số liệu máy trả về, bỏ số vô lý', () {
    final good = layoutOf({
      'frequencies': [60.0, 230, 910],
      'minDb': -15.0,
      'maxDb': 15,
    });
    expect(good?.frequencies, [60, 230, 910]);
    for (final bad in <Object?>[
      null,
      <String, Object>{},
      {'frequencies': <double>[], 'minDb': -15, 'maxDb': 15},
      {
        'frequencies': [230, 60],
        'minDb': -15,
        'maxDb': 15,
      },
      {
        'frequencies': [60],
        'minDb': 0,
        'maxDb': 0,
      },
    ]) {
      expect(layoutOf(bad), isNull, reason: '$bad');
    }
  });

  test('làm đều âm lượng chỉ hạ xuống, không nâng lên', () {
    expect(volumeForGain(null), 1);
    expect(volumeForGain(3), 1);
    expect(volumeForGain(-6), closeTo(0.501, 0.001));
  });

  group('cài đặt', () {
    late MemoryStore store;
    late _Output output;

    ProviderContainer open({
      SoundCapabilities sound = const SoundCapabilities(
        equalizer: _five,
        canBoost: true,
        canSkipSilence: true,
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
      output = _Output();
    });

    test('mặc định không đụng gì tới tiếng', () {
      open();
      expect(output.last.bandGains, isNull);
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
          ..setBand(4, 40, save: false);
        final bass = EqualizerPreset.bass.curve.gainsFor(_five);
        final expected = [...bass.take(4), 15.0];
        expect(
          container.read(soundProvider).curve.gainsFor(_five),
          expected.map((g) => closeTo(g, 1e-9)),
        );
        notifier
          ..setBoost(25, save: true)
          ..setSkipSilence(enabled: true)
          ..setEvenOut(enabled: true);
        await container.pump();
        expect(output.last.bandGains?.last, 15);
        expect(output.last.boostDb, 10);

        final again = open().read(soundProvider);
        expect(again.preset, EqualizerPreset.custom);
        expect(again.isEqualizerOn, isTrue);
        expect(
          again.curve.gainsFor(_five),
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
      expect(output.last.bandGains, isNotNull);
      notifier.setEqualizerOn(enabled: false);
      await container.pump();
      expect(output.last.bandGains, isNull);
      expect(container.read(soundProvider).preset, EqualizerPreset.rock);
    });

    test('Reset về phẳng và âm lượng gốc, cũng được lưu', () {
      open().read(soundProvider.notifier)
        ..setBand(0, 9, save: true)
        ..setBoost(4, save: true)
        ..reset();
      final again = open().read(soundProvider);
      expect(again.curve.gainsFor(_five), [0, 0, 0, 0, 0]);
      expect(again.boostDb, 0);
    });

    test('làm đều âm lượng theo số liệu của bài đang phát', () async {
      final container = open(gain: -6);
      container.read(soundProvider.notifier).setEvenOut(enabled: true);
      await container.pump();
      expect(output.last.volume, closeTo(0.501, 0.001));
    });

    test('máy không có bộ chỉnh âm: cài đặt cũ không gây lỗi', () {
      store = MemoryStore({'sound.equalizer': true, 'sound.preset': 'rock'});
      final container = open(sound: SoundCapabilities.none);
      container.read(soundProvider.notifier).setBand(0, 3, save: true);
      expect(output.last.bandGains, isNull);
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
}
