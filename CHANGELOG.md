# Changelog

This file lists the changes in each release of gym-way. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the version
numbers follow [Semantic Versioning](https://semver.org/).

Each merge to `main` publishes the version in `pubspec.yaml` as a GitHub
release with the APK. The release notes are the section of that version in
this file.

## [0.16.1] - 2026-12-04

### Changed

- A new install starts with a generic example plan, `Scheda di esempio`,
  with the same 3 days and exercises. An app update does not change the
  plans that are already on the phone.
- The code is under the MIT License. The README lists the licenses of the
  files in `assets/`.

## [0.16.0] - 2026-11-25

### Added

- `Rinomina` in the long-press menu of an exercise. The new name shows
  at once in the library, the plans, the workout and the history. A name
  that another exercise uses gives an error and the old name stays.

### Changed

- After a session in which the top set weight went up, the next session
  keeps that weight and does not propose another increase. The helper
  line and the `Andamento` tab say that the weight went up last time.
  So the weight goes up at most once every two sessions.

## [0.15.1] - 2026-11-14

### Changed

- `Macchina occupata?` in the exercise view is now a swap icon at the top
  right of the header card. A long press shows its name.
- The progression advice for the first set is now one short line under
  the weight field, for example `+2,5 kg (ultima 30×10)`. The
  advice box under the set rows is removed. The `Andamento` tab keeps the
  full advice.
- The sets to do show the weight that the set panel proposes, for example
  `32,5 kg × 10`, and not the plan weight.

## [0.15.0] - 2026-11-14

### Added

- `Macchina occupata?` in the exercise view, and `Sostituisci esercizio`
  in the long-press menu of the list and the grid. The sheet offers to do
  the exercise later, the last substitute used, up to 3 alternatives for
  the same muscle with equipment that is usually free, or any exercise of
  the catalog. The swap changes only this workout, never the plan, and
  each exercise keeps its own history and progression.
- RPE and a short note for each set (for example `sedile 4`), from
  `RPE/nota` in the snackbar after `Fatto` or by tapping a logged set. The
  CSV export has the two new columns.
- A month calendar at the top of Storico, with the days of training, the
  weeks in a row at the plan target and the sessions of this week.
- Automatic backup every 7 days in `Download/GymWay`, which stays after
  the app is uninstalled. The last 5 backups are kept. `Fai backup ora`
  writes one at once.
- Workout reminders on the chosen days and time, with the next day of the
  plan.
- A summary at the top of a finished workout: duration, work sets, volume,
  exercises done, and the records of the day.

## [0.14.0] - 2026-11-14

### Added

- The exercise view has a new tab `Andamento`. It gives the advice for
  today, the weight of the first set and since when, its last increase,
  the last 8 workouts of the exercise with a mark on each increase, and a
  short guide to the reverse pyramid.
- The `Serie` tab has a reminder box under the set rows until the first
  set is logged: try a heavier first set, aim for the target reps at the
  same weight, or keep the weight after 3 workouts without progress. In
  the grid, an arrow marks the exercises whose first set is ready for more
  weight.

### Changed

- The progression follows the reverse pyramid. The first logged set is
  the heavy one: when it reaches the target reps, the next time it gets
  one weight step more. The next sets start from the weight of the set
  before, one step lower when that set missed the target reps.
- The reminder in the `Serie` tab replaces the progression hint above the
  weight and reps fields.
- The `+2,5` and `+1` buttons next to the weight and reps fields are gone:
  the fields take the weight and reps directly. The weight step setting
  stays, for the progression.

### Fixed

- The labels of the four exercise tabs are no longer cut on a phone screen.

## [0.13.0] - 2026-11-10

### Added

- Progress shows a body map of the week: each muscle group is colored by
  the number of work sets that train it. A secondary muscle counts half a
  set. Arrows move to the previous weeks.
- The progress of an exercise shows its records: max weight, best reps at
  that weight and estimated 1RM (Epley). A filter limits the chart to the
  last month, 3 months or year.
- After a session where every work set reached the target reps, the first
  set of the exercise suggests the next weight, and the set panel says so.
- Buttons in the set panel add the weight step or one repetition. The
  weight step is a setting: 1, 1.25, 2.5 or 5 kg.
- `Esporta storico (CSV)` in Backup exports every logged set as a CSV file
  for spreadsheets.

### Fixed

- A rest that was running or paused when Android closed the app comes back
  when the app opens again.
- Release APKs get a build number from the version (0.13.0 is 1300), so an
  APK always installs over the previous one.

## [0.12.0] - 2026-11-08

### Changed

- New "Minimal" interface on Material 3, with the blue of the logo as the
  primary color and a different color for each muscle group. Every exercise
  shows a muscle group badge.
- The app name is `GymWay`.
- Home shows the active plan, the next day and one primary button
  `Inizia` / `Riprendi`, with the last workouts below.
- The workout list shows thumbnail, muscle badge, target and set progress
  for each exercise. The grid shows the same data in compact form.
- The exercise view has three tabs: `Serie`, `Muscoli`, `Descrizione`.
  The set input and the rest timer stay anchored at the bottom.
- Progress shows max weight and volume with the change from the previous
  session. A chart appears only with two or more sessions.
- Settings are grouped in `Visualizzazione`, `Notifiche`, `Dati`.
- New muscle maps from MuscleMap (MIT): front and back of the body side by
  side, with the muscle group in the color of its badge. The maps are SVG
  files: 372 KB in total, against about 10 MB for the old PNG images.
- New logo: a blue dumbbell with an orange arrow. The launcher icon and the
  splash screen use a white background instead of the orange-red one, and
  the splash screen is dark in dark mode.

### Added

- Theme setting: system, light or dark.
- Body setting for the muscle maps: male or female.
- Secondary muscles: the Muscoli tab shows them in a lighter tint, and the
  legend lists them.
- Pause and resume for the rest timer. A paused rest keeps its time left
  and does not ring.

### Fixed

- Exercises without a generated image showed the placeholder icon. They
  show the catalog photo again.
- The `Lombari` and `Dorsali centrali` exercises did not show a muscle map.

## [0.11.0] - 2026-11-08

### Added

- Toggle in Settings to disable rest alarm sound and vibration independently.
- Muscle group silhouette images for all 17 muscle groups (male and female).
- Exercise images for 50 common exercises (male and female versions).
- Photo/Muscle toggle in exercise focus view to switch between exercise photos and muscle silhouette.

### Fixed

- Set compileSdk to 37 for flutter_local_notifications plugin compatibility.
## [0.10.0] - 2026-10-04

### Fixed

- At the end of a rest, the phone did not vibrate or play a sound, and the
  screen stayed off. Now an alarm notification `Recupero finito` rings and
  vibrates at the end of each rest. It also turns the screen on when the
  phone is locked. It uses the alarm volume, so the silent mode does not
  mute it. The notification goes away after 30 seconds or at the next set.

### Added

- The app asks for the permission to show notifications at the first rest.
  If the notifications are off, the app tells you to turn them on, because
  without them the end of the rest has no alert.

## [0.9.0] - 2026-10-04

### Added

- A splash screen with the gym-way logo when the app starts.
- `Novità` in the settings shows this changelog. After an update, the app
  shows the news of the new version one time.
- The exercise card and the open row of the list show what you did last
  time, for example `Ultima volta (lun 29 set): 30×10 · 30×10 · 32,5×8`.
- The home screen shows the date of the last workout of each day, and the
  label `Prossimo` on the day to do next.
- When all exercises are complete, a `Termina allenamento` button shows at
  the end of the workout.
- Tap a logged set to change or delete it. The long press also works.
- Android backs up the app data with its automatic backup. After a
  reinstall, Android can restore the plans, the history, the photos and
  the settings.

### Changed

- If you change the weight of a set, the next sets of that exercise in the
  same workout start from the new weight.
- In the cards view, when you complete an exercise, the next exercise to do
  opens.
- A workout that you forget to finish closes after 3 hours, at the time of
  its last set. It then shows in the history and in the progress.
- A workout without sets is not saved. `Termina allenamento` then goes
  back to the home screen.
- Before an import, the app shows the date of the backup and the number of
  workouts in it and on the phone.
- The app stays in portrait.
- The APK is for 64-bit phones only (arm64), so it is about half the size.

### Fixed

- `Annulla` after a set also stops its rest.
- If a set cannot be saved, the app shows an error and `Fatto` works again.
- The progress chart shows each workout on its correct day.
- `Modifica data` does not accept a future date.
- A damaged backup file shows `Backup non valido`, and the data on the
  phone stays the same.
- An import deletes the photos that no exercise uses.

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
