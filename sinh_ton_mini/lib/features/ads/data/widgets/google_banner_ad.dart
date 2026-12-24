import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../ad_unit_ids.dart';

/// Banner 320x50. SDK tự làm mới và tự tải lại, nên lỗi tải chỉ cần ẩn banner.
class GoogleBannerAd extends StatefulWidget {
  const GoogleBannerAd({super.key});

  @override
  State<GoogleBannerAd> createState() => _GoogleBannerAdState();
}

class _GoogleBannerAdState extends State<GoogleBannerAd> {
  BannerAd? _ad;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final String unitId;
    try {
      unitId = (await AdUnitIds.load()).banner;
    } on Object catch (error) {
      debugPrint('Banner unavailable: $error');
      return;
    }
    if (!mounted) return;
    final ad = BannerAd(
      adUnitId: unitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint(
            'Banner ad failed to load: ${error.code} ${error.message}',
          );
          unawaited(ad.dispose());
          if (mounted) setState(() => _ad = null);
        },
      ),
    );
    _ad = ad;
    unawaited(ad.load());
  }

  @override
  void dispose() {
    unawaited(_ad?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    return ad != null && _isLoaded ? AdWidget(ad: ad) : const SizedBox.shrink();
  }
}
