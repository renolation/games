/// Một câu trong hội thoại. [heroId] là null khi người nói là chúa công.
typedef StoryLine = ({String? heroId, String text});

/// Cốt truyện của một chương: lời dẫn, hội thoại trước trùm, lời kết.
class StoryChapter {
  const StoryChapter({
    required this.intro,
    required this.talk,
    required this.ending,
  });

  final String intro;
  final List<StoryLine> talk;
  final String ending;
}
