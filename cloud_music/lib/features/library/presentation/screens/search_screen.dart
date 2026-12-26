import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/track_row.dart';
import '../../../playback/playback_di.dart';
import '../../domain/entities/album.dart';
import '../../domain/entities/search_results.dart';
import '../../library_di.dart';
import '../widgets/artist_label.dart';
import '../widgets/artist_row.dart';

final _queryProvider = NotifierProvider.autoDispose<_QueryNotifier, String>(
  _QueryNotifier.new,
);

class _QueryNotifier extends Notifier<String> {
  Timer? _timer;

  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    return '';
  }

  /// Chờ gõ xong một nhịp, để không tìm lại sau từng chữ.
  void set(String text) {
    _timer?.cancel();
    if (text.trim().isEmpty) {
      state = '';
      return;
    }
    _timer = Timer(
      const Duration(milliseconds: 150),
      () => state = text.trim(),
    );
  }
}

final _resultsProvider = FutureProvider.autoDispose<SearchResults>((ref) {
  final query = ref.watch(_queryProvider);
  // Thư viện đổi (vừa đồng bộ xong) thì tìm lại.
  ref.watch(songCountsProvider);
  return ref.watch(libraryRepositoryProvider).search(query);
});

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(_queryProvider);
    final results = ref.watch(_resultsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: AppStrings.search),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: screenPadding),
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => TextField(
                  controller: _controller,
                  onChanged: ref.read(_queryProvider.notifier).set,
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  // Chạm kết quả thì cất bàn phím. Để ô này giữ con trỏ thì đóng
                  // menu của bài là bàn phím bật lên lại.
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  decoration: InputDecoration(
                    hintText: AppStrings.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : TextButton(
                            onPressed: () {
                              _controller.clear();
                              ref.read(_queryProvider.notifier).set('');
                            },
                            child: const Text(AppStrings.clear),
                          ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: query.isEmpty
                  ? const MessageView(body: AppStrings.searchOffline)
                  : switch (results) {
                      AsyncValue(value: final value?) when value.isEmpty =>
                        MessageView(body: AppStrings.noResults(query)),
                      AsyncValue(value: final value?) => _Results(value),
                      AsyncError() => const MessageView(
                        body: AppStrings.somethingWrong,
                      ),
                      _ => const LoadingView(),
                    },
            ),
          ],
        ),
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results(this.results);

  static const _albumLimit = 4;

  final SearchResults results;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CustomScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    slivers: [
      if (results.albums.isNotEmpty) ...[
        const SliverToBoxAdapter(child: SectionTitle(AppStrings.albums)),
        SliverList.list(
          children: [
            for (final album in results.albums.take(_albumLimit))
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  screenPadding,
                  0,
                  screenPadding,
                  8,
                ),
                child: _AlbumPanel(album),
              ),
          ],
        ),
      ],
      if (results.artists.isNotEmpty) ...[
        const SliverToBoxAdapter(child: SectionTitle(AppStrings.artists)),
        SliverList.builder(
          itemCount: results.artists.length.clamp(0, _albumLimit),
          itemBuilder: (context, index) => ArtistRow(results.artists[index]),
        ),
      ],
      if (results.tracks.isNotEmpty) ...[
        const SliverToBoxAdapter(child: SectionTitle(AppStrings.songs)),
        SliverList.builder(
          itemCount: results.tracks.length,
          itemBuilder: (context, index) {
            final track = results.tracks[index];
            return TrackRow(
              track: track,
              subtitle: [
                artistLabel(track.artist),
                track.albumTitle,
              ].where((s) => s.isNotEmpty).join(', '),
              // Chỉ phát bài đã chọn: kết quả tìm kiếm không phải danh sách
              // người dùng muốn nghe hết.
              onPlay: () => unawaited(
                ref.read(playbackControllerProvider).playTracks([
                  track,
                ], label: AppStrings.search),
              ),
            );
          },
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: 16)),
    ],
  );
}

class _AlbumPanel extends StatelessWidget {
  const _AlbumPanel(this.album);

  final Album album;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(10),
    onTap: () => unawaited(
      Navigator.of(context).pushNamed(AppRoutes.album, arguments: album.key),
    ),
    child: Row(
      children: [
        CoverArt(album.cover, dimension: 64),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                album.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                [
                  artistLabel(album.artist),
                  if (album.year != null) '${album.year}',
                ].join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: context.colors.textMuted),
      ],
    ),
  );
}
