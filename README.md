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

The output is `build/app/outputs/flutter-apk/app-release.apk`. The APK is
signed with the debug key.

## Release

The `Flutter` workflow in `.github/workflows/flutter.yml` runs the analyzer
and the tests on every pull request and every push to `main`. After a green
push to `main`, it builds the release APK and publishes it:

- as a prerelease tagged `mobile-<commit>` (the five newest stay),
- on the rolling `mobile-latest` release, which always has the newest APK.

To install the newest APK on the phone, open the `mobile-latest` release on
GitHub and download `app-release.apk`.
