package com.renolation.converter

import android.app.Application
import com.posthog.PostHogBeforeSend
import com.posthog.flutter.PosthogFlutterPlugin

/**
 * Several apps share one PostHog project, so every event must carry the name of
 * its app.
 *
 * Added here and not in Dart: the Android part of PostHog sends events such as
 * `Application Installed` by itself, and these never pass through Dart.
 */
class ConverterApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        PosthogFlutterPlugin.addBeforeSend(
            PostHogBeforeSend { event ->
                event.properties?.put("app", "converter")
                event
            },
        )
    }
}
