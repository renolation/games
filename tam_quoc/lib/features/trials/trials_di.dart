import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../daily_boss/daily_boss_di.dart';
import '../pass/pass_di.dart';
import '../puzzle/puzzle_di.dart';

/// Còn lượt hoặc có quà ở một trong các mục Thí Luyện.
final hasTrialsNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(hasBossNewsProvider) ||
      ref.watch(hasPassNewsProvider) ||
      ref.watch(hasPuzzleNewsProvider),
);
