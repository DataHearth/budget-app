package io.github.datahearth.pecule

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.os.Build
import android.util.Log
import androidx.core.content.ContextCompat
import androidx.core.content.IntentCompat
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

private const val TAG = "AppUpdates"

/** Answers lib/app/updates.dart: how the app was installed, and installing the next one. */
class AppUpdates(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val packages = activity.packageManager
    private val installer = packages.packageInstaller

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "installed" -> result.success(installed())
            "stage" -> stage(File(call.arguments as String), result)
            "commit" -> commit(call.arguments as Int, result)
            "abandon" -> {
                installer.abandonSession(call.arguments as Int)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun installed(): Map<String, Any?> {
        val name = activity.packageName
        val info = packages.getPackageInfo(name, 0)
        return mapOf(
            "package" to name,
            "build" to PackageInfoCompat.getLongVersionCode(info),
            "version" to info.versionName,
            "installers" to installers(name),
            "fromStore" to
                (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    packages.getInstallSourceInfo(name).packageSource ==
                    PackageInstaller.PACKAGE_SOURCE_STORE),
        )
    }

    private fun installers(name: String): List<String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            // Android 7 names nothing for an APK opened by hand.
            @Suppress("DEPRECATION")
            return listOf(packages.getInstallerPackageName(name) ?: "com.android.packageinstaller")
        }
        val source = packages.getInstallSourceInfo(name)
        return listOfNotNull(
            source.installingPackageName,
            // Still named once uninstalled, unlike the one above.
            source.initiatingPackageName,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                source.updateOwnerPackageName
            } else {
                null
            },
        )
    }

    /** Copies [apk] into an installation session and answers its id. */
    private fun stage(apk: File, result: MethodChannel.Result) {
        thread {
            try {
                val id = write(apk)
                activity.runOnUiThread { result.success(id) }
            } catch (e: Exception) {
                Log.w(TAG, e)
                activity.runOnUiThread { result.error("stage", e.message, null) }
            }
        }
    }

    private fun write(apk: File): Int {
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(activity.packageName)
        params.setSize(apk.length())
        val id = installer.createSession(params)
        try {
            installer.openSession(id).use { session ->
                session.openWrite("pecule", 0, apk.length()).use { out ->
                    apk.inputStream().use { it.copyTo(out) }
                    session.fsync(out)
                }
            }
        } catch (e: Exception) {
            installer.abandonSession(id)
            throw e
        }
        return id
    }

    /**
     * Installs what session [id] holds, once the user confirmed it to the
     * system. Answers null, or why it did not; a success ends the app, most
     * often before the answer.
     */
    private fun commit(id: Int, result: MethodChannel.Result) {
        val action = "${activity.packageName}.UPDATE_STATUS"
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != id) return
                val status = intent.getIntExtra(
                    PackageInstaller.EXTRA_STATUS,
                    PackageInstaller.STATUS_FAILURE,
                )
                if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                    activity.startActivity(
                        IntentCompat.getParcelableExtra(
                            intent,
                            Intent.EXTRA_INTENT,
                            Intent::class.java,
                        ),
                    )
                    return
                }
                activity.unregisterReceiver(this)
                if (status != PackageInstaller.STATUS_SUCCESS) {
                    val why = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                    Log.w(TAG, "Not installed: $status, $why")
                }
                result.success(
                    when (status) {
                        PackageInstaller.STATUS_SUCCESS -> null
                        PackageInstaller.STATUS_FAILURE_ABORTED -> "cancelled"
                        PackageInstaller.STATUS_FAILURE_CONFLICT -> "conflict"
                        else -> "refused"
                    },
                )
            }
        }
        ContextCompat.registerReceiver(
            activity,
            receiver,
            IntentFilter(action),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        // Mutable: the system adds the status to it.
        val mutable =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val status = PendingIntent.getBroadcast(
            activity,
            id,
            Intent(action).setPackage(activity.packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or mutable,
        )
        installer.openSession(id).use { it.commit(status.intentSender) }
    }
}
