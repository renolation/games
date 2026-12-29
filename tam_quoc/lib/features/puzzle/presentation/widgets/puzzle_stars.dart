import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/star_row.dart';
import '../../domain/entities/puzzle.dart';

/// Ba sao của một thế; sao chưa có thì mờ.
class PuzzleStars extends StatelessWidget {
  const PuzzleStars(this.stars, {this.size = 16, super.key});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppStrings.stars(stars),
    excludeSemantics: true,
    child: Stack(
      children: [
        Opacity(
          opacity: 0.22,
          child: StarRow(PuzzleRules.maxStars, size: size),
        ),
        StarRow(stars, size: size),
      ],
    ),
  );
}
