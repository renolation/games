import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/adventure_progress.dart';

void main() {
  test('only the first map is unlocked at the start', () {
    const progress = AdventureProgress();
    expect(progress.unlockedMaps, 1);
    expect(progress.isUnlocked(0), isTrue);
    expect(progress.isUnlocked(1), isFalse);
    expect(progress.isUnlocked(-1), isFalse);
  });

  test('clearing a map unlocks the next one', () {
    final progress = const AdventureProgress().clearedMap(0);
    expect(progress.unlockedMaps, 2);
    expect(progress.isUnlocked(1), isTrue);
    expect(progress.isUnlocked(2), isFalse);
  });

  test('replaying an old map does not lower the count', () {
    const progress = AdventureProgress(unlockedMaps: 3);
    expect(progress.clearedMap(0), progress);
    expect(progress.clearedMap(1), progress);
  });

  test('clearing every map stops at the last one', () {
    var progress = const AdventureProgress();
    for (var i = 0; i < Balance.mapCount; i++) {
      progress = progress.clearedMap(i);
    }
    expect(progress.unlockedMaps, Balance.mapCount);
    expect(progress.isUnlocked(Balance.mapCount - 1), isTrue);
    expect(progress.isUnlocked(Balance.mapCount), isFalse);
  });
}
