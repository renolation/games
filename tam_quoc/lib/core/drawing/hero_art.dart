import '../entities/hero_traits.dart';

/// Đường dẫn hình của tướng. Tướng chưa có hình riêng thì dùng hình tạm theo vai.
class HeroArt {
  const HeroArt(this._available);

  static const _folder = 'assets/battle/heroes';

  final Set<String> _available;

  String bodyOf(String heroId, HeroRole role) => _pathOf(heroId, role, '');
  String faceOf(String heroId, HeroRole role) => _pathOf(heroId, role, '_face');

  String _pathOf(String heroId, HeroRole role, String suffix) {
    final own = '$_folder/$heroId$suffix.webp';
    return _available.contains(own)
        ? own
        : '$_folder/default_${role.name}$suffix.webp';
  }
}
