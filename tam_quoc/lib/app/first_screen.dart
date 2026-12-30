import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/account/account_di.dart';
import '../features/account/presentation/sign_in_screen.dart';
import '../features/story/presentation/opening_screen.dart';

/// Màn đầu tiên lúc mở app: đăng nhập khi có tài khoản, không thì màn chào.
class FirstScreen extends ConsumerWidget {
  const FirstScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(hasAccountsProvider)
      ? const SignInScreen()
      : const OpeningScreen();
}
