// Đo độ khó tương đối của 5 bản đồ Phiêu lưu từ chính số liệu trong
// `balance.dart`. Đây là mô hình giải tích, không phải mô phỏng trận thật: nó
// tách độ khó do cân bằng (máu/sát thương quái theo bản đồ, máu trùm, tăng theo
// màn) khỏi kỹ năng điều khiển, nên so sánh giữa các bản đồ đáng tin. Chạy:
//
//   dart run tool/measure_difficulty.dart
//
// Không sửa số liệu; chỉ in ra để người chơi/chủ dự án quyết định chỉnh tay.
// ignore_for_file: avoid_print
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';

/// Loadout tham chiếu ở màn trùm (màn 10): giả định người chơi có đủ 6 vũ khí,
/// trung bình Bậc II, và +40% sát thương từ nâng cấp/đồ. Cố định cho mọi bản
/// đồ, nên khác biệt độ khó đến từ hệ số của bản đồ, không phải từ build.
const _refTierMult = 1.5; // Bậc II
const _refDamageBonus = 0.40;

double _weaponDps(WeaponType type) {
  final s = Balance.weapons[type]!;
  return s.damage *
      s.pellets /
      s.interval *
      _refTierMult *
      (1 + _refDamageBonus);
}

double get _referenceDps =>
    WeaponType.values.map(_weaponDps).reduce((a, b) => a + b);

/// Hệ số tăng ở màn 10: màn 1 là gốc, mỗi màn sau +x%.
double get _wave10Hp =>
    1 + Balance.enemyHpPercentPerWave / 100 * (Balance.waveCount - 1);
double get _wave10Damage =>
    1 + Balance.enemyDamagePercentPerWave / 100 * (Balance.waveCount - 1);

String _f(num v, [int d = 1]) => v.toStringAsFixed(d);

void main() {
  final dps = _referenceDps;
  final bossTimer = Balance.waveSeconds.last; // 60s cho màn trùm.
  final giantBase = Balance.enemies[EnemyType.giant]!;

  // Dùng bản đồ 1 làm mốc cho chỉ số độ khó.
  final base = Balance.adventureMaps.first;
  final baseBossTtk = base.bossHp / dps;
  final baseIndex = baseBossTtk * (1 + base.damageFactor * _wave10Damage);

  print('Loadout tham chiếu: 6 vũ khí Bậc II trung bình, +40% sát thương');
  print('  → DPS tham chiếu ≈ ${_f(dps)} / giây');
  print(
    'Thời gian màn trùm: ${bossTimer}s. Tăng theo màn tới màn 10: '
    'máu ×${_f(_wave10Hp, 2)}, sát thương ×${_f(_wave10Damage, 2)}',
  );
  print('');
  print(
    'Bản đồ | Máu quái× | STh× | Máu trùm | Giết trùm (s) | Lề 60s | '
    'Giết Trâu màn10 (s) | STh tới người màn10× | Chỉ số khó',
  );
  print('-' * 118);

  for (final map in Balance.adventureMaps) {
    final bossTtk = map.bossHp / dps;
    final bossMargin = bossTimer / bossTtk; // >1 là kịp hạ trùm.
    final giantTtk = giantBase.hp * map.hpFactor * _wave10Hp / dps;
    final incoming = map.damageFactor * _wave10Damage;
    final index = bossTtk * (1 + incoming) / baseIndex; // 1.0 = bản đồ 1.

    final name = _mapName(map.index);
    print(
      '${(map.index + 1)}. ${name.padRight(16)}'
      '${_f(map.hpFactor, 2).padLeft(5)} '
      '${_f(map.damageFactor, 2).padLeft(6)} '
      '${map.bossHp.toString().padLeft(9)} '
      '${_f(bossTtk).padLeft(12)} '
      '${_f(bossMargin, 2).padLeft(7)}x '
      '${_f(giantTtk).padLeft(14)} '
      '${_f(incoming, 2).padLeft(16)}x '
      '${_f(index, 2).padLeft(10)}',
    );
  }

  print('');
  print('Ghi chú:');
  print(
    '- "Lề 60s" = 60s / thời gian hạ trùm. <1,0 nghĩa là loadout tham '
    'chiếu KHÔNG kịp hạ trùm trong 60s → màn trùm quá khó.',
  );
  print(
    '- "Chỉ số khó" lấy bản đồ 1 = 1,00; gộp thời gian hạ trùm và sức ép '
    'sát thương ở màn 10.',
  );
  print(
    '- Mô hình CHƯA tính: chiêu riêng của 5 trùm, kỹ năng 4 quái riêng '
    '(nổ, lao, làm chậm, vệt lửa), né/giáp/hồi máu, và kỹ năng người chơi. '
    'Các bản đồ sau vì vậy khó hơn con số này.',
  );
}

const _names = [
  'Đồng Lúa',
  'Vườn Sầu Riêng',
  'Phố Cổ Tan Tầm',
  'Vịnh Đảo Đá',
  'Rừng Chằn Tinh',
];
String _mapName(int index) => _names[index];
