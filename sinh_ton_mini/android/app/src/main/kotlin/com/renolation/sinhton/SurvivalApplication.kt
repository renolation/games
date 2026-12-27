package com.renolation.sinhton

import android.app.Application
import com.posthog.PostHogBeforeSend
import com.posthog.flutter.PosthogFlutterPlugin

/**
 * Nhiều app dùng chung một project PostHog, nên mỗi event phải mang tên app.
 *
 * Gắn ở đây chứ không ở Dart: các event tự động như `Application Installed`
 * do phần Android của PostHog tự gửi và không đi qua Dart.
 */
class SurvivalApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        PosthogFlutterPlugin.addBeforeSend(
            PostHogBeforeSend { event ->
                event.properties?.put("app", "survival")
                event
            },
        )
    }
}
