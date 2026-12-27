import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/core/platform/photo_channel.dart';
import 'package:photo_converter/features/conversion/domain/entities/source_photo.dart';
import 'package:photo_converter/features/picker/data/android_photo_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<bool> hidden(PhotoSource source, String uri, String name) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('photo_converter/photos'),
          (_) async => [
            {'uri': uri, 'name': name, 'mimeType': 'image/heic'},
          ],
        );
    final picker = AndroidPhotoPicker(PhotoChannel());
    return (await picker.pick(source))!.single.nameHidden;
  }

  const picked = 'content://media/picker/0/com.android.providers/media/148';

  test('the number the photo picker gives is not taken for a name', () async {
    expect(await hidden(PhotoSource.picker, picked, '148.heic'), isTrue);
  });

  test('real names are kept as such', () async {
    expect(await hidden(PhotoSource.picker, picked, 'IMG_1.HEIC'), isFalse);
    expect(
      await hidden(PhotoSource.files, 'content://docs/document/148', '148.jpg'),
      isFalse,
    );
  });
}
