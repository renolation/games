package com.renolation.sinhton

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // ID quảng cáo được chọn lúc build (build.gradle.kts), Dart chỉ đọc lại.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sinh_ton_mini/ad_unit_ids",
        ).setMethodCallHandler { _, result ->
            val metaData = packageManager
                .getApplicationInfo(packageName, PackageManager.GET_META_DATA)
                .metaData
            result.success(
                listOf("banner", "interstitial", "rewarded", "appOpen")
                    .associateWith { metaData.getString("ad_unit.$it") },
            )
        }
    }
}
