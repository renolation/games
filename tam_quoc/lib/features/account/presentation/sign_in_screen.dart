import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/account_strings.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ribbon_banner.dart';
import '../account_controller.dart';
import '../account_di.dart';
import '../domain/entities/account_mode.dart';
import '../domain/entities/game_server.dart';
import 'widgets/enter_game.dart';
import 'widgets/server_tile.dart';

/// Màn 152: chọn server rồi vào chơi, không cần đăng ký.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      Future.microtask(() {
        if (mounted) return ref.read(accountProvider.notifier).refresh();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    final (:server, :character) = account.target;
    return PopScope(
      canPop: false,
      child: GameScaffold(
        background: GameBackground.city,
        shade: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x260E181A), Color(0xD90E181A)],
            stops: [0.4, 0.85],
          ),
        ),
        body: Column(
          children: [
            const SizedBox(height: 16),
            const RibbonBanner(AppStrings.appName),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 60),
                child: HeroFigure('quan_vu', HeroRole.attacker),
              ),
            ),
            const SizedBox(height: 12),
            _ServerStrip(server),
            const SizedBox(height: 14),
            GameButton(
              account.isBusy
                  ? AccountStrings.connecting
                  : character == null
                  ? AccountStrings.playNow
                  : AccountStrings.enterGame,
              width: 278,
              onPressed: account.isBusy
                  ? null
                  : () => unawaited(enterGame(context, ref)),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                character == null
                    ? AccountStrings.playNowHint
                    : AccountStrings.welcomeBack(character.name),
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: AppColors.paper),
              ),
            ),
            if (ref.watch(accountModeProvider) == AccountMode.test)
              GameTap(
                onTap: () => unawaited(
                  Navigator.pushNamed(context, AppRoutes.serverTests),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    AccountStrings.tests,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.gold,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.gold,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

class _ServerStrip extends StatelessWidget {
  const _ServerStrip(this.server);

  final GameServer server;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: () => unawaited(Navigator.pushNamed(context, AppRoutes.servers)),
    label: '${server.label}. ${AccountStrings.changeServer}',
    child: Container(
      width: 300,
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xCC0E181A),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      child: Row(
        children: [
          StatusDot(server.status),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              server.label,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textOnDark,
                fontSize: 19,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            AccountStrings.changeServer,
            style: AppTextStyles.body.copyWith(color: AppColors.gold),
          ),
        ],
      ),
    ),
  );
}
