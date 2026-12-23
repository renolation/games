import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/experimental.dart';
import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show EdgeInsets;

import '../../../../core/constants/app_colors.dart';
import '../../domain/balance.dart';
import '../../../../core/audio/game_audio.dart';
import '../../../progression/domain/entities/skin.dart';
import '../../../settings/domain/game_feedback.dart';
import '../../../settings/settings_di.dart';
import '../../domain/entities/enemy_type.dart';
import '../../domain/entities/player_stats.dart';
import '../../domain/entities/run_state.dart';
import '../../domain/spawn_schedule.dart';
import '../providers/run_notifier.dart';
import 'components/arena.dart';
import 'components/auto_gun.dart';
import 'components/bullet.dart';
import 'components/enemy.dart';
import 'components/movement_joystick.dart';
import 'components/player.dart';
import 'components/xp_orb.dart';
import 'enemy_images.dart';
import 'systems/enemy_fire.dart';
import 'systems/spawn_position.dart';

class SurvivalGame extends FlameGame
    with RiverpodGameMixin, HasCollisionDetection {
  SurvivalGame({
    EdgeInsets safeArea = EdgeInsets.zero,
    Random? random,
    Skin skin = Skin.chicken,
  }) : this._(safeArea, random ?? Random(), skin);

  SurvivalGame._(this.safeArea, this._random, this.skin)
    : joystick = MovementJoystick(bottomInset: safeArea.bottom),
      _spawnSchedule = SpawnSchedule(_random);

  /// Chiều cao HUD tính từ mép dưới của tai thỏ, theo pixel màn hình.
  static const _hudHeight = 100.0;

  /// Phần màn hình bị tai thỏ và thanh điều hướng chiếm.
  final EdgeInsets safeArea;
  final Random _random;

  /// Cố định cả ván; đổi skin chỉ có hiệu lực từ ván sau.
  final Skin skin;
  late final Image characterImage;
  late final Image bulletImage;
  late final Map<EnemyType, EnemyImages> enemyImages;
  final SpawnSchedule _spawnSchedule;

  final Player player = Player();
  final MovementJoystick joystick;
  final AutoGun _gun = AutoGun();

  final _enemyPool = ComponentPool<Enemy>(
    factory: Enemy.new,
    maxSize: Balance.maxEnemies,
  );
  final _bulletPool = ComponentPool<Bullet>(factory: Bullet.new);
  final _orbPool = ComponentPool<XpOrb>(factory: XpOrb.new);

  /// Địch còn sống. Giữ riêng để tìm mục tiêu mà không phải lọc cây component.
  final List<Enemy> enemies = [];
  late final EnemyFire enemyFire = EnemyFire(world);
  PlayerStats stats = PlayerStats();
  bool _isPlaying = true;
  bool _isCoveredByAd = false;
  double _elapsed = 0;

  /// Số giây đã chơi của ván.
  double get elapsed => _elapsed;

  /// Giá trị đã đẩy sang provider; null để frame đầu của ván luôn đẩy lại.
  int? _secondsLeft;

  RunNotifier get _run => ref.read(runProvider.notifier);
  late final GameFeedback _feedback = ref.read(gameFeedbackProvider);

  @override
  Color backgroundColor() => AppColors.background;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Dùng thẳng đường dẫn asset của ảnh thay cho `assets/images/` mặc định.
    images.prefix = '';
    characterImage = await images.load(skin.characterAsset);
    bulletImage = await images.load(skin.bulletAsset);
    enemyImages = await EnemyImages.loadAll(images);
    ref.listenManual(
      runProvider.select((run) => run.stats),
      (_, next) => _applyStats(next),
      fireImmediately: true,
    );
    // Người chơi vẽ trên địch để luôn nhìn thấy mình trong đám đông.
    player.priority = 1;
    await world.addAll([Arena(), player, _gun]);
    camera.viewfinder.visibleGameSize = Vector2(
      Balance.viewWidth,
      Balance.viewHeight,
    );
    camera.follow(player, snap: true);
    _updateCameraBounds();
    await camera.viewport.add(joystick);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _updateCameraBounds();
  }

  @override
  void update(double dt) {
    joystick.readDirection(player.direction);
    _elapsed += dt;
    final secondsLeft = (Balance.runSeconds - _elapsed).ceil();
    if (secondsLeft != _secondsLeft) {
      _secondsLeft = secondsLeft;
      _run.updateClock(secondsLeft);
    }
    _spawnEnemies(dt);
    super.update(dt);
  }

  /// Đưa sân đấu về đầu ván.
  void startRun() {
    for (final enemy in enemies) {
      enemy
        ..isAlive = false
        ..removeFromParent();
    }
    enemies.clear();
    enemyFire.clear();
    world.children.query<Bullet>().forEach(world.remove);
    world.children.query<XpOrb>().forEach(world.remove);
    player.reset();
    _gun.reset();
    _spawnSchedule.reset();
    _elapsed = 0;
    _secondsLeft = null;
  }

  /// Dọn chỗ quanh người chơi để không chết lại ngay khi vừa hồi sinh.
  void revivePlayer() {
    player.makeInvulnerable(Balance.reviveInvulnerability);
    enemyFire.clear();
    for (final enemy in enemies) {
      final offset = enemy.position - player.position;
      if (offset.length >= Balance.revivePushRadius) continue;
      if (offset.isZero()) offset.setValues(0, -1);
      offset.scaleTo(Balance.revivePushRadius);
      enemy.position
        ..setFrom(player.position)
        ..add(offset);
    }
  }

  void fireAt(Enemy target) {
    final count = stats.bulletCount;
    for (var i = 0; i < count; i++) {
      world.add(
        _bulletPool.acquire()..fire(
          player.position,
          target.position,
          damage: stats.damage,
          turn: (i - (count - 1) / 2) * Balance.bulletSpread,
        ),
      );
    }
    _feedback.play(SoundEffect.shoot);
  }

  void damagePlayer(int amount) {
    _feedback
      ..play(SoundEffect.hurt)
      ..vibrate();
    _run.takeDamage(amount);
  }

  void collectXp(int amount) {
    _feedback.play(SoundEffect.pickup);
    _run.gainXp(amount);
  }

  void damageEnemy(Enemy enemy, double amount) {
    enemy.hp -= amount;
    if (enemy.hp > 0) return enemy.showHurt();
    enemy
      ..isAlive = false
      ..removeFromParent();
    enemies.remove(enemy);
    world.add(_orbPool.acquire()..drop(enemy.position, enemy.stats.xp));
    _feedback.play(SoundEffect.kill);
    _run.addKill();
  }

  /// Hiện overlay của [phase] và chỉ cho engine chạy khi đang chơi.
  void showPhase(RunPhase phase) {
    overlays
      ..removeAll([
        for (final other in RunPhase.values)
          if (other != phase) other.name,
      ])
      ..add(phase.name);
    _isPlaying = phase == RunPhase.playing;
    _syncEngine();
  }

  /// Thưởng hồi sinh được trao trước khi quảng cáo đóng, nên phải giữ game đứng
  /// yên cho tới khi người chơi nhìn lại được màn hình.
  void setCoveredByAd({required bool covered}) {
    _isCoveredByAd = covered;
    _syncEngine();
  }

  void _syncEngine() {
    if (_isPlaying && !_isCoveredByAd) {
      resumeEngine();
    } else {
      pauseEngine();
    }
  }

  void _applyStats(PlayerStats next) {
    stats = next;
    player.speed = next.moveSpeed;
    _gun.interval = next.fireInterval;
  }

  void _spawnEnemies(double dt) {
    final type = _spawnSchedule.update(
      dt,
      elapsed: _elapsed,
      alive: enemies.length,
    );
    if (type == null) return;
    final stats = Balance.enemies[type]!;
    final at = spawnPosition(_random, camera.visibleWorldRect, stats.radius);
    final enemy = _enemyPool.acquire()
      ..spawn(
        type,
        at,
        firstAttackDelay: _random.nextDouble() * stats.attack.interval,
      );
    enemies.add(enemy);
    world.add(enemy);
  }

  /// Giữ vùng nhìn trong sân, nhưng cho lùi quá mép trên và dưới một đoạn bằng
  /// phần bị HUD và cần ảo che, để người chơi sát biên vẫn nhìn thấy mình.
  ///
  /// Không dùng `considerViewport` của Flame vì nó bỏ qua zoom, nên sẽ sai trên
  /// máy có kích thước khác bản thiết kế.
  void _updateCameraBounds() {
    final zoom = camera.viewfinder.zoom;
    final visible = camera.viewport.virtualSize;
    // Màn hình rộng hơn sân thì khóa camera ở giữa.
    final insetX = min(visible.x / zoom, Balance.arenaSize) / 2;
    final insetY = min(visible.y / zoom, Balance.arenaSize) / 2;
    final topCover = (safeArea.top + _hudHeight) / zoom;
    final bottomCover = joystick.coveredHeight / zoom;
    camera.setBounds(
      Rectangle.fromLTRB(
        insetX,
        insetY - topCover,
        Balance.arenaSize - insetX,
        Balance.arenaSize - insetY + bottomCover,
      ),
    );
  }
}
