import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('it')];

  /// No description provided for @appTitle.
  ///
  /// In it, this message translates to:
  /// **'GymWay'**
  String get appTitle;

  /// No description provided for @navWorkout.
  ///
  /// In it, this message translates to:
  /// **'Allenamento'**
  String get navWorkout;

  /// No description provided for @navHistory.
  ///
  /// In it, this message translates to:
  /// **'Storico'**
  String get navHistory;

  /// No description provided for @navProgress.
  ///
  /// In it, this message translates to:
  /// **'Progressi'**
  String get navProgress;

  /// No description provided for @backupTitle.
  ///
  /// In it, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @backupExport.
  ///
  /// In it, this message translates to:
  /// **'Esporta backup'**
  String get backupExport;

  /// No description provided for @backupImport.
  ///
  /// In it, this message translates to:
  /// **'Importa backup'**
  String get backupImport;

  /// No description provided for @backupShareSubject.
  ///
  /// In it, this message translates to:
  /// **'Backup gym-way'**
  String get backupShareSubject;

  /// No description provided for @backupImported.
  ///
  /// In it, this message translates to:
  /// **'Backup importato'**
  String get backupImported;

  /// No description provided for @backupInvalid.
  ///
  /// In it, this message translates to:
  /// **'Backup non valido'**
  String get backupInvalid;

  /// No description provided for @backupImportFailed.
  ///
  /// In it, this message translates to:
  /// **'Import fallito: {message}'**
  String backupImportFailed(String message);

  /// No description provided for @historyTitle.
  ///
  /// In it, this message translates to:
  /// **'Storico'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun allenamento registrato'**
  String get historyEmpty;

  /// No description provided for @historySessionSubtitle.
  ///
  /// In it, this message translates to:
  /// **'{date} · {minutes} min · {sets} serie · {volume}'**
  String historySessionSubtitle(
    String date,
    int minutes,
    int sets,
    String volume,
  );

  /// No description provided for @historyChangeDate.
  ///
  /// In it, this message translates to:
  /// **'Modifica data'**
  String get historyChangeDate;

  /// No description provided for @historyDelete.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get historyDelete;

  /// No description provided for @historyCancel.
  ///
  /// In it, this message translates to:
  /// **'Annulla'**
  String get historyCancel;

  /// No description provided for @historyDeleteConfirm.
  ///
  /// In it, this message translates to:
  /// **'Eliminare l\'allenamento?'**
  String get historyDeleteConfirm;

  /// No description provided for @historyNotDone.
  ///
  /// In it, this message translates to:
  /// **'Non eseguito'**
  String get historyNotDone;

  /// No description provided for @historyColumnSet.
  ///
  /// In it, this message translates to:
  /// **'Serie'**
  String get historyColumnSet;

  /// No description provided for @historyColumnWeight.
  ///
  /// In it, this message translates to:
  /// **'Peso'**
  String get historyColumnWeight;

  /// No description provided for @historyColumnReps.
  ///
  /// In it, this message translates to:
  /// **'Rip.'**
  String get historyColumnReps;

  /// No description provided for @historyColumnRest.
  ///
  /// In it, this message translates to:
  /// **'Recupero'**
  String get historyColumnRest;

  /// No description provided for @historyTargetLine.
  ///
  /// In it, this message translates to:
  /// **'{target} · rec {rest}'**
  String historyTargetLine(String target, String rest);

  /// No description provided for @progressTitle.
  ///
  /// In it, this message translates to:
  /// **'Progressi'**
  String get progressTitle;

  /// No description provided for @progressEmpty.
  ///
  /// In it, this message translates to:
  /// **'Registra qualche serie con peso per vedere i progressi'**
  String get progressEmpty;

  /// No description provided for @progressLastSet.
  ///
  /// In it, this message translates to:
  /// **'Ultimo: {weight} × {reps} · {date}'**
  String progressLastSet(String weight, String reps, String date);

  /// No description provided for @progressMaxWeight.
  ///
  /// In it, this message translates to:
  /// **'Peso max'**
  String get progressMaxWeight;

  /// No description provided for @progressVolume.
  ///
  /// In it, this message translates to:
  /// **'Volume'**
  String get progressVolume;

  /// No description provided for @plansTitle.
  ///
  /// In it, this message translates to:
  /// **'Schede'**
  String get plansTitle;

  /// No description provided for @plansNew.
  ///
  /// In it, this message translates to:
  /// **'Nuova scheda'**
  String get plansNew;

  /// No description provided for @plansActive.
  ///
  /// In it, this message translates to:
  /// **'Attiva'**
  String get plansActive;

  /// No description provided for @plansDeleteTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare la scheda?'**
  String get plansDeleteTitle;

  /// No description provided for @plansDeleteMessage.
  ///
  /// In it, this message translates to:
  /// **'La scheda verrà eliminata. Lo storico degli allenamenti resta.'**
  String get plansDeleteMessage;

  /// No description provided for @plansName.
  ///
  /// In it, this message translates to:
  /// **'Nome'**
  String get plansName;

  /// No description provided for @plansNotes.
  ///
  /// In it, this message translates to:
  /// **'Note'**
  String get plansNotes;

  /// No description provided for @plansRequired.
  ///
  /// In it, this message translates to:
  /// **'Obbligatorio'**
  String get plansRequired;

  /// No description provided for @plansEditTitle.
  ///
  /// In it, this message translates to:
  /// **'Modifica scheda'**
  String get plansEditTitle;

  /// No description provided for @plansSetActive.
  ///
  /// In it, this message translates to:
  /// **'Imposta come attiva'**
  String get plansSetActive;

  /// No description provided for @plansExerciseCount.
  ///
  /// In it, this message translates to:
  /// **'{count} esercizi'**
  String plansExerciseCount(int count);

  /// No description provided for @plansDeleteDayTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare il giorno?'**
  String get plansDeleteDayTitle;

  /// No description provided for @plansDeleteDayMessage.
  ///
  /// In it, this message translates to:
  /// **'Il giorno e i suoi esercizi verranno eliminati.'**
  String get plansDeleteDayMessage;

  /// No description provided for @plansAddDay.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi giorno'**
  String get plansAddDay;

  /// No description provided for @plansDefaultDayName.
  ///
  /// In it, this message translates to:
  /// **'Giorno {number}'**
  String plansDefaultDayName(int number);

  /// No description provided for @plansDayDialogTitle.
  ///
  /// In it, this message translates to:
  /// **'Giorno'**
  String get plansDayDialogTitle;

  /// No description provided for @plansDayFocus.
  ///
  /// In it, this message translates to:
  /// **'Gruppi muscolari'**
  String get plansDayFocus;

  /// No description provided for @plansDayOptions.
  ///
  /// In it, this message translates to:
  /// **'Opzioni giorno'**
  String get plansDayOptions;

  /// No description provided for @plansDragDay.
  ///
  /// In it, this message translates to:
  /// **'Trascina per riordinare'**
  String get plansDragDay;

  /// No description provided for @plansRenameDay.
  ///
  /// In it, this message translates to:
  /// **'Rinomina'**
  String get plansRenameDay;

  /// No description provided for @plansRenameDayTooltip.
  ///
  /// In it, this message translates to:
  /// **'Rinomina giorno'**
  String get plansRenameDayTooltip;

  /// No description provided for @plansDeleteDay.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get plansDeleteDay;

  /// No description provided for @restCustom.
  ///
  /// In it, this message translates to:
  /// **'Personalizzato…'**
  String get restCustom;

  /// No description provided for @restCustomTitle.
  ///
  /// In it, this message translates to:
  /// **'Recupero personalizzato'**
  String get restCustomTitle;

  /// No description provided for @restCustomHint.
  ///
  /// In it, this message translates to:
  /// **'Secondi (90) o minuti (1:30)'**
  String get restCustomHint;

  /// Validator of the custom rest dialog: the allowed range.
  ///
  /// In it, this message translates to:
  /// **'Da 5\" a 15\''**
  String get restInvalid;

  /// No description provided for @restNone.
  ///
  /// In it, this message translates to:
  /// **'Nessun recupero'**
  String get restNone;

  /// No description provided for @plansAddExercise.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi esercizio'**
  String get plansAddExercise;

  /// No description provided for @plansDeleteExerciseTitle.
  ///
  /// In it, this message translates to:
  /// **'Eliminare l\'esercizio?'**
  String get plansDeleteExerciseTitle;

  /// No description provided for @plansDeleteExerciseMessage.
  ///
  /// In it, this message translates to:
  /// **'L\'esercizio verrà tolto da questo giorno.'**
  String get plansDeleteExerciseMessage;

  /// No description provided for @plansExerciseSubtitle.
  ///
  /// In it, this message translates to:
  /// **'{target} · rec {rest} · {weight}'**
  String plansExerciseSubtitle(String target, String rest, String weight);

  /// No description provided for @plansExercise.
  ///
  /// In it, this message translates to:
  /// **'Esercizio'**
  String get plansExercise;

  /// No description provided for @plansKindReps.
  ///
  /// In it, this message translates to:
  /// **'Serie × ripetizioni'**
  String get plansKindReps;

  /// No description provided for @plansKindDuration.
  ///
  /// In it, this message translates to:
  /// **'Durata'**
  String get plansKindDuration;

  /// No description provided for @plansSets.
  ///
  /// In it, this message translates to:
  /// **'Serie'**
  String get plansSets;

  /// No description provided for @plansReps.
  ///
  /// In it, this message translates to:
  /// **'Ripetizioni'**
  String get plansReps;

  /// No description provided for @plansMinutes.
  ///
  /// In it, this message translates to:
  /// **'Minuti'**
  String get plansMinutes;

  /// No description provided for @plansRest.
  ///
  /// In it, this message translates to:
  /// **'Recupero'**
  String get plansRest;

  /// No description provided for @plansTargetWeight.
  ///
  /// In it, this message translates to:
  /// **'Peso scheda (kg)'**
  String get plansTargetWeight;

  /// No description provided for @plansInvalidWeight.
  ///
  /// In it, this message translates to:
  /// **'Peso non valido'**
  String get plansInvalidWeight;

  /// No description provided for @plansSave.
  ///
  /// In it, this message translates to:
  /// **'Salva'**
  String get plansSave;

  /// No description provided for @workoutPlansTooltip.
  ///
  /// In it, this message translates to:
  /// **'Schede'**
  String get workoutPlansTooltip;

  /// No description provided for @workoutInProgress.
  ///
  /// In it, this message translates to:
  /// **'Allenamento in corso'**
  String get workoutInProgress;

  /// No description provided for @workoutResume.
  ///
  /// In it, this message translates to:
  /// **'Riprendi'**
  String get workoutResume;

  /// No description provided for @workoutNotes.
  ///
  /// In it, this message translates to:
  /// **'Note'**
  String get workoutNotes;

  /// No description provided for @workoutDayTitle.
  ///
  /// In it, this message translates to:
  /// **'{name} — {focus}'**
  String workoutDayTitle(String name, String focus);

  /// No description provided for @workoutDayExerciseCount.
  ///
  /// In it, this message translates to:
  /// **'{count} esercizi'**
  String workoutDayExerciseCount(int count);

  /// No description provided for @workoutStart.
  ///
  /// In it, this message translates to:
  /// **'Inizia'**
  String get workoutStart;

  /// No description provided for @workoutNoActivePlan.
  ///
  /// In it, this message translates to:
  /// **'Nessuna scheda attiva'**
  String get workoutNoActivePlan;

  /// No description provided for @workoutGoToPlans.
  ///
  /// In it, this message translates to:
  /// **'Vai alle schede'**
  String get workoutGoToPlans;

  /// No description provided for @workoutOpenSessionTitle.
  ///
  /// In it, this message translates to:
  /// **'Hai un allenamento in corso'**
  String get workoutOpenSessionTitle;

  /// No description provided for @workoutCloseAndStartNew.
  ///
  /// In it, this message translates to:
  /// **'Chiudi e inizia nuovo'**
  String get workoutCloseAndStartNew;

  /// No description provided for @workoutStartedAt.
  ///
  /// In it, this message translates to:
  /// **'Iniziato alle {time}'**
  String workoutStartedAt(String time);

  /// No description provided for @workoutMenuTooltip.
  ///
  /// In it, this message translates to:
  /// **'Menu allenamento'**
  String get workoutMenuTooltip;

  /// No description provided for @workoutAddExercise.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi esercizio'**
  String get workoutAddExercise;

  /// No description provided for @workoutFinish.
  ///
  /// In it, this message translates to:
  /// **'Termina allenamento'**
  String get workoutFinish;

  /// No description provided for @workoutTargetLine.
  ///
  /// In it, this message translates to:
  /// **'{target} · rec {rest} · scheda {weight}'**
  String workoutTargetLine(String target, String rest, String weight);

  /// No description provided for @workoutSetWeightRow.
  ///
  /// In it, this message translates to:
  /// **'{number} · {weight} × {reps}'**
  String workoutSetWeightRow(int number, String weight, String reps);

  /// No description provided for @workoutSetDurationRow.
  ///
  /// In it, this message translates to:
  /// **'{number} · {minutes} min'**
  String workoutSetDurationRow(int number, int minutes);

  /// No description provided for @workoutDone.
  ///
  /// In it, this message translates to:
  /// **'Fatto'**
  String get workoutDone;

  /// Set panel info line when the exercise has no target set count.
  ///
  /// In it, this message translates to:
  /// **'Serie {number}'**
  String workoutSetNumber(int number);

  /// Set panel info line: next work set number of the target set count.
  ///
  /// In it, this message translates to:
  /// **'Serie {number}/{target}'**
  String workoutSetOfTarget(int number, int target);

  /// No description provided for @workoutSetLogged.
  ///
  /// In it, this message translates to:
  /// **'Serie registrata'**
  String get workoutSetLogged;

  /// No description provided for @workoutUndo.
  ///
  /// In it, this message translates to:
  /// **'Annulla'**
  String get workoutUndo;

  /// Tooltip of the running rest countdown: a tap skips the rest.
  ///
  /// In it, this message translates to:
  /// **'Salta recupero'**
  String get workoutSkipRest;

  /// Set panel before the rest starts, with the rest time of the current exercise.
  ///
  /// In it, this message translates to:
  /// **'Recupero {rest}'**
  String workoutRestTime(String rest);

  /// Tooltip and sheet title of the rest time in the set panel: a tap changes the rest of this session.
  ///
  /// In it, this message translates to:
  /// **'Cambia recupero'**
  String get workoutChangeRest;

  /// Running rest outside the workout screen: time left and the exercise of the rest.
  ///
  /// In it, this message translates to:
  /// **'Recupero {time} · {exercise}'**
  String workoutRestLeft(String time, String exercise);

  /// No description provided for @settingsTitle.
  ///
  /// In it, this message translates to:
  /// **'Impostazioni'**
  String get settingsTitle;

  /// App version line at the bottom of the settings screen.
  ///
  /// In it, this message translates to:
  /// **'Versione {version} (build {build})'**
  String settingsVersion(String version, String build);

  /// No description provided for @settingsTextSize.
  ///
  /// In it, this message translates to:
  /// **'Dimensione testo'**
  String get settingsTextSize;

  /// No description provided for @settingsTextSizeNormal.
  ///
  /// In it, this message translates to:
  /// **'Normale'**
  String get settingsTextSizeNormal;

  /// No description provided for @settingsTextSizeLarge.
  ///
  /// In it, this message translates to:
  /// **'Grande'**
  String get settingsTextSizeLarge;

  /// No description provided for @settingsTextSizeExtraLarge.
  ///
  /// In it, this message translates to:
  /// **'Molto grande'**
  String get settingsTextSizeExtraLarge;

  /// Sample line that shows the chosen text size.
  ///
  /// In it, this message translates to:
  /// **'Chest press · 4x10 · rec 1\' · scheda 30 kg'**
  String get settingsTextPreview;

  /// No description provided for @settingsWorkoutLayout.
  ///
  /// In it, this message translates to:
  /// **'Vista allenamento'**
  String get settingsWorkoutLayout;

  /// No description provided for @settingsLayoutCards.
  ///
  /// In it, this message translates to:
  /// **'Schede'**
  String get settingsLayoutCards;

  /// No description provided for @settingsLayoutList.
  ///
  /// In it, this message translates to:
  /// **'Elenco'**
  String get settingsLayoutList;

  /// No description provided for @setWeightLabel.
  ///
  /// In it, this message translates to:
  /// **'Peso (kg)'**
  String get setWeightLabel;

  /// No description provided for @setRepsLabel.
  ///
  /// In it, this message translates to:
  /// **'Ripetizioni'**
  String get setRepsLabel;

  /// No description provided for @setMinutesLabel.
  ///
  /// In it, this message translates to:
  /// **'Minuti'**
  String get setMinutesLabel;

  /// No description provided for @setInvalidWeight.
  ///
  /// In it, this message translates to:
  /// **'Peso non valido (0–500 kg)'**
  String get setInvalidWeight;

  /// No description provided for @setInvalidNumber.
  ///
  /// In it, this message translates to:
  /// **'Numero non valido'**
  String get setInvalidNumber;

  /// No description provided for @setEditAction.
  ///
  /// In it, this message translates to:
  /// **'Modifica'**
  String get setEditAction;

  /// No description provided for @setDeleteAction.
  ///
  /// In it, this message translates to:
  /// **'Elimina'**
  String get setDeleteAction;

  /// No description provided for @setDeleteConfirm.
  ///
  /// In it, this message translates to:
  /// **'Eliminare questa serie?'**
  String get setDeleteConfirm;

  /// No description provided for @exercisesTitle.
  ///
  /// In it, this message translates to:
  /// **'Esercizi'**
  String get exercisesTitle;

  /// No description provided for @exercisesSearchHint.
  ///
  /// In it, this message translates to:
  /// **'Cerca esercizio'**
  String get exercisesSearchHint;

  /// No description provided for @exercisesEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessun esercizio trovato'**
  String get exercisesEmpty;

  /// No description provided for @exercisesPick.
  ///
  /// In it, this message translates to:
  /// **'Scegli un esercizio'**
  String get exercisesPick;

  /// No description provided for @exercisesCreate.
  ///
  /// In it, this message translates to:
  /// **'Crea «{name}»'**
  String exercisesCreate(String name);

  /// No description provided for @exercisesMuscleGroup.
  ///
  /// In it, this message translates to:
  /// **'Gruppo muscolare'**
  String get exercisesMuscleGroup;

  /// No description provided for @exercisesNoMuscle.
  ///
  /// In it, this message translates to:
  /// **'Nessuno'**
  String get exercisesNoMuscle;

  /// No description provided for @exercisesTakePhoto.
  ///
  /// In it, this message translates to:
  /// **'Scatta foto'**
  String get exercisesTakePhoto;

  /// No description provided for @exercisesPickFromGallery.
  ///
  /// In it, this message translates to:
  /// **'Scegli dalla galleria'**
  String get exercisesPickFromGallery;

  /// No description provided for @exercisesRemovePhoto.
  ///
  /// In it, this message translates to:
  /// **'Rimuovi foto'**
  String get exercisesRemovePhoto;

  /// No description provided for @muscleName.
  ///
  /// In it, this message translates to:
  /// **'{muscle, select, abdominals{Addominali} abductors{Abduttori} adductors{Adduttori} biceps{Bicipiti} calves{Polpacci} chest{Petto} forearms{Avambracci} glutes{Glutei} hamstrings{Femorali} lats{Dorsali} lower_back{Lombari} middle_back{Dorsali centrali} neck{Collo} quadriceps{Quadricipiti} shoulders{Spalle} traps{Trapezi} triceps{Tricipiti} other{Altro}}'**
  String muscleName(String muscle);

  /// No description provided for @equipmentName.
  ///
  /// In it, this message translates to:
  /// **'{equipment, select, barbell{Bilanciere} dumbbell{Manubri} body_only{Corpo libero} cable{Cavi} machine{Macchina} kettlebells{Kettlebell} bands{Elastici} medicine_ball{Palla medica} exercise_ball{Fitball} foam_roll{Foam roller} e_z_curl_bar{Bilanciere EZ} other{Altro}}'**
  String equipmentName(String equipment);

  /// Tooltip of the active workout action that switches to the list layout.
  ///
  /// In it, this message translates to:
  /// **'Vista elenco'**
  String get workoutListView;

  /// Tooltip of the active workout action that switches to the cards layout.
  ///
  /// In it, this message translates to:
  /// **'Vista schede'**
  String get workoutCardsView;

  /// Action and tooltip that opens the editor of the exercise description.
  ///
  /// In it, this message translates to:
  /// **'Modifica descrizione'**
  String get exerciseDescriptionEdit;

  /// Hint shown in place of an empty exercise description.
  ///
  /// In it, this message translates to:
  /// **'Aggiungi una descrizione'**
  String get exerciseDescriptionAdd;

  /// Hint of the text field of the exercise description dialog.
  ///
  /// In it, this message translates to:
  /// **'Come si esegue l\'esercizio'**
  String get exerciseDescriptionHint;

  /// No description provided for @backupExportFailed.
  ///
  /// In it, this message translates to:
  /// **'Esportazione fallita: {message}'**
  String backupExportFailed(String message);

  /// No description provided for @backupImportPreview.
  ///
  /// In it, this message translates to:
  /// **'Backup del {date}: {backupCount, plural, =1{1 allenamento} other{{backupCount} allenamenti}}. Ora ne hai {currentCount}. Sostituire tutti i dati?'**
  String backupImportPreview(String date, int backupCount, int currentCount);

  /// Title of the release notes screen and of its settings entry.
  ///
  /// In it, this message translates to:
  /// **'Novità'**
  String get whatsNewTitle;

  /// Title of the sheet that shows the notes of the installed version after an update.
  ///
  /// In it, this message translates to:
  /// **'Novità della versione {version}'**
  String whatsNewSheetTitle(String version);

  /// Button that closes the release notes sheet.
  ///
  /// In it, this message translates to:
  /// **'OK'**
  String get whatsNewOk;

  /// Snack bar when a logged set cannot be saved.
  ///
  /// In it, this message translates to:
  /// **'Serie non salvata. Riprova.'**
  String get workoutSetSaveFailed;

  /// Snack bar after Termina allenamento on a workout without sets: the workout is deleted.
  ///
  /// In it, this message translates to:
  /// **'Allenamento senza serie: non salvato'**
  String get workoutFinishedEmpty;

  /// Sets of the last finished session with this exercise, under the target line.
  ///
  /// In it, this message translates to:
  /// **'Ultima volta ({date}): {sets}'**
  String workoutLastTime(String date, String sets);

  /// Home day card subtitle when the day was done before: exercise count and date of the last time.
  ///
  /// In it, this message translates to:
  /// **'{count} esercizi · ultima: {date}'**
  String workoutDayExerciseCountLast(int count, String date);

  /// Label on the home day card of the day to do next.
  ///
  /// In it, this message translates to:
  /// **'Prossimo'**
  String get workoutNextDay;

  /// Home section title above the active plan card.
  ///
  /// In it, this message translates to:
  /// **'Piano attivo'**
  String get homeActivePlan;

  /// Active plan card subtitle: number of days of the plan.
  ///
  /// In it, this message translates to:
  /// **'{count, plural, =1{1 giorno} other{{count} giorni}}'**
  String homePlanDayCount(int count);

  /// Home section title above the card of the day to do next.
  ///
  /// In it, this message translates to:
  /// **'Prossimo allenamento'**
  String get homeNextWorkout;

  /// Home section title above the days of the plan that are not next.
  ///
  /// In it, this message translates to:
  /// **'Altri giorni'**
  String get homeOtherDays;

  /// Home section title above the latest finished workouts.
  ///
  /// In it, this message translates to:
  /// **'Ultimi allenamenti'**
  String get homeRecentWorkouts;

  /// Home link next to the recent workouts that opens the full history.
  ///
  /// In it, this message translates to:
  /// **'Vedi tutto'**
  String get homeSeeAll;

  /// Recent workout row on the home: day label and duration.
  ///
  /// In it, this message translates to:
  /// **'{day} · {minutes} min'**
  String homeRecentWorkoutSubtitle(String day, int minutes);

  /// Semantics label of the check icon of a finished workout on the home.
  ///
  /// In it, this message translates to:
  /// **'Completato'**
  String get homeWorkoutDone;

  /// Progress line at the top of the active workout: complete exercises out of all.
  ///
  /// In it, this message translates to:
  /// **'{done}/{total} completati'**
  String workoutExercisesCompleted(int done, int total);

  /// Semantics label of the set progress of an exercise with a target set count.
  ///
  /// In it, this message translates to:
  /// **'{done} serie su {target}'**
  String workoutSetsProgress(int done, int target);

  /// Semantics label of the set progress of an exercise without a target set count.
  ///
  /// In it, this message translates to:
  /// **'{done} serie fatte'**
  String workoutSetsDone(int done);

  /// Semantics label of the check icon of a complete exercise.
  ///
  /// In it, this message translates to:
  /// **'Esercizio completato'**
  String get workoutExerciseComplete;

  /// Name of the Android notification channel of the rest-end alarm, shown in the system notification settings.
  ///
  /// In it, this message translates to:
  /// **'Fine recupero'**
  String get restAlarmChannel;

  /// Title of the notification at the end of a rest.
  ///
  /// In it, this message translates to:
  /// **'Recupero finito'**
  String get restAlarmTitle;

  /// Body of the notification at the end of a rest.
  ///
  /// In it, this message translates to:
  /// **'{exercise} · serie successiva'**
  String restAlarmBody(String exercise);

  /// Snack bar when the notifications are off, so the rest-end alarm cannot show.
  ///
  /// In it, this message translates to:
  /// **'Attiva le notifiche di gym-way per l\'avviso di fine recupero'**
  String get restAlarmNotificationsOff;

  /// Section title for notification settings.
  ///
  /// In it, this message translates to:
  /// **'Notifiche'**
  String get settingsNotifications;

  /// Toggle label for alarm sound.
  ///
  /// In it, this message translates to:
  /// **'Suoneria'**
  String get settingsAlarmSound;

  /// Description for alarm sound toggle.
  ///
  /// In it, this message translates to:
  /// **'Suono alla fine del recupero'**
  String get settingsAlarmSoundDesc;

  /// Toggle label for alarm vibration.
  ///
  /// In it, this message translates to:
  /// **'Vibrazione'**
  String get settingsAlarmVibration;

  /// Description for alarm vibration toggle.
  ///
  /// In it, this message translates to:
  /// **'Vibrazione alla fine del recupero'**
  String get settingsAlarmVibrationDesc;

  /// Section title for text size, layout and theme.
  ///
  /// In it, this message translates to:
  /// **'Visualizzazione'**
  String get settingsDisplay;

  /// No description provided for @settingsTheme.
  ///
  /// In it, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In it, this message translates to:
  /// **'Sistema'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In it, this message translates to:
  /// **'Chiaro'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In it, this message translates to:
  /// **'Scuro'**
  String get settingsThemeDark;

  /// Label of the choice between the male and the female body in the muscle maps.
  ///
  /// In it, this message translates to:
  /// **'Figura nella mappa muscoli'**
  String get settingsBodyFigure;

  /// No description provided for @settingsBodyFigureMale.
  ///
  /// In it, this message translates to:
  /// **'Uomo'**
  String get settingsBodyFigureMale;

  /// No description provided for @settingsBodyFigureFemale.
  ///
  /// In it, this message translates to:
  /// **'Donna'**
  String get settingsBodyFigureFemale;

  /// Section title for backup, what's new and version.
  ///
  /// In it, this message translates to:
  /// **'Dati'**
  String get settingsData;

  /// No description provided for @progressLastSession.
  ///
  /// In it, this message translates to:
  /// **'Ultima sessione · {date}'**
  String progressLastSession(String date);

  /// Percent change of the last session against the one before, e.g. `+10% vs precedente`.
  ///
  /// In it, this message translates to:
  /// **'{delta} vs precedente'**
  String progressDeltaVsPrevious(String delta);

  /// All-time max weight, shown when it exceeds the last session.
  ///
  /// In it, this message translates to:
  /// **'Record {weight}'**
  String progressRecord(String weight);

  /// No description provided for @progressTrend.
  ///
  /// In it, this message translates to:
  /// **'Andamento ({count} sessioni)'**
  String progressTrend(int count);

  /// No description provided for @progressSingleSession.
  ///
  /// In it, this message translates to:
  /// **'Una sola sessione registrata: il grafico compare dalla seconda.'**
  String get progressSingleSession;

  /// No description provided for @progressRecentSessions.
  ///
  /// In it, this message translates to:
  /// **'Ultime sessioni'**
  String get progressRecentSessions;

  /// No description provided for @progressSetCount.
  ///
  /// In it, this message translates to:
  /// **'{count} serie'**
  String progressSetCount(int count);

  /// No description provided for @progressExerciseEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna serie con peso registrata per questo esercizio. Completa un allenamento e torna qui per vedere i progressi.'**
  String get progressExerciseEmpty;

  /// First tab of the exercise focus view: the set tracking.
  ///
  /// In it, this message translates to:
  /// **'Serie'**
  String get exerciseTabSets;

  /// Second tab of the exercise focus view: the muscle map.
  ///
  /// In it, this message translates to:
  /// **'Muscoli'**
  String get exerciseTabMuscles;

  /// Third tab of the exercise focus view: the instructions.
  ///
  /// In it, this message translates to:
  /// **'Descrizione'**
  String get exerciseTabDescription;

  /// Semantics label and tooltip of the thumbnail in the exercise header: a tap opens the full-screen images.
  ///
  /// In it, this message translates to:
  /// **'Apri le immagini dell\'esercizio'**
  String get exerciseOpenImages;

  /// Placeholder in the Muscoli tab when the exercise has no muscle map image.
  ///
  /// In it, this message translates to:
  /// **'Mappa muscolare non disponibile'**
  String get exerciseMuscleMapMissing;

  /// Legend label of the primary muscle in the Muscoli tab.
  ///
  /// In it, this message translates to:
  /// **'Principale'**
  String get exerciseMusclePrimary;

  /// Legend label of the secondary muscles in the Muscoli tab.
  ///
  /// In it, this message translates to:
  /// **'Secondari'**
  String get exerciseMuscleSecondary;

  /// No description provided for @exerciseSectionExecution.
  ///
  /// In it, this message translates to:
  /// **'Esecuzione'**
  String get exerciseSectionExecution;

  /// No description provided for @exerciseSectionTips.
  ///
  /// In it, this message translates to:
  /// **'Consigli'**
  String get exerciseSectionTips;

  /// No description provided for @exerciseSectionMistakes.
  ///
  /// In it, this message translates to:
  /// **'Errori comuni'**
  String get exerciseSectionMistakes;

  /// Section titles of the Descrizione tab; also the headings recognized inside the description text.
  ///
  /// In it, this message translates to:
  /// **'Note'**
  String get exerciseSectionNotes;

  /// One row of the set list in the Serie tab: weight and reps.
  ///
  /// In it, this message translates to:
  /// **'{weight} × {reps}'**
  String workoutSetWeightReps(String weight, String reps);

  /// One row of the set list in the Serie tab for a timed set.
  ///
  /// In it, this message translates to:
  /// **'{minutes} min'**
  String workoutSetMinutes(int minutes);

  /// Label above the countdown of the rest timer bar.
  ///
  /// In it, this message translates to:
  /// **'Recupero'**
  String get workoutRestLabel;

  /// Tooltip of the button of the rest timer bar that pauses the running rest.
  ///
  /// In it, this message translates to:
  /// **'Pausa recupero'**
  String get workoutPauseRest;

  /// Tooltip of the button of the rest timer bar that restarts the paused rest.
  ///
  /// In it, this message translates to:
  /// **'Riprendi recupero'**
  String get workoutResumeRest;

  /// Label above the frozen countdown of the rest timer bar while the rest is paused.
  ///
  /// In it, this message translates to:
  /// **'In pausa'**
  String get workoutRestPaused;

  /// Paused rest outside the workout screen: frozen time left and the exercise of the rest.
  ///
  /// In it, this message translates to:
  /// **'Recupero in pausa {time} · {exercise}'**
  String workoutRestPausedLeft(String time, String exercise);

  /// No description provided for @backupExportCsv.
  ///
  /// In it, this message translates to:
  /// **'Esporta storico (CSV)'**
  String get backupExportCsv;

  /// No description provided for @backupExportCsvSubtitle.
  ///
  /// In it, this message translates to:
  /// **'Per fogli di calcolo'**
  String get backupExportCsvSubtitle;

  /// No description provided for @backupCsvShareSubject.
  ///
  /// In it, this message translates to:
  /// **'Storico allenamenti GymWay'**
  String get backupCsvShareSubject;

  /// Label above the choice of the weight step: how much the first set goes up when it reaches the target reps, and how much a following set goes down when the set before missed them.
  ///
  /// In it, this message translates to:
  /// **'Incremento peso'**
  String get settingsWeightStep;

  /// Title of the weekly body map card at the top of the Progressi screen.
  ///
  /// In it, this message translates to:
  /// **'Volume settimanale'**
  String get progressWeekTitle;

  /// How the weekly body map counts the sets.
  ///
  /// In it, this message translates to:
  /// **'Serie per gruppo muscolare: 1 per il muscolo principale, 0,5 per ogni secondario.'**
  String get progressWeekHint;

  /// No description provided for @progressWeekCurrent.
  ///
  /// In it, this message translates to:
  /// **'Questa settimana'**
  String get progressWeekCurrent;

  /// A past week of the weekly body map, Monday to Sunday, e.g. `3 nov – 9 nov 2026`.
  ///
  /// In it, this message translates to:
  /// **'{start} – {end}'**
  String progressWeekRange(String start, String end);

  /// No description provided for @progressWeekPrevious.
  ///
  /// In it, this message translates to:
  /// **'Settimana precedente'**
  String get progressWeekPrevious;

  /// No description provided for @progressWeekNext.
  ///
  /// In it, this message translates to:
  /// **'Settimana successiva'**
  String get progressWeekNext;

  /// No description provided for @progressWeekEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna serie registrata in questa settimana.'**
  String get progressWeekEmpty;

  /// Screen reader label of one legend row of the weekly body map, e.g. `Petto: 7,5 serie`.
  ///
  /// In it, this message translates to:
  /// **'{muscle}: {sets} serie'**
  String progressWeekMuscleSets(String muscle, String sets);

  /// No description provided for @progressTrackedExercises.
  ///
  /// In it, this message translates to:
  /// **'Esercizi monitorati'**
  String get progressTrackedExercises;

  /// Title of the card with the all-time bests of an exercise.
  ///
  /// In it, this message translates to:
  /// **'Record'**
  String get progressRecordsTitle;

  /// No description provided for @progressRecordMaxWeight.
  ///
  /// In it, this message translates to:
  /// **'Peso massimo'**
  String get progressRecordMaxWeight;

  /// Below the max weight: the most reps with that weight and the date of the session.
  ///
  /// In it, this message translates to:
  /// **'{reps, plural, =1{1 ripetizione} other{{reps} ripetizioni}} · {date}'**
  String progressRecordMaxWeightDetail(int reps, String date);

  /// No description provided for @progressRecordOneRepMax.
  ///
  /// In it, this message translates to:
  /// **'Massimale stimato (1RM)'**
  String get progressRecordOneRepMax;

  /// No description provided for @progressRecordOneRepMaxDetail.
  ///
  /// In it, this message translates to:
  /// **'Stima con la formula di Epley sulla serie migliore'**
  String get progressRecordOneRepMaxDetail;

  /// No description provided for @progressPeriodMonth.
  ///
  /// In it, this message translates to:
  /// **'1 mese'**
  String get progressPeriodMonth;

  /// No description provided for @progressPeriodThreeMonths.
  ///
  /// In it, this message translates to:
  /// **'3 mesi'**
  String get progressPeriodThreeMonths;

  /// No description provided for @progressPeriodYear.
  ///
  /// In it, this message translates to:
  /// **'1 anno'**
  String get progressPeriodYear;

  /// No description provided for @progressPeriodAll.
  ///
  /// In it, this message translates to:
  /// **'Tutto'**
  String get progressPeriodAll;

  /// No description provided for @progressPeriodEmpty.
  ///
  /// In it, this message translates to:
  /// **'Nessuna sessione in questo periodo. Scegli un periodo più lungo.'**
  String get progressPeriodEmpty;

  /// No description provided for @progressPeriodSingleSession.
  ///
  /// In it, this message translates to:
  /// **'Una sola sessione in questo periodo: il grafico compare dalla seconda.'**
  String get progressPeriodSingleSession;

  /// Fourth tab of the exercise focus view: the weight trend and the advice to increase it.
  ///
  /// In it, this message translates to:
  /// **'Andamento'**
  String get exerciseTabTrend;

  /// Title of the advice card of the Andamento tab.
  ///
  /// In it, this message translates to:
  /// **'Consiglio per oggi'**
  String get trendAdviceTitle;

  /// Title of the section with the current weight, the last increase and the last workouts.
  ///
  /// In it, this message translates to:
  /// **'Andamento'**
  String get trendHistoryTitle;

  /// Andamento tab without a finished workout with a weight for this exercise.
  ///
  /// In it, this message translates to:
  /// **'Ancora nessun allenamento con peso per questo esercizio'**
  String get trendEmpty;

  /// Title of the section that explains the progression guidelines.
  ///
  /// In it, this message translates to:
  /// **'Come funziona'**
  String get trendHowTitle;

  /// No description provided for @trendHowFrequency.
  ///
  /// In it, this message translates to:
  /// **'Ogni quanto salire: se sei all\'inizio, negli esercizi multiarticolari e alle macchine di solito aumenti ogni 1–2 settimane. Negli esercizi di isolamento (curl, alzate, polpacci) sali più piano, ogni 2–4 settimane, meglio con un incremento più piccolo (1–1,25 kg).'**
  String get trendHowFrequency;

  /// No description provided for @trendHowLater.
  ///
  /// In it, this message translates to:
  /// **'Dopo il primo anno i progressi rallentano: un aumento circa una volta al mese è normale.'**
  String get trendHowLater;

  /// No description provided for @trendHowDisclaimer.
  ///
  /// In it, this message translates to:
  /// **'Sono indicazioni generali, non regole fisse: adatta i tempi alle tue sensazioni.'**
  String get trendHowDisclaimer;

  /// The top set of the last session reached the target reps: try the next weight. Weights are numbers, e.g. `35` and `32,5`.
  ///
  /// In it, this message translates to:
  /// **'Prima serie: prova {nextWeight} kg (la volta scorsa {topWeight}×{reps})'**
  String workoutTopReady(String nextWeight, String topWeight, int reps);

  /// The top set of the last session missed the target reps: keep the weight. weight is a number, e.g. `32,5`.
  ///
  /// In it, this message translates to:
  /// **'Prima serie a {weight} kg: punta a {target} ripetizioni (ultima: {reps})'**
  String workoutTopHold(String weight, int target, int reps);

  /// The top set missed the target reps for three or more workouts at the same weight. weight is a number, e.g. `32,5`.
  ///
  /// In it, this message translates to:
  /// **'Prima serie ferma a {weight} kg da {count} allenamenti: tieni il peso, cura recupero e tecnica'**
  String workoutTopStalled(String weight, int count);

  /// Screen reader label of the trending up icon on a grid card.
  ///
  /// In it, this message translates to:
  /// **'Pronta ad aumentare la prima serie'**
  String get workoutTopReadyToIncrease;

  /// Reason of the advice to increase the top set weight. weight is a number, e.g. `32,5`.
  ///
  /// In it, this message translates to:
  /// **'La volta scorsa la prima serie ha fatto {reps} ripetizioni a {weight} kg.'**
  String trendWhyTopReady(int reps, String weight);

  /// Reason of the advice to keep the top set weight.
  ///
  /// In it, this message translates to:
  /// **'Sali quando la prima serie arriva a {target} ripetizioni.'**
  String trendWhyTopHold(int target);

  /// Reason of the stall advice.
  ///
  /// In it, this message translates to:
  /// **'La prima serie non arriva a {target} ripetizioni da {count} allenamenti.'**
  String trendWhyTopStalled(int target, int count);

  /// Since a date, e.g. `dal 3 nov` or `dall'8 nov`. elision is `yes` when the day number starts with a vowel sound.
  ///
  /// In it, this message translates to:
  /// **'{elision, select, yes{dall\'{date}} other{dal {date}}}'**
  String trendSince(String elision, String date);

  /// The current top set weight, since when, e.g. `dal 3 nov`, and the workouts at it.
  ///
  /// In it, this message translates to:
  /// **'Prima serie a {weight} kg {since} · {count, plural, =1{1 allenamento} other{{count} allenamenti}}'**
  String trendTopWeight(String weight, String since, int count);

  /// The last increase of the top set weight, e.g. `3 nov, da 27,5 a 30 kg`.
  ///
  /// In it, this message translates to:
  /// **'Ultimo aumento della prima serie: {date}, da {fromWeight} a {toWeight} kg'**
  String trendTopLastIncrease(String date, String fromWeight, String toWeight);

  /// The top set weight never went up since the first workout with a weight, e.g. `dal 1 nov`.
  ///
  /// In it, this message translates to:
  /// **'Prima serie mai aumentata {since}'**
  String trendTopNeverIncreased(String since);

  /// Screen reader label of the up arrow on a workout where the top set weight went up.
  ///
  /// In it, this message translates to:
  /// **'Aumento della prima serie'**
  String get trendTopIncreaseMarker;

  /// No description provided for @trendHowWarmUp.
  ///
  /// In it, this message translates to:
  /// **'Prima di iniziare fai 1–2 serie leggere di riscaldamento e non registrarle. Così la prima serie registrata è quella pesante.'**
  String get trendHowWarmUp;

  /// The reverse pyramid rule inside one workout. step is the weight step of the settings, e.g. `2,5`.
  ///
  /// In it, this message translates to:
  /// **'GymWay usa la piramide inversa: la prima serie è la più pesante. Nelle serie dopo tieni il peso se arrivi alle ripetizioni, altrimenti scendi di {step} kg.'**
  String trendHowPyramid(String step);

  /// When to increase the top set weight. step is the weight step of the settings, e.g. `2,5`.
  ///
  /// In it, this message translates to:
  /// **'Quando la prima serie arriva alle ripetizioni previste, la volta dopo aggiungi {step} kg alla prima serie.'**
  String trendHowIncrease(String step);

  /// The stall guideline. count is the number of workouts that make a stall.
  ///
  /// In it, this message translates to:
  /// **'Stallo: se la prima serie resta allo stesso peso per {count} allenamenti, tieni il peso e controlla recupero, sonno e tecnica.'**
  String trendHowStall(int count);

  /// Action of a logged set and title of the sheet that edits its RPE and note.
  ///
  /// In it, this message translates to:
  /// **'RPE e nota'**
  String get setDetailsAction;

  /// Short action of the 'Serie registrata' snack bar: it opens the RPE and note sheet of the set.
  ///
  /// In it, this message translates to:
  /// **'RPE/nota'**
  String get workoutSetDetailsAction;

  /// No description provided for @setRpeLabel.
  ///
  /// In it, this message translates to:
  /// **'RPE'**
  String get setRpeLabel;

  /// No description provided for @setRpeNone.
  ///
  /// In it, this message translates to:
  /// **'Nessuno'**
  String get setRpeNone;

  /// No description provided for @setRpeHelp.
  ///
  /// In it, this message translates to:
  /// **'10 = nessuna ripetizione in più possibile, 8 = ancora 2'**
  String get setRpeHelp;

  /// No description provided for @setNoteLabel.
  ///
  /// In it, this message translates to:
  /// **'Nota'**
  String get setNoteLabel;

  /// No description provided for @setNoteHint.
  ///
  /// In it, this message translates to:
  /// **'es. sedile 4'**
  String get setNoteHint;

  /// No description provided for @setDetailsSave.
  ///
  /// In it, this message translates to:
  /// **'Salva'**
  String get setDetailsSave;

  /// The effort of a logged set, after weight and reps. rpe is a decimal with a comma, for example 8,5.
  ///
  /// In it, this message translates to:
  /// **'RPE {rpe}'**
  String setRpeValue(String rpe);

  /// Workout summary card: time from start to end, for example `48 min` or `1 h 05 min`.
  ///
  /// In it, this message translates to:
  /// **'Durata {duration}'**
  String summaryDuration(String duration);

  /// Workout summary card: number of logged sets.
  ///
  /// In it, this message translates to:
  /// **'Serie {count}'**
  String summaryWorkSets(int count);

  /// Workout summary card: sum of weight × reps, for example `4.320 kg`.
  ///
  /// In it, this message translates to:
  /// **'Volume {volume}'**
  String summaryVolume(String volume);

  /// Workout summary card: exercises with at least one set, out of the exercises of the workout.
  ///
  /// In it, this message translates to:
  /// **'Esercizi {done} di {total}'**
  String summaryExercises(int done, int total);

  /// Workout summary card: the heaviest weight ever of an exercise, for example `Nuovo record: Chest press 35 kg`.
  ///
  /// In it, this message translates to:
  /// **'Nuovo record: {exercise} {weight}'**
  String summaryRecordMaxWeight(String exercise, String weight);

  /// Workout summary card: the best estimated 1RM ever of an exercise, rounded to 0,5 kg.
  ///
  /// In it, this message translates to:
  /// **'Nuovo massimale stimato: {exercise} {weight}'**
  String summaryRecordOneRepMax(String exercise, String weight);

  /// Workout summary card: the highest volume ever of an exercise in one workout.
  ///
  /// In it, this message translates to:
  /// **'Nuovo volume massimo: {exercise} {volume}'**
  String summaryRecordVolume(String exercise, String volume);

  /// Workout summary card: the workout beats no earlier best.
  ///
  /// In it, this message translates to:
  /// **'Nessun record oggi'**
  String get summaryNoRecords;

  /// Tooltip of the arrow that shows the previous month in the consistency calendar of the Storico screen.
  ///
  /// In it, this message translates to:
  /// **'Mese precedente'**
  String get historyCalendarPreviousMonth;

  /// Tooltip of the arrow that shows the next month in the consistency calendar. It is disabled on the current month.
  ///
  /// In it, this message translates to:
  /// **'Mese successivo'**
  String get historyCalendarNextMonth;

  /// Screen reader label of one day of the consistency calendar. date is the weekday, day and month, e.g. `Lunedì 10 novembre`.
  ///
  /// In it, this message translates to:
  /// **'{date}: {count, plural, =0{nessun allenamento} =1{1 allenamento} other{{count} allenamenti}}'**
  String historyCalendarDay(String date, int count);

  /// Consecutive weeks, up to the current week, with at least the weekly target of workouts.
  ///
  /// In it, this message translates to:
  /// **'Settimane di fila: {count}'**
  String historyStreakWeeks(int count);

  /// Workouts done in the current week, out of the weekly target, e.g. `Questa settimana: 1 di 3`.
  ///
  /// In it, this message translates to:
  /// **'Questa settimana: {done} di {target}'**
  String historyStreakThisWeek(int done, int target);

  /// Button in the exercise header. It opens the alternatives of a busy machine.
  ///
  /// In it, this message translates to:
  /// **'Macchina occupata?'**
  String get workoutMachineBusy;

  /// Action of the long-press sheet of a workout exercise. It opens the alternatives.
  ///
  /// In it, this message translates to:
  /// **'Sostituisci esercizio'**
  String get workoutReplaceExercise;

  /// No description provided for @workoutAlternativesTitle.
  ///
  /// In it, this message translates to:
  /// **'Alternative a {name}'**
  String workoutAlternativesTitle(String name);

  /// No description provided for @workoutDoLater.
  ///
  /// In it, this message translates to:
  /// **'Fallo più tardi'**
  String get workoutDoLater;

  /// No description provided for @workoutDoLaterHint.
  ///
  /// In it, this message translates to:
  /// **'Sposta l\'esercizio in fondo all\'allenamento'**
  String get workoutDoLaterHint;

  /// No description provided for @workoutLastChoice.
  ///
  /// In it, this message translates to:
  /// **'Ultima scelta'**
  String get workoutLastChoice;

  /// No description provided for @workoutPickFromCatalog.
  ///
  /// In it, this message translates to:
  /// **'Scegli dal catalogo'**
  String get workoutPickFromCatalog;

  /// No description provided for @workoutNoAlternatives.
  ///
  /// In it, this message translates to:
  /// **'Nessuna alternativa suggerita'**
  String get workoutNoAlternatives;

  /// Snack bar after a swap, with the action to undo it.
  ///
  /// In it, this message translates to:
  /// **'Sostituito con {name}'**
  String workoutReplacedWith(String name);

  /// No description provided for @workoutMovedToEnd.
  ///
  /// In it, this message translates to:
  /// **'{name} spostato in fondo'**
  String workoutMovedToEnd(String name);

  /// Line in the header of an exercise that stands in for a planned exercise in this session.
  ///
  /// In it, this message translates to:
  /// **'Al posto di {name}'**
  String workoutReplaces(String name);

  /// Title of the settings section of the weekly workout reminders.
  ///
  /// In it, this message translates to:
  /// **'Promemoria'**
  String get settingsReminders;

  /// Switch that turns the weekly workout reminders on and off.
  ///
  /// In it, this message translates to:
  /// **'Promemoria allenamento'**
  String get reminderSwitch;

  /// Subtitle of the workout reminder switch.
  ///
  /// In it, this message translates to:
  /// **'Una notifica nei giorni e all\'ora scelti'**
  String get reminderSwitchDesc;

  /// Settings row that opens the time picker of the workout reminders.
  ///
  /// In it, this message translates to:
  /// **'Ora'**
  String get reminderTime;

  /// SnackBar when the user refuses the notification permission while turning on the reminders.
  ///
  /// In it, this message translates to:
  /// **'Consenti le notifiche di GymWay per ricevere i promemoria.'**
  String get reminderPermissionDenied;

  /// SnackBar when the reminder notifications cannot be scheduled.
  ///
  /// In it, this message translates to:
  /// **'Promemoria non programmati: {error}'**
  String reminderScheduleFailed(String error);

  /// Name of the Android notification channel of the workout reminders, shown in the system settings.
  ///
  /// In it, this message translates to:
  /// **'Promemoria allenamento'**
  String get reminderChannel;

  /// Title of the weekly workout reminder notification.
  ///
  /// In it, this message translates to:
  /// **'È ora di allenarti'**
  String get reminderTitle;

  /// Body of the workout reminder notification. day is the next day of the active plan, e.g. `Giorno 2 — Schiena, Bicipiti, Addominali`.
  ///
  /// In it, this message translates to:
  /// **'Oggi: {day}'**
  String reminderBody(String day);

  /// Body of the workout reminder notification when no plan is active.
  ///
  /// In it, this message translates to:
  /// **'Scegli una scheda e inizia l\'allenamento.'**
  String get reminderBodyNoPlan;

  /// Switch that turns the weekly automatic backup on and off.
  ///
  /// In it, this message translates to:
  /// **'Backup automatico'**
  String get autoBackup;

  /// Subtitle of the automatic backup switch. folder is the shared storage folder, e.g. `Download/GymWay`.
  ///
  /// In it, this message translates to:
  /// **'Ogni 7 giorni in {folder}. Restano gli ultimi 5 file, anche se disinstalli l\'app.'**
  String autoBackupDesc(String folder);

  /// Settings row that writes a backup to the shared storage folder at once.
  ///
  /// In it, this message translates to:
  /// **'Fai backup ora'**
  String get autoBackupNow;

  /// Subtitle of the backup-now row. date is the day and time of the last backup, e.g. `14/11/2026 18:30`.
  ///
  /// In it, this message translates to:
  /// **'Ultimo backup: {date}'**
  String autoBackupLast(String date);

  /// Subtitle of the backup-now row before the first backup.
  ///
  /// In it, this message translates to:
  /// **'Ultimo backup: mai'**
  String get autoBackupNever;

  /// SnackBar after a backup to the shared storage folder.
  ///
  /// In it, this message translates to:
  /// **'Backup salvato in {folder}'**
  String autoBackupSaved(String folder);

  /// SnackBar when the backup to the shared storage folder fails.
  ///
  /// In it, this message translates to:
  /// **'Backup automatico non riuscito: {error}'**
  String autoBackupFailed(String error);

  /// Helper line under the weight field of the first set: the last top set reached the target reps, so the weight goes up by step. step and weight are numbers, e.g. `2,5` and `30`.
  ///
  /// In it, this message translates to:
  /// **'+{step} kg (ultima {weight}×{reps})'**
  String setHelperReady(String step, String weight, int reps);

  /// Helper line under the weight field of the first set: the last top set missed the target reps, so the weight stays.
  ///
  /// In it, this message translates to:
  /// **'Punta a {target} rip. (ultima {reps})'**
  String setHelperHold(int target, int reps);

  /// Helper line under the weight field of the first set: the top set missed the target reps for three or more workouts at the same weight.
  ///
  /// In it, this message translates to:
  /// **'Ferma da {count} volte: tieni il peso'**
  String setHelperStalled(int count);

  /// Action of the exercise sheet that changes the name of the exercise.
  ///
  /// In it, this message translates to:
  /// **'Rinomina'**
  String get exercisesRename;

  /// Hint of the text field of the rename dialog.
  ///
  /// In it, this message translates to:
  /// **'Nome esercizio'**
  String get exercisesNameHint;

  /// Error under the rename field when the name is empty.
  ///
  /// In it, this message translates to:
  /// **'Scrivi un nome'**
  String get exercisesNameRequired;

  /// Message shown when the typed name belongs to another exercise.
  ///
  /// In it, this message translates to:
  /// **'Esiste già un esercizio con questo nome'**
  String get exercisesNameTaken;

  /// The top set weight went up in the last session and reached the target reps: keep that weight one more workout. weight is a number, e.g. `32,5`.
  ///
  /// In it, this message translates to:
  /// **'Prima serie a {weight} kg: l\'hai aumentata l\'ultima volta, confermala prima di salire ancora'**
  String workoutTopConsolidate(String weight);

  /// Reason of the advice to confirm a weight that just went up. weight is a number, e.g. `32,5`.
  ///
  /// In it, this message translates to:
  /// **'La volta scorsa sei salito a {weight} kg con {reps} ripetizioni: confermale prima di aggiungere peso.'**
  String trendWhyTopConsolidate(String weight, int reps);

  /// Helper line under the weight field of the first set: the weight went up in the last session, so it stays for one more workout. weight is a number, e.g. `32,5`.
  ///
  /// In it, this message translates to:
  /// **'Tieni {weight} kg: aumentato l\'ultima volta'**
  String setHelperConsolidate(String weight);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
