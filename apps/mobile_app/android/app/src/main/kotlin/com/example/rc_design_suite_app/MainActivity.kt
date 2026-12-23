package com.example.rc_design_suite_app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// One method, one reason: the app has no URL-opener plugin, and the update gate
// has to hand the APK link to the phone. Everything else in the app is Dart.
class MainActivity : FlutterActivity() {
    private val channelName = "astruct/update"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> openUrl(call.argument<String>("url"), result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun openUrl(url: String?, result: MethodChannel.Result) {
        if (url == null || url.isEmpty()) {
            result.success(false)
            return
        }
        try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(true)
        } catch (e: ActivityNotFoundException) {
            // No browser and nothing else that claims a link: the Dart side
            // prints the link itself rather than leaving a dead button.
            result.success(false)
        } catch (e: Exception) {
            result.success(false)
        }
    }
}
