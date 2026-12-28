import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:async' show unawaited;

import 'app_theme.dart';
import 'audio/audio_preset_store.dart';
import 'audio/audio_scope.dart';
import 'audio/audio_service.dart';
import 'audio/audioplayers_backend.dart';
import 'audio/sound_backend.dart';
import 'core/pause/app_bottom_sheet.dart';
import 'core/pause/app_lifecycle_beobachter.dart';
import 'core/pause/pausen_scope.dart';
import 'core/pause/pausen_steuerung.dart';
import 'data/welt_wahl.dart';
import 'fehlerberichte/app_start.dart';
import 'fehlerberichte/fehler_melder.dart';
import 'fehlerberichte/navigations_breadcrumbs.dart';
import 'fehlerberichte/sentry_optionen.dart';
import 'progress/drift_progress_store.dart';
import 'progress/ladefehler.dart' show LadeErgebnis, SitzungsModus;
import 'progress/progress_controller.dart';
import 'progress/progress_scope.dart';
import 'progress/progress_store.dart';
import 'runtime_env.dart';
import 'screens/home_shell.dart';
import 'ui/screens/home/spielstand_hinweis_dialog.dart';
import 'ui/sticker/sticker_welt.dart';
import 'vorlesen/geraete_vorleser.dart';
import 'vorlesen/vorlese_scope.dart';
import 'vorlesen/vorlese_steuerung.dart';
import 'vorlesen/vorleser.dart';

/// Schlüssel und Umgebung der Fehlerberichte – nur zur Bauzeit gesetzt
/// (`--dart-define=FEHLERBERICHTE_DSN` bzw. `--dart-define=FEHLERBERICHTE_UMGEBUNG`,
/// die Bau-Befehle der Registry füllen beide). Im Code steht kein Schlüssel
/// und keine Adresse von Sentry; ohne Schlüssel (Tests, lokale Bauten) ist
/// der Wert leer.
const String fehlerberichteDsn = String.fromEnvironment('FEHLERBERICHTE_DSN');
const String fehlerberichteUmgebung = String.fromEnvironment(
  'FEHLERBERICHTE_UMGEBUNG',
  defaultValue: standardUmgebung,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Ohne gültigen Schlüssel – oder im Release-Build unter der Umgebung `test`
  // (AP6) – startet die App ohne Sentry; sonst initialisiert starteApp Sentry
  // und ruft den App-Start erst danach als appRunner auf.
  await starteApp(
    dsn: fehlerberichteDsn,
    umgebung: fehlerberichteUmgebung,
    releaseBuild: kReleaseMode,
    sentryStarter: starteSentryFlutter,
    appStarten: () async {
      // Anforderung 2: fixer Portrait-Modus (zusätzlich im AndroidManifest gesetzt).
      await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
        DeviceOrientation.portraitUp,
      ]);
      // AP1: Fortschritt und Welt-Wahl vor runApp aus der gemeinsamen lokalen
      // SQLite-Datenbank laden (unter flutter test bleibt der Start ohne
      // Dateisystemzugriff).
      final ProgressController fortschritt;
      final StickerWeltStore? weltStore;
      LadeErgebnis? ladeErgebnis;
      if (isRunningInTest) {
        fortschritt = ProgressController();
        weltStore = null;
      } else {
        final progressStore = DriftProgressStore.standard();
        fortschritt = await ProgressController.ladenAusStore(progressStore);
        weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
          progressStore.oeffneDatenbank,
        );
        // Issue #87 AP2: Ein „sonstiger“ Ladefehler (z. B. fehlgeschlagene
        // Migration) zeigt beim Start den Hinweis-Dialog.
        ladeErgebnis = progressStore.ladeErgebnis;
      }
      runApp(
        LernolinoApp(
          progressController: fortschritt,
          stickerWeltStore: weltStore,
          ladeErgebnis: ladeErgebnis,
        ),
      );
    },
  );
}

/// App-Wurzel des Prototyps.
///
/// N6/N7: Erzeugt den zentralen [AudioService] und stellt ihn per
/// [AudioScope] bereit. Über [soundBackend] lässt sich das Backend injizieren
/// (Test-Seam, Anforderung 8 der Nachtrag-3-Spezifikation): Abnahmetests
/// pumpen dieselbe echte Wurzel mit einem aufzeichnenden Double. Standard ist
/// das Produktiv-Backend (Plugin `audioplayers`, Owner-Freigabe 21.11.) –
/// unter `flutter test` das No-Op-Backend, weil dort kein Audiogerät hängt.
///
/// N9: Über [presetStore] ist die Preset-Persistenz injizierbar (gleiche
/// Seam wie das Backend); Standard ist im Test ein In-Memory-Store, auf dem
/// Gerät der Datei-Store im App-Support-Verzeichnis.
///
/// UI-Upgrade AP1: Über [progressController] lässt sich ein vorbelegter
/// Fortschritt injizieren (Test-Seam, z. B. „15. Puzzle“-Abläufe) – die
/// echte Wurzel mit Scopes, Ton und Home-Start bleibt dabei erhalten.
///
/// AP5: Über [schatzSeed] bekommt die Schatzsuche einen fest geseedeten
/// Zufallsgenerator (Test-Seam für pixelstabile Goldens des Frage-Zustands,
/// Entwurf 05_schatzsuche); `null` → echt zufällig.
///
/// AP6: Über [marktSeed] bekommt der Mathe-Markt einen fest geseedeten
/// Zufallsgenerator (Test-Seam für pixelstabile Goldens, Entwurf
/// 06_mathe_markt); `null` → echt zufällig.
///
/// AP7: Über [duellSeed] bekommt das Rechen-Duell einen fest geseedeten
/// Zufallsgenerator (Test-Seam für pixelstabile Goldens, Entwurf
/// 07_rechen_duell); `null` → echt zufällig.
///
/// AP11: Über [stickerWeltStore] ist die Ablage der Sticker-Welt injizierbar
/// (gleiche Seam wie der Preset-Store). Unter `flutter test` gilt ohne eigene
/// Ablage eine Welt als bereits gewählt, damit jede bestehende Prüfung der
/// App-Wurzel unverändert auf dem Home startet; der erste Start mit der
/// Auswahl (Entwurf 12_sticker_welten) ist über einen frischen
/// `InMemoryStickerWeltStore()` prüfbar. Auf dem Gerät ist es der Datei-Store.
///
/// Issue #38 AP3: Beide Welten (Prinzessinnen und Fahrzeuge) nutzen nun das
/// 15-Slot-Stickerbuch und ihre eigene „Buch voll“-Feier. Unter `flutter test`
/// startet `LernolinoApp()` ohne eigenen `stickerWeltStore` weiterhin mit
/// `StickerWelt.fahrzeuge`, damit bestehende Tests ohne Weltwahl-Screen direkt
/// auf dem Home starten; die jeweilige Welt bzw. der Erststart ist über
/// `InMemoryStickerWeltStore(...)` gezielt steuerbar.
///
/// Issue #87 AP2: Über [ladeErgebnis] erfährt der Startbildschirm, wie das
/// Laden vor `runApp` ausging (Test-Seam). Im [SitzungsModus.mitHinweis]
/// (sonstiger Ladefehler, z. B. eine fehlgeschlagene Migration) erscheint der
/// Startbildschirm und darüber einmalig der Hinweis-Dialog
/// ([SpielstandHinweisBeimStart]); danach ist die App vollständig nutzbar.
/// `null` → das Ergebnis kommt aus dem [progressController] (dort aus seiner
/// dateibasierten Ablage), so wie `main()` den Start ausführt.
///
/// Issue #88 AP1: Die App-Wurzel hält die zentrale [PausenSteuerung] und
/// stellt sie per [PausenScope] über dem Navigator bereit. Der
/// [AppLifecycleBeobachter] meldet den Hintergrundwechsel daran (nicht
/// `resumed`), der [PausenNavigatorBeobachter] jedes offenen modalen
/// Bottom-Sheets; der Eltern-Bereich meldet sich selbst. Spiele (seit AP1 das
/// Duell) koppeln sich daran und stehen still, solange einer der Gründe
/// aktiv ist. Über [pausenSteuerung] ist sie injizierbar (Test-Seam); `null`
/// → eigene Steuerung der Wurzel.
class LernolinoApp extends StatefulWidget {
  const LernolinoApp({
    super.key,
    this.soundBackend,
    this.presetStore,
    this.progressController,
    this.progressStore,
    this.schatzSeed,
    this.marktSeed,
    this.duellSeed,
    this.stickerWeltStore,
    this.vorleser,
    this.ladeErgebnis,
    this.pausenSteuerung,
  });

  /// Injizierbares Backend; `null` → Produktiv-Backend (Test: No-Op).
  final SoundBackend? soundBackend;

  /// Injizierbarer Vorleser (AP2, Test-Seam): `null` → auf dem Gerät die
  /// Sprachausgabe des Geräts ([GeraeteVorleser]), unter `flutter test` der
  /// stumme [StummVorleser] (kein Plattformkanal, kein Hinweis).
  final Vorleser? vorleser;

  /// Injizierbarer Preset-Store; `null` → Datei-Store (Test: In-Memory).
  final AudioPresetStore? presetStore;

  /// Injizierbarer Fortschritt; `null` → eigener Controller (auf dem Gerät
  /// über `main()` vor `runApp` aus [DriftProgressStore] geladen).
  final ProgressController? progressController;

  /// Injizierbare Fortschritts-Ablage (AP1, Test-Seam für Neustart-Abläufe);
  /// wird verwendet, wenn [progressController] `null` ist.
  final ProgressStore? progressStore;

  /// Startwert des Zufallsgenerators der Schatzsuche (Test-Seam); `null` →
  /// echt zufällig.
  final int? schatzSeed;

  /// Startwert des Zufallsgenerators des Mathe-Markts (Test-Seam); `null` →
  /// echt zufällig.
  final int? marktSeed;

  /// Startwert des Zufallsgenerators des Rechen-Duells (Test-Seam); `null` →
  /// echt zufällig.
  final int? duellSeed;

  /// Injizierbare Ablage der Sticker-Welt (Test-Seam); `null` → unter
  /// `flutter test` In-Memory mit gewählter Welt Fahrzeuge, auf dem Gerät der
  /// Datei-Store.
  final StickerWeltStore? stickerWeltStore;

  /// Ergebnis des Ladens vor dem Start (Issue #87 AP2, Test-Seam): Im
  /// [SitzungsModus.mitHinweis] zeigt der Startbildschirm einmalig den
  /// Hinweis-Dialog. `null` → aus dem [progressController] gelesen
  /// (`ProgressController.ladeErgebnis`, die dateibasierte Ablage des
  /// Starts); ohne klassifizierende Ablage gibt es keinen Hinweis.
  final LadeErgebnis? ladeErgebnis;

  /// Injizierbare zentrale Pausensteuerung (Issue #88 AP1, Test-Seam); `null`
  /// → eigene Steuerung der Wurzel.
  final PausenSteuerung? pausenSteuerung;

  @override
  State<LernolinoApp> createState() => _LernolinoAppState();
}

class _LernolinoAppState extends State<LernolinoApp>
    with WidgetsBindingObserver {
  /// Zentrale Vorlese-Steuerung (AP2): Aufgaben-, Sprechblasen- und
  /// Hinweistexte werden automatisch vorgelesen, per [VorleseScope] verteilt.
  late final VorleseSteuerung _vorlesen = VorleseSteuerung(
    vorleser:
        widget.vorleser ??
        (isRunningInTest ? StummVorleser.instance : GeraeteVorleser()),
    fehlerMelder: meldeGefangenenFehler,
  );

  /// Fängt den Hinweis „Vorlesen geht auf diesem Tablet nicht.“ ein
  /// (SnackBar der App-Wurzel, 4 s, einmal pro Sitzung).
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Stoppt das Vorlesen bei jedem Routenwechsel des Navigators (AP2).
  late final VorleseNavigatorBeobachter _vorlesenBeobachter =
      VorleseNavigatorBeobachter(() => unawaited(_vorlesen.stoppen()));

  /// Trägt jeden Routenwechsel als Navigations-Breadcrumb ein (AP4 der
  /// Spezifikation „Fehlerberichte an Sentry“): nur Art des Wechsels und
  /// weltneutraler Routenname, über den Fehlerkanal – ohne Schlüssel
  /// wirkungslos. Hängt nur am Wurzel-Navigator, damit jeder Wechsel genau
  /// einmal erscheint.
  late final NavigationsBreadcrumbObserver _breadcrumbBeobachter =
      NavigationsBreadcrumbObserver();

  /// Zentrale Pausensteuerung der App (Issue #88 AP1): Eltern-Bereich,
  /// Bottom-Sheets und der Hintergrundwechsel melden ihre Gründe hierher;
  /// die Spiele lesen sie über den [PausenScope].
  late final PausenSteuerung _pausen =
      widget.pausenSteuerung ?? PausenSteuerung();

  /// Ob die Steuerung dieser App gehört (injizierte gehören dem Aufrufer).
  late final bool _eigenePausen = widget.pausenSteuerung == null;

  /// Meldet den Hintergrundwechsel (`inactive`/`hidden`/`paused`/`detached`)
  /// an die Pausensteuerung und hebt ihn mit `resumed` auf.
  late final AppLifecycleBeobachter _pausenLifecycle = AppLifecycleBeobachter(
    _pausen,
  );

  /// Zählt jedes modale Bottom-Sheet des Navigators als Pausengrund – auch
  /// Aufrufe, die nicht über `AppBottomSheet.zeigen` laufen.
  late final PausenNavigatorBeobachter _pausenNavigator = PausenNavigatorBeobachter(
    _pausen,
  );

  /// Zentraler Fortschritt der App (AP1: dauerhaft über [ProgressStore],
  /// per [ProgressScope] bereitgestellt).
  late final ProgressController _progressController =
      widget.progressController ??
      ProgressController(store: widget.progressStore);

  /// Ob der Controller dieser App gehört (injizierte gehören dem Aufrufer).
  late final bool _eigenerController = widget.progressController == null;

  late final AudioService _audio = AudioService(
    backend:
        widget.soundBackend ??
        (isRunningInTest ? NoopSoundBackend.instance : AudioplayersBackend()),
    presetStore:
        widget.presetStore ?? (isRunningInTest ? null : FileAudioPresetStore()),
  );

  /// Gewählte Sticker-Welt (Issue #38 AP1): beim Start aus der lokalen
  /// drift/SQLite-Datenbank gelesen (`welt_wahl`); ohne Wahl erscheint
  /// einmalig der Auswahlbildschirm (Mädchen/Junge ohne Lesetext).
  late final StickerWeltController _stickerWelt = StickerWeltController(
    store: _erzeugeWeltStore(),
  );

  StickerWeltStore _erzeugeWeltStore() {
    if (widget.stickerWeltStore != null) return widget.stickerWeltStore!;
    if (isRunningInTest) {
      return InMemoryStickerWeltStore(initial: StickerWelt.fahrzeuge);
    }
    final progressStore = widget.progressStore;
    if (progressStore is DriftProgressStore) {
      return DriftStickerWeltStore.mitDatenbankLieferant(
        progressStore.oeffneDatenbank,
      );
    }
    return DriftStickerWeltStore.standard();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pausenLifecycle.anmelden();
    _vorlesen.hinweisZeigen = (text) {
      _scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            text,
            style: AppTheme.bilderbuch.textTheme.bodyMedium?.copyWith(
              color: BilderbuchFarben.karte,
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: BilderbuchFarben.ink,
          duration: const Duration(seconds: 4),
        ),
      );
    };
    unawaited(_stickerWelt.lade());
    if (_eigenerController && widget.progressStore != null) {
      unawaited(_progressController.laden());
    }
  }

  /// Vorlesen stoppt, wenn die App in den Hintergrund geht (Entwurf AP2:
  /// „Stopp bei App-Pause“); die Musik regelt weiter die HomeShell.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
      case AppLifecycleState.detached:
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        unawaited(_vorlesen.stoppen());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pausenLifecycle.abmelden();
    _audio.dispose();
    _vorlesen.dispose();
    _stickerWelt.dispose();
    if (_eigenerController) _progressController.dispose();
    if (_eigenePausen) _pausen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lernolino',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      // AP2 „Stopp bei Screenwechsel“: Jeder Routenwechsel (Spiel öffnen,
      // Liga-Übersicht, Eltern-Blatt, Zurück) stoppt die laufende Wiedergabe;
      // was danach zu sehen ist, meldet seinen Text von selbst (und beim
      // Zurückkehren erneut, siehe `vorleseSichtbar`).
      // AP4 („Fehlerberichte an Sentry“): derselbe Wechsel hinterlässt einen
      // Navigations-Breadcrumb (Art und Routenname, ohne Argumente).
      // Issue #88 AP1: Offene modale Bottom-Sheets pausieren die Spiele
      // (`_pausenNavigator`).
      navigatorObservers: <NavigatorObserver>[
        _vorlesenBeobachter,
        _breadcrumbBeobachter,
        _pausenNavigator,
      ],
      // Bilderbuch-Stil (UI-Upgrade AP1): Fredoka/Nunito und die Tokens der
      // neuen Screens; die bisherigen Screens bringen ihre Stile selbst mit.
      theme: AppTheme.bilderbuch,
      // Issue #87 AP2: Der Startbildschirm liegt hinter dem (einmaligen)
      // Hinweis-Dialog, wenn das Laden mit einem „sonstigen“ Fehler endete.
      home: SpielstandHinweisBeimStart(
        ladeErgebnis: widget.ladeErgebnis ?? _progressController.ladeErgebnis,
        child: HomeShell(
          schatzSeed: widget.schatzSeed,
          marktSeed: widget.marktSeed,
          duellSeed: widget.duellSeed,
          stickerWelt: _stickerWelt,
        ),
      ),
      // N10-Fix: Die Scopes liegen bewusst im `builder` **über** dem Navigator,
      // nicht mehr nur unter `home:`. Über den Root-Navigator gepushte Spiel-
      // Screens (z. B. die Zahlen-Schatzsuche) sind Routen der App-Wurzel und
      // hängen sonst NICHT unter den Scopes: `ProgressScope.maybeOf` lieferte
      // dort null, jeder Screen fiel auf einen eigenen leeren Controller
      // zurück – Lernstand (Entscheid A), XP und Sticker erreichten
      // `lib/progress` nicht, Feedback-Sounds fehlten (Testbefunde N10-3/N10-4
      // zu PR #19). Über dem Navigator erreicht der Scope jede Route.
      // Issue #88 AP1: Der PausenScope liegt außen – jede Route (Spiele,
      // Eltern-Sheet) findet die zentrale Pausensteuerung.
      builder: (context, child) => PausenScope(
        steuerung: _pausen,
        child: VorleseScope(
          steuerung: _vorlesen,
          child: AudioScope(
            service: _audio,
            child: ProgressScope(
              controller: _progressController,
              child: StickerWeltScope(
                controller: _stickerWelt,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beobachter des Navigators der App (AP2 „Stopp bei Screenwechsel“): Bei
/// jedem Öffnen, Schließen und Ersetzen einer Route stoppt er die laufende
/// Wiedergabe. Ein Text, der unter einer neuen Route verschwindet, läuft
/// nicht weiter; was nun zu sehen ist, meldet seinen Text beim Aufbau, und
/// beim Zurückkehren liest der freigelegte Screen seinen Text erneut
/// (`vorleseSichtbar`).
///
/// Der allererste Push des Navigators legt die Startseite an – das ist kein
/// Bildschirmwechsel (es läuft noch nichts), er wird nicht gezählt.
class VorleseNavigatorBeobachter extends NavigatorObserver {
  VorleseNavigatorBeobachter(this._stoppen);

  final VoidCallback _stoppen;

  bool _startseiteGelegt = false;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (!_startseiteGelegt) {
      _startseiteGelegt = true;
      return;
    }
    _stoppen();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _stoppen();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _stoppen();
}
