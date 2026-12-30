import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/audio/game_audio.dart';
import '../../domain/entities/battle_event.dart';
import '../../domain/entities/battle_report.dart';
import 'battle_art.dart';
import 'battle_director.dart';
import 'battle_layout.dart';
import 'battle_unit_view.dart';
import 'timed_effect.dart';

/// Phần chữ quanh trận mà màn hình cần biết.
@immutable
class BattleHud {
  const BattleHud({
    required this.round,
    required this.unit,
    required this.vitals,
    required this.upcoming,
    this.move,
  });

  final int round;

  /// Tướng đang tới lượt.
  final int unit;
  final Vitals vitals;

  /// Các tướng sẽ đánh tiếp theo.
  final List<int> upcoming;

  /// Tên ultimate đang tung; `null` khi đánh thường.
  final String? move;

  BattleHud withVitals(Vitals vitals) => BattleHud(
    round: round,
    unit: unit,
    vitals: vitals,
    upcoming: upcoming,
    move: move,
  );
}

/// Diễn lại một [BattleReport]. Không tính luật ở đây.
class BattleGame extends FlameGame {
  BattleGame({
    required this.report,
    required this.art,
    required this.audio,
    required this.onFinished,
    this.playsFilm = true,
    this.onHeavyHit,
  });

  final BattleReport report;
  final BattleArt art;
  final GameAudio audio;
  final VoidCallback onFinished;

  /// Tắt thì ultimate vào thẳng pha đánh.
  final bool playsFilm;

  /// Đòn mạnh vừa trúng, để rung máy.
  final VoidCallback? onHeavyHit;

  late final hud = ValueNotifier(
    BattleHud(
      round: 1,
      unit: 0,
      vitals: report.units.first.initial,
      upcoming: const [],
    ),
  );

  /// Đang diễn đoạn kín màn hình: màn trận ẩn phần chữ đi.
  final isFilmPlaying = ValueNotifier(false);

  final views = <BattleUnitView>[];
  final dim = DimLayer();
  late final BattleDirector director;

  /// Tốc độ diễn, không áp cho đoạn ultimate kín màn hình.
  double speed = 1;
  late final _haste = BattleDirector.hasteOf(report);

  double _shake = 0;
  double _shakeTime = 0;
  double zoom = 1;
  Offset focus = BattleLayout.focus;

  @override
  Color backgroundColor() => const Color(0xFF14292A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.center;
    for (final unit in report.units) {
      final quanVu = art.quanVu;
      views.add(
        unit.member.hero.id == BattleArt.quanVuId && quanVu != null
            ? QuanVuUnitView(unit, quanVu)
            : SpriteUnitView(unit, art.bodyOf(unit.member.hero)),
      );
    }
    director = BattleDirector();
    await world.addAll([_Battlefield(art), dim, ...views, director]);
    _placeCamera();
  }

  /// Rung khung hình, [strength] tính bằng điểm.
  void shake(double strength) {
    // Nhiều đòn sát nhau chỉ tính một.
    if (_shake < 1) onHeavyHit?.call();
    _shake = max(_shake, strength);
  }

  void skipToEnd() {
    if (isLoaded) director.skipToEnd();
  }

  @override
  void update(double dt) {
    // App vừa trở lại sau khi bị ẩn thì không nhảy cóc.
    final step = min(dt, 1 / 15);
    super.update(isFilmPlaying.value ? step : step * speed * _haste);
    for (final view in views) {
      view.isCloseUp = zoom > 1.3;
    }
    _shakeTime += step;
    _shake = _shake < 0.2 ? 0 : _shake * exp(-step * 7);
    _placeCamera();
  }

  void _placeCamera() {
    if (!hasLayout) return;
    // Zoom vào một tướng thì vẫn không để lộ mép nền.
    final halfWidth = size.x / 2 / zoom;
    final halfHeight = size.y / 2 / zoom;
    final top = BattleLayout.center.dy - size.y / 2;
    final bottom = BattleLayout.center.dy + size.y / 2;
    final x = focus.dx.clamp(
      min(halfWidth, BattleLayout.center.dx),
      max(BattleLayout.size.width - halfWidth, BattleLayout.center.dx),
    );
    final y = focus.dy.clamp(
      min(top + halfHeight, BattleLayout.center.dy),
      max(bottom - halfHeight, BattleLayout.center.dy),
    );
    camera.viewfinder
      ..zoom = zoom
      ..position = Vector2(
        x + sin(_shakeTime * 83) * _shake,
        y + cos(_shakeTime * 67) * _shake * 0.8,
      );
  }

  @override
  void onRemove() {
    audio
      ..stop(SoundEffect.quanVuFilm)
      ..stop(SoundEffect.quanVuUltimate);
    super.onRemove();
  }
}

class _Battlefield extends Component {
  _Battlefield(this._art) : super(priority: 0);

  final BattleArt _art;

  @override
  void render(Canvas canvas) {
    final image = _art.background;
    final height = max(
      BattleLayout.size.height,
      (findGame()! as BattleGame).size.y,
    );
    // Rộng hơn khung một chút để lúc rung không hở mép.
    final width = height * image.width / image.height;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(
        center: BattleLayout.center,
        width: max(width, BattleLayout.size.width) + 28,
        height: height + 28,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x24FFECBE);
    for (var slot = 1; slot <= 9; slot++) {
      for (final isEnemy in const [false, true]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: BattleLayout.home(slot, isEnemy: isEnemy),
            width: 54,
            height: 18,
          ),
          ring,
        );
      }
    }
  }
}
