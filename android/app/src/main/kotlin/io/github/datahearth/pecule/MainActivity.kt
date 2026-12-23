package io.github.datahearth.pecule

import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "pecule/device").setMethodCallHandler { call, result ->
            if (call.method == "name") {
                result.success(deviceName())
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(messenger, "io.github.datahearth.pecule/app_switcher")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setHidden" -> {
                        hideInRecents(call.arguments as Boolean)
                        result.success(null)
                    }
                    "blocksScreenshots" ->
                        result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(messenger, "io.github.datahearth.pecule/updates")
            .setMethodCallHandler(AppUpdates(this))
    }

    /** The name its user gave the device, or its model. */
    private fun deviceName(): String =
        Settings.Global.getString(contentResolver, "device_name")
            ?.takeIf { it.isNotBlank() }
            ?: Build.MODEL

    private fun hideInRecents(hidden: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(!hidden)
        } else if (hidden) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }
}
