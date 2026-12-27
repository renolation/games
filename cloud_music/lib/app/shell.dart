import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/analytics/analytics.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../features/playback/presentation/widgets/mini_player.dart';
import '../shared/tab_navigation.dart';
import 'app_router.dart';

/// Bốn tab, thanh phát nhỏ và thanh điều hướng.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  /// Tab chưa mở lần nào thì chưa dựng.
  final _opened = {AppTab.library};
  final _observers = {
    for (final tab in AppTab.values) tab: Analytics.screenObservers(),
  };

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      tabProvider,
      (_, tab) => Analytics.openedTab(tab.name),
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(tabProvider);
    final notifier = ref.read(tabProvider.notifier);
    _opened.add(tab);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = notifier.navigators[tab]!.currentState;
        if (navigator != null && await navigator.maybePop()) return;
        if (tab != AppTab.library) {
          notifier.select(AppTab.library);
        } else {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        // Bàn phím che thanh phát nhỏ, không đẩy nó lên giữa màn hình.
        resizeToAvoidBottomInset: false,
        body: _KeyboardAboveBars(
          child: IndexedStack(
            index: tab.index,
            children: [
              for (final item in AppTab.values)
                if (_opened.contains(item))
                  HeroControllerScope.none(
                    child: Navigator(
                      key: notifier.navigators[item],
                      observers: _observers[item]!,
                      onGenerateRoute: (settings) =>
                          onGenerateTabRoute(item, settings),
                    ),
                  )
                else
                  const SizedBox.shrink(),
            ],
          ),
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayer(),
            _TabBar(selected: tab, onSelected: notifier.select),
          ],
        ),
      ),
    );
  }
}

/// Bàn phím che luôn thanh phát nhỏ và thanh điều hướng, nên các màn trong tab
/// chỉ mất phần bàn phím cao hơn hai thanh đó. Không trừ đi thì mỗi màn chừa
/// chỗ hai lần và vùng kết quả tìm kiếm gần như biến mất.
class _KeyboardAboveBars extends StatelessWidget {
  const _KeyboardAboveBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final media = MediaQuery.of(context);
      final bars = media.size.height - box.maxHeight;
      return MediaQuery(
        data: media.copyWith(
          viewInsets: media.viewInsets.copyWith(
            bottom: max(0, media.viewInsets.bottom - bars),
          ),
        ),
        child: child,
      );
    },
  );
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.selected, required this.onSelected});

  final AppTab selected;
  final ValueChanged<AppTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return NavigationBarTheme(
      data: NavigationBarThemeData(
        height: 68,
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.accent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? colors.onAccent
                : colors.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? colors.text : colors.textMuted,
          );
        }),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outline)),
        ),
        child: NavigationBar(
          selectedIndex: selected.index,
          onDestinationSelected: (index) => onSelected(AppTab.values[index]),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.album_outlined),
              label: AppStrings.library,
            ),
            NavigationDestination(
              icon: Icon(Icons.search_rounded),
              label: AppStrings.search,
            ),
            NavigationDestination(
              icon: Icon(Icons.download_rounded),
              label: AppStrings.downloads,
            ),
            NavigationDestination(
              icon: Icon(Icons.dns_outlined),
              label: AppStrings.sources,
            ),
          ],
        ),
      ),
    );
  }
}
