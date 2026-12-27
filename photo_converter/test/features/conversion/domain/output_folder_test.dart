import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_settings.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';

void main() {
  test('only TGA leaves the photo folder, and only without a choice', () {
    const own = SaveFolder(label: 'Work', uri: 'tree:work');
    for (final format in PhotoFormat.outputs) {
      final settings = ConversionSettings(format: format);
      expect(
        settings.outputFolder.label,
        format == PhotoFormat.tga ? 'Download/Converted' : 'Pictures/Converted',
      );
      expect(settings.copyWith(folder: own).outputFolder, own);
    }
  });
}
