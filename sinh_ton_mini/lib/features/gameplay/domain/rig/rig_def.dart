import 'affine2d.dart';

/// Một khớp của lớp: tên khớp và ma trận [m] đặt gốc xoay trong hệ viewBox.
class RigJoint {
  const RigJoint(this.joint, this.m);
  final String joint;
  final Affine2D m;
}

/// Một lớp ảnh và chuỗi khớp của nó, xếp từ ngoài vào trong.
class RigLayer {
  const RigLayer(this.image, this.joints);
  final String image;
  final List<RigJoint> joints;
}

/// Bộ rig của một nhân vật hoặc quái: hệ toạ độ viewBox và các lớp theo thứ tự
/// vẽ (lớp đầu nằm dưới). Dart thuần, parse từ `rig.json`.
class RigDef {
  const RigDef({
    required this.viewBoxX,
    required this.viewBoxY,
    required this.viewBoxW,
    required this.viewBoxH,
    required this.layers,
  });

  final double viewBoxX, viewBoxY, viewBoxW, viewBoxH;
  final List<RigLayer> layers;

  factory RigDef.fromJson(Map<String, dynamic> json) {
    final vb = (json['viewBox'] as List).cast<num>();
    final layers = (json['layers'] as List)
        .map((raw) {
          final layer = raw as Map<String, dynamic>;
          final joints = (layer['joints'] as List)
              .map((j) {
                final joint = j as Map<String, dynamic>;
                final m = (joint['m'] as List).cast<num>();
                return RigJoint(
                  joint['joint'] as String,
                  Affine2D(
                    m[0].toDouble(),
                    m[1].toDouble(),
                    m[2].toDouble(),
                    m[3].toDouble(),
                    m[4].toDouble(),
                    m[5].toDouble(),
                  ),
                );
              })
              .toList(growable: false);
          return RigLayer(layer['image'] as String, joints);
        })
        .toList(growable: false);
    return RigDef(
      viewBoxX: vb[0].toDouble(),
      viewBoxY: vb[1].toDouble(),
      viewBoxW: vb[2].toDouble(),
      viewBoxH: vb[3].toDouble(),
      layers: layers,
    );
  }

  /// Biến đổi từ toạ độ pixel ảnh (gốc trên trái, cỡ [imageW]×[imageH]) sang
  /// hệ viewBox. Mỗi lớp là ảnh full-frame nên dùng chung ma trận này.
  Affine2D imageToViewBox(double imageW, double imageH) =>
      Affine2D(viewBoxW / imageW, 0, 0, viewBoxH / imageH, viewBoxX, viewBoxY);

  /// Biến đổi từ hệ viewBox sang ô vẽ [cellW]×[cellH] có tâm tại
  /// ([cellCenterX], [cellCenterY]). Khớp với cách vẽ ảnh đơn trước đây.
  Affine2D viewBoxToCell({
    required double cellW,
    required double cellH,
    required double cellCenterX,
    required double cellCenterY,
  }) {
    final sx = cellW / viewBoxW, sy = cellH / viewBoxH;
    return Affine2D(
      sx,
      0,
      0,
      sy,
      cellCenterX - cellW / 2 - viewBoxX * sx,
      cellCenterY - cellH / 2 - viewBoxY * sy,
    );
  }
}

/// Ma trận vẽ cho một lớp (pixel ảnh → ô vẽ), ghép chuỗi khớp `M · A · M⁻¹`
/// từ ngoài vào trong. [jointA] là biến đổi của từng khớp tại thời điểm t;
/// khớp không có trong map coi như đứng yên.
Affine2D layerDrawMatrix(
  RigLayer layer,
  Map<String, Affine2D> jointA, {
  required Affine2D viewBoxToCell,
  required Affine2D imageToViewBox,
}) {
  var chain = Affine2D.identity;
  for (final j in layer.joints) {
    final a = jointA[j.joint];
    if (a != null) chain = chain * (j.m * a * j.m.inverse());
  }
  return viewBoxToCell * chain * imageToViewBox;
}
