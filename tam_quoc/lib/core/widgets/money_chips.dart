import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core_di.dart';
import '../entities/game_resource.dart';
import 'resource_chip.dart';

/// Số dư hiện tại của các loại tài nguyên, đặt ở bên phải thanh tên màn.
class MoneyChips extends ConsumerWidget {
  const MoneyChips([
    this.resources = const [GameResource.gold, GameResource.jade],
    Key? key,
  ]) : super(key: key);

  final List<GameResource> resources;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, resource) in resources.indexed)
          Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : 5),
            child: ResourceChip(resource, wallet[resource]),
          ),
      ],
    );
  }
}
