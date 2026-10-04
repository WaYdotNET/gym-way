<p align="center"><img src="assets/logo/logo-512.png" width="160" alt="gym-way logo"></p>

# gym-way

gym-way is a Flutter app (Android and iOS) that tracks gym workouts. The app
shows the workout plan, logs each set (weight, repetitions, warm-up), runs the
rest timer and keeps a dated history with progress charts. All data stays on
the phone in SQLite. A JSON backup can move the data to another phone.

The app is in Italian. The UI text is in `lib/l10n/app_it.arb` (gen-l10n), so
you can add a language with one more ARB file.

## Exercise catalog

The exercise catalog and its thumbnails come from
[free-exercise-db](https://github.com/yuhonas/free-exercise-db) (Unlicense,
public domain). The files are in `assets/`. To refresh them, run:

```sh
dart run tool/fetch_exercise_catalog.dart
```

The user can replace a thumbnail with a photo from the camera or the gallery.

## Logo

The source of the logo is `assets/logo/gym-way.svg`. The CSS files in the same
folder make the variants: `rounded.css` for the README and the app bar,
`foreground.css` for the Android adaptive icon. The launcher icon settings are
in `flutter_launcher_icons.yaml`. If you change the SVG, run this script. It
needs `rsvg-convert` (Homebrew package `librsvg`):

```sh
tool/render_logo.sh
```

The script renders the PNG files in `assets/logo/` and regenerates the Android
and iOS launcher icons.

## Development

1. Get the dependencies: `flutter pub get`.
2. If you change `lib/data/database.dart`, generate the drift code:
   `dart run build_runner build`. Commit `lib/data/database.g.dart`.
3. Analyze: `flutter analyze --fatal-infos`.
4. Test: `flutter test`.

## Android APK

Gradle needs a JDK between 17 and 21. Set `JAVA_HOME` to one, then run:

```sh
flutter build apk --release
```

The output is `build/app/outputs/flutter-apk/app-release.apk`.

### Signing

Android installs an update only when the new APK has the same signature as
the installed one. If the signature changes, you must uninstall the app, and
that deletes the local data. For this reason, every release APK uses one
fixed key:

- CI reads the key from the `ANDROID_KEYSTORE_BASE64` and
  `ANDROID_KEYSTORE_PASSWORD` repository secrets (alias `gym-way`).
- A local build uses the key when `android/key.properties` exists. Git
  ignores this file. Without it, the local build uses the debug key.

Keep a copy of the keystore outside the repository. If you lose it, the next
APK cannot update the installed app.

## Release

The `Flutter` workflow in `.github/workflows/flutter.yml` runs the analyzer
and the tests on every pull request and every push to `main`. After a green
push to `main`, it builds the release APK and publishes the GitHub release
`v<version>`. The version comes from `version` in `pubspec.yaml`, and the
release notes come from the section of that version in `CHANGELOG.md`.

To install the newest APK on the phone, open
<https://github.com/WaYdotNET/gym-way/releases/latest> and download
`gym-way-v<version>.apk`.

Each merge to `main` publishes a new version. Before you merge a pull request,
do these steps:

1. Increase `version` in `pubspec.yaml` (for example `0.6.0+1` to `0.7.0+1`).
   CI sets the build number, so only the part before `+` matters.
2. Add a `## [<version>] - YYYY-MM-DD` section to `CHANGELOG.md` with the
   changes for the user.

The `Check version and changelog` step fails the pull request if the tag
`v<version>` already exists or if `CHANGELOG.md` has no section for the
version. The app shows its version and build number at the bottom of the
`Impostazioni` screen.
