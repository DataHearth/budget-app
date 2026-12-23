package io.github.datahearth.pecule

import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pecule/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "name") {
                    result.success(deviceName())
                } else {
                    result.notImplemented()
                }
            }
    }

    /** The name its user gave the device, or its model. */
    private fun deviceName(): String =
        Settings.Global.getString(contentResolver, "device_name")
            ?.takeIf { it.isNotBlank() }
            ?: Build.MODEL
}
