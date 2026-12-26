import 'dart:convert';

import 'package:cloud_music/features/home_widget/data/channel_home_widget.dart';
import 'package:cloud_music/features/home_widget/domain/home_widget.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tiến trình tính theo phần nghìn, không vượt khỏi bài', () {
    const minute = Duration(minutes: 1);
    expect(progressOf(const Duration(seconds: 15), minute), 250);
    expect(progressOf(const Duration(seconds: 70), minute), 1000);
    expect(progressOf(const Duration(seconds: 5), Duration.zero), 0);
  });

  test('album gửi đi rồi bấm vào thì nhận lại đúng khóa', () {
    const key = MediaKey('home/1', 'al "2", ü');
    final json = jsonDecode(
      ChannelHomeWidget.encode(
        const HomeWidgetState(
          albums: [HomeWidgetAlbum(key: key, title: 'Harbour Lights')],
        ),
      ),
    ) as Map<String, dynamic>;
    expect(json.containsKey('title'), isFalse);
    final sent = (json['albums'] as List).single as Map<String, dynamic>;
    final press = ChannelHomeWidget.pressOf(['album', sent['key']]);
    expect((press! as AlbumPress).album, key);
  });

  test('nút lạ hay dữ liệu hỏng bị bỏ qua', () {
    expect(
      (ChannelHomeWidget.pressOf(['toggle', ''])! as ButtonPress).button,
      HomeWidgetButton.toggle,
    );
    expect(ChannelHomeWidget.pressOf(['explode', '']), isNull);
    expect(ChannelHomeWidget.pressOf(['album', '[]']), isNull);
    expect(ChannelHomeWidget.pressOf(null), isNull);
  });
}
