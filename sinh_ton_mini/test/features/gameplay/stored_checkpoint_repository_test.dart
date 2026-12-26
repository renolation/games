import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/gameplay/data/repositories/stored_checkpoint_repository.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/checkpoint.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/item.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/loadout.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/run_wallet.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/tier.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/upgrade_card.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

Checkpoint _sample() => Checkpoint(
  mapIndex: 2,
  wave: 4,
  skinNumber: Skin.witch.number,
  loadout: Loadout(
    character: Balance.characters[Skin.witch]!,
    weapons: [
      const Weapon(WeaponType.crossbow, Tier.three),
      const Weapon(WeaponType.dart),
    ],
    items: [const Item(ItemType.conicalHat, Tier.two)],
    upgrades: [const UpgradeCard(StatType.damage, Tier.two)],
    permanentBonus: const {StatType.maxHp: 20.0, StatType.damage: 4.0},
  ),
  wallet: const RunWallet(
    gems: 37,
    level: 5,
    xp: 3,
    pendingUpgrades: 1,
    gemRemainder: 40,
  ),
);

void main() {
  test('saves then reads back the whole run across a new repository', () {
    final store = MemoryStore();
    StoredCheckpointRepository(store).save(_sample());

    // Một repository mới đọc lại từ cùng kho, như lần mở app sau.
    final loaded = StoredCheckpointRepository(store).current;
    expect(loaded, isNotNull);
    expect((loaded!.mapIndex, loaded.wave), (2, 4));
    expect(loaded.skinNumber, Skin.witch.number);
    expect(loaded.loadout.weapons, [
      const Weapon(WeaponType.crossbow, Tier.three),
      const Weapon(WeaponType.dart),
    ]);
    expect(loaded.loadout.items, [const Item(ItemType.conicalHat, Tier.two)]);
    expect(loaded.loadout.upgrades, [
      const UpgradeCard(StatType.damage, Tier.two),
    ]);
    expect(loaded.loadout.permanentBonus, {
      StatType.maxHp: 20.0,
      StatType.damage: 4.0,
    });
    expect(loaded.wallet, _sample().wallet);
    // Nhân vật dựng lại đúng điểm mạnh của Mina Áo Dài.
    expect(
      loaded.loadout.character.groupDamage,
      Balance.characters[Skin.witch]!.groupDamage,
    );
  });

  test('clear removes the saved run', () {
    final store = MemoryStore();
    final repo = StoredCheckpointRepository(store)..save(_sample());
    repo.clear();
    expect(repo.current, isNull);
    expect(StoredCheckpointRepository(store).current, isNull);
  });

  test('a corrupt or out-of-range save reads as no run, never throws', () {
    expect(StoredCheckpointRepository(MemoryStore()).current, isNull);
    expect(
      StoredCheckpointRepository(
        MemoryStore({'run.checkpoint': 'not json at all'}),
      ).current,
      isNull,
    );
    expect(
      StoredCheckpointRepository(
        MemoryStore({'run.checkpoint': '{"map":99,"wave":4}'}),
      ).current,
      isNull,
    );
  });
}
