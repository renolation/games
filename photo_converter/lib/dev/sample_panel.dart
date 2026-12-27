import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/limits/domain/services/rewarded_ads.dart';
import '../features/limits/limits_di.dart';
import '../features/picker/domain/entities/library_access.dart';
import 'sample_world.dart';

/// Strip above the app that says the photos are not real. A tap on it opens
/// the situations that can be tried.
class SamplePanel extends ConsumerStatefulWidget {
  const SamplePanel({
    super.key,
    required this.world,
    required this.onReset,
    required this.child,
  });

  final SampleWorld world;
  final VoidCallback onReset;
  final Widget child;

  @override
  ConsumerState<SamplePanel> createState() => _SamplePanelState();
}

class _SamplePanelState extends ConsumerState<SamplePanel> {
  bool _open = false;

  void _setPoints(int points) {
    ref.read(pointsRepositoryProvider).write(points);
    ref.invalidate(pointsProvider);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.world;
    Widget pick(String label, bool on, VoidCallback change) => TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: on ? Colors.black45 : null,
      ),
      onPressed: () => setState(change),
      child: Text(label),
    );
    return MediaQuery.withNoTextScaling(
      child: Column(
        children: [
          Material(
            color: const Color(0xFFB3261E),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _open = !_open),
                    child: const SizedBox(
                      width: double.infinity,
                      height: 24,
                      child: Center(
                        child: Text(
                          sampleBadge,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_open)
                    Wrap(
                      children: [
                        for (final n in const [0, 24, 200])
                          pick(
                            '$n photos',
                            w.photoCount == n,
                            () => w.photoCount = n,
                          ),
                        for (final a in LibraryAccess.values)
                          pick(
                            'now ${a.name}',
                            w.access == a,
                            () => w.access = a,
                          ),
                        for (final a in const [
                          LibraryAccess.full,
                          LibraryAccess.limited,
                          LibraryAccess.denied,
                        ])
                          pick(
                            'answer ${a.name}',
                            w.answer == a,
                            () => w.answer = a,
                          ),
                        pick(
                          'some fail',
                          w.someFail,
                          () => w.someFail = !w.someFail,
                        ),
                        pick(
                          'storage full',
                          w.storageFull,
                          () => w.storageFull = !w.storageFull,
                        ),
                        pick(
                          'background',
                          w.backgroundAllowed,
                          () => w.backgroundAllowed = !w.backgroundAllowed,
                        ),
                        for (final o in AdOutcome.values)
                          pick(
                            'ad ${o.name}',
                            w.adOutcome == o,
                            () => w.adOutcome = o,
                          ),
                        pick(
                          'store online',
                          w.storeReachable,
                          () => w.storeReachable = !w.storeReachable,
                        ),
                        for (final p in const [0, 10, 500])
                          pick(
                            '$p points',
                            ref.watch(pointsProvider) == p,
                            () => _setPoints(p),
                          ),
                        pick('start over', false, widget.onReset),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              // The app below keeps the text size of the phone.
              child: _WithScaling(context, child: widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

class _WithScaling extends StatelessWidget {
  const _WithScaling(this.outer, {required this.child});

  final BuildContext outer;
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: MediaQuery.textScalerOf(outer)),
    child: child,
  );
}
