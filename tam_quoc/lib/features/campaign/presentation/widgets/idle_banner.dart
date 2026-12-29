import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/entities/game_feature.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/game_toast.dart';
import '../../../../core/widgets/lock_icon.dart';
import '../../../../core/widgets/news_dot.dart';
import '../../campaign_di.dart';
import '../../domain/entities/stage.dart';
import '../idle_popup.dart';

/// Lá cờ treo máy, đếm thời gian đã tích.
class IdleBanner extends ConsumerStatefulWidget {
  const IdleBanner({super.key});

  static const size = Size(76, 116);

  @override
  ConsumerState<IdleBanner> createState() => _IdleBannerState();
}

class _IdleBannerState extends ConsumerState<IdleBanner> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = ref.watch(featureOpenProvider(GameFeature.idle));
    // Nghe tiến trình để cờ về 0 ngay sau khi nhận.
    ref.watch(campaignProvider);
    final store = ref.watch(campaignControllerProvider).idleStore();
    final text = AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      fontSize: 14,
      height: 1.15,
      shadows: AppTextStyles.inkOutline,
    );
    return GameTap(
      onTap: () => isOpen
          ? unawaited(showIdlePopup(context))
          : showGameToast(
              context,
              AppStrings.lockedFeature(
                AppStrings.idle,
                Stage.labelOf(GameFeature.idle.unlockStage),
              ),
            ),
      label: AppStrings.idle,
      child: SizedBox.fromSize(
        size: IdleBanner.size,
        child: CustomPaint(
          painter: _FlagPainter(isOpen: isOpen),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 16,
                child: isOpen
                    ? const GameIconView(GameIcon.chest, size: 44)
                    : const LockIcon(size: 36),
              ),
              Positioned(
                top: 62,
                child: Column(
                  children: [
                    Text(AppStrings.idleBanner, style: text),
                    if (isOpen) Text(formatCountdown(store.time), style: text),
                  ],
                ),
              ),
              if (isOpen && store.time >= store.capacity * 0.75)
                const Positioned(right: -4, top: -4, child: NewsDot()),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter({required this.isOpen});

  final bool isOpen;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    Path flag(double inset) => Path()
      ..moveTo(inset, inset)
      ..lineTo(w - inset, inset)
      ..lineTo(w - inset, h - 18 - inset / 2)
      ..lineTo(w / 2, h - inset * 1.4)
      ..lineTo(inset, h - 18 - inset / 2)
      ..close();
    final line = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawPath(
        flag(0),
        Paint()
          ..color = isOpen ? const Color(0xFF2F5D86) : const Color(0xFF4B4B45),
      )
      ..drawPath(
        flag(5),
        line
          ..color = AppColors.gold
          ..strokeWidth = 2,
      )
      ..drawPath(
        flag(0),
        line
          ..color = AppColors.ink
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(_FlagPainter oldDelegate) => oldDelegate.isOpen != isOpen;
}
