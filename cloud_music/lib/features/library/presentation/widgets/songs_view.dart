import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/track_row.dart';
import '../../../playback/playback_di.dart';
import '../../library_di.dart';

class SongsView extends ConsumerWidget {
  const SongsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(songsProvider).value;
    if (songs == null) return const LoadingView();
    if (songs.isEmpty) return const SizedBox.shrink();
    return Scrollbar(
      child: ListView.builder(
        key: const PageStorageKey('songs'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        // Đo một dòng rồi áp cho cả danh sách, để cuộn nhanh 10.000 bài.
        prototypeItem: TrackRow(track: songs.first, onPlay: () {}),
        itemCount: songs.length,
        itemBuilder: (context, index) => TrackRow(
          track: songs[index],
          onPlay: () => unawaited(
            ref
                .read(playbackControllerProvider)
                .playTracks(songs, label: AppStrings.songs, startAt: index),
          ),
        ),
      ),
    );
  }
}
