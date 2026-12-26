import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../features/sources/domain/entities/source_exception.dart';

void showMessage(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

String errorText(SourceErrorKind kind) => switch (kind) {
  SourceErrorKind.unreachable => AppStrings.errorUnreachable,
  SourceErrorKind.certificate => AppStrings.errorCertificate,
  SourceErrorKind.credentials => AppStrings.errorCredentials,
  SourceErrorKind.apiKey => AppStrings.errorApiKey,
  SourceErrorKind.tokenUnsupported => AppStrings.errorToken,
  SourceErrorKind.unsupportedVersion => AppStrings.errorVersion,
  SourceErrorKind.notAllowed => AppStrings.errorNotAllowed,
  SourceErrorKind.notFound => AppStrings.errorNotFound,
  SourceErrorKind.invalidAddress => AppStrings.errorAddress,
  SourceErrorKind.notSubsonic => AppStrings.errorNotSubsonic,
  SourceErrorKind.server => AppStrings.errorServer,
  SourceErrorKind.alreadyAdded => AppStrings.errorAlreadyAdded,
  SourceErrorKind.phoneAccess => AppStrings.errorPhoneAccess,
  SourceErrorKind.phoneScan => AppStrings.errorPhoneScan,
};

/// Chạy một việc cần server, báo lỗi cho người dùng. Trả về false khi lỗi.
Future<bool> runWithMessage(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  try {
    await action();
    if (done != null && context.mounted) showMessage(context, done);
    return true;
  } on SourceException catch (error) {
    if (context.mounted) showMessage(context, errorText(error.kind));
  } on Object {
    if (context.mounted) showMessage(context, AppStrings.somethingWrong);
  }
  return false;
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool isDestructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (context) => AlertDialog(
      title: Text(title, style: Theme.of(context).textTheme.titleLarge),
      content: Text(body, style: Theme.of(context).textTheme.bodyLarge),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: isDestructive
              ? TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                )
              : null,
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Hỏi một cái tên. Trả về null khi hủy hoặc để trống.
Future<String?> askName(
  BuildContext context, {
  required String title,
  String initial = '',
}) => showDialog<String>(
  context: context,
  useRootNavigator: true,
  builder: (_) => _NameDialog(title: title, initial: initial),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLength: 100,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        hintText: AppStrings.playlistName,
        counterText: '',
      ),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text(AppStrings.cancel),
      ),
      TextButton(onPressed: _submit, child: const Text(AppStrings.save)),
    ],
  );
}
