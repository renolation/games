import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/core/platform/platform_providers.dart';
import 'package:photo_converter/core/widgets/photo_thumb.dart';

/// A PNG of one pixel.
final onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  testWidgets('the picture before stays until the next one is there', (
    tester,
  ) async {
    final answers = <String, Completer<Uint8List?>>{};
    Future<void> show(String uri) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          thumbnailLoaderProvider.overrideWithValue(
            (uri, _) => (answers[uri] = Completer()).future,
          ),
        ],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: PhotoThumb(uri, keepsLast: true, label: 'HEIC'),
        ),
      ),
    );
    await show('a');
    expect(find.byType(Image), findsNothing);
    answers['a']!.complete(onePixel);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    await show('b');
    expect(find.byType(Image), findsOneWidget);
    // A photo that cannot be drawn must not look like the one before.
    answers['b']!.complete(null);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.text('HEIC'), findsOneWidget);
  });
}
