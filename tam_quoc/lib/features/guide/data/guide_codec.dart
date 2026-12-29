import '../../campaign/domain/entities/stage.dart';
import '../../tutorial/domain/entities/tutorial_script.dart';
import '../domain/entities/guide_book.dart';

/// Đọc `guide.json`; sai thì ném lỗi vì là lỗi bản dựng.
List<GuideGroup> parseGuide(
  List<Object?> json,
  TutorialStep Function(Map<String, Object?> json) parseStep,
) => [
  for (final group in json.cast<Map<String, Object?>>())
    GuideGroup(group['title']! as String, [
      for (final topic in _maps(group['topics']))
        GuideTopic(
          id: topic['id']! as String,
          title: topic['title']! as String,
          text: topic['text']! as String,
          place: switch (topic['go']) {
            final String name => GuidePlace.values.byName(name),
            _ => null,
          },
          unlockStage: _stageNumber(topic['unlock'] as String?),
          steps: _maps(topic['show'] ?? const <Object?>[])
              .map(parseStep)
              .toList(),
        ),
    ]),
];

Iterable<Map<String, Object?>> _maps(Object? list) =>
    (list! as List<Object?>).cast<Map<String, Object?>>();

/// `2-3` là ải thứ 13.
int _stageNumber(String? label) {
  if (label == null) return 0;
  final [chapter, index] = label.split('-').map(int.parse).toList();
  return (chapter - 1) * Stage.perChapter + index;
}
