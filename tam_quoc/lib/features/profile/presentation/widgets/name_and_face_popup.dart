import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../heroes/heroes_di.dart';
import '../../domain/entities/player_name.dart';
import '../../profile_di.dart';
import '../naming_screen.dart';

Future<void> showNameAndFace(BuildContext context) => showGamePopup<void>(
  context,
  title: AppStrings.nameAndFace,
  builder: (_) => const _NameAndFace(),
);

class _NameAndFace extends ConsumerStatefulWidget {
  const _NameAndFace();

  @override
  ConsumerState<_NameAndFace> createState() => _NameAndFaceState();
}

class _NameAndFaceState extends ConsumerState<_NameAndFace> {
  late final _name = TextEditingController(
    text: ref.read(profileProvider).name,
  );
  late String _face = ref.read(profileProvider).faceId;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    ref.read(profileControllerProvider).rename(name: _name.text, faceId: _face);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final label = AppTextStyles.body.copyWith(fontSize: 18);
    return Padding(
      // Bàn phím mở lên thì vẫn cuộn tới được nút Lưu.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.displayName, style: label),
          const SizedBox(height: 6),
          NameField(_name),
          const SizedBox(height: 10),
          Text(AppStrings.faceFromHeroes, style: label),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final hero in ref.watch(rosterHeroesProvider))
                GameTap(
                  onTap: () => setState(() => _face = hero.id),
                  selected: hero.id == _face,
                  label: hero.profile.name,
                  child: HeroFace(
                    hero.id,
                    hero.profile.role,
                    hero.profile.faction,
                    size: 66,
                    isSelected: hero.id == _face,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: ListenableBuilder(
              listenable: _name,
              builder: (_, _) => GameButton(
                AppStrings.save,
                width: 160,
                onPressed: PlayerName.isValid(_name.text) ? _save : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
