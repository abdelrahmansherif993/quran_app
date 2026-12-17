package com.quran.reader.quran_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The home screen widget (lib/core/services/home_screen_widget.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mushaf/home_widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showPage" -> {
                        MushafWidgetProvider.showPage(this, (call.arguments as Number).toInt())
                        result.success(null)
                    }
                    "movedOnWidget" -> result.success(MushafWidgetProvider.movedOnWidget(this))
                    else -> result.notImplemented()
                }
            }
    }
}
