import '../domain/entities/story_book.dart';

/// Người nói là chúa công, tức người chơi.
const _lord = 'lord';

/// Đọc `story.json`; sai thì ném lỗi vì là lỗi bản dựng.
List<StoryChapter> parseStory(List<Object?> json) => [
  for (final chapter in json.cast<Map<String, Object?>>())
    StoryChapter(
      intro: chapter['intro']! as String,
      talk: [
        for (final line
            in (chapter['talk']! as List<Object?>).cast<Map<String, Object?>>())
          (
            heroId: line['by'] == _lord ? null : line['by']! as String,
            text: line['text']! as String,
          ),
      ],
      ending: chapter['ending']! as String,
    ),
];
