# Identity: the app is ASTRUCT

The product is **ASTRUCT**. The name the user chose is what the icon, the
installer and the update prompt all say. It is not to be changed without his
word; the record of that word is in the conversation, not in this file.

## Where the name lives

| File | Value |
| --- | --- |
| `apps/mobile_app/pubspec.yaml` | `name: astruct` |
| every import | `package:astruct/...` |
| `lib/main.dart` | `title: 'ASTRUCT'` |
| `android/app/src/main/AndroidManifest.xml` | `android:label="ASTRUCT"` |
| `ios/Runner/Info.plist` | `CFBundleDisplayName` and `CFBundleName` = `ASTRUCT` |
| `android/app/src/main/res/values*/strings.xml` | the update notification title |
| `lib/update/apk_download_io.dart` | `kApkName = 'astruct-update.apk'` |
| the user agent on the update check | `ASTRUCT-update-check` |

## The identifiers that are not the name

These keep the `astruct` spelling and were never renamed with the display name:

- `astruct-projects` — the folder the projects are listed under
- `astruct.projects` — the stored key
- `astruct-update.apk` — the file the update is written to
- `astruct/update` — the cache folder

They are storage and wire names. Changing them would orphan projects already on
a phone, so they follow the storage rules, not the label on the icon.

## A rename is a build

A name change touches the package name, so `flutter pub get` must run before
anything is built, and the APK that carries a new name is a new release. The
version in `pubspec.yaml` does not change by itself.
