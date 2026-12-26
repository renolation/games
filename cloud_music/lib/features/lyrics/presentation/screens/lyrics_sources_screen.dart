import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/note_panel.dart';
import '../../../../shared/widgets/setting_rows.dart';
import '../../../local_music/local_music_di.dart';
import '../../domain/lyrics_settings.dart';
import '../../lyrics_di.dart';

/// Tóm tắt cho dòng ở màn Cài đặt.
String lyricsSummary(LyricsSettings settings, {required bool hasServer}) {
  final onPhone = settings.embedded || settings.sidecar;
  if (settings.online) {
    return onPhone ? AppStrings.lyricsWithOnline : 'LRCLIB';
  }
  if (onPhone) return AppStrings.onThisPhone;
  return hasServer ? AppStrings.lyricsFromServer : AppStrings.soundOff;
}

class LyricsSourcesScreen extends ConsumerWidget {
  const LyricsSourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(lyricsSettingsProvider);
    final notifier = ref.read(lyricsSettingsProvider.notifier);
    final canReadSidecars = ref.watch(localMusicDeviceProvider).canReadSidecars;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            const DetailTopBar(),
            const ScreenHeader(title: AppStrings.lyrics),
            const SectionTitle(AppStrings.onThisPhone),
            SwitchRow(
              title: AppStrings.lyricsEmbedded,
              body: AppStrings.lyricsEmbeddedBody,
              value: settings.embedded,
              onChanged: (on) => notifier.setEmbedded(enabled: on),
            ),
            SwitchRow(
              title: AppStrings.lyricsSidecar,
              body: canReadSidecars
                  ? AppStrings.lyricsSidecarBody
                  : AppStrings.lyricsSidecarBlocked,
              value: canReadSidecars && settings.sidecar,
              onChanged: canReadSidecars
                  ? (on) => notifier.setSidecar(enabled: on)
                  : null,
            ),
            const SectionTitle(AppStrings.online),
            SwitchRow(
              title: AppStrings.lyricsOnline,
              body: settings.online
                  ? AppStrings.lyricsOnlineOn
                  : AppStrings.lyricsOnlineOff,
              value: settings.online,
              onChanged: (on) => notifier.setOnline(enabled: on),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(screenPadding, 12, screenPadding, 0),
              child: NotePanel(AppStrings.lyricsOnlineNote),
            ),
            const SectionTitle(AppStrings.yourServer),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                screenPadding,
                4,
                screenPadding,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.serverKinds, style: text.titleMedium),
                  Text(AppStrings.serverLyrics, style: text.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
