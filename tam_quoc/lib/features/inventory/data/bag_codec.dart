import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/bag.dart';

const bagSlice = SaveSlice<Bag>('bag', decode: _decode, encode: _encode);

Bag _decode(Map<String, Object?> json) {
  final reward = Reward.fromJson(json.readObject('items'));
  return Bag(
    items: reward.items,
    shards: json.readObject('shards').readCounts(),
  );
}

Map<String, Object?> _encode(Bag bag) => {
  'items': Reward(items: bag.items).toJson(),
  'shards': bag.shards,
};
