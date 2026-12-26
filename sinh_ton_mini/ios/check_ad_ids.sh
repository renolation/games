#!/bin/sh
# Chặn build Release khi thiếu ID quảng cáo thật, để không lỡ phát hành bản dùng
# ID thử nghiệm.
[ "$CONFIGURATION" = "Release" ] || exit 0

check() {
  if ! printf '%s' "$2" | grep -Eq "^ca-app-pub-[0-9]{16}$3[0-9]{10}\$" ||
    printf '%s' "$2" | grep -q 3940256099942544; then
    echo "error: $1 is missing or not a real AdMob ID. Copy ios/ad_ids.example.xcconfig to ios/ad_ids.local.xcconfig and fill it in." >&2
    exit 1
  fi
}

check REAL_AD_APP_ID "$AD_APP_ID" '~'
check REAL_AD_BANNER_ID "$AD_BANNER_ID" /
check REAL_AD_INTERSTITIAL_ID "$AD_INTERSTITIAL_ID" /
check REAL_AD_REWARDED_ID "$AD_REWARDED_ID" /
check REAL_AD_OPEN_ID "$AD_OPEN_ID" /
