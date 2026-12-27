import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_colors.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/formatting.dart';
import '../../../../core/platform/platform_providers.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../conversion/domain/entities/photo_format.dart';
import '../../../conversion/domain/entities/source_photo.dart';
import '../../domain/entities/library_access.dart';
import '../../domain/photo_filter.dart';
import '../providers/library_provider.dart';

/// Photos of the phone by format and day, to select from.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({
    super.key,
    required this.library,
    required this.initial,
    required this.onChooseMore,
    required this.onDone,
  });

  final LibraryState library;
  final List<SourcePhoto> initial;
  final VoidCallback onChooseMore;
  final ValueChanged<List<SourcePhoto>> onDone;

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  late final Set<SourcePhoto> _selected = {...widget.initial};
  PhotoFormat? _format;
  late List<(PhotoFormat, int)> _counts;
  late List<(DateTime?, List<SourcePhoto>)> _days;

  @override
  void initState() {
    super.initState();
    _counts = countByFormat(widget.library.photos);
    _format = _counts.firstOrNull?.$1;
    _group();
  }

  @override
  void didUpdateWidget(LibraryPage old) {
    super.didUpdateWidget(old);
    if (old.library == widget.library) return;
    // The chosen format stays, even when its last photo is gone: a list that
    // changes by itself would be more confusing than an empty one.
    _counts = countByFormat(widget.library.photos);
    _format ??= _counts.firstOrNull?.$1;
    _group();
  }

  void _group() => _days = groupByDay(
    widget.library.photos.where((p) => p.format == _format),
  );

  Iterable<SourcePhoto> get _shown => _days.expand((day) => day.$2);

  void _toggle(SourcePhoto photo) => setState(() {
    if (!_selected.remove(photo)) _selected.add(photo);
  });

  @override
  Widget build(BuildContext context) {
    final allSelected = _shown.isNotEmpty && _shown.every(_selected.contains);
    final format = _format;
    final chips = [
      ..._counts,
      if (format != null && _counts.every((c) => c.$1 != format)) (format, 0),
    ];
    return AppPage.slivers(
      title: AppStrings.choosePhotos,
      action: _shown.isEmpty
          ? null
          : LinkButton(
              allSelected ? AppStrings.clearAll : AppStrings.selectAll,
              onPressed: () => setState(
                () => allSelected
                    ? _selected.removeAll(_shown)
                    : _selected.addAll(_shown),
              ),
            ),
      header: chips.isEmpty
          ? null
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                pagePadding,
                4,
                pagePadding,
                8,
              ),
              child: Row(
                spacing: 8,
                children: [
                  for (final (f, count) in chips)
                    _FormatChip(
                      label: '${f.label} ${AppStrings.number(count)}',
                      selected: f == _format,
                      onTap: () => setState(() {
                        _format = f;
                        _group();
                      }),
                    ),
                ],
              ),
            ),
      bottom: [
        PrimaryButton(
          _selected.isEmpty
              ? AppStrings.chooseSome
              : AppStrings.continueWith(_selected.length),
          onPressed: _selected.isEmpty
              ? null
              : () => widget.onDone([..._selected]),
        ),
      ],
      slivers: [
        if (widget.library.access == LibraryAccess.limited)
          SliverToBoxAdapter(child: _LimitedNote(widget.onChooseMore)),
        if (_days.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                pagePadding,
                40,
                pagePadding,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    format == null
                        ? AppStrings.emptyLibrary
                        : AppStrings.emptyFormat(format.label),
                    style: AppTextStyles.title,
                  ),
                  const Text(
                    AppStrings.emptyLibraryHint,
                    style: AppTextStyles.body,
                  ),
                ],
              ),
            ),
          ),
        for (final (day, photos) in _days) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                pagePadding,
                12,
                pagePadding,
                8,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  day == null
                      ? AppStrings.noDate
                      : formatDay(day, ref.watch(clockProvider)()),
                  style: AppTextStyles.section,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: pagePadding),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) => SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: max(
                    3,
                    (constraints.crossAxisExtent / 150).floor(),
                  ),
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: photos.length,
                itemBuilder: (context, i) => _SelectableThumb(
                  photo: photos[i],
                  selected: _selected.contains(photos[i]),
                  onTap: () => _toggle(photos[i]),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LimitedNote extends StatelessWidget {
  const _LimitedNote(this.onChooseMore);

  final VoidCallback onChooseMore;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(pagePadding, 4, pagePadding, 4),
    padding: const EdgeInsets.fromLTRB(14, 4, 10, 4),
    decoration: BoxDecoration(
      color: AppColors.subtle,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(AppStrings.limitedAccess, style: AppTextStyles.detail),
        LinkButton(AppStrings.chooseMore, onPressed: onChooseMore),
      ],
    ),
  );
}

class _FormatChip extends StatelessWidget {
  const _FormatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.text : AppColors.background,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.text : AppColors.line,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTextStyles.row.copyWith(
                  color: selected ? AppColors.background : null,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SelectableThumb extends StatelessWidget {
  const _SelectableThumb({
    required this.photo,
    required this.selected,
    required this.onTap,
  });

  final SourcePhoto photo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: photo.name,
    checked: selected,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PhotoThumb(photo.uri, label: photo.format?.label ?? ''),
          if (selected)
            const Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(6),
                child: CircleAvatar(
                  radius: 13,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.check, size: 18, color: AppColors.text),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
