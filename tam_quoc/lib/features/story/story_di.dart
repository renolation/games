import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/entities/story_book.dart';

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final storyProvider = Provider<List<StoryChapter>>(
  (ref) => throw StateError('storyProvider must be overridden'),
);
