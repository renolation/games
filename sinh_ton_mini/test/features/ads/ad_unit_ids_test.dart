import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/ads/data/ad_unit_ids.dart';

void main() {
  const valid = {
    'banner': 'ca-app-pub-3940256099942544/6300978111',
    'interstitial': 'ca-app-pub-3940256099942544/1033173712',
    'rewarded': 'ca-app-pub-3940256099942544/5224354917',
  };

  test('reads the three ids chosen by the build', () {
    final ids = AdUnitIds.parse(valid);
    expect(ids.banner, valid['banner']);
    expect(ids.interstitial, valid['interstitial']);
    expect(ids.rewarded, valid['rewarded']);
  });

  test('rejects missing, empty and app ids', () {
    expect(() => AdUnitIds.parse(null), throwsFormatException);
    for (final bad in ['', 'ca-app-pub-3940256099942544~3347511713']) {
      expect(
        () => AdUnitIds.parse({...valid, 'banner': bad}),
        throwsFormatException,
      );
    }
  });
}
