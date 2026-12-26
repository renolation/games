import 'dart:async';
import 'dart:io';

import 'package:cloud_music/app/app_theme.dart';
import 'package:cloud_music/core/core_di.dart';
import 'package:cloud_music/core/covers/cover_ref.dart';
import 'package:cloud_music/core/covers/cover_repository.dart';
import 'package:cloud_music/shared/widgets/app_logo.dart';
import 'package:cloud_music/shared/widgets/cover_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Covers implements CoverRepository {
  final answers = {
    for (final size in CoverSize.values) size: Completer<File?>(),
  };

  @override
  Future<File?> file(CoverRef ref, CoverSize size) => answers[size]!.future;
  @override
  Future<void> removeAccount(String accountId) async {}
}

void main() {
  late _Covers covers;

  Future<void> show(WidgetTester tester, CoverRef? cover, CoverSize size) {
    covers = _Covers();
    return tester.pumpWidget(
      ProviderScope(
        overrides: [coverRepositoryProvider.overrideWithValue(covers)],
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: Center(child: CoverArt(cover, dimension: 60, size: size)),
        ),
      ),
    );
  }

  final logo = find.byType(LogoCover);
  const cover = CoverRef('a', 'c');

  testWidgets('bài không khai báo ảnh bìa thì hiện logo ngay', (tester) async {
    await show(tester, null, CoverSize.thumb);
    expect(logo, findsOneWidget);
    expect(tester.getSize(logo), const Size.square(60));
  });

  testWidgets('đang tìm ảnh thì chưa hiện logo, tìm không có mới hiện', (
    tester,
  ) async {
    await show(tester, cover, CoverSize.full);
    expect(logo, findsNothing);
    covers.answers[CoverSize.full]!.complete(null);
    await tester.pump();
    expect(logo, findsNothing);
    covers.answers[CoverSize.thumb]!.complete(null);
    await tester.pump();
    await tester.pump();
    expect(logo, findsOneWidget);
    // Gỡ widget để hủy hẹn giờ thử lại.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 3));
  });
}
