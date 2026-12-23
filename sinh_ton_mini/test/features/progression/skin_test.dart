import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/constants/app_strings.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

void main() {
  test('numbers and unlock levels match the design', () {
    expect(
      [for (final skin in Skin.values) (skin.number, skin.unlockLevel)],
      [
        (1, 1),
        (2, 2),
        (3, 4),
        (4, 6),
        (5, 8),
        (6, 10),
        (7, 12),
        (8, 14),
        (9, 17),
        (10, 20),
      ],
    );
  });

  test('a skin is locked one level early and unlocked exactly on time', () {
    for (final skin in Skin.values) {
      expect(skin.isUnlockedAt(skin.unlockLevel - 1), isFalse);
      expect(skin.isUnlockedAt(skin.unlockLevel), isTrue);
    }
  });

  test('a locked skin cannot be used', () {
    const progress = PlayerProgress(totalXp: 400);
    expect(progress.useSkin(Skin.robot), progress);
    expect(progress.useSkin(Skin.ninjaCat).skin, Skin.ninjaCat);
  });

  test('counts unlocked skins and finds the next one', () {
    expect(Skin.unlockedCount(1), 1);
    expect(Skin.unlockedCount(7), 4);
    expect(Skin.nextAfter(7), Skin.astronaut);
    expect(Skin.unlockedCount(20), 10);
    expect(Skin.nextAfter(20), isNull);
  });

  test('of several new skins the one with the highest level is announced', () {
    expect(Skin.newlyUnlocked(before: 1, after: 1), isNull);
    expect(Skin.newlyUnlocked(before: 2, after: 3), isNull);
    expect(Skin.newlyUnlocked(before: 3, after: 4), Skin.robot);
    expect(Skin.newlyUnlocked(before: 1, after: 7), Skin.witch);
  });

  test('every skin has both images, a name and a bullet name', () {
    for (final skin in Skin.values) {
      expect(File(skin.characterAsset).existsSync(), isTrue);
      expect(File(skin.bulletAsset).existsSync(), isTrue);
      expect(AppStrings.skinName(skin.id), isNotEmpty);
      expect(AppStrings.skinBullet(skin.id), isNotEmpty);
    }
  });
}
