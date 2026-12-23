# Identity: the app is Monsha

The product is **Monsha (منشأ)**. The name the user chose is what the icon,
the window title and the store listing say, and it is what every screen is
allowed to print.

## Where the name lives

| Place | Value |
|---|---|
| `apps/mobile_app/pubspec.yaml` | `name: monsha` |
| every import | `package:monsha/...` |
| `lib/main.dart` | `title: 'Monsha'` |
| `android/app/src/main/AndroidManifest.xml` | `android:label="Monsha"` |
| `ios/Runner/Info.plist` | `CFBundleDisplayName` and `CFBundleName` = `Monsha` |

## Intentional legacy identifiers

Four identifiers still carry the old word `astruct`. They are **not** misses,
and renaming them is a migration with its own test, not a search and replace:

| Identifier | Why it stays |
|---|---|
| `astruct-projects` (folder) | The folder the user's saved projects are already in. A rename without a migration leaves every saved project behind, and a migration that fails loses the user's work. |
| `astruct.projects` (web storage key) | Same: it addresses data that already exists. |
| `astruct-update.apk` (file name) | The updater's own file name; nothing user-facing. |
| `astruct/update` (method channel) | One string on two sides of a platform boundary; the Kotlin side answers on it. |

The rule that replaces the grep: no **user-visible** name may say ASTRUCT, and
no `package:` import, `title:` or `android:label` may.
