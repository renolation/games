import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/conversion/domain/output_name.dart';

void main() {
  group('outputName', () {
    const cases = {
      'IMG_0001.HEIC': 'IMG_0001.jpg',
      'trip.day.45.heic': 'trip.day.45.jpg',
      'Ảnh biển 12.heic': 'Ảnh biển 12.jpg',
      'photo': 'photo.jpg',
      'v1.2': 'v1.2.jpg',
      'photo.jpg': 'photo.jpg',
      '.heic': '.heic.jpg',
      'photo.': 'photo..jpg',
      '': 'photo.jpg',
      '1000000033.heic': '1000000033.jpg',
    };
    cases.forEach((from, to) {
      test('"$from" becomes "$to"', () => expect(outputName(from, 'jpg'), to));
    });
  });

  group('uniqueName', () {
    test('keeps a free name', () {
      expect(uniqueName('a.jpg', {'b.jpg'}), 'a.jpg');
    });
    test('takes the first free number', () {
      expect(uniqueName('a.jpg', {'a.jpg'}), 'a (1).jpg');
      expect(uniqueName('a.jpg', {'a.jpg', 'a (1).jpg'}), 'a (2).jpg');
      expect(uniqueName('a.jpg', {'a.jpg', 'a (2).jpg'}), 'a (1).jpg');
    });
    test('ignores letter case', () {
      expect(uniqueName('IMG_1.JPG', {'img_1.jpg'}), 'IMG_1 (1).JPG');
    });
    test('handles a name without an extension', () {
      expect(uniqueName('a', {'a'}), 'a (1)');
    });
    test('numbers a name that already ends in a number again', () {
      expect(uniqueName('a (1).jpg', {'a (1).jpg'}), 'a (1) (1).jpg');
    });
  });
}
