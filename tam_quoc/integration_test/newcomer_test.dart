import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/storage/save_document.dart';
import 'package:tam_quoc/core/storage/shared_preferences_store.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';
import 'package:tam_quoc/main.dart' as app;

import '../test/support/newcomer.dart';

/// Chơi trên máy thật hoặc simulator, từ lúc chưa có dữ liệu. Chạy:
/// `flutter test integration_test -d <máy>`. Xóa tiến trình đang có của app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<Newcomer> openFresh(WidgetTester tester) async {
    final store = await SharedPreferencesStore.open();
    store
      ..remove(SaveDocument.mainKey)
      ..remove(SaveDocument.backupKey);
    await store.flush();
    await app.main();
    final player = Newcomer(tester);
    await player.enterCity();
    return player;
  }

  /// Đợi các tiếng đang phát kết thúc.
  Future<void> settle(Newcomer player) => player.wait(260);

  testWidgets('làm theo ngón tay tới khi mở hết tính năng ở 2-5', (
    tester,
  ) async {
    final player = await openFresh(tester);
    final game = player.game;
    await player.play(
      isDone: () => game.read(tutorialFactsProvider).isFinished('arena'),
      maxSteps: 3000,
    );
    await settle(player);
  });

  testWidgets('bỏ qua hướng dẫn, thua rồi mạnh lại', (tester) async {
    final player = await openFresh(tester);
    final game = player.game;
    await player.play(
      skipsGuide: true,
      isDone: () => find.text(AppStrings.getStronger).evaluate().isNotEmpty,
    );
    final cleared = game.read(campaignProvider).normalCleared;
    await player.play(
      isDone: () => game.read(campaignProvider).normalCleared > cleared,
    );
    await settle(player);
  });
}
