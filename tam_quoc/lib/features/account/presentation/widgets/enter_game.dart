import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/account_strings.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/widgets/game_toast.dart';
import '../../../profile/profile_di.dart';
import '../../account_controller.dart';
import '../account_labels.dart';
import 'save_clash_popup.dart';

/// Vào server đang chọn rồi tới màn chính, hoặc lời mở đầu nếu nhân vật mới.
Future<void> enterGame(BuildContext context, WidgetRef ref) async {
  final account = ref.read(accountProvider.notifier);
  var result = await account.play();
  if (!context.mounted) return;
  if (result == AccountResult.clash) {
    if (!await askSaveClash(context, ref) || !context.mounted) return;
    result = await account.play();
    if (!context.mounted) return;
  }
  if (problemText(result) case final problem?) {
    return showGameToast(context, problem);
  }
  if (result == AccountResult.alone) {
    showGameToast(context, AccountStrings.playingOffline);
  } else if (result != AccountResult.done) {
    return;
  }
  final navigator = Navigator.of(context);
  if (ref.read(profileProvider).name.isNotEmpty) {
    return navigator.popUntil((route) => route.isFirst);
  }
  unawaited(
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.prologue,
      (route) => route.isFirst,
    ),
  );
}
