package com.territoryrunner.app

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val glanceChannel = "com.territoryrunner.app/glance_widget"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, glanceChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "updateWidget") {
                    val areaLabel = call.argument<String>("areaLabel") ?: "0 m²"
                    val streakLabel = call.argument<String>("streakLabel")
                        ?: "0d streak · Ready to run"
                    TerritoryGlanceWidgetProvider.saveAndRefresh(
                        applicationContext,
                        areaLabel,
                        streakLabel
                    )
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
    }
}
