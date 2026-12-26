import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../lyrics/domain/entities/lyrics.dart';
import '../../playback_di.dart';
import 'player_deck.dart';

/// Lời bài hát. Có thời gian thì chạy theo nhạc, cuộn tay thì ngừng chạy theo
/// cho tới khi bấm nút quay lại hoặc bấm vào một dòng.
class LyricsView extends ConsumerStatefulWidget {
  const LyricsView(this.lyrics, {super.key});

  final Lyrics lyrics;

  @override
  ConsumerState<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends ConsumerState<LyricsView> {
  /// Dòng đang hát nằm hơi cao hơn giữa, để thấy trước các dòng sắp tới.
  static const _anchor = 0.4;

  late final _keys = [for (final _ in widget.lyrics.lines) GlobalKey()];
  bool _isFollowing = true;

  Lyrics get _lyrics => widget.lyrics;

  int? get _current =>
      _lyrics.indexAt(ref.read(playbackPositionProvider).position);

  @override
  void initState() {
    super.initState();
    _scrollAfterLayout(isAnimated: false);
  }

  void _scrollAfterLayout({bool isAnimated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isFollowing || !_lyrics.isSynced) return;
      // Chưa tới dòng đầu, ví dụ vừa tua về đầu bài, thì về dòng đầu.
      final target = _keys[_current ?? 0].currentContext;
      if (target == null) return;
      final isStill = !isAnimated || MediaQuery.disableAnimationsOf(context);
      unawaited(
        Scrollable.ensureVisible(
          target,
          alignment: _anchor,
          duration: isStill ? Duration.zero : const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _follow() {
    setState(() => _isFollowing = true);
    _scrollAfterLayout();
  }

  /// Chỉ tay người dùng mới sinh ra hướng cuộn; lệnh cuộn của app thì không.
  bool _onUserScroll(UserScrollNotification notification) {
    if (_lyrics.isSynced &&
        _isFollowing &&
        notification.direction != ScrollDirection.idle) {
      setState(() => _isFollowing = false);
    }
    return false;
  }

  void _playFrom(LyricLine line) {
    unawaited(ref.read(playbackControllerProvider).seek(line.start));
    _follow();
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(
      playbackPositionProvider.select((p) => _lyrics.indexAt(p.position)),
    );
    ref.listen(
      playbackPositionProvider.select((p) => _lyrics.indexAt(p.position)),
      (_, _) => _scrollAfterLayout(),
    );
    return Stack(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black,
              Colors.black,
              Colors.transparent,
            ],
            stops: [0, 0.06, 0.9, 1],
          ).createShader(bounds),
          blendMode: BlendMode.dstIn,
          child: NotificationListener<UserScrollNotification>(
            onNotification: _onUserScroll,
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  PlayerDeck.side - 8,
                  24,
                  PlayerDeck.side - 8,
                  // Đủ chỗ để dòng cuối cũng lên được giữa màn.
                  box.maxHeight * (_lyrics.isSynced ? 1 - _anchor : 0.15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, line) in _lyrics.lines.indexed)
                      _Line(
                        line,
                        key: _keys[index],
                        isSynced: _lyrics.isSynced,
                        isCurrent: index == current,
                        onTap: () => _playFrom(line),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!_isFollowing)
          Positioned(
            left: PlayerDeck.side,
            right: PlayerDeck.side,
            bottom: 8,
            child: Center(
              child: SoftButton(
                icon: Icons.my_location_rounded,
                label: AppStrings.backToCurrentLine,
                onPressed: _follow,
              ),
            ),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(
    this.line, {
    super.key,
    required this.isSynced,
    required this.isCurrent,
    required this.onTap,
  });

  final LyricLine line;
  final bool isSynced;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = Theme.of(context).textTheme.headlineMedium;
    if (!isSynced) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Text(
          line.text,
          style: base?.copyWith(
            height: 1.5,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    final color = isCurrent ? colors.text : colors.textMuted;
    return Semantics(
      button: true,
      selected: isCurrent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          // Đoạn nhạc dạo không có chữ.
          child: line.text.isEmpty
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(Icons.music_note_rounded, size: 28, color: color),
                )
              : Text(
                  line.text,
                  style: base?.copyWith(
                    height: 1.2,
                    letterSpacing: -0.5,
                    fontSize: isCurrent ? 30 : 25,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w700,
                    color: color,
                  ),
                ),
        ),
      ),
    );
  }
}
