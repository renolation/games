import 'dart:ui';

import 'package:flutter/services.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/drawing/hero_art.dart';
import '../../../../core/drawing/ink/ink_layers.dart';
import '../../../../core/entities/hero_traits.dart';
import '../../domain/entities/hero_profile.dart';
import 'quan_vu/quan_vu_art.dart';

/// Hình của một trận: nền, tướng có mặt, và bộ mảnh của tướng có hoạt hình
/// riêng. Nạp trước khi vào trận, bỏ khi rời trận.
class BattleArt {
  BattleArt._({
    required this.background,
    required this.effects,
    required this.quanVu,
    required this._bodies,
    required this._faces,
  });

  static const quanVuId = 'quan_vu';

  final Image background;

  /// Mây, khói, trận đồ dưới chân.
  final InkLayers effects;
  final QuanVuArt? quanVu;
  final Map<String, Image> _bodies;
  final Map<String, Image> _faces;

  Image bodyOf(HeroProfile hero) => _bodies[hero.id]!;
  Image faceOf(HeroProfile hero) => _faces[hero.id]!;

  static Future<BattleArt> load(
    AssetBundle bundle,
    HeroArt art,
    Iterable<HeroProfile> heroes,
  ) async {
    final unique = {for (final hero in heroes) hero.id: hero}.values;
    Future<Map<String, Image>> loadAll(
      String Function(String, HeroRole) pathOf,
    ) async => Map.fromEntries(
      await Future.wait([
        for (final hero in unique)
          InkLayers.loadImage(
            bundle,
            pathOf(hero.id, hero.role),
          ).then((image) => MapEntry(hero.id, image)),
      ]),
    );

    final (background, layers, bodies, faces) = await (
      InkLayers.loadImage(bundle, GameBackground.battlefield.path),
      InkLayers.load(bundle, 'assets/battle/quan_vu'),
      loadAll(art.bodyOf),
      loadAll(art.faceOf),
    ).wait;
    return BattleArt._(
      background: background,
      effects: layers,
      quanVu: unique.any((hero) => hero.id == quanVuId)
          ? QuanVuArt(layers)
          : null,
      bodies: bodies,
      faces: faces,
    );
  }

  void dispose() {
    background.dispose();
    effects.dispose();
    quanVu?.dispose();
    for (final image in [..._bodies.values, ..._faces.values]) {
      image.dispose();
    }
  }
}
