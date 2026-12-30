import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../store_di.dart';
import 'widgets/card_tab.dart';
import 'widgets/fund_tab.dart';
import 'widgets/jade_tab.dart';
import 'widgets/pack_tab.dart';
import 'widgets/pass_tab.dart';
import 'widgets/vip_tab.dart';

/// Màn Nạp: sáu thẻ, chỉ mở được khi cửa hàng bật.
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({this.tab = StoreTab.jade, super.key});

  final StoreTab tab;

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  late StoreTab _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final news = ref.watch(storeNewsProvider);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        StoreStrings.store,
        trailing: [MoneyChips()],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Column(
          children: [
            Stack(
              children: [
                PaperTabs(
                  labels: StoreStrings.tabs,
                  current: _tab.index,
                  onSelected: (tab) =>
                      setState(() => _tab = StoreTab.values[tab]),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        for (final tab in StoreTab.values)
                          Expanded(
                            child: news.contains(tab)
                                ? const Align(
                                    alignment: Alignment.topRight,
                                    child: NewsDot(),
                                  )
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              // Mỗi thẻ cuộn riêng, đổi thẻ thì về đầu.
              child: SingleChildScrollView(
                key: ValueKey(_tab),
                padding: const EdgeInsets.only(bottom: 8),
                child: switch (_tab) {
                  StoreTab.jade => const JadeTab(),
                  StoreTab.cards => const CardTab(),
                  StoreTab.packs => const PackTab(),
                  StoreTab.fund => const FundTab(),
                  StoreTab.pass => const PassTab(),
                  StoreTab.vip => const VipTab(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
