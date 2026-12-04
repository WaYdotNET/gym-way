<p align="center"><img src="assets/logo/logo-wordmark.png" width="360" alt="GymWay logo"></p>

# gym-way

gym-way is a Flutter app (Android and iOS) that tracks gym workouts. The app
shows the workout plan, logs each set (weight and repetitions), runs the rest
timer and keeps a dated history with progress charts. All data stays on the
phone in SQLite. A JSON backup can move the data to another phone. Android
Auto Backup also saves the data to the Google account of the user.

The app works only in portrait mode. iOS is not tested: the project builds
for iPhone only, but nobody ran it on a device.

The app is in Italian. The UI text is in `lib/l10n/app_it.arb` (gen-l10n), so
you can add a language with one more ARB file.

## Exercise catalog

The exercise catalog and its images come from
[free-exercise-db](https://github.com/yuhonas/free-exercise-db), which
publishes the data and the images in the public domain under the
[Unlicense](https://unlicense.org/). Its data comes from
[wrkout/exercises.json](https://github.com/wrkout/exercises.json). The files
are in `assets/`. To refresh them, run:

```sh
dart run tool/fetch_exercise_catalog.dart
```

The user can replace a thumbnail with a photo from the camera or the gallery.

## Logo

The source of the logo mark is `assets/logo/gym-way.svg`. The CSS files in the
same folder make the variants: `mark.css` for the app bar, `foreground.css` for
the Android adaptive icon. The wordmark for this README is
`assets/logo/logo-wordmark.png`. The launcher icon settings are
in `flutter_launcher_icons.yaml`. If you change the SVG, run this script. It
needs `rsvg-convert` (Homebrew package `librsvg`):

```sh
tool/render_logo.sh
```

The script renders the PNG files in `assets/logo/` and regenerates the Android
and iOS launcher icons.

The native splash screen shows the colored mark on white, and on the dark
background color in dark mode. The
settings are in `flutter_native_splash.yaml`. If you change the logo or the
settings, regenerate the Android and iOS splash files:

```sh
dart run flutter_native_splash:create --path=flutter_native_splash.yaml
```

## Development

1. Get the dependencies: `flutter pub get`.
2. If you change `lib/data/database.dart`, generate the drift code:
   `dart run build_runner build`. Commit `lib/data/database.g.dart`.
3. Analyze: `flutter analyze --fatal-infos`.
4. Test: `flutter test`.

## Android APK

Gradle needs a JDK between 17 and 21. Set `JAVA_HOME` to one, then run:

```sh
flutter build apk --release --target-platform android-arm64
```

The output is `build/app/outputs/flutter-apk/app-release.apk`. It holds only
the arm64 code, because every supported phone runs arm64.

### Auto Backup

The backup rules are in `android/app/src/main/res/xml/`. They include all the
app files (the database and the exercise photos) and the shared preferences.
To test the rules on a device or an emulator, run:

```sh
adb shell bmgr backupnow dev.waydotnet.gym_way
adb uninstall dev.waydotnet.gym_way
adb install build/app/outputs/flutter-apk/app-release.apk
```

Then open the app. The plans, the history and the photos must be there.

### Automatic backup files

If the user turns on `Backup automatico` in the settings, the app writes the
JSON backup of the manual export to `Download/GymWay` in the shared storage.
The app writes a backup at start and on resume when the last one is 7 days
old or older, and keeps the 5 newest files. Android does not delete this
folder when the user uninstalls the app. The app writes there with the
`File` API, which needs Android 11 or later and no storage permission. On an
older Android version, the backup fails with an error message. To restore a
file, use `Importa backup` and pick the file in `Download/GymWay`.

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

A release is the GitHub release `v<version>` with the signed APK
`gym-way-v<version>.apk`. The version comes from `version` in `pubspec.yaml`,
and the release notes come from the section of that version in
`CHANGELOG.md`. There are two ways to make a release:

- **CI.** The `Flutter` workflow in `.github/workflows/flutter.yml` runs the
  analyzer and the tests on every pull request and every push to `main`.
  After a green push to `main`, it builds the release APK and publishes the
  release.
- **Local.** On a clean `main` that is in sync with `origin/main`, run
  `tool/release.sh`. The script does the same checks, runs the analyzer and
  the tests, builds the APK with the key in `android/key.properties`, verifies
  the signature with `apksigner` and publishes the release with `gh`. To do
  all the steps except the publication, run `tool/release.sh --dry-run`.

To install the newest APK on the phone, open
<https://github.com/WaYdotNET/gym-way/releases/latest> and download
`gym-way-v<version>.apk`.

Each release needs a new version. Before you merge a pull request into
`main`, do these steps:

1. Increase `version` in `pubspec.yaml` (for example `0.13.0+1300` to
   `0.14.0+1400`). Use `MAJOR.MINOR.PATCH`, with `MINOR` and `PATCH` below
   100.
2. Add a `## [<version>] - YYYY-MM-DD` section to `CHANGELOG.md` with the
   changes for the user.

The build number (the Android version code) comes from the version:
`major*10000 + minor*100 + patch`. For example, `0.13.0` gets `1300` and
`1.2.3` gets `10203`. Both release paths use this formula, so the build number
always grows with the version and Android accepts each APK as an update. The
part after `+` in `pubspec.yaml` is not used by the release builds.

The `Check version and changelog` step fails the pull request if the version
has the wrong format, if the tag `v<version>` already exists or if
`CHANGELOG.md` has no section for the version. The app shows its version and
build number at the bottom of the `Impostazioni` screen.

## License

The code of gym-way is under the [MIT License](LICENSE).

The third-party files in `assets/` keep their own licenses:

- `assets/exercises/` and `assets/exercise_catalog.json`: free-exercise-db,
  Unlicense (public domain).
- `assets/muscles/`: derived from MuscleMap, MIT License. The notice is in
  `assets/muscles/NOTICE.md`.
