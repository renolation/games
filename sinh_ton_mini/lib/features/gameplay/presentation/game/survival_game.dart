import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/experimental.dart';
import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show EdgeInsets, ValueNotifier;

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/balance.dart';
import '../../../../core/audio/game_audio.dart';
import '../../../progression/domain/entities/skin.dart';
import '../../../settings/domain/game_feedback.dart';
import '../../../settings/settings_di.dart';
import '../../domain/entities/enemy_type.dart';
import '../../domain/entities/character_bonus.dart';
import '../../domain/entities/combat_stats.dart';
import '../../domain/entities/loadout.dart';
import '../../domain/entities/run_state.dart';
import '../../domain/entities/weapon.dart';
import '../../domain/regeneration.dart';
import '../../domain/rig/anim_spec.dart';
import '../../domain/rig/rig_def.dart';
import '../../domain/wave.dart';
import '../../domain/wave_spawner.dart';
import '../providers/run_notifier.dart';
import 'components/arena.dart';
import 'components/attack_effects.dart';
import 'components/boss.dart';
import 'components/bullet.dart';
import 'components/burst_effects.dart';
import 'components/level_up_burst.dart';
import 'components/enemy.dart';
import 'components/gem.dart';
import 'components/hazard.dart';
import 'components/floating_joystick.dart';
import 'components/player.dart';
import 'components/weapon_rig.dart';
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
    : joystick = FloatingJoystick(bottomInset: safeArea.bottom),
      _spawner = WaveSpawner(_random);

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

  /// Rig của muỗi (hai cánh tách lớp) và ảnh lớp theo trạng thái idle/shoot/hurt.
  late final RigDef batRig;
  late final Map<String, List<Image>> batLayers;

  /// Rig nhiều lớp của nhân vật đang dùng và ảnh của từng lớp, cùng thứ tự.
  late final RigDef playerRig;
  late final List<Image> playerLayers;

  /// Độ đậm viền đỏ mép màn khi trúng đòn (0..1); HUD vẽ, tắt dần ở update.
  final hitVignette = ValueNotifier<double>(0);

  /// Ảnh trùm theo thứ tự bản đồ.
  late final List<Image> bossImages;
  final WaveSpawner _spawner;
  final _regeneration = Regeneration();

  final Player player = Player();
  final FloatingJoystick joystick;
  final WeaponRig _rig = WeaponRig();

  final _enemyPool = ComponentPool<Enemy>(
    factory: Enemy.new,
    maxSize: Balance.maxEnemies,
  );
  final _bulletPool = ComponentPool<Bullet>(
    factory: Bullet.new,
    maxSize: Balance.maxPlayerBullets,
  );
  final _gemPool = ComponentPool<Gem>(factory: Gem.new);
  final _hazardPool = ComponentPool<Hazard>(
    factory: Hazard.new,
    maxSize: Balance.maxHazards,
  );
  final _floatPool = ComponentPool<FloatingText>(
    factory: FloatingText.new,
    maxSize: AnimSpec.floatCap,
  );

  /// Chữ nổi đang sống; giữ để giới hạn số lượng và gỡ đúng lúc.
  final floatTexts = <FloatingText>[];

  // Component chỉ rời cây ở frame sau, nên những gì còn hiệu lực trên sân được
  // giữ trong danh sách riêng.
  final List<Enemy> enemies = [];
  final List<Bullet> bullets = [];
  final Set<Gem> gems = {};
  final List<Hazard> hazards = [];

  /// Component chiêu riêng của trùm (trái nổ, cầu nước, quét lửa), dọn mỗi đợt.
  final List<Component> bossAttacks = [];
  late final EnemyFire enemyFire = EnemyFire(
    world,
    limit: Balance.maxEnemyProjectiles,
  );
  late final EnemyFire bossFire = EnemyFire(
    world,
    limit: Balance.maxBossProjectiles,
  );

  /// Trùm của đợt đang chơi, hoặc null ở các đợt thường.
  Boss? boss;
  CombatStats stats = CombatStats();
  CharacterBonus _character = const CharacterBonus();

  /// Nhân vào tốc độ đi của quái thường.
  double get enemySpeedFactor => 1 - _character.enemySlowPercent / 100;
  bool _isPlaying = true;
  bool _isCoveredByAd = false;

  Wave _wave = const Wave(1);
  double _elapsed = 0;

  // Rung màn hình (chỉ dời camera lúc vẽ).
  double _shakeFor = 0;
  double _shakeAmp = 0;
  double _shakeDuration = Balance.shakeDuration;

  // Cú zoom khi trùm xuất hiện.
  double _bossZoomFor = 0;
  double _baseZoom = 1;

  /// Giá trị đã đẩy sang provider; null để frame đầu của đợt luôn đẩy lại.
  int? _secondsLeft;

  /// 5 giây cuối đợt, ngọc trên sân nhấp nháy để nhắc sắp biến mất.
  bool get _gemsFading => _secondsLeft != null && _secondsLeft! <= 5;

  /// Ngọc có được vẽ ở frame này không; sắp hết đợt thì nhấp nháy ~3 lần/s.
  bool get gemBlinkVisible => !_gemsFading || (_elapsed * 3).floor().isEven;

  RunNotifier get _run => ref.read(runProvider.notifier);
  late final GameFeedback _feedback = ref.read(gameFeedbackProvider);

  @override
  Color backgroundColor() => AppColors.background;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Dùng thẳng đường dẫn asset thay cho tiền tố mặc định.
    images.prefix = '';
    assets.prefix = '';
    characterImage = await images.load(skin.characterAsset);
    bulletImage = await images.load(skin.bulletAsset);
    playerRig = RigDef.fromJson(await assets.readJson(skin.rigJson));
    playerLayers = [
      for (final layer in playerRig.layers)
        await images.load('${skin.rigDir}${layer.image}'),
    ];
    enemyImages = await EnemyImages.loadAll(images);
    batRig = RigDef.fromJson(
      await assets.readJson('assets/enemies/rig/bat_idle/rig.json'),
    );
    batLayers = {
      for (final state in const ['idle', 'shoot', 'hurt'])
        state: [
          for (final layer in batRig.layers)
            await images.load('assets/enemies/rig/bat_$state/${layer.image}'),
        ],
    };
    bossImages = [
      for (final path in Balance.bossAssets) await images.load(path),
    ];
    final ground = await images.load(
      Balance.groundAssets[ref.read(runProvider).mapIndex],
    );
    ref.listenManual(
      runProvider.select((run) => run.loadout),
      (_, next) => _applyLoadout(next),
      fireImmediately: true,
    );
    ref.listenManual(runProvider.select((run) => run.wallet.level), (
      previous,
      next,
    ) {
      if (previous != null && next > previous) _playLevelUp();
    });
    // Người chơi vẽ trên địch để luôn nhìn thấy mình trong đám đông.
    player.priority = 1;
    _rig.priority = 2;
    await world.addAll([Arena(ground), player, _rig]);
    startWave();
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
    _advanceWave(dt);
    super.update(dt);
    _applyShake(dt);
    _applyBossZoom(dt);
    if (hitVignette.value > 0) {
      hitVignette.value = max(0, hitVignette.value - dt / AnimSpec.hitVignette);
    }
  }

  /// Zoom vào một chút khi trùm hiện rồi giãn về bình thường. Chỉ zoom vào nên
  /// không lộ ra ngoài biên sân.
  void _applyBossZoom(double dt) {
    if (_bossZoomFor <= 0) return;
    _bossZoomFor -= dt;
    if (_bossZoomFor <= 0) {
      camera.viewfinder.zoom = _baseZoom;
      return;
    }
    final t = _bossZoomFor / Balance.bossIntroTime;
    camera.viewfinder.zoom = _baseZoom * (1 + Balance.bossIntroZoom * t);
  }

  /// Rung màn hình [amplitude] px, tắt dần trong [duration] giây. Chỉ dời
  /// camera khi vẽ; không đổi vị trí người chơi hay va chạm.
  void shake(double amplitude, {double duration = Balance.shakeDuration}) {
    // Giữ cú rung mạnh hơn đang diễn ra, không để cú nhẹ cắt ngang.
    if (_shakeFor > 0 && amplitude < _shakeAmp) return;
    _shakeAmp = amplitude;
    _shakeDuration = duration;
    _shakeFor = duration;
  }

  void _applyShake(double dt) {
    if (_shakeFor <= 0) return;
    _shakeFor -= dt;
    final decay = max(0.0, _shakeFor) / _shakeDuration;
    final amp = _shakeAmp * decay;
    camera.viewfinder.position += Vector2(
      (_random.nextDouble() * 2 - 1) * amp,
      (_random.nextDouble() * 2 - 1) * amp,
    );
  }

  void _advanceWave(double dt) {
    _elapsed += dt;
    final secondsLeft = (_wave.seconds - _elapsed).ceil();
    if (secondsLeft != _secondsLeft) {
      _secondsLeft = secondsLeft;
      _run.updateClock(secondsLeft);
    }
    switch (_wave.outcome(
      elapsed: _elapsed,
      bossDefeated: !(boss?.isAlive ?? true),
    )) {
      case WaveOutcome.ongoing:
        _spawnEnemies(dt);
        final healed = _regeneration.update(
          dt,
          stats,
          healEverySeconds: _character.healEverySeconds,
        );
        if (healed > 0) _run.heal(healed);
      case WaveOutcome.cleared:
        _clearDangers();
        final gemsLeftBehind = gems.fold<int>(0, (sum, gem) => sum + gem.value);
        _clearGems();
        _run.clearWave(gemsLeftBehind: gemsLeftBehind);
      case WaveOutcome.won:
        _feedback.vibrate();
        _run.win();
      case WaveOutcome.lost:
        _run.loseToClock();
    }
  }

  /// Hết đợt, ngọc còn trên sân biến mất; không tự bay về người chơi nữa.
  void _clearGems() {
    for (final gem in gems) {
      gem.removeFromParent();
    }
    gems.clear();
  }

  /// Xoá chữ nổi còn trên sân khi đổi đợt.
  void _clearFloatTexts() {
    for (final t in floatTexts) {
      t.removeFromParent();
    }
    floatTexts.clear();
  }

  /// Đưa sân đấu về đầu đợt mà ván đang ở.
  void startWave() {
    _clearDangers();
    _clearGems();
    _clearFloatTexts();
    final run = ref.read(runProvider);
    _wave = Wave(run.wave, map: run.map);
    _elapsed = 0;
    _secondsLeft = null;
    _spawner.reset();
    _regeneration.reset();
    player.reset();
    _rig.equip(run.loadout.weapons);
    if (_wave.isBoss) _summonBoss();
  }

  void _summonBoss() {
    final mapIndex = ref.read(runProvider).mapIndex;
    final summoned = boss = Boss()
      ..appear(
        player.position - Vector2(0, Balance.bossSpawnDistance),
        hp: _wave.bossHp.toDouble(),
        mapIndex: mapIndex,
      );
    enemies.add(summoned);
    world.add(summoned);
    _announceBoss(summoned, mapIndex);
  }

  /// Màn chào trùm: zoom nhẹ, rung, và hiện tên trùm bay lên.
  void _announceBoss(Boss summoned, int mapIndex) {
    _baseZoom = camera.viewfinder.zoom;
    _bossZoomFor = Balance.bossIntroTime;
    shake(Balance.shakeSlam, duration: 0.35);
    _feedback.vibrate();
    floatText(
      AppStrings.bossNameUpper(mapIndex),
      summoned.position - Vector2(0, summoned.size.y / 2 + 16),
      const Color(0xFFFB7185),
      22,
      rise: 18,
      life: 1.6,
    );
  }

  /// Dọn quái và mọi loại đạn khỏi sân.
  void _clearDangers() {
    for (final enemy in enemies) {
      enemy
        ..isAlive = false
        ..removeFromParent();
    }
    enemies.clear();
    boss = null;
    enemyFire.clear();
    bossFire.clear();
    for (final bullet in bullets.toList()) {
      bullet.expire();
    }
    for (final hazard in hazards) {
      hazard
        ..isActive = false
        ..removeFromParent();
    }
    hazards.clear();
    for (final attack in bossAttacks.toList()) {
      attack.removeFromParent();
    }
    bossAttacks.clear();
  }

  /// Dọn chỗ quanh người chơi để không chết lại ngay khi vừa hồi sinh.
  void revivePlayer() {
    player.makeInvulnerable(Balance.reviveInvulnerability);
    enemyFire.clear();
    bossFire.clear();
    boss?.cancelLeap();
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

  /// Địch gần [from] nhất trong khoảng [within], bỏ qua những con trong
  /// [except].
  Enemy? nearestEnemy(
    Vector2 from, {
    required double within,
    List<Enemy> except = const [],
  }) {
    Enemy? nearest;
    var best = within * within;
    for (final enemy in enemies) {
      final distance = enemy.position.distanceToSquared(from);
      if (distance <= best && !except.contains(enemy)) {
        best = distance;
        nearest = enemy;
      }
    }
    return nearest;
  }

  /// Dùng [weapon] đánh [target]. Đòn xuất phát từ [from], chỗ vẽ vũ khí.
  void attack(Weapon weapon, {required Vector2 from, required Enemy target}) {
    switch (weapon.spec.group) {
      case WeaponGroup.gun || WeaponGroup.thrown:
        _shoot(weapon, from, target);
      case WeaponGroup.magic:
        _strikeLightning(weapon, from, target);
      case WeaponGroup.melee:
        _slash(weapon, target);
    }
    _feedback.play(SoundEffect.shoot);
  }

  void _shoot(Weapon weapon, Vector2 from, Enemy target) {
    final count = weapon.spec.pellets;
    for (var i = 0; i < count; i++) {
      if (bullets.length >= Balance.maxPlayerBullets) return;
      final bullet = _bulletPool.acquire()
        ..fire(
          weapon,
          from: from,
          target: target.position,
          damage: stats.weaponDamage(weapon),
          range: stats.weaponRange(weapon),
          turn: (i - (count - 1) / 2) * Balance.pelletSpread,
        );
      bullets.add(bullet);
      world.add(bullet);
    }
  }

  void _strikeLightning(Weapon weapon, Vector2 from, Enemy target) {
    final struck = [target];
    while (struck.length <= weapon.spec.chain) {
      final next = nearestEnemy(
        struck.last.position,
        within: Balance.chainRadius,
        except: struck,
      );
      if (next == null) break;
      struck.add(next);
    }
    world.add(
      LightningEffect([from, for (final enemy in struck) enemy.position]),
    );
    for (final enemy in struck) {
      hitEnemy(enemy, stats.weaponDamage(weapon), group: weapon.spec.group);
    }
  }

  void _slash(Weapon weapon, Enemy target) {
    final center = player.position;
    final aim = target.position - center;
    if (aim.isZero()) aim.setValues(0, -1);
    final range = stats.weaponRange(weapon);
    world.add(
      SlashEffect(
        center: center,
        angle: atan2(aim.y, aim.x),
        halfAngle: Balance.slashHalfAngle,
        radius: range,
      ),
    );
    final offset = Vector2.zero();
    for (final enemy in enemies.toList()) {
      offset
        ..setFrom(enemy.position)
        ..sub(center);
      if (offset.length > range) continue;
      if (!offset.isZero() && aim.angleTo(offset) > Balance.slashHalfAngle) {
        continue;
      }
      enemy.knockBack(center);
      hitEnemy(enemy, stats.weaponDamage(weapon), group: weapon.spec.group);
    }
  }

  void damagePlayer(double amount) {
    if (stats.dodges(_random)) return;
    _feedback
      ..play(SoundEffect.hurt)
      ..vibrate();
    player.flashHit();
    shake(Balance.shakeHit);
    hitVignette.value = 1;
    _run.takeDamage(stats.damageTaken(amount));
  }

  /// Sát thương đều của vùng nguy hiểm: không báo âm thanh, giáp vẫn giảm.
  void burnPlayer(double amount) {
    if (player.isInvulnerable) return;
    _run.takeDamage(stats.damageTaken(amount));
  }

  /// Quái tự biến mất (Sầu Riêng nổ), không tính hạ và không rơi ngọc.
  void despawnEnemy(Enemy enemy) {
    if (!enemy.isAlive) return;
    enemy
      ..isAlive = false
      ..removeFromParent();
    enemies.remove(enemy);
  }

  void spawnHazard(
    Vector2 at, {
    required HazardKind kind,
    required double radius,
    required double dps,
    required double duration,
  }) {
    final hazard = _hazardPool.acquire()
      ..ignite(at, kind: kind, radius: radius, dps: dps, duration: duration);
    hazards.add(hazard);
    world.add(hazard);
  }

  void despawnHazard(Hazard hazard) {
    if (hazards.remove(hazard)) hazard.removeFromParent();
  }

  /// Nguồn ngẫu nhiên dùng chung (trùm rải chiêu).
  Random get random => _random;

  void addBossAttack(Component attack) {
    bossAttacks.add(attack);
    world.add(attack);
  }

  void endBossAttack(Component attack) {
    if (bossAttacks.remove(attack)) attack.removeFromParent();
  }

  /// Trùm dậm xuống [center]: trúng khi người chơi còn chạm vào vòng báo.
  void slamPlayer(Vector2 center) {
    // Cú dậm rung đất dù người chơi có trúng hay không.
    shake(Balance.shakeSlam, duration: 0.3);
    const reach = Balance.bossSlamRadius + Balance.playerRadius;
    if (player.isInvulnerable) return;
    if (player.position.distanceTo(center) >= reach) return;
    player.takeHit(Balance.bossSlamDamage, from: center);
  }

  void collectGem(Gem gem) {
    if (!gems.remove(gem)) return;
    floatText(
      '+${gem.value}',
      gem.position,
      AppColors.xp,
      AnimSpec.floatGemSize,
    );
    gem.removeFromParent();
    player.bulge();
    _feedback.play(SoundEffect.pickup);
    _run.collectGems(gem.value);
  }

  /// Chữ nổi lấy từ pool; bỏ qua khi đã chạm trần để không ngập màn.
  void floatText(
    String text,
    Vector2 at,
    Color color,
    double fontSize, {
    double rise = AnimSpec.floatRise,
    double life = AnimSpec.floatLife,
  }) {
    if (floatTexts.length >= AnimSpec.floatCap) return;
    final t = _floatPool.acquire()
      ..show(
        text,
        at: at,
        color: color,
        fontSize: fontSize,
        rise: rise,
        life: life,
      );
    floatTexts.add(t);
    world.add(t);
  }

  void dropGem(Vector2 at, int value) {
    final gem = _gemPool.acquire()..drop(at, value);
    gems.add(gem);
    world.add(gem);
  }

  /// Một lần trúng đòn: xét chí mạng, hút máu rồi trừ máu quái. [group] là nhóm
  /// vũ khí ra đòn, để đếm cho nhiệm vụ "hạ quái bằng một nhóm".
  void hitEnemy(Enemy enemy, double damage, {WeaponGroup? group}) {
    if (!enemy.canBeHit) return;
    if (stats.stealsLife(_random)) _run.heal(1);
    final crit = stats.isCritical(_random);
    final dealt = crit ? damage * Balance.critMultiplier : damage;
    enemy.hp -= dealt;
    if (_feedback.showDamageNumbers) {
      floatText(
        crit ? '${dealt.round()}!' : dealt.round().toString(),
        enemy.position - Vector2(0, enemy.stats.radius),
        Color(crit ? AnimSpec.dmgCritColor : AnimSpec.dmgNormalColor),
        crit ? AnimSpec.dmgCritSize : AnimSpec.dmgNormalSize,
      );
    }
    if (enemy == boss) _run.updateBossHp(enemy.hp);
    if (enemy.hp > 0) return enemy.showHurt();
    world.add(
      DeathPop(
        center: enemy.position,
        radius: enemy.stats.radius,
        color: const Color(0xFFFFE8C7),
        random: _random,
      ),
    );
    // Quái hết máu thì ngừng gây hại và bị nhắm ngay; hình chơi nốt cú nén/giãn.
    enemy.die();
    enemies.remove(enemy);
    if (enemy.stats.gems > 0) dropGem(enemy.position, enemy.stats.gems);
    _feedback.play(SoundEffect.kill);
    _run.addKill(group);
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

  /// Lên cấp giữa đợt: người chơi nhảy lên, vòng sáng vàng với cánh sen và lá
  /// toả ra, chữ "LÊN CẤP" và một nhịp rung.
  void _playLevelUp() {
    player.jump();
    world.add(LevelUpBurst(center: player.position.clone()));
    floatText(
      AppStrings.levelUpBurst,
      player.position - Vector2(0, Balance.playerRadius + 12),
      const Color(0xFFFFD60A),
      15,
      rise: 34,
      life: 0.8,
    );
    _feedback.vibrate();
  }

  void _applyLoadout(Loadout next) {
    _character = next.character;
    stats = next.stats;
    player.speed = stats.moveSpeed;
  }

  void _spawnEnemies(double dt) {
    final type = _spawner.update(dt, wave: _wave, alive: enemies.length);
    if (type == null) return;
    final stats = Balance.enemies[type]!;
    final at = spawnPosition(_random, camera.visibleWorldRect, stats.radius);
    final enemy = _enemyPool.acquire()
      ..spawn(
        type,
        at,
        wave: _wave,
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
