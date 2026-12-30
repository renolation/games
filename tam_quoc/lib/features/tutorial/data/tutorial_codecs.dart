import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/tutorial_script.dart';

/// Mã các mục đã xong và đã phát quà đầu mục.
class TutorialProgress {
  const TutorialProgress({this.finished = const {}, this.started = const {}});

  final Set<String> finished;
  final Set<String> started;

  TutorialProgress copyWith({Set<String>? finished, Set<String>? started}) =>
      TutorialProgress(
        finished: finished ?? this.finished,
        started: started ?? this.started,
      );
}

const tutorialSlice = SaveSlice<TutorialProgress>(
  'tutorial',
  decode: _decode,
  encode: _encode,
);

TutorialProgress _decode(Map<String, Object?> json) => TutorialProgress(
  finished: json.readList<String>('finished').toSet(),
  started: json.readList<String>('started').toSet(),
);

Map<String, Object?> _encode(TutorialProgress progress) => {
  'finished': progress.finished.toList(),
  'started': progress.started.toList(),
};

/// Đọc `tutorial.json`; sai thì ném lỗi vì là lỗi bản dựng.
List<TutorialSection> parseTutorial(List<Object?> json) => [
  for (final raw in json.cast<Map<String, Object?>>()) _section(raw),
];

TutorialSection _section(Map<String, Object?> json) {
  final feature = json['feature'] as Map<String, Object?>?;
  final steps = (json['steps']! as List<Object?>).cast<Map<String, Object?>>();
  final prefix = json['label'] as String? ?? '';
  return TutorialSection(
    id: json['id']! as String,
    when: TutorialCondition.parse(json.readObject('when')),
    gift: Reward.fromJson(json.readObject('gift')),
    startGift: Reward.fromJson(json.readObject('startGift')),
    giftTitle: json['giftTitle'] as String?,
    giftText: json['giftText'] as String?,
    skipHeroes: json.readList<String>('skipHeroes'),
    leadsOn: json.readBool('leadsOn', fallback: false),
    feature: feature == null
        ? null
        : (
            icon: feature['icon']! as String,
            name: feature['name']! as String,
            text: feature['text']! as String,
          ),
    steps: [for (final step in steps) parseTutorialStep(step, prefix)],
  );
}

TutorialStep parseTutorialStep(Map<String, Object?> json, [String label = '']) {
  final done = json['done'] as Map<String, Object?>?;
  return TutorialStep(
    spot: json['spot'] as String? ?? '',
    text: json['text']! as String,
    label: json['label'] as String? ?? label,
    tab: json['tab'] as String?,
    route: json['route'] as String?,
    argument: json['argument'],
    done: done == null ? null : TutorialCondition.parse(done),
    when: TutorialCondition.parse(json.readObject('when')),
    opensRoute: json.readBool('open', fallback: false),
    isInfo: json.readBool('info', fallback: false),
    isPatient: json.readBool('patient', fallback: false),
    untilDone: json.readBool('until', fallback: false),
    isOptional: json.readBool('optional', fallback: false),
    waitsALittle: json.readBool('wait', fallback: false),
    trainTo: json['trainTo'] as int?,
  );
}
