import 'dart:math';

/// Bộ sinh số ngẫu nhiên có hạt giống, cho cùng dãy số với `rnd()` trong
/// `docs/goc/so-lieu/luat.js`. Nhờ vậy một trận luôn diễn lại được y hệt, và
/// luật bản Dart đối chiếu được với bản JS.
///
/// Không dùng `Random(seed)` của Dart vì dãy số của nó có thể đổi theo phiên
/// bản SDK.
class GameRandom implements Random {
  GameRandom(int seed) : _state = seed & _mask;

  static const _mask = 0xFFFFFFFF;

  int _state;

  @override
  double nextDouble() {
    _state = (_state * 1664525 + 1013904223) & _mask;
    return _state / 4294967296;
  }

  @override
  int nextInt(int max) {
    RangeError.checkValueInInterval(max, 1, _mask, 'max');
    return (nextDouble() * max).floor();
  }

  @override
  bool nextBool() => nextDouble() < 0.5;
}
