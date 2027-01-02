package com.exma.exma_mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import vn.exma.ai.ReceiptMlKitPlugin
import vn.exma.push.ExmaPushPlugin

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (!flutterEngine.plugins.has(ReceiptMlKitPlugin::class.java)) {
            flutterEngine.plugins.add(ReceiptMlKitPlugin())
        }
        if (!flutterEngine.plugins.has(ExmaPushPlugin::class.java)) {
            flutterEngine.plugins.add(ExmaPushPlugin())
        }
    }
}
