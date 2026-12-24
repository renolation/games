import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/weapon.dart';

/// Vũ khí mang vào ván kế tiếp. Giữ lựa chọn lần trước cho tới khi tắt app.
final firstWeaponProvider = NotifierProvider<FirstWeaponNotifier, WeaponType>(
  FirstWeaponNotifier.new,
);

class FirstWeaponNotifier extends Notifier<WeaponType> {
  @override
  WeaponType build() => WeaponType.pistol;

  void pick(WeaponType type) => state = type;
}
