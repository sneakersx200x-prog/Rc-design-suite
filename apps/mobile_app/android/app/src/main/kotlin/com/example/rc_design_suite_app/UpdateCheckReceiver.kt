package com.example.rc_design_suite_app

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.SocketTimeoutException
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * The half of the update check that runs while the app is closed.
 *
 * An alarm asks the release list the same question the launch check asks, and
 * posts one notification when the answer is a version newer than the one on the
 * phone. Every other outcome is silence: no network, a timeout, an error, a
 * release with no APK, no update at all, or a version he has already dismissed.
 * A check that cannot find out has nothing to say, and a check that says it
 * anyway is the nagging he would complain about.
 *
 * No dependency is used: an alarm, a thread and HttpURLConnection are the whole
 * of it, so the build needs nothing it does not already have.
 */
class UpdateCheckReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Scheduled first, before any work, so a slow check cannot cost the next
        // one its place.
        schedule(context)
        val pending = goAsync()
        Thread {
            try {
                check(context)
            } catch (t: Throwable) {
                // A background check that cannot run says nothing.
            } finally {
                pending.finish()
            }
        }.start()
    }

    private fun check(context: Context) {
        // The phone's data is limited and the release list does not change every
        // hour. The newest line in the log says when the last question was
        // asked, by this half or by the app; a question asked five minutes ago
        // is not asked again. An attempt that never reached the server spent
        // nothing, so it may try again much sooner than six hours.
        if (!checkDue(lastCheck(context), System.currentTimeMillis())) return
        val installed = installedVersion(context)
        if (installed == null) {
            record(context, null, REASON_NO_VERSION)
            return
        }
        val fetched = fetchLatestRelease()
        val release = fetched.release
        if (release == null) {
            record(context, null, fetched.reason)
            return
        }
        // The answer arrived, whatever the app then does with it.
        record(context, release.stamp, null)
        if (!isNewer(release, installed)) return
        if (release.stamp == declinedVersion(context)) return
        post(context, release.stamp)
    }

    /**
     * One line about this check, in the same file and the same shape the app
     * writes, so Settings can say what the last check found - including the
     * ones that happened while the app was closed and nobody was looking.
     */
    private fun record(context: Context, version: String?, failure: String?) {
        val line = buildString {
            append(stamp())
            append(if (failure == null) " ok " else " fail ")
            append(version ?: failure)
            append(" bg")
        }
        Log.d(TAG, "update check: $line")
        try {
            val dir = File(context.cacheDir, "update")
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, "last_check.txt")
            val kept = if (file.exists()) {
                file.readLines().filter { it.isNotBlank() }.takeLast(19)
            } else {
                emptyList()
            }
            file.writeText((kept + line).joinToString("\n") + "\n")
        } catch (t: Throwable) {
            // A file that will not write costs the line, not the check.
        }
    }

    private fun stamp(): String =
        SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            .apply { timeZone = TimeZone.getTimeZone("UTC") }
            .format(Date())

    /** The newest line of the log both halves write, or null when there is none. */
    private fun lastCheck(context: Context): LastCheck? {
        return try {
            val file = File(File(context.cacheDir, "update"), "last_check.txt")
            if (!file.exists()) return null
            val line = file.readLines().lastOrNull { it.isNotBlank() } ?: return null
            val parts = line.trim().split(WHITESPACE)
            if (parts.size < 3) return null
            val at = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
                .apply { timeZone = TimeZone.getTimeZone("UTC") }
                .parse(parts[0]) ?: return null
            LastCheck(at.time, parts[1] == "ok", parts[2])
        } catch (t: Throwable) {
            // An unreadable log is no reason to stay silent for ever.
            null
        }
    }

    private fun post(context: Context, version: String) {
        // The app is open: the notice inside it says the same thing, and a
        // notification over the top of it is noise.
        if (MainActivity.inForeground) return
        // Android 13 and later: without the notification permission there is no
        // notification, and the notice inside the app is the only signal left.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
            as? NotificationManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL,
                "Updates",
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            channel.description = "A new version of the app is published."
            manager.createNotificationChannel(channel)
        }
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: return
        open.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val tap = PendingIntent.getActivity(
            context,
            0,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        // It says a new version is available and what tapping does. It does not
        // say the app has already updated itself, because it has not.
        val notification = builder
            .setContentTitle(context.getString(R.string.update_title))
            .setContentText(context.getString(R.string.update_body))
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setAutoCancel(true)
            .setContentIntent(tap)
            .build()
        try {
            manager.notify(NOTIFICATION_ID, notification)
        } catch (e: SecurityException) {
            // The permission went away between the check and the post.
        }
    }

    /**
     * What the phone is running: the version name, and the build number Android
     * holds as the version code - the same number the pubspec's "+N" becomes,
     * so the two halves of the check compare the same thing.
     */
    private fun installedVersion(context: Context): Installed? {
        // A block body, not an expression body: the `?: return null` below is a
        // return, and Kotlin forbids a return inside an expression body. It was
        // the second error behind the visibility one, and the compiler never
        // reached it until the first was fixed.
        return try {
            val info = context.packageManager.getPackageInfo(context.packageName, 0)
            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode.toInt()
            } else {
                @Suppress("DEPRECATION")
                info.versionCode
            }
            Installed(info.versionName ?: return null, code)
        } catch (e: Exception) {
            null
        }
    }

    /** The newest published release, or the reason there is none to read. */
    private fun fetchLatestRelease(): Fetched {
        var connection: HttpURLConnection? = null
        try {
            connection = URL(RELEASE_URL).openConnection() as HttpURLConnection
            connection.connectTimeout = 8000
            connection.readTimeout = 8000
            connection.setRequestProperty("User-Agent", "ASTRUCT-update-check")
            connection.setRequestProperty("Accept", "application/vnd.github+json")
            val code = connection.responseCode
            if (code == 404) return Fetched(null, REASON_NOT_FOUND)
            if (code != 200) return Fetched(null, REASON_SERVER)
            val body = connection.inputStream.bufferedReader().use { it.readText() }
            val json = JSONObject(body)
            val tag = json.optString("tag_name")
            if (tag.isEmpty()) return Fetched(null, REASON_MALFORMED)
            val assets = json.optJSONArray("assets") ?: return Fetched(null, REASON_MALFORMED)
            for (i in 0 until assets.length()) {
                val asset = assets.optJSONObject(i) ?: continue
                val name = asset.optString("name")
                val url = asset.optString("browser_download_url")
                if (!name.endsWith(".apk", ignoreCase = true)) continue
                if (!url.startsWith("https://")) continue
                // The tag carries the version, the build and the branch the APK
                // was built from: `v1.18.3-30-train` and `v1.18.0+26` are both
                // published here. A tag this cannot read is not a release the
                // app acts on.
                val version = tagVersionOf(tag) ?: return Fetched(null, REASON_MALFORMED)
                return Fetched(
                    Release(
                        version = version,
                        build = buildNumber(tag),
                        downloadUrl = url,
                    ),
                    null,
                )
            }
            return Fetched(null, REASON_MALFORMED)
        } catch (t: SocketTimeoutException) {
            return Fetched(null, REASON_TIMEOUT)
        } catch (t: Throwable) {
            return Fetched(null, REASON_NO_NETWORK)
        } finally {
            connection?.disconnect()
        }
    }

    /**
     * What the phone is running: the version name and the build number.
     *
     * Internal, not private: the companion's `isNewer` takes it as a parameter
     * and is public, and Kotlin refuses a public function that exposes a
     * private-in-class type. That refusal is what stopped the release APK
     * building - the compile error, not a runtime one, and it was found by the
     * release build and by nothing else, because nothing else compiles this.
     */
    internal class Installed(val version: String, val build: Int)

    /** The published release: its version, its build and the APK to fetch. */
    internal class Release(
        val version: String,
        val build: Int?,
        val downloadUrl: String,
    ) {
        /** "1.17.0+22", or "1.17.0" when the tag carried no build. */
        val stamp: String
            get() = if (build == null) version else "$version+$build"
    }

    private class Fetched(val release: Release?, val reason: String?)

    companion object {
        const val ACTION = "com.example.rc_design_suite_app.CHECK_UPDATES"
        const val CHANNEL = "updates"
        const val NOTIFICATION_ID = 4101
        const val RELEASE_URL =
            "https://api.github.com/repos/sneakersx200x-prog/Rc-design-suite/releases/latest"
        private const val SIX_HOURS_MS = 6L * 60L * 60L * 1000L
        private const val OFFLINE_RETRY_MS = 15L * 60L * 1000L
        private const val INTERVAL_MS = SIX_HOURS_MS
        private const val TAG = "update-check"
        private const val PREFS = "update-check"
        private const val DECLINED = "declined-version"

        // The same words the app writes, so one line reads the same whichever
        // half of the check wrote it.
        private const val REASON_NO_NETWORK = "nonetwork"
        private const val REASON_TIMEOUT = "timeout"
        private const val REASON_NOT_FOUND = "notfound"
        private const val REASON_SERVER = "server"
        private const val REASON_MALFORMED = "malformed"
        private const val REASON_NO_VERSION = "noversion"

        /** Sets the next check. Inexact on purpose: the phone may move it to save
         *  battery, and a check that arrives an hour late is still a check. */
        fun schedule(context: Context) {
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return
            val intent = Intent(context, UpdateCheckReceiver::class.java).setAction(ACTION)
            val pending = PendingIntent.getBroadcast(
                context,
                1,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            try {
                alarm.set(AlarmManager.RTC, System.currentTimeMillis() + INTERVAL_MS, pending)
            } catch (e: SecurityException) {
                // Nothing to schedule; the launch check still runs.
            }
        }

        /** The version he dismissed, so the same one does not notify twice. */
        fun declinedVersion(context: Context): String? =
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(DECLINED, null)

        fun rememberDeclined(context: Context, version: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(DECLINED, version)
                .apply()
        }

        /** True when [latest] is a release this build does not have. */
        // internal, like the types it takes: a public function may not expose an
        // internal type either, which is why making the classes internal alone
        // did not compile.
        internal fun isNewer(latest: Release, installed: Installed): Boolean =
            isNewerRelease(
                latestVersion = latest.version,
                latestBuild = latest.build,
                installedVersion = installed.version,
                installedBuild = installed.build,
            )

        /**
         * Whether a check is allowed now, given the newest line in the log.
         *
         * The app's half asks the same question in `lib/update/update_gate.dart`
         * with the same two numbers, so the phone's data is spent once every six
         * hours whichever half asks. An attempt that never reached the network
         * spent nothing, so it may try again after fifteen minutes.
         */
        internal fun checkDue(
            last: LastCheck?,
            nowMs: Long,
            intervalMs: Long = SIX_HOURS_MS,
            offlineRetryMs: Long = OFFLINE_RETRY_MS,
        ): Boolean {
            if (last == null) return true
            val age = nowMs - last.atMs
            // A phone whose clock moved backwards must not lock the check out.
            if (age < 0) return true
            if (!last.ok &&
                (last.detail == REASON_NO_NETWORK || last.detail == REASON_TIMEOUT)
            ) {
                return age >= offlineRetryMs
            }
            return age >= intervalMs
        }

        /** The build a tag carries after "+", or after the version as
         *  "-30-" in `v1.18.3-30-train`, or null when it carries none. */
        private fun buildNumber(tag: String): Int? {
            val text = tag.trim()
            val plus = text.indexOf('+')
            if (plus >= 0) return text.substring(plus + 1).trim().toIntOrNull()
            val match = DASH_BUILD.find(text) ?: return null
            return match.groupValues[1].toIntOrNull()
        }
    }
}

/**
 * The comparison both halves of the update check make: a published release
 * against the build on the phone.
 * The version decides first, compared as numbers. When the versions are equal
 * the build number decides, because two builds can be published under one
 * version and a phone on the earlier one has to hear about it. A tag that
 * carries no build is build 0, so it can never claim to be ahead of a phone
 * that has one; a phone whose own build cannot be read falls back to the
 * version alone rather than going quiet for ever.
 *
 * It takes strings and numbers and returns a Boolean, so the cases in
 * `src/test/resources/update_build_cases.txt` run against it without a phone,
 * a network or an alarm. The app makes the same six decisions in
 * `lib/update/release_manifest.dart`, and the table is what keeps the two from
 * drifting apart.
 */
internal fun isNewerRelease(
    latestVersion: String,
    latestBuild: Int?,
    installedVersion: String,
    installedBuild: Int?,
): Boolean {
    val a = versionNumbers(latestVersion) ?: return false
    val b = versionNumbers(installedVersion) ?: return false
    for (i in 0 until maxOf(a.size, b.size)) {
        val x = if (i < a.size) a[i] else 0
        val y = if (i < b.size) b[i] else 0
        if (x != y) return x > y
    }
    if (installedBuild == null) return false
    return (latestBuild ?: 0) > installedBuild
}

/** The newest line of the check log, as the phone's clock reads it. */
internal class LastCheck(val atMs: Long, val ok: Boolean, val detail: String)

/** The version at the front of a tag: `v1.18.3-30-train` gives "1.18.3". */
internal fun tagVersionOf(tag: String): String? {
    val match = VERSION_AT_START.find(tag.trim()) ?: return null
    return match.groupValues[1]
}

/** The number at the front of a tag or a version name. */
private val VERSION_AT_START = Regex("^[vV]?(\\d+(?:\\.\\d+)*)")

/** A build written after the version: the `-30-` in `v1.18.3-30-train`. */
private val DASH_BUILD = Regex("^[vV]?\\d+(?:\\.\\d+)*-(\\d+)(?:-|$)")

private val WHITESPACE = Regex("\\s+")

/** The dotted numbers of a version, or null when there is no number in it. */
private fun versionNumbers(version: String): List<Int>? {
    val match = VERSION_AT_START.find(version.trim()) ?: return null
    val parts = mutableListOf<Int>()
    for (piece in match.groupValues[1].split(".")) {
        parts.add(piece.toIntOrNull() ?: return null)
    }
    return if (parts.isEmpty()) null else parts
}
