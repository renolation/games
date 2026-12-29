import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Một mảnh hình vẽ sẵn: kích thước theo điểm vẽ và gốc tọa độ bên trong nó.
class InkLayer {
  const InkLayer(this.image, this.size, this.origin);

  final ui.Image image;
  final ui.Size size;
  final ui.Offset origin;
}

/// Bộ mảnh của một nhân vật hoặc một nhóm hiệu ứng, đọc từ một thư mục có
/// `layers.json`.
class InkLayers {
  InkLayers._(this._layers);

  final Map<String, InkLayer> _layers;

  InkLayer operator [](String name) => _layers[name]!;

  static Future<InkLayers> load(AssetBundle bundle, String folder) async {
    final index = jsonDecode(
      await bundle.loadString('$folder/layers.json'),
    ) as Map<String, Object?>;
    final entries = await Future.wait([
      for (final MapEntry(key: name, :value) in index.entries)
        _load(
          bundle,
          '$folder/$name.webp',
          value! as Map<String, Object?>,
        ).then((layer) => MapEntry(name, layer)),
    ]);
    return InkLayers._(Map.fromEntries(entries));
  }

  static Future<InkLayer> _load(
    AssetBundle bundle,
    String path,
    Map<String, Object?> json,
  ) async {
    double read(String key) => (json[key]! as num).toDouble();
    return InkLayer(
      await loadImage(bundle, path),
      ui.Size(read('w'), read('h')),
      ui.Offset(read('ox'), read('oy')),
    );
  }

  static Future<ui.Image> loadImage(AssetBundle bundle, String path) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      (await bundle.load(path)).buffer.asUint8List(),
    );
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return frame.image;
  }

  void dispose() {
    for (final layer in _layers.values) {
      layer.image.dispose();
    }
  }
}
