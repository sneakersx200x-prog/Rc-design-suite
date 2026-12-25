package com.example.rc_design_suite_app

import android.Manifest
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// Two methods, one reason: the app has no install or URL plugin, and the update
// notice has to hand a downloaded APK to Android's own installer. Everything
// else in the app is Dart.
class MainActivity : FlutterActivity() {
    private val channelName = "astruct/update"

    override fun onResume() {
        super.onResume()
        inForeground = true
    }

    override fun onPause() {
        inForeground = false
        super.onPause()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The check that runs with the app closed is scheduled here, and again
        // after every reboot by the receiver itself.
        UpdateCheckReceiver.schedule(this)
        // Android 13 and later will not show a notification without this. He is
        // asked once, here, and a refusal only removes the notification: the
        // notice inside the app still appears when he opens it.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 10)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installApk" -> installApk(call.argument<String>("path"), result)
                    "openInstallSettings" -> openInstallSettings(result)
                    "openUrl" -> openUrl(call.argument<String>("url"), result)
                    "notificationsEnabled" -> notificationsEnabled(result)
                    "declineVersion" -> {
                        val version = call.argument<String>("version")
                        if (version != null) {
                            UpdateCheckReceiver.rememberDeclined(this, version)
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    // The app cannot install its own update: no ordinary app can, on any Android
    // version. What it can do is put the file in front of the system installer,
    // which is what this does, and the person taps install there.
    private fun installApk(path: String?, result: MethodChannel.Result) {
        if (path.isNullOrEmpty()) {
            result.success("failed")
            return
        }
        val file = File(path)
        if (!file.exists()) {
            result.success("failed")
            return
        }
        // Android 8 and later will not let this app install anything until the
        // person allows it once, per app. It is a settings screen, not a browser,
        // and the Dart side tells him what it is for.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            result.success("needsPermission")
            return
        }
        try {
            // A file:// URI from one app to another has been refused since
            // Android 7.0, so the APK goes through this app's own provider with
            // a read grant that lasts for this intent.
            val uri = Uri.parse("content://$packageName.apkprovider/${file.name}")
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success("started")
        } catch (e: ActivityNotFoundException) {
            // Nothing on the phone opens a package.
            result.success("noInstaller")
        } catch (e: Exception) {
            result.success("failed")
        }
    }

    // Whether Android will actually show the update notification. The settings
    // screen says so when it will not, because a refused permission cannot be
    // asked for twice.
    private fun notificationsEnabled(result: MethodChannel.Result) {
        // areNotificationsEnabled arrived in Android 7; before it there is no
        // per-app switch to report.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            result.success(true)
            return
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        result.success(manager?.areNotificationsEnabled() ?: true)
    }

    // The release page, in whatever the phone opens links with. It is the way
    // out when the person will not let this app install anything: the same APK
    // is there and a browser download is the route every phone understands.
    private fun openUrl(url: String?, result: MethodChannel.Result) {
        if (url.isNullOrEmpty()) {
            result.success(false)
            return
        }
        try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    // The one Android screen that turns on "install unknown apps" for this app.
    // Before Android 8 the setting is global and there is no per-app screen, so
    // there is nothing to open and the Dart side says so.
    private fun openInstallSettings(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.success(false)
            return
        }
        try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.success(false)
        }
    }

    companion object {
        // The background check reads this before it posts: a notification on top
        // of the app that is showing him the same version is noise, and the
        // notice inside the app already says it.
        @Volatile
        var inForeground = false
    }
}
