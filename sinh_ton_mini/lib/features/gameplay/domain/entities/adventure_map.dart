import 'enemy_type.dart';

/// Một bản đồ của chế độ Phiêu lưu. Mỗi bản đồ có 10 màn; màn cuối là trùm.
///
/// [hpFactor] và [damageFactor] nhân vào máu và sát thương của mọi quái thường
/// trong bản đồ (chồng lên mức tăng theo đợt). [bossHp] là máu trùm của bản đồ,
/// không nhân theo đợt. Bản đồ 1 dùng hệ số 1,0 nên giữ y như chế độ đợt quái.
class AdventureMap {
  const AdventureMap({
    required this.index,
    required this.hpFactor,
    required this.damageFactor,
    required this.bossHp,
    this.specialEnemy,
  });

  /// Thứ tự bản đồ, đếm từ 0.
  final int index;
  final double hpFactor;
  final double damageFactor;
  final double bossHp;

  /// Quái riêng của bản đồ, xuất hiện từ màn 3. null ở bản đồ 1.
  final EnemyType? specialEnemy;

  /// Số thứ tự hiển thị cho người chơi, đếm từ 1.
  int get number => index + 1;

  double scaledHp(double base) => base * hpFactor;
  double scaledDamage(double base) => base * damageFactor;
}
