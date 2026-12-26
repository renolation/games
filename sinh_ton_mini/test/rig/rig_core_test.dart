import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/affine2d.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/anim_spec.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/character_pose.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/rig_def.dart';

void expectAffine(Affine2D got, Affine2D want, {double tol = 1e-9}) {
  expect(got.a, closeTo(want.a, tol));
  expect(got.b, closeTo(want.b, tol));
  expect(got.c, closeTo(want.c, tol));
  expect(got.d, closeTo(want.d, tol));
  expect(got.e, closeTo(want.e, tol));
  expect(got.f, closeTo(want.f, tol));
}

void expectPoint(
  (double, double) got,
  double x,
  double y, {
  double tol = 1e-9,
}) {
  expect(got.$1, closeTo(x, tol));
  expect(got.$2, closeTo(y, tol));
}

void main() {
  group('Affine2D', () {
    test('identity nhân với bất kỳ không đổi', () {
      const m = Affine2D(2, 3, 4, 5, 6, 7);
      expectAffine(Affine2D.identity * m, m);
      expectAffine(m * Affine2D.identity, m);
    });

    test('nghịch đảo đưa về identity', () {
      final m =
          Affine2D.translate(10, -4) *
          Affine2D.rotationDeg(37) *
          Affine2D.scale(1.3, 0.7);
      expectAffine(m * m.inverse(), Affine2D.identity, tol: 1e-9);
      expectAffine(m.inverse() * m, Affine2D.identity, tol: 1e-9);
    });

    test('xoay 90 độ (kim đồng hồ, y xuống) đưa (1,0) -> (0,1)', () {
      final r = Affine2D.rotationDeg(90);
      expectPoint(r.apply(1, 0), 0, 1, tol: 1e-9);
      expectPoint(r.apply(0, 1), -1, 0, tol: 1e-9);
    });

    test('M·A·M⁻¹ giữ nguyên điểm gốc xoay', () {
      final m = Affine2D.translate(30, 48); // gốc xoay ở (30,48)
      final conj = m * Affine2D.rotationDeg(25) * m.inverse();
      expectPoint(conj.apply(30, 48), 30, 48, tol: 1e-9);
    });

    test('T·R·S áp theo thứ tự: scale trước rồi mới dời', () {
      final a =
          Affine2D.translate(5, 0) *
          Affine2D.scale(2, 2); // điểm (1,0)->(2,0)->(7,0)
      expectPoint(a.apply(1, 0), 7, 0, tol: 1e-9);
    });
  });

  group('RigDef từ asset thật', () {
    late RigDef chicken;
    setUp(() {
      final raw = File('assets/skins/rig/chicken/rig.json').readAsStringSync();
      chicken = RigDef.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    });

    test('đọc viewBox và số lớp', () {
      expect(chicken.viewBoxX, -95);
      expect(chicken.viewBoxY, -125);
      expect(chicken.viewBoxW, 190);
      expect(chicken.viewBoxH, 225);
      expect(chicken.layers.length, 9);
      expect(chicken.layers.first.image, '0_footL.png');
    });

    test('ảnh full-frame phủ trọn ô vẽ', () {
      final imgToVb = chicken.imageToViewBox(380, 450);
      final vbToCell = chicken.viewBoxToCell(
        cellW: 54,
        cellH: 64,
        cellCenterX: 22,
        cellCenterY: 22,
      );
      final full = vbToCell * imgToVb;
      expectPoint(full.apply(0, 0), -5, -10, tol: 1e-6); // góc trên trái ô
      expectPoint(full.apply(380, 450), 49, 54, tol: 1e-6); // góc dưới phải
      expectPoint(full.apply(190, 225), 22, 22, tol: 1e-6); // tâm ảnh -> tâm ô
    });

    test('lớp không có khớp động vẽ y như ảnh đơn', () {
      final imgToVb = chicken.imageToViewBox(380, 450);
      final vbToCell = chicken.viewBoxToCell(
        cellW: 54,
        cellH: 64,
        cellCenterX: 22,
        cellCenterY: 22,
      );
      final body = chicken.layers.firstWhere((l) => l.image == '5_body.png');
      final drawn = layerDrawMatrix(
        body,
        const {'body': Affine2D.identity},
        viewBoxToCell: vbToCell,
        imageToViewBox: imgToVb,
      );
      expectAffine(drawn, vbToCell * imgToVb, tol: 1e-6);
    });
  });

  group('Dáng chạy', () {
    test('đứng yên: chân và tay không dời', () {
      final t = characterJointTransforms(
        movePhase: 0.3,
        periodD: AnimSpec.runD,
        idleSeconds: 0,
        moving: 0,
      );
      expectAffine(t['footL']!, Affine2D.identity, tol: 1e-9);
      expectAffine(t['armL']!, Affine2D.identity, tol: 1e-9);
    });

    test('footR lệch footL đúng nửa chu kỳ', () {
      final a = movePoses(0.0, AnimSpec.runD);
      final b = movePoses(0.5, AnimSpec.runD);
      expect(a['footR']!.dx, closeTo(b['footL']!.dx, 1e-9));
      expect(a['footR']!.dy, closeTo(b['footL']!.dy, 1e-9));
    });

    test('đang chạy: thân nghiêng 5 độ và đổi tỉ lệ', () {
      final move = movePoses(0.0, AnimSpec.runD);
      expect(move['body']!.rotDeg, 5);
      expect(move['body']!.sx, closeTo(AnimSpec.bodyMoveSxEnd, 1e-9));
    });

    test('tay trái và phải ngược pha', () {
      final m = movePoses(0.0, AnimSpec.runD);
      // armL ở biên min, armR ở biên max tại pha 0.
      expect(m['armL']!.rotDeg, closeTo(AnimSpec.armMin, 1e-9));
      expect(m['armR']!.rotDeg, closeTo(AnimSpec.armMax, 1e-9));
    });

    test('ngưỡng đi/chạy', () {
      expect(strideDuration(0.2), AnimSpec.walkD);
      expect(strideDuration(0.9), AnimSpec.runD);
    });

    test('trộn moving nội suy giữa đứng yên và chạy', () {
      final t = characterJointTransforms(
        movePhase: 0.25,
        periodD: AnimSpec.runD,
        idleSeconds: 0,
        moving: 0.5,
      );
      // footL ở moving=0.5 phải nằm giữa 0 và tư thế chạy đầy đủ.
      final full = movePoses(0.25, AnimSpec.runD)['footL']!;
      expect(t['footL']!.e, closeTo(full.dx * 0.5, 1e-9));
    });
  });

  test('mọi rig nhân vật parse được và có đủ lớp chân/thân', () {
    final dir = Directory('assets/skins/rig');
    final skins = dir.listSync().whereType<Directory>();
    expect(skins.length, 10);
    for (final skin in skins) {
      final raw = File('${skin.path}/rig.json').readAsStringSync();
      final rig = RigDef.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      expect(rig.layers.length, greaterThanOrEqualTo(6), reason: skin.path);
      final images = rig.layers.map((l) => l.image).toList();
      expect(images, contains('0_footL.png'), reason: skin.path);
      expect(images, contains('1_footR.png'), reason: skin.path);
    }
  });

  test('rig muỗi parse được, ba trạng thái có đủ lớp cánh', () {
    for (final state in const ['idle', 'shoot', 'hurt']) {
      final raw = File('assets/enemies/rig/bat_$state/rig.json')
          .readAsStringSync();
      final rig = RigDef.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final joints = [
        for (final layer in rig.layers)
          for (final j in layer.joints) j.joint,
      ];
      expect(joints, containsAll(['wingL', 'wingR']), reason: state);
      final images = rig.layers.map((l) => l.image).toList();
      expect(images, contains('0_wingL.png'), reason: state);
      expect(images, contains('2_wingR.png'), reason: state);
    }
  });
}
