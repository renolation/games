import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import 'buttons.dart';

/// Lề trái phải của mọi màn hình.
const screenPadding = 20.0;

/// Tiêu đề lớn đầu màn hình, có thể kèm dòng phụ và nút bên phải.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenPadding, 16, 16, 12),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        ...actions,
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenPadding, 20, screenPadding, 8),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Thẻ nền trắng, viền mảnh.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: context.colors.outline),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Màn trống hoặc lỗi: một câu, và tối đa một nút.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final String? title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null) ...[
              Text(title!, textAlign: TextAlign.center, style: text.titleLarge),
              const SizedBox(height: 8),
            ],
            Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: context.colors.textMuted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              SoftButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: CircularProgressIndicator(
        color: context.colors.accent,
        semanticsLabel: AppStrings.loading,
      ),
    ),
  );
}

/// Hàng nút trên cùng của màn chi tiết.
class DetailTopBar extends StatelessWidget {
  const DetailTopBar({
    super.key,
    this.title,
    this.overline,
    this.isModal = false,
    this.trailing,
  });

  final String? title;

  /// Dòng nhỏ phía trên [title].
  final String? overline;

  /// Màn trượt lên từ dưới, đóng bằng mũi tên xuống.
  final bool isModal;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Row(
      children: [
        const SizedBox(width: 6),
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: isModal ? AppStrings.close : AppStrings.back,
          icon: Icon(
            isModal
                ? Icons.keyboard_arrow_down_rounded
                : Icons.arrow_back_ios_new_rounded,
            size: isModal ? 30 : 20,
          ),
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (overline != null)
                Text(
                  overline!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 12),
                ),
              Text(
                title ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: overline == null ? 15 : 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48),
          child: trailing,
        ),
        const SizedBox(width: 6),
      ],
    ),
  );
}
