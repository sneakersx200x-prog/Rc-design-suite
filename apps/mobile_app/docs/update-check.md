# The update check, and the updater it feeds

Everything about how this app learns that a newer version exists, and what it
does about it. Written for whoever merges or maintains it, because most of the
wiring is on the Android side and none of it is visible from the Dart.

## The one remote fact

The newest published release, read from the app's own repository:

```
https://api.github.com/repos/sneakersx200x-prog/Rc-design-suite/releases/latest
```

No credential, no token, nothing write-capable in the binary: the release list
is public and the APK comes from the same response. Publishing a release is the
whole update. Nothing else has to be edited for the app to learn about it.

Two readers ask that one URL and nothing else:

| Reader | Where | When |
| --- | --- | --- |
| Launch check | `lib/update/release_source_io.dart` | on opening the app, and on coming back to it, but never more than once a day |
| Background check | `UpdateCheckReceiver.kt` | an alarm, about once a day |

Both compare the release's tag against the version installed and do nothing
unless the release is newer. They cannot disagree, because it is one number
compared to one number - and both read the tag the same way (see below).

## How often it asks

His connection is metered, and the release list does not change every hour. **One
question a day**, counted across both halves: the newest line in
`<cache>/update/last_check.txt` says when the last question was asked and by
whom, so a launch ten minutes after the alarm checked asks nothing at all
(`UpdateGate.checkDue`, `UpdateCheckReceiver.checkDue` - the same two numbers on
both sides). The build is handed to other people, and their data is not his to
spend either: the same day applies to every phone the app is installed on.

The one exception is an attempt that never reached the server: no network, or a
timeout. It spent nothing, so another try is allowed after fifteen minutes
rather than being silent for a day because the app was opened in a lift. A
phone whose clock has moved backwards is never locked out.

The cost of the rule is that a release published just after a check is noticed up
to a day later. That is the trade the budget asks for.

## What a tag has to look like

The tag carries the version, the build and (on some releases) the branch the APK
was built from. Two shapes are published on this repository and both are read:

| Tag | Version | Build |
| --- | --- | --- |
| `v1.17.0+22` | 1.17.0 | 22 |
| `v1.16.1` | 1.16.1 | none - build 0, never newer than a phone with a build |
| `v1.2.3-30-train` | 1.2.3 | 30 |

The version is the dotted number at the front; the build is what follows a `+`,
or a `-` and a number. A branch label after the build (`-train`) is ignored, and
a tag with no number in it is not a release the app acts on.

**This is not a detail.** The `-<build>-<branch>` shape arrived on 25 Dec, and a
parser that split the whole tag on `.` read `1.18.3-30-train` as no version at
all: `releases/latest` answered "malformed", the notice never came again, and
nothing on the phone said why. `test/fixtures/release_latest.json` is the real
answer saved from the endpoint, and `test/release_latest_fixture_test.dart` reads
it - so a parser that stops reading the shape this repository publishes fails a
test instead of going quiet.

## Fail-open, and why it is not negotiable

The app is offline-first and he works on sites with no signal. Every failure
comes back as "no answer" and the app opens and works exactly as it did: no
network, a timeout, a 404, a 403 from GitHub's 60-an-hour anonymous limit, a
body that is not the JSON expected, or a release with no APK attached. The 6 s
ceiling is `kReleaseCheckTimeout` in `lib/update/release_source.dart`.

A version check must never be able to stop a working build from starting. If a
change to this code can make the app fail to open, the change is wrong.

## The launch notice

`UpdateGate.check` (in `lib/update/update_gate.dart`) is called from
`main.dart` in a post-frame callback, with the app's navigator key, so it never
holds up the splash. If a newer release exists it shows `UpdateDialog`.

It is called a second time when the app comes back to the foreground, and for
one reason: a launch that was closed inside the six-second timeout used to say
nothing at all, so a phone whose owner opens the app for five seconds and puts
it away was never told anything. The second call is not a poll. It is dropped
when a check is already in flight, when the notice is already on screen, when
the last answer is less than 30 s old, and when he closed this same version's
notice in this run of the app. A notice closed with "Later" comes back at the
next launch, because the app does have to say it; it does not come back because
he switched to another app for a minute.

`UpdateDialog` has five states and the way out of each is deliberate:

| State | Action | Can he dismiss it? |
| --- | --- | --- |
| offer | Download update | No. This is the gate he asked for. |
| downloading | (disabled) with a bar and a byte count | No |
| ready (downloaded, install screen opened) | Install | Yes, "Later" |
| needsPermission (Android wants its one permission) | Open settings, or "Download from the page" | Yes, "Later" |
| failed | Retry, or "Download from the page" when the installer would not open | Yes, "Later" |

No cancel before the file is on the phone, and one after that, or after a
failure, or when Android is waiting on a permission. A gate the app cannot
satisfy would leave him with an app he cannot use.

A download that has not moved for 90 s gives up on its own rather than sitting
on a bar that never moves.

## The updater

1. `lib/update/apk_download_io.dart` fetches the APK into
   `<cache>/update/astruct-update.apk`, streaming to `.part` first so a broken
   connection never leaves something installable behind. Progress goes to the
   dialog. Failures are classified: no connection, file gone, server, no room.
2. The file is checked against **two numbers the release publishes beside it**,
   in this order:
   - **its length** (`size` on the asset), before a byte is hashed: a download
     that stopped early, or a server that answered with something else, is named
     as that (`DownloadFailure.size`, "got N of M bytes") instead of arriving as
     a vague hash failure;
   - **its SHA-256** (`digest`), over the finished file
     (`lib/update/sha256.dart`), computed in its own isolate: 25 MB of hashing on
     the main isolate is a stutter in the middle of a download, and nothing in
     this path may freeze the screen he is working on. The bytes themselves are
     written by async I/O as they arrive, which never blocks the UI either.

   Either one failing keeps the file under `astruct-update.apk.bad` and reports
   it: an APK that is not the published file is never offered, and the bytes are
   kept rather than swept, so the failure has evidence. Nothing installs a
   `.bad` file and nothing offers one; the next launch sweeps it. The length is
   also checked when a file from an earlier attempt is re-used after a restart,
   before it is hashed, and a stale file there is deleted.

   **No usable digest means no update.** If the release publishes no `digest`,
   or one that is not 64 hex characters, the app does not download and does not
   install: the notice says the release came without a usable hash and offers
   only Close. There is no path in this app that installs a file it could not
   verify, and that is a condition rather than a preference. It also means the
   release step is not optional: after publishing, look at the asset and confirm
   `digest` is there.
3. `install_apk.dart` hands the path to the Android side, which returns
   `started`, `needsPermission`, `noInstaller` or `failed`.
4. `MainActivity.installApk` checks `canRequestPackageInstalls()` on Android 8+
   and returns `needsPermission` if the person has not allowed it. The dialog
   then opens `ACTION_MANAGE_UNKNOWN_APP_SOURCES` for this package, which is a
   settings screen and not a browser, and offers Install again.
5. The file goes to the installer as a `content://` URI from `ApkProvider`,
   because a `file://` URI from one app to another has been refused since
   Android 7.0. `ApkProvider` serves read-only files from `<cache>/update/` and
   nothing else. It is written in the app rather than pulled from androidx so
   the build needs no dependency it does not already have.
6. A downloaded APK **survives a restart**. At launch the app re-hashes the file
   against the published digest: a match opens the notice on Install, so a
   phone on a metered connection does not pay for the same 25 MB twice because
   the app was closed before installing; a mismatch deletes it. Everything else
   in that folder is swept at the same moment, and the file is never deleted on
   the way out of the app, because the installer reads it after the hand-off.

The download is restartable rather than resumable: a retry starts from zero, and
the `.part` file is deleted on every failure, so a broken connection can never
leave something installable behind.

**The one tap at the install screen is the platform, not a gap.** No ordinary
app installs a package by itself on any Android version. Only the Play Store
can, and that is the road to a silent update later.

## The background check

`UpdateCheckReceiver.kt`:

- **Interval.** A day, set as a one-shot and re-armed on every fire, on app
  start (`MainActivity.onCreate`) and on `BOOT_COMPLETED`. Inexact on purpose:
  the phone may move it to save battery. A fire whose last check (from either
  half) is younger than a day returns without asking anything.
- **Work.** One `HttpURLConnection` GET of the same URL, 8 s timeouts, on a
  thread behind `goAsync()`. It parses `tag_name` and the first `https` `.apk`
  asset, compares against the version `PackageManager` reports for the package,
  and posts one notification if the release is newer. The tag is read by the same
  rules as the app's (`tagVersionOf`, `buildNumber` in the receiver), including
  the `-<build>-<branch>` shape.
- **Notification.** Channel `updates`, one notification id. Text lives in
  `res/values/strings.xml` and `res/values-ar/strings.xml`. It says a new
  version is available and that tapping downloads it; it never says the app has
  already updated itself. Tapping opens the app, and the launch check raises the
  notice.
- **Silence is the default.** No network, a timeout, an error, no APK, no
  update, or a dismissed version all produce nothing at all.
- **Dismissed version.** Closing the notice at all — the button, the back
  gesture or the barrier — records that version, because `UpdateGate` records it
  after the dialog route returns and nothing else closes that route. The version
  is stored in SharedPreferences through `declineVersion`, and the background
  check skips exactly that version until a newer one exists. The in-app notice
  still appears on open for a dismissed version: the notification is the one
  that stops nagging, not the notice.
- **Never while the app is open.** `MainActivity` keeps a foreground flag and the
  receiver returns before posting if it is set: a notification on top of the app
  that is already showing him the same version is noise.
- **A refused permission is visible.** The settings screen asks the channel
  whether Android will show notifications and prints one line when it will not:
  «الإشعارات مقفولة: هنقولك جوه التطبيق لما يبقى فيه تحديث.»

### What survives, and what goes quiet

- Swiping the app out of recents does **not** lose the check: the alarm belongs
  to the system, which starts the receiver whether or not the app is running.
- A **force-stop** does. The app is in the stopped state, its alarms are gone,
  and it receives no broadcasts, including `BOOT_COMPLETED`, until it is opened
  once.
- A **reboot** clears all alarms; `BOOT_COMPLETED` re-arms them.
- **Doze**: alarms do not fire while the device is in Doze and are deferred
  until it leaves, so a daily check can arrive late.
- **App standby buckets**: the bucket decides how often an app may trigger
  alarms, and the restricted bucket on Android 12+ is the most restrictive.
- **Hibernation** on Android 12+: months without interaction let the system
  reset permissions and hibernate the app, cancelling its alarms.

No battery-optimisation exemption is requested (Play-restricted, intrusive) and
no exact alarms are used (special access on Android 12+, meant for user-facing
timing). So: the notification is best effort, and opening the app always tells
the truth.

## The four states he sees

The app never leaves him guessing where the update is. There are four states and
each has its own words on the screen:

| State | Where | Words |
| --- | --- | --- |
| up to date | Settings, under About | «أنت على أحدث إصدار · v1.15.2 (build 18) · الساعة 20:59» |
| a new version is published | the notice, first frame | «نزل إصدار أحدث من التطبيق…» + `تحميل التحديث` |
| downloading | the notice, bar + line | «بيتنزّل التحديث…» + «40% · 10 MB من 25 MB» |
| ready to install | the notice, after the hash matches | «التحديث اتنزّل. ثبّته عشان يخلص.» + `تثبيت` |

Two things the screen says rather than hides. Android will not install anything
silently: the notice says so in the offer, and the last tap is his, at the
system installer. And the permission Android asks for once - install from
unknown sources - is explained in place, with the reason it is safe here: the
file comes from the same place the app was installed from, so it replaces the
old copy and keeps his projects.

The version in the up-to-date line comes from `installedStamp` in
`lib/app_version.dart`, which is the same expression the settings footer prints.
It is not the version the check found and not a stored one: two numbers for one
build on one screen is the doubt this whole feature exists to remove.

A failure is never a dead end and never a blank screen: the sentence says what
went wrong (no connection, file gone, no room, server error, hash mismatch,
installer not opened), and the notice offers a retry and a way out. The app
itself opens and works on the old version throughout: nothing in this path can
stop it starting.

## The record of the last check

A notice that never arrives, with nothing written anywhere, is the one failure
nobody can describe. So every check writes one line to
`<cache>/update/last_check.txt`, from both halves:

```
2026-12-23T18:59:04.120Z ok 1.15.0 app
2026-12-23T19:12:40.500Z fail nonetwork bg
```

The fields are the time (UTC), `ok` or `fail`, the newest version or the reason,
and which half wrote it (`app` or `bg`). The reasons are `nonetwork`, `timeout`,
`notfound`, `server`, `malformed`, `unsupported` and `noversion`. The file keeps
the last twenty lines, and the APK sweep in `clearDownloadedApks` only touches
`.apk` and `.part` files, so it never takes the record with it.

Settings shows the newest line under "About the app": «فحص التحديث: نجح · أحدث
إصدار v1.15.0 · الساعة 20:59» or «فحص التحديث: فشل · مفيش اتصال بالنت · الساعة
21:12», and «لسه ما اتعملش» before the first check. The same line goes to
logcat under the `update-check` tag, so a phone plugged into a computer can be
read without opening anything.

## Coverage: which update is the first real one

The notice, the notification and the in-app installer first shipped in **build
1.13.0**, the build tagged `v1.13.0` at `7ef3bda`. Every build before it has no
check in it at all, so it can neither see an update nor be moved by one.

That makes the update **from 1.13.0 to the next release the first real update**:
the only one in which a phone that is out of date can be told so and update
itself. Anything earlier is not covered, and 1.13.0 has to be installed by hand
once, by whatever route it was sent.

The digest check landed after 1.13.0 (`79d71f5`), so the next release is also
the first whose download is verified against the published hash.

## Merging this, and cutting a release

- `lib/app_version.dart` holds `kAppVersion` and `kAppBuild`; `pubspec.yaml`
  holds `version: <same>+<build>`. They must be bumped **together**, and
  `test/app_version_test.dart` fails the build if they drift.
- That same test also hardcodes the stamp it expects
  (`startsWith('v1.12.3 (build 13) · ')`), so a version bump has to edit it.
- **The feature is dormant until a release with a higher tag exists.** The
  launch check and the background check both compare against the release list,
  so a build at the version already published stays silent. Publishing the
  release with the APK attached is what turns it on.
- `INTERNET` is the app's only network use; `REQUEST_INSTALL_PACKAGES`,
  `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED` are the three the updater
  needs. The provider authority is `${applicationId}.apkprovider`, so it follows
  the application id and needs no edit if that ever changes.
- The check reads the repository that is public today. If it is ever made
  private, both the check and the download stop working: release assets on a
  private repository need a login.
