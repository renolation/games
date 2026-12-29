import 'package:flutter/widgets.dart';

import '../utils/formatters.dart';
import 'item_tile.dart';

/// Hàng các ô quà, tự xuống dòng khi hẹp.
class RewardTiles extends StatelessWidget {
  const RewardTiles(this.tiles, {this.size = 58, super.key});

  final List<TileData> tiles;
  final double size;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 10,
    runSpacing: 10,
    children: [for (final tile in tiles) ItemTile.data(tile, size: size)],
  );
}

/// Số lượng viết gọn; một món thì không cần ghi số.
String tileQuantity(int count) => count == 1 ? '' : formatCompact(count);
