import 'affine2d.dart';
import 'anim_spec.dart';

/// Tư thế một khớp tại một thời điểm, trước khi ghép quanh gốc xoay của nó.
/// Thứ tự dựng biến đổi là T · R · skewX · S (trái sang phải như CSS).
class JointPose {
  const JointPose({
    this.dx = 0,
    this.dy = 0,
    this.rotDeg = 0,
    this.sx = 1,
    this.sy = 1,
    this.skewXDeg = 0,
  });

  final double dx, dy, rotDeg, sx, sy, skewXDeg;

  static const identity = JointPose();

  Affine2D toAffine() =>
      Affine2D.translate(dx, dy) *
      Affine2D.rotationDeg(rotDeg) *
      Affine2D.skewXDeg(skewXDeg) *
      Affine2D.scale(sx, sy);

  static JointPose lerp(JointPose a, JointPose b, double t) => JointPose(
    dx: _lerp(a.dx, b.dx, t),
    dy: _lerp(a.dy, b.dy, t),
    rotDeg: _lerp(a.rotDeg, b.rotDeg, t),
    sx: _lerp(a.sx, b.sx, t),
    sy: _lerp(a.sy, b.sy, t),
    skewXDeg: _lerp(a.skewXDeg, b.skewXDeg, t),
  );
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _smooth(double t) => t * t * (3 - 2 * t); // easeInOut xấp xỉ
double _easeIn(double t) => t * t;

/// Tam giác 0→1→0 theo pha [p] (0..1): đỉnh ở giữa chu kỳ.
double _tri(double p) => p < 0.5 ? p * 2 : (1 - p) * 2;

/// "Qua lại": [min] ở hai đầu, [max] ở giữa, làm mềm bằng [ease].
double _pingPong(
  double min,
  double max,
  double p,
  double Function(double) ease,
) => _lerp(min, max, ease(_tri(p)));

/// Mốc bàn chân tại pha [p], nội suy tuyến tính giữa các mốc.
(double, double, double) _foot(double p) {
  final keys = AnimSpec.footKeys;
  for (var i = 0; i < keys.length - 1; i++) {
    final (p0, dx0, dy0, r0) = keys[i];
    final (p1, dx1, dy1, r1) = keys[i + 1];
    if (p <= p1) {
      final t = (p - p0) / (p1 - p0);
      return (_lerp(dx0, dx1, t), _lerp(dy0, dy1, t), _lerp(r0, r1, t));
    }
  }
  final (_, dx, dy, r) = keys.last;
  return (dx, dy, r);
}

/// Tư thế các khớp khi di chuyển, theo pha [phase] (0..1 trên một chu kỳ dài
/// [periodD] giây). Thân và hop chạy nhanh gấp đôi (chu kỳ D/2).
Map<String, JointPose> movePoses(double phase, double periodD) {
  final half = (phase * 2) % 1; // chu kỳ D/2
  final hopLead = ((phase + AnimSpec.hopLeadSeconds / periodD) * 2) % 1;

  final (flx, fly, flr) = _foot(phase);
  final (frx, fry, frr) = _foot((phase + 0.5) % 1);

  final bodyT = _smooth(_tri(half));
  return {
    'footL': JointPose(dx: flx, dy: fly, rotDeg: flr),
    'footR': JointPose(dx: frx, dy: fry, rotDeg: frr),
    'body': JointPose(
      dy: _lerp(AnimSpec.bodyMoveYEnd, AnimSpec.bodyMoveYMid, bodyT),
      rotDeg: AnimSpec.bodyMoveRot,
      sx: _lerp(AnimSpec.bodyMoveSxEnd, AnimSpec.bodyMoveSxMid, bodyT),
      sy: _lerp(AnimSpec.bodyMoveSyEnd, AnimSpec.bodyMoveSyMid, bodyT),
    ),
    'armL': JointPose(
      rotDeg: _pingPong(AnimSpec.armMin, AnimSpec.armMax, phase, _smooth),
    ),
    'armR': JointPose(
      rotDeg: _pingPong(
        AnimSpec.armMin,
        AnimSpec.armMax,
        (phase + 0.5) % 1,
        _smooth,
      ),
    ),
    'hop': JointPose(
      dy: _lerp(AnimSpec.hopYEnd, AnimSpec.hopYMid, _smooth(_tri(hopLead))),
      rotDeg: _lerp(0, AnimSpec.hopRotMid, _smooth(_tri(hopLead))),
    ),
    'hop2': JointPose(
      dy: _lerp(AnimSpec.hop2YEnd, AnimSpec.hop2YMid, _smooth(_tri(half))),
    ),
    'sway': JointPose(
      rotDeg: _pingPong(AnimSpec.swayMin, AnimSpec.swayMax, phase, _smooth),
    ),
    'skirt': JointPose(
      skewXDeg: _pingPong(AnimSpec.skirtMin, AnimSpec.skirtMax, phase, _smooth),
    ),
    'wag': JointPose(
      rotDeg: _pingPong(AnimSpec.wagMin, AnimSpec.wagMax, phase, _smooth),
    ),
    'drumL': JointPose(
      rotDeg: _pingPong(AnimSpec.drumLMin, AnimSpec.drumLMax, phase, _easeIn),
    ),
    'drumR': JointPose(
      rotDeg: _pingPong(
        AnimSpec.drumRMin,
        AnimSpec.drumRMax,
        (phase + 0.5) % 1,
        _easeIn,
      ),
    ),
  };
}

/// Tư thế các khớp khi đứng yên, theo thời gian [tSeconds]. Thân và hop nhịp
/// theo [AnimSpec.idleD]; sway và wag đung đưa chậm gấp đôi.
Map<String, JointPose> idlePoses(double tSeconds) {
  final slow = _smooth(_tri((tSeconds / AnimSpec.idleD) % 1));
  final swayP = (tSeconds / (2 * AnimSpec.idleD)) % 1;
  return {
    'body': JointPose(
      sx: _lerp(1, AnimSpec.idleBodySx, slow),
      sy: _lerp(1, AnimSpec.idleBodySy, slow),
    ),
    'hop': JointPose(dy: _lerp(0, AnimSpec.idleHopPeak, slow)),
    'sway': JointPose(
      rotDeg: _pingPong(
        AnimSpec.idleSwayMin,
        AnimSpec.idleSwayMax,
        swayP,
        _smooth,
      ),
    ),
    'wag': JointPose(
      rotDeg: _pingPong(
        AnimSpec.idleWagMin,
        AnimSpec.idleWagMax,
        swayP,
        _smooth,
      ),
    ),
  };
}

/// Biến đổi của từng khớp lúc vẽ, trộn giữa đứng yên và di chuyển theo [moving]
/// (0 = đứng yên, 1 = chạy hết tốc độ).
Map<String, Affine2D> characterJointTransforms({
  required double movePhase,
  required double periodD,
  required double idleSeconds,
  required double moving,
}) {
  final move = movePoses(movePhase, periodD);
  final idle = idlePoses(idleSeconds);
  final keys = {...move.keys, ...idle.keys};
  final out = <String, Affine2D>{};
  for (final k in keys) {
    final pose = JointPose.lerp(
      idle[k] ?? JointPose.identity,
      move[k] ?? JointPose.identity,
      moving,
    );
    out[k] = pose.toAffine();
  }
  return out;
}

/// Chu kỳ bước theo mức di chuyển: dưới ngưỡng thì đi chậm, từ ngưỡng thì chạy.
double strideDuration(double moving) =>
    moving < AnimSpec.runThreshold ? AnimSpec.walkD : AnimSpec.runD;
