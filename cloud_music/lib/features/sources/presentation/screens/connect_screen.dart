import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/library_di.dart';
import '../../domain/entities/credentials.dart';
import '../../domain/entities/source_exception.dart';
import '../../domain/server_address.dart';
import '../../sources_di.dart';

/// Kết nối Navidrome hoặc Subsonic. Luôn đóng lại được: app dùng được với nhạc
/// trong máy mà không cần server.
class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _userName = TextEditingController();
  final _password = TextEditingController();
  final _apiKey = TextEditingController();
  bool _usesApiKey = false;
  bool _isPasswordVisible = false;
  bool _isConnecting = false;
  SourceErrorKind? _error;

  @override
  void dispose() {
    _address.dispose();
    _userName.dispose();
    _password.dispose();
    _apiKey.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_isConnecting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    try {
      final baseUrl = parseServerAddress(_address.text);
      if (baseUrl.scheme == 'http') {
        final isAccepted = await confirm(
          context,
          title: AppStrings.insecureTitle,
          body: AppStrings.insecureBody,
          action: AppStrings.continueAnyway,
          isDestructive: false,
        );
        if (!isAccepted || !mounted) return;
      }
      setState(() => _isConnecting = true);
      final account = await ref
          .read(accountRepositoryProvider)
          .add(
            baseUrl,
            _usesApiKey
                ? ApiKeyCredentials(_apiKey.text.trim())
                : PasswordCredentials(
                    userName: _userName.text.trim(),
                    password: _password.text,
                  ),
          );
      if (!mounted) return;
      TextInput.finishAutofillContext();
      unawaited(ref.read(librarySyncProvider).sync(account.id));
      Navigator.of(context).pop();
    } on SourceException catch (error) {
      if (mounted) setState(() => _error = error.kind);
    } on Object {
      if (mounted) showMessage(context, AppStrings.somethingWrong);
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  static String? _required(String? value) =>
      value == null || value.trim().isEmpty ? AppStrings.fieldRequired : null;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                const DetailTopBar(),
                // Bàn phím đẩy nút Connect lên ngang ô mật khẩu. Không gom nhóm
                // thì phím "tiếp" ở ô tên nhảy thẳng tới nút đó.
                Expanded(
                  child: FocusTraversalGroup(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        screenPadding,
                        0,
                        screenPadding,
                        16,
                      ),
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: AppLogo(size: 52),
                        ),
                        const SizedBox(height: 14),
                        Semantics(
                          header: true,
                          child: Text(
                            AppStrings.connectTitle,
                            style: text.headlineLarge?.copyWith(fontSize: 29),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          AppStrings.connectBody,
                          style: text.bodyLarge?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _Field(
                          label: AppStrings.serverAddress,
                          controller: _address,
                          hint: AppStrings.serverAddressHint,
                          keyboardType: TextInputType.url,
                          autofillHints: const [AutofillHints.url],
                          validator: _required,
                        ),
                        if (_usesApiKey)
                          _Field(
                            label: AppStrings.apiKey,
                            controller: _apiKey,
                            validator: _required,
                            isLast: true,
                            onSubmitted: _connect,
                          )
                        else ...[
                          _Field(
                            label: AppStrings.userName,
                            controller: _userName,
                            autofillHints: const [AutofillHints.username],
                            validator: _required,
                          ),
                          _Field(
                            label: AppStrings.password,
                            controller: _password,
                            autofillHints: const [AutofillHints.password],
                            isObscured: !_isPasswordVisible,
                            validator: (value) => value == null || value.isEmpty
                                ? AppStrings.fieldRequired
                                : null,
                            isLast: true,
                            onSubmitted: _connect,
                            suffix: IconButton(
                              onPressed: () => setState(
                                () => _isPasswordVisible = !_isPasswordVisible,
                              ),
                              tooltip: _isPasswordVisible
                                  ? AppStrings.hidePassword
                                  : AppStrings.showPassword,
                              icon: Icon(
                                _isPasswordVisible
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                        ],
                        if (_error case final error?)
                          _ErrorNote(errorText(error)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: colors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AppStrings.signInStored,
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _isConnecting
                                ? null
                                : () => setState(() {
                                    _usesApiKey = !_usesApiKey;
                                    _error = null;
                                  }),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: colors.accent,
                            ),
                            child: Text(
                              _usesApiKey
                                  ? AppStrings.usePassword
                                  : AppStrings.useApiKey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    screenPadding,
                    8,
                    screenPadding,
                    24,
                  ),
                  child: PrimaryButton(
                    label: _isConnecting
                        ? AppStrings.connecting
                        : AppStrings.connect,
                    isBusy: _isConnecting,
                    onPressed: _connect,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.validator,
    this.hint,
    this.keyboardType,
    this.autofillHints,
    this.isObscured = false,
    this.isLast = false,
    this.onSubmitted,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final String? hint;
  final TextInputType? keyboardType;
  final List<String>? autofillHints;
  final bool isObscured;
  final bool isLast;
  final VoidCallback? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontSize: 14),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            obscureText: isObscured,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: isLast
                ? TextInputAction.done
                : TextInputAction.next,
            onFieldSubmitted: onSubmitted == null
                ? null
                : (_) => onSubmitted!(),
            decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
          ),
        ),
      ],
    ),
  );
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.error),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: context.colors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    ),
  );
}
