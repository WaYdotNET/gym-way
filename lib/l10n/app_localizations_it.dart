// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'GymWay';

  @override
  String get navWorkout => 'Allenamento';

  @override
  String get navHistory => 'Storico';

  @override
  String get navProgress => 'Progressi';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupExport => 'Esporta backup';

  @override
  String get backupImport => 'Importa backup';

  @override
  String get backupShareSubject => 'Backup gym-way';

  @override
  String get backupImported => 'Backup importato';

  @override
  String get backupInvalid => 'Backup non valido';

  @override
  String backupImportFailed(String message) {
    return 'Import fallito: $message';
  }

  @override
  String get historyTitle => 'Storico';

  @override
  String get historyEmpty => 'Nessun allenamento registrato';

  @override
  String historySessionSubtitle(
    String date,
    int minutes,
    int sets,
    String volume,
  ) {
    return '$date · $minutes min · $sets serie · $volume';
  }

  @override
  String get historyChangeDate => 'Modifica data';

  @override
  String get historyDelete => 'Elimina';

  @override
  String get historyCancel => 'Annulla';

  @override
  String get historyDeleteConfirm => 'Eliminare l\'allenamento?';

  @override
  String get historyNotDone => 'Non eseguito';

  @override
  String get historyColumnSet => 'Serie';

  @override
  String get historyColumnWeight => 'Peso';

  @override
  String get historyColumnReps => 'Rip.';

  @override
  String get historyColumnRest => 'Recupero';

  @override
  String historyTargetLine(String target, String rest) {
    return '$target · rec $rest';
  }

  @override
  String get progressTitle => 'Progressi';

  @override
  String get progressEmpty =>
      'Registra qualche serie con peso per vedere i progressi';

  @override
  String progressLastSet(String weight, String reps, String date) {
    return 'Ultimo: $weight × $reps · $date';
  }

  @override
  String get progressMaxWeight => 'Peso max';

  @override
  String get progressVolume => 'Volume';

  @override
  String get plansTitle => 'Schede';

  @override
  String get plansNew => 'Nuova scheda';

  @override
  String get plansActive => 'Attiva';

  @override
  String get plansDeleteTitle => 'Eliminare la scheda?';

  @override
  String get plansDeleteMessage =>
      'La scheda verrà eliminata. Lo storico degli allenamenti resta.';

  @override
  String get plansName => 'Nome';

  @override
  String get plansNotes => 'Note';

  @override
  String get plansRequired => 'Obbligatorio';

  @override
  String get plansEditTitle => 'Modifica scheda';

  @override
  String get plansSetActive => 'Imposta come attiva';

  @override
  String plansExerciseCount(int count) {
    return '$count esercizi';
  }

  @override
  String get plansDeleteDayTitle => 'Eliminare il giorno?';

  @override
  String get plansDeleteDayMessage =>
      'Il giorno e i suoi esercizi verranno eliminati.';

  @override
  String get plansAddDay => 'Aggiungi giorno';

  @override
  String plansDefaultDayName(int number) {
    return 'Giorno $number';
  }

  @override
  String get plansDayDialogTitle => 'Giorno';

  @override
  String get plansDayFocus => 'Gruppi muscolari';

  @override
  String get plansDayOptions => 'Opzioni giorno';

  @override
  String get plansDragDay => 'Trascina per riordinare';

  @override
  String get plansRenameDay => 'Rinomina';

  @override
  String get plansRenameDayTooltip => 'Rinomina giorno';

  @override
  String get plansDeleteDay => 'Elimina';

  @override
  String get restCustom => 'Personalizzato…';

  @override
  String get restCustomTitle => 'Recupero personalizzato';

  @override
  String get restCustomHint => 'Secondi (90) o minuti (1:30)';

  @override
  String get restInvalid => 'Da 5\" a 15\'';

  @override
  String get restNone => 'Nessun recupero';

  @override
  String get plansAddExercise => 'Aggiungi esercizio';

  @override
  String get plansDeleteExerciseTitle => 'Eliminare l\'esercizio?';

  @override
  String get plansDeleteExerciseMessage =>
      'L\'esercizio verrà tolto da questo giorno.';

  @override
  String plansExerciseSubtitle(String target, String rest, String weight) {
    return '$target · rec $rest · $weight';
  }

  @override
  String get plansExercise => 'Esercizio';

  @override
  String get plansKindReps => 'Serie × ripetizioni';

  @override
  String get plansKindDuration => 'Durata';

  @override
  String get plansSets => 'Serie';

  @override
  String get plansReps => 'Ripetizioni';

  @override
  String get plansMinutes => 'Minuti';

  @override
  String get plansRest => 'Recupero';

  @override
  String get plansTargetWeight => 'Peso scheda (kg)';

  @override
  String get plansInvalidWeight => 'Peso non valido';

  @override
  String get plansSave => 'Salva';

  @override
  String get workoutPlansTooltip => 'Schede';

  @override
  String get workoutInProgress => 'Allenamento in corso';

  @override
  String get workoutResume => 'Riprendi';

  @override
  String get workoutNotes => 'Note';

  @override
  String workoutDayTitle(String name, String focus) {
    return '$name — $focus';
  }

  @override
  String workoutDayExerciseCount(int count) {
    return '$count esercizi';
  }

  @override
  String get workoutStart => 'Inizia';

  @override
  String get workoutNoActivePlan => 'Nessuna scheda attiva';

  @override
  String get workoutGoToPlans => 'Vai alle schede';

  @override
  String get workoutOpenSessionTitle => 'Hai un allenamento in corso';

  @override
  String get workoutCloseAndStartNew => 'Chiudi e inizia nuovo';

  @override
  String workoutStartedAt(String time) {
    return 'Iniziato alle $time';
  }

  @override
  String get workoutMenuTooltip => 'Menu allenamento';

  @override
  String get workoutAddExercise => 'Aggiungi esercizio';

  @override
  String get workoutFinish => 'Termina allenamento';

  @override
  String workoutTargetLine(String target, String rest, String weight) {
    return '$target · rec $rest · scheda $weight';
  }

  @override
  String workoutSetWeightRow(int number, String weight, String reps) {
    return '$number · $weight × $reps';
  }

  @override
  String workoutSetDurationRow(int number, int minutes) {
    return '$number · $minutes min';
  }

  @override
  String get workoutDone => 'Fatto';

  @override
  String workoutSetNumber(int number) {
    return 'Serie $number';
  }

  @override
  String workoutSetOfTarget(int number, int target) {
    return 'Serie $number/$target';
  }

  @override
  String get workoutSetLogged => 'Serie registrata';

  @override
  String get workoutUndo => 'Annulla';

  @override
  String get workoutSkipRest => 'Salta recupero';

  @override
  String workoutRestTime(String rest) {
    return 'Recupero $rest';
  }

  @override
  String get workoutChangeRest => 'Cambia recupero';

  @override
  String workoutRestLeft(String time, String exercise) {
    return 'Recupero $time · $exercise';
  }

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String settingsVersion(String version, String build) {
    return 'Versione $version (build $build)';
  }

  @override
  String get settingsTextSize => 'Dimensione testo';

  @override
  String get settingsTextSizeNormal => 'Normale';

  @override
  String get settingsTextSizeLarge => 'Grande';

  @override
  String get settingsTextSizeExtraLarge => 'Molto grande';

  @override
  String get settingsTextPreview =>
      'Chest press · 4x10 · rec 1\' · scheda 30 kg';

  @override
  String get settingsWorkoutLayout => 'Vista allenamento';

  @override
  String get settingsLayoutCards => 'Schede';

  @override
  String get settingsLayoutList => 'Elenco';

  @override
  String get setWeightLabel => 'Peso (kg)';

  @override
  String get setRepsLabel => 'Ripetizioni';

  @override
  String get setMinutesLabel => 'Minuti';

  @override
  String get setInvalidWeight => 'Peso non valido (0–500 kg)';

  @override
  String get setInvalidNumber => 'Numero non valido';

  @override
  String get setEditAction => 'Modifica';

  @override
  String get setDeleteAction => 'Elimina';

  @override
  String get setDeleteConfirm => 'Eliminare questa serie?';

  @override
  String get exercisesTitle => 'Esercizi';

  @override
  String get exercisesSearchHint => 'Cerca esercizio';

  @override
  String get exercisesEmpty => 'Nessun esercizio trovato';

  @override
  String get exercisesPick => 'Scegli un esercizio';

  @override
  String exercisesCreate(String name) {
    return 'Crea «$name»';
  }

  @override
  String get exercisesMuscleGroup => 'Gruppo muscolare';

  @override
  String get exercisesNoMuscle => 'Nessuno';

  @override
  String get exercisesTakePhoto => 'Scatta foto';

  @override
  String get exercisesPickFromGallery => 'Scegli dalla galleria';

  @override
  String get exercisesRemovePhoto => 'Rimuovi foto';

  @override
  String muscleName(String muscle) {
    String _temp0 = intl.Intl.selectLogic(muscle, {
      'abdominals': 'Addominali',
      'abductors': 'Abduttori',
      'adductors': 'Adduttori',
      'biceps': 'Bicipiti',
      'calves': 'Polpacci',
      'chest': 'Petto',
      'forearms': 'Avambracci',
      'glutes': 'Glutei',
      'hamstrings': 'Femorali',
      'lats': 'Dorsali',
      'lower_back': 'Lombari',
      'middle_back': 'Dorsali centrali',
      'neck': 'Collo',
      'quadriceps': 'Quadricipiti',
      'shoulders': 'Spalle',
      'traps': 'Trapezi',
      'triceps': 'Tricipiti',
      'other': 'Altro',
    });
    return '$_temp0';
  }

  @override
  String equipmentName(String equipment) {
    String _temp0 = intl.Intl.selectLogic(equipment, {
      'barbell': 'Bilanciere',
      'dumbbell': 'Manubri',
      'body_only': 'Corpo libero',
      'cable': 'Cavi',
      'machine': 'Macchina',
      'kettlebells': 'Kettlebell',
      'bands': 'Elastici',
      'medicine_ball': 'Palla medica',
      'exercise_ball': 'Fitball',
      'foam_roll': 'Foam roller',
      'e_z_curl_bar': 'Bilanciere EZ',
      'other': 'Altro',
    });
    return '$_temp0';
  }

  @override
  String get workoutListView => 'Vista elenco';

  @override
  String get workoutCardsView => 'Vista schede';

  @override
  String get exerciseDescriptionEdit => 'Modifica descrizione';

  @override
  String get exerciseDescriptionAdd => 'Aggiungi una descrizione';

  @override
  String get exerciseDescriptionHint => 'Come si esegue l\'esercizio';

  @override
  String backupExportFailed(String message) {
    return 'Esportazione fallita: $message';
  }

  @override
  String backupImportPreview(String date, int backupCount, int currentCount) {
    String _temp0 = intl.Intl.pluralLogic(
      backupCount,
      locale: localeName,
      other: '$backupCount allenamenti',
      one: '1 allenamento',
    );
    return 'Backup del $date: $_temp0. Ora ne hai $currentCount. Sostituire tutti i dati?';
  }

  @override
  String get whatsNewTitle => 'Novità';

  @override
  String whatsNewSheetTitle(String version) {
    return 'Novità della versione $version';
  }

  @override
  String get whatsNewOk => 'OK';

  @override
  String get workoutSetSaveFailed => 'Serie non salvata. Riprova.';

  @override
  String get workoutFinishedEmpty => 'Allenamento senza serie: non salvato';

  @override
  String workoutLastTime(String date, String sets) {
    return 'Ultima volta ($date): $sets';
  }

  @override
  String workoutDayExerciseCountLast(int count, String date) {
    return '$count esercizi · ultima: $date';
  }

  @override
  String get workoutNextDay => 'Prossimo';

  @override
  String get homeActivePlan => 'Piano attivo';

  @override
  String homePlanDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get homeNextWorkout => 'Prossimo allenamento';

  @override
  String get homeOtherDays => 'Altri giorni';

  @override
  String get homeRecentWorkouts => 'Ultimi allenamenti';

  @override
  String get homeSeeAll => 'Vedi tutto';

  @override
  String homeRecentWorkoutSubtitle(String day, int minutes) {
    return '$day · $minutes min';
  }

  @override
  String get homeWorkoutDone => 'Completato';

  @override
  String workoutExercisesCompleted(int done, int total) {
    return '$done/$total completati';
  }

  @override
  String workoutSetsProgress(int done, int target) {
    return '$done serie su $target';
  }

  @override
  String workoutSetsDone(int done) {
    return '$done serie fatte';
  }

  @override
  String get workoutExerciseComplete => 'Esercizio completato';

  @override
  String get restAlarmChannel => 'Fine recupero';

  @override
  String get restAlarmTitle => 'Recupero finito';

  @override
  String restAlarmBody(String exercise) {
    return '$exercise · serie successiva';
  }

  @override
  String get restAlarmNotificationsOff =>
      'Attiva le notifiche di gym-way per l\'avviso di fine recupero';

  @override
  String get settingsNotifications => 'Notifiche';

  @override
  String get settingsAlarmSound => 'Suoneria';

  @override
  String get settingsAlarmSoundDesc => 'Suono alla fine del recupero';

  @override
  String get settingsAlarmVibration => 'Vibrazione';

  @override
  String get settingsAlarmVibrationDesc => 'Vibrazione alla fine del recupero';

  @override
  String get settingsDisplay => 'Visualizzazione';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Chiaro';

  @override
  String get settingsThemeDark => 'Scuro';

  @override
  String get settingsBodyFigure => 'Figura nella mappa muscoli';

  @override
  String get settingsBodyFigureMale => 'Uomo';

  @override
  String get settingsBodyFigureFemale => 'Donna';

  @override
  String get settingsData => 'Dati';

  @override
  String progressLastSession(String date) {
    return 'Ultima sessione · $date';
  }

  @override
  String progressDeltaVsPrevious(String delta) {
    return '$delta vs precedente';
  }

  @override
  String progressRecord(String weight) {
    return 'Record $weight';
  }

  @override
  String progressTrend(int count) {
    return 'Andamento ($count sessioni)';
  }

  @override
  String get progressSingleSession =>
      'Una sola sessione registrata: il grafico compare dalla seconda.';

  @override
  String get progressRecentSessions => 'Ultime sessioni';

  @override
  String progressSetCount(int count) {
    return '$count serie';
  }

  @override
  String get progressExerciseEmpty =>
      'Nessuna serie con peso registrata per questo esercizio. Completa un allenamento e torna qui per vedere i progressi.';

  @override
  String get exerciseTabSets => 'Serie';

  @override
  String get exerciseTabMuscles => 'Muscoli';

  @override
  String get exerciseTabDescription => 'Descrizione';

  @override
  String get exerciseOpenImages => 'Apri le immagini dell\'esercizio';

  @override
  String get exerciseMuscleMapMissing => 'Mappa muscolare non disponibile';

  @override
  String get exerciseMusclePrimary => 'Principale';

  @override
  String get exerciseMuscleSecondary => 'Secondari';

  @override
  String get exerciseSectionExecution => 'Esecuzione';

  @override
  String get exerciseSectionTips => 'Consigli';

  @override
  String get exerciseSectionMistakes => 'Errori comuni';

  @override
  String get exerciseSectionNotes => 'Note';

  @override
  String workoutSetWeightReps(String weight, String reps) {
    return '$weight × $reps';
  }

  @override
  String workoutSetMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get workoutRestLabel => 'Recupero';

  @override
  String get workoutPauseRest => 'Pausa recupero';

  @override
  String get workoutResumeRest => 'Riprendi recupero';

  @override
  String get workoutRestPaused => 'In pausa';

  @override
  String workoutRestPausedLeft(String time, String exercise) {
    return 'Recupero in pausa $time · $exercise';
  }

  @override
  String get backupExportCsv => 'Esporta storico (CSV)';

  @override
  String get backupExportCsvSubtitle => 'Per fogli di calcolo';

  @override
  String get backupCsvShareSubject => 'Storico allenamenti GymWay';

  @override
  String get settingsWeightStep => 'Incremento peso';

  @override
  String get progressWeekTitle => 'Volume settimanale';

  @override
  String get progressWeekHint =>
      'Serie per gruppo muscolare: 1 per il muscolo principale, 0,5 per ogni secondario.';

  @override
  String get progressWeekCurrent => 'Questa settimana';

  @override
  String progressWeekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get progressWeekPrevious => 'Settimana precedente';

  @override
  String get progressWeekNext => 'Settimana successiva';

  @override
  String get progressWeekEmpty =>
      'Nessuna serie registrata in questa settimana.';

  @override
  String progressWeekMuscleSets(String muscle, String sets) {
    return '$muscle: $sets serie';
  }

  @override
  String get progressTrackedExercises => 'Esercizi monitorati';

  @override
  String get progressRecordsTitle => 'Record';

  @override
  String get progressRecordMaxWeight => 'Peso massimo';

  @override
  String progressRecordMaxWeightDetail(int reps, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps ripetizioni',
      one: '1 ripetizione',
    );
    return '$_temp0 · $date';
  }

  @override
  String get progressRecordOneRepMax => 'Massimale stimato (1RM)';

  @override
  String get progressRecordOneRepMaxDetail =>
      'Stima con la formula di Epley sulla serie migliore';

  @override
  String get progressPeriodMonth => '1 mese';

  @override
  String get progressPeriodThreeMonths => '3 mesi';

  @override
  String get progressPeriodYear => '1 anno';

  @override
  String get progressPeriodAll => 'Tutto';

  @override
  String get progressPeriodEmpty =>
      'Nessuna sessione in questo periodo. Scegli un periodo più lungo.';

  @override
  String get progressPeriodSingleSession =>
      'Una sola sessione in questo periodo: il grafico compare dalla seconda.';

  @override
  String get exerciseTabTrend => 'Andamento';

  @override
  String get trendAdviceTitle => 'Consiglio per oggi';

  @override
  String get trendHistoryTitle => 'Andamento';

  @override
  String get trendEmpty =>
      'Ancora nessun allenamento con peso per questo esercizio';

  @override
  String get trendHowTitle => 'Come funziona';

  @override
  String get trendHowFrequency =>
      'Ogni quanto salire: se sei all\'inizio, negli esercizi multiarticolari e alle macchine di solito aumenti ogni 1–2 settimane. Negli esercizi di isolamento (curl, alzate, polpacci) sali più piano, ogni 2–4 settimane, meglio con un incremento più piccolo (1–1,25 kg).';

  @override
  String get trendHowLater =>
      'Dopo il primo anno i progressi rallentano: un aumento circa una volta al mese è normale.';

  @override
  String get trendHowDisclaimer =>
      'Sono indicazioni generali, non regole fisse: adatta i tempi alle tue sensazioni.';

  @override
  String workoutTopReady(String nextWeight, String topWeight, int reps) {
    return 'Prima serie: prova $nextWeight kg (la volta scorsa $topWeight×$reps)';
  }

  @override
  String workoutTopHold(String weight, int target, int reps) {
    return 'Prima serie a $weight kg: punta a $target ripetizioni (ultima: $reps)';
  }

  @override
  String workoutTopStalled(String weight, int count) {
    return 'Prima serie ferma a $weight kg da $count allenamenti: tieni il peso, cura recupero e tecnica';
  }

  @override
  String get workoutTopReadyToIncrease => 'Pronta ad aumentare la prima serie';

  @override
  String trendWhyTopReady(int reps, String weight) {
    return 'La volta scorsa la prima serie ha fatto $reps ripetizioni a $weight kg.';
  }

  @override
  String trendWhyTopHold(int target) {
    return 'Sali quando la prima serie arriva a $target ripetizioni.';
  }

  @override
  String trendWhyTopStalled(int target, int count) {
    return 'La prima serie non arriva a $target ripetizioni da $count allenamenti.';
  }

  @override
  String trendSince(String elision, String date) {
    String _temp0 = intl.Intl.selectLogic(elision, {
      'yes': 'dall\'$date',
      'other': 'dal $date',
    });
    return '$_temp0';
  }

  @override
  String trendTopWeight(String weight, String since, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count allenamenti',
      one: '1 allenamento',
    );
    return 'Prima serie a $weight kg $since · $_temp0';
  }

  @override
  String trendTopLastIncrease(String date, String fromWeight, String toWeight) {
    return 'Ultimo aumento della prima serie: $date, da $fromWeight a $toWeight kg';
  }

  @override
  String trendTopNeverIncreased(String since) {
    return 'Prima serie mai aumentata $since';
  }

  @override
  String get trendTopIncreaseMarker => 'Aumento della prima serie';

  @override
  String get trendHowWarmUp =>
      'Prima di iniziare fai 1–2 serie leggere di riscaldamento e non registrarle. Così la prima serie registrata è quella pesante.';

  @override
  String trendHowPyramid(String step) {
    return 'GymWay usa la piramide inversa: la prima serie è la più pesante. Nelle serie dopo tieni il peso se arrivi alle ripetizioni, altrimenti scendi di $step kg.';
  }

  @override
  String trendHowIncrease(String step) {
    return 'Quando la prima serie arriva alle ripetizioni previste, la volta dopo aggiungi $step kg alla prima serie.';
  }

  @override
  String trendHowStall(int count) {
    return 'Stallo: se la prima serie resta allo stesso peso per $count allenamenti, tieni il peso e controlla recupero, sonno e tecnica.';
  }

  @override
  String get setDetailsAction => 'RPE e nota';

  @override
  String get workoutSetDetailsAction => 'RPE/nota';

  @override
  String get setRpeLabel => 'RPE';

  @override
  String get setRpeNone => 'Nessuno';

  @override
  String get setRpeHelp =>
      '10 = nessuna ripetizione in più possibile, 8 = ancora 2';

  @override
  String get setNoteLabel => 'Nota';

  @override
  String get setNoteHint => 'es. sedile 4';

  @override
  String get setDetailsSave => 'Salva';

  @override
  String setRpeValue(String rpe) {
    return 'RPE $rpe';
  }

  @override
  String summaryDuration(String duration) {
    return 'Durata $duration';
  }

  @override
  String summaryWorkSets(int count) {
    return 'Serie $count';
  }

  @override
  String summaryVolume(String volume) {
    return 'Volume $volume';
  }

  @override
  String summaryExercises(int done, int total) {
    return 'Esercizi $done di $total';
  }

  @override
  String summaryRecordMaxWeight(String exercise, String weight) {
    return 'Nuovo record: $exercise $weight';
  }

  @override
  String summaryRecordOneRepMax(String exercise, String weight) {
    return 'Nuovo massimale stimato: $exercise $weight';
  }

  @override
  String summaryRecordVolume(String exercise, String volume) {
    return 'Nuovo volume massimo: $exercise $volume';
  }

  @override
  String get summaryNoRecords => 'Nessun record oggi';

  @override
  String get historyCalendarPreviousMonth => 'Mese precedente';

  @override
  String get historyCalendarNextMonth => 'Mese successivo';

  @override
  String historyCalendarDay(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count allenamenti',
      one: '1 allenamento',
      zero: 'nessun allenamento',
    );
    return '$date: $_temp0';
  }

  @override
  String historyStreakWeeks(int count) {
    return 'Settimane di fila: $count';
  }

  @override
  String historyStreakThisWeek(int done, int target) {
    return 'Questa settimana: $done di $target';
  }

  @override
  String get workoutMachineBusy => 'Macchina occupata?';

  @override
  String get workoutReplaceExercise => 'Sostituisci esercizio';

  @override
  String workoutAlternativesTitle(String name) {
    return 'Alternative a $name';
  }

  @override
  String get workoutDoLater => 'Fallo più tardi';

  @override
  String get workoutDoLaterHint =>
      'Sposta l\'esercizio in fondo all\'allenamento';

  @override
  String get workoutLastChoice => 'Ultima scelta';

  @override
  String get workoutPickFromCatalog => 'Scegli dal catalogo';

  @override
  String get workoutNoAlternatives => 'Nessuna alternativa suggerita';

  @override
  String workoutReplacedWith(String name) {
    return 'Sostituito con $name';
  }

  @override
  String workoutMovedToEnd(String name) {
    return '$name spostato in fondo';
  }

  @override
  String workoutReplaces(String name) {
    return 'Al posto di $name';
  }

  @override
  String get settingsReminders => 'Promemoria';

  @override
  String get reminderSwitch => 'Promemoria allenamento';

  @override
  String get reminderSwitchDesc => 'Una notifica nei giorni e all\'ora scelti';

  @override
  String get reminderTime => 'Ora';

  @override
  String get reminderPermissionDenied =>
      'Consenti le notifiche di GymWay per ricevere i promemoria.';

  @override
  String reminderScheduleFailed(String error) {
    return 'Promemoria non programmati: $error';
  }

  @override
  String get reminderChannel => 'Promemoria allenamento';

  @override
  String get reminderTitle => 'È ora di allenarti';

  @override
  String reminderBody(String day) {
    return 'Oggi: $day';
  }

  @override
  String get reminderBodyNoPlan => 'Scegli una scheda e inizia l\'allenamento.';

  @override
  String get autoBackup => 'Backup automatico';

  @override
  String autoBackupDesc(String folder) {
    return 'Ogni 7 giorni in $folder. Restano gli ultimi 5 file, anche se disinstalli l\'app.';
  }

  @override
  String get autoBackupNow => 'Fai backup ora';

  @override
  String autoBackupLast(String date) {
    return 'Ultimo backup: $date';
  }

  @override
  String get autoBackupNever => 'Ultimo backup: mai';

  @override
  String autoBackupSaved(String folder) {
    return 'Backup salvato in $folder';
  }

  @override
  String autoBackupFailed(String error) {
    return 'Backup automatico non riuscito: $error';
  }

  @override
  String setHelperReady(String step, String weight, int reps) {
    return '+$step kg (ultima $weight×$reps)';
  }

  @override
  String setHelperHold(int target, int reps) {
    return 'Punta a $target rip. (ultima $reps)';
  }

  @override
  String setHelperStalled(int count) {
    return 'Ferma da $count volte: tieni il peso';
  }

  @override
  String get exercisesRename => 'Rinomina';

  @override
  String get exercisesNameHint => 'Nome esercizio';

  @override
  String get exercisesNameRequired => 'Scrivi un nome';

  @override
  String get exercisesNameTaken => 'Esiste già un esercizio con questo nome';

  @override
  String workoutTopConsolidate(String weight) {
    return 'Prima serie a $weight kg: l\'hai aumentata l\'ultima volta, confermala prima di salire ancora';
  }

  @override
  String trendWhyTopConsolidate(String weight, int reps) {
    return 'La volta scorsa sei salito a $weight kg con $reps ripetizioni: confermale prima di aggiungere peso.';
  }

  @override
  String setHelperConsolidate(String weight) {
    return 'Tieni $weight kg: aumentato l\'ultima volta';
  }
}
