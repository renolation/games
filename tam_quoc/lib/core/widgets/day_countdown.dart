import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_strings.dart';
import '../core_di.dart';
import '../time/game_day.dart';
import 'every_second.dart';

/// Còn bao lâu nữa thì tới đầu ngày [until].
class DayCountdown extends ConsumerWidget {
  const DayCountdown({required this.until, required this.builder, super.key});

  final GameDay until;
  final Widget Function(String left) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = until.daysSince(ref.watch(todayProvider)) - 1;
    final clock = ref.watch(clockProvider);
    return EverySecond(
      (_) => builder(
        AppStrings.daysHours(GameDay.untilNext(clock()) + Duration(days: days)),
      ),
    );
  }
}
