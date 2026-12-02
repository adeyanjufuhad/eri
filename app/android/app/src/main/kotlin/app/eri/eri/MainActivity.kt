package app.eri.eri

import android.content.ComponentName
import android.content.Intent
import android.os.PowerManager
import android.service.notification.NotificationListenerService
import android.net.Uri
import android.os.Build
import java.io.File
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** Bridges the notification listener to Dart: lib/listener/notification_bridge.dart is the other side. */
class MainActivity : FlutterActivity() {
    private var sharedImage: String? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        takeShare(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        takeShare(intent)
    }

    /** Copies a shared image into the app's cache (the source URI's permission doesn't last). Stays on the phone. */
    private fun takeShare(i: Intent?) {
        if (i?.action != Intent.ACTION_SEND || i.type?.startsWith("image/") != true) return
        val uri: Uri = (if (Build.VERSION.SDK_INT >= 33) i.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else @Suppress("DEPRECATION") i.getParcelableExtra(Intent.EXTRA_STREAM)) ?: return
        runCatching {
            val out = File(cacheDir, "shared_receipt_${System.currentTimeMillis()}.img")
            contentResolver.openInputStream(uri)?.use { input -> out.outputStream().use { input.copyTo(it) } }
            sharedImage = out.absolutePath
        }
    }

    /** True when Android's battery optimisation leaves Eri alone (the listener survives a locked phone). */
    private fun batteryUnrestricted(): Boolean =
        getSystemService(PowerManager::class.java)?.isIgnoringBatteryOptimizations(packageName) == true

    /** The one-tap system dialog "Let Eri always run in background?"; falls back to the full list. */
    private fun askBatteryUnrestricted() {
        val direct = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))
        val ok = runCatching { startActivity(direct) }.isSuccess
        if (!ok) runCatching { startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) }
    }

    /** Eri's App info page: where Tecno/Infinix/itel and others keep their own "auto-start" / background switches. */
    private fun openAppSettings() {
        runCatching {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
        }
    }

    /** If Android dropped the listener (battery saver, update), ask it to reconnect whenever Eri comes to the front. */
    override fun onResume() {
        super.onResume()
        if (NotificationManagerCompat.getEnabledListenerPackages(this).contains(packageName)) {
            runCatching {
                NotificationListenerService.requestRebind(ComponentName(this, EriNotificationListener::class.java))
            }
        }
    }

    private fun installed(pkg: String): Boolean =
        runCatching { packageManager.getPackageInfo(pkg, 0) }.isSuccess

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "eri/notifications").setMethodCallHandler { call, result ->
            when (call.method) {
                "isPermissionGranted" -> result.success(
                    NotificationManagerCompat.getEnabledListenerPackages(this).contains(packageName)
                )
                "openPermissionSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }
                "drain" -> result.success(EriNotificationListener.drain(filesDir))
                // "Share -> Eri" on a receipt screenshot: the copy's path, once (lib/receipts/share_io.dart)
                "takeSharedImage" -> {
                    result.success(sharedImage)
                    sharedImage = null
                }
                // the bank apps Eri reads (EriNotificationListener ignores every other app)
                "getBankApps" -> result.success(EriNotificationListener.bankApps(this).toList())
                "setBankApps" -> {
                    EriNotificationListener.setBankApps(this, (call.arguments as List<*>).map { it as String })
                    result.success(null)
                }
                // which of these packages are installed (they're declared in the manifest's <queries>)
                "isBatteryUnrestricted" -> result.success(batteryUnrestricted())
                "askBatteryUnrestricted" -> {
                    askBatteryUnrestricted()
                    result.success(null)
                }
                "openAppSettings" -> {
                    openAppSettings()
                    result.success(null)
                }
                "manufacturer" -> result.success(Build.MANUFACTURER ?: "")
                "installedApps" -> result.success((call.arguments as List<*>).map { it as String }.filter { installed(it) })
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, "eri/notifications/ping").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                EriNotificationListener.sink = events
            }

            override fun onCancel(arguments: Any?) {
                EriNotificationListener.sink = null
            }
        })
    }
}
