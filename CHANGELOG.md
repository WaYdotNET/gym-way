# Changelog

This file lists the changes in each release of gym-way. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the version
numbers follow [Semantic Versioning](https://semver.org/).

Each merge to `main` publishes the version in `pubspec.yaml` as a GitHub
release with the APK. The release notes are the section of that version in
this file.

## [0.8.0] - 2026-10-04

### Added

- You can change the order of the days of a plan. In the plan screen, drag
  the handle at the left of a day to its new place. The home screen shows
  the days in the new order. The names of the days do not change.

## [0.7.0] - 2026-10-04

### Added

- While a workout is open, a bar above the navigation bar shows the day on
  every tab. If a rest runs, the bar also shows the time left and the
  exercise. Tap the bar to go back to the workout.
- The `Allenamento in corso` card on the home screen shows the running rest.

### Changed

- The rest goes on when you leave the workout, change tab or put the app in
  the background. The alert comes once at the end of the rest, also when
  you are not in the workout.
- Tap anywhere on the `Allenamento in corso` card to go back to the workout.
  Before, only `Riprendi` did this.
- When you go back to the workout, the app shows the exercise of the
  running rest. In the list view, the same row stays open.

### Fixed

- The rest timer stopped when you left the workout.

## [0.6.0] - 2026-10-04

### Added

- Each release has a version number and release notes from this changelog.
- The settings screen shows the app version and the build number.
- In the plan editor, `Personalizzato…` sets a rest that is not in the list.
  Type the seconds (`90`) or the minutes (`1:30`), from 5 seconds to
  15 minutes.
- During a workout, tap the rest time in the set panel to change the rest.
  The change applies to this workout only. The plan keeps its rest.
- Each day of a plan has a menu with `Rinomina` and `Elimina`.
- The day screen has a `Rinomina giorno` button.

### Changed

- The title of the day screen shows the new name of the day after a rename.

### Removed

- The warm-up option. Every logged set is a work set.

## [0.5.0] - 2026-10-04

### Changed

- The set panel is the footer of each exercise card.
- In the list layout, the set panel is in the expanded row.
- The grid shows no set panel.
- Each card shows the set count one time only.
- When the card of the running rest is not on screen, the app bar shows the
  rest countdown.

## [0.4.0] - 2026-10-04

### Changed

- One pinned set panel with one `Fatto` button replaces the set form.
- The rest starts after you tap `Fatto`. Tap the rest to skip it.
- A logged set gives a haptic signal, and `Annulla` undoes it.
- The warm-up option moved to the long-press sheet.

### Removed

- The circular rest timer.

## [0.3.0] - 2026-10-03

### Added

- A settings screen.
- A text size option: Normale, Grande, Molto grande.

### Changed

- The rest bar is always visible.
- The focus card fills the page.

## [0.2.0] - 2026-10-03

### Added

- A cards layout: a grid and a focus card that you swipe. A toggle switches
  between the cards layout and the list layout.
- Exercise descriptions that you can edit. The plan exercises have Italian
  descriptions. The other catalog exercises have the catalog instructions in
  English.
- Start and end images for each exercise.
- The app logo and the launcher icons.

### Changed

- Every release APK uses one fixed signing key. A new APK installs over the
  old one and keeps the data.

## [0.1.0] - 2026-10-03

### Added

- The workout plan "Plus B Riccione", loaded on the first launch.
- Set logging, with weight and reps filled in from the last session.
- A rest timer with vibration and sound.
- The workout history, grouped by month.
- Progress charts for each exercise.
- JSON backup export and import.
- The exercise catalog from free-exercise-db, with thumbnails and muscle
  groups.
- Your own exercise photos.
- Italian text in the whole app.
- A CI build that makes the release APK.
