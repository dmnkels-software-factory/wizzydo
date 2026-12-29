import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../audio/audio_scope.dart';
import '../fehlerberichte/sentry_optionen.dart' show WeltNeutraleRouten;
import '../games/duell/duell_screen.dart';
import '../games/game_registry.dart';
import '../games/markt/stand_screen.dart';
import '../games/schatzsuche/screen.dart';
import '../progress/progress_controller.dart';
import '../progress/progress_scope.dart';
import '../sperre/sperre_dialog.dart';
import '../vorlesen/vorlese_scope.dart';
import '../ui/screens/book_complete/buch_voll_feier.dart';
import '../ui/screens/home/home_screen.dart';
import '../ui/screens/sticker_book/stickerbuch_screen.dart';
import '../ui/sticker/sticker_welt.dart';
import '../ui/weltwahl/weltwahl_screen.dart';
import '../ui/widgets/hintergrund.dart';
import '../ui/widgets/skala.dart';
import '../ui/screens/parents/eltern_sheet.dart';
import '../ui/widgets/untere_navigation.dart';
import 'puzzle/puzzle_repository.dart';
import 'puzzle/puzzle_screen.dart';

/// Bereich der App-Wurzel (UI-Upgrade AP1).
///
/// Seit dem Bilderbuch-Upgrade startet die App auf dem **Home-Screen**
/// (Entwurf 01_home). Die Karte „Puzzeln“ öffnet den Puzzle-Bereich, der
/// Reiter „Stickerbuch“ der unteren Navigation das Stickerbuch; „Spielen“
/// führt zurück zum Home-Screen (im Puzzle und im Stickerbuch gibt es keinen
/// Zurück-Knopf, Entwürfe 02_puzzle und 04_stickerbuch).
enum ShellBereich { home, puzzle, buch }

/// App-Gerüst: hält die drei Bereiche (Home, Puzzeln, Stickerbuch) in einem
/// [IndexedStack] (Zustand bleibt erhalten), zeigt den Bilderbuch-Hintergrund
/// und blendet die Vollbild-Abschluss-Feier bei vollem Buch über allem ein.
///
/// Seit AP3 trägt der Stickerbuch-Bereich den Screen `04_stickerbuch`
/// ([StickerbuchScreen] mit Reitern Puzzle/Schätze/Markt/Urkunden); seit AP4
/// ist die Abschluss-Feier bei vollem Buch der Screen `10_buch_voll`
/// ([CelebrationScreen] aus `lib/ui/screens/book_complete`).
///
/// [TickerMode] stoppt Ticker/Animationen des jeweils unsichtbaren Bereichs –
/// und alle Bereiche, solange eine Abdeckung über der Shell liegt (Auswahl
/// der Sticker-Welt beim ersten Start, Vollbild-Abschluss-Feier): Unter ihr
/// gilt nichts als sichtbar, auch fürs Vorlesen (AP2) nicht; was beim
/// Freigeben zum Vorschein kommt, liest seinen Text wie beim ersten Anzeigen.
/// Darüber hinaus wird das Flame-Game beim Bereichswechsel pausiert (Risiko
/// 3). Die Vollbild-Abschluss-Feier bei vollem Buch (AP4) liegt als Overlay
/// über allem; ausgelöst wird sie ausschließlich vom „Weiter“-Knopf des
/// letzten Puzzles (regulärer Weg über 15 gelöste Puzzles).
///
/// N6: Die Hintergrundmusik startet nach dem ersten Frame und hängt am
/// App-Lifecycle – nicht am Game-Pause des Bereichswechsels (Entwurf N6,
/// Abschnitt 1).
///
/// N13: [puzzleRepository] ist eine Test-Seam – die App übergibt nichts und
/// mischt echt zufällig; Tests (Pixel-Goldens der ganzen Shell) injizieren
/// ein geseedetes Repository, damit die Ablage-Reihenfolge des Puzzles von
/// Run zu Run pixel-identisch bleibt.
///
/// AP5: [schatzSeed] ist dieselbe Art Seam für die Schatzsuche – mit Seed
/// steht ihre erste Aufgabe fest (pixelstabiler Golden des Frage-Zustands,
/// Entwurf 05_schatzsuche).
///
/// AP6: [marktSeed] gilt für den Mathe-Markt (Waren und Preise der Runde
/// stehen mit Seed fest, Entwurf 06_mathe_markt).
///
/// AP7: [duellSeed] gilt für das Rechen-Duell (Aufgaben und Funkis Tipper
/// stehen mit Seed fest, Entwurf 07_rechen_duell).
///
/// Issue #85 AP1: „Nochmal von vorn“ in der Feier zum vollen Stickerbuch
/// liegt hinter der Erwachsenen-Sperre (`lib/sperre/`): Ein Tipp öffnet den
/// Sperren-Dialog, erst nach bestandener Rechenaufgabe setzt die Shell den
/// Fortschritt zurück ([_nochmalVonVorn]). Issue #85 AP2: Dasselbe gilt für
/// den Eltern-Bereich – der lange Druck auf den Lautsprecher ([tonEinstellungen]
/// → `showElternBereich`) öffnet zuerst die Sperre, erst nach bestandener
/// Aufgabe das Eltern-Sheet; der Lautsprecher-Knopf trägt einen kleinen
/// Schloss-Hinweis.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.puzzleRepository,
    this.schatzSeed,
    this.marktSeed,
    this.duellSeed,
    this.stickerWelt,
  });

  /// Injizierbares Puzzle-Repository (deterministisch in Tests); siehe
  /// `PuzzleScreen.repository`.
  final PuzzleRepository? puzzleRepository;

  /// Gewählte Sticker-Welt der App (AP11): Ohne Wahl erscheint die Auswahl
  /// des ersten Starts (12_sticker_welten) über allem; `null` = nie.
  final StickerWeltController? stickerWelt;

  /// Startwert des Zufallsgenerators der Schatzsuche (Test-Seam); `null` →
  /// echt zufällig.
  final int? schatzSeed;

  /// Startwert des Zufallsgenerators des Mathe-Markts (Test-Seam); `null` →
  /// echt zufällig.
  final int? marktSeed;

  /// Startwert des Zufallsgenerators des Rechen-Duells (Test-Seam); `null` →
  /// echt zufällig.
  final int? duellSeed;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  ShellBereich _bereich = ShellBereich.home;
  bool _showCelebration = false;
  bool _weltwahlSichtbar = false;
  ProgressController? _progressController;
  bool _warWeltBuchVoll = false;

  /// Ob die Shell-Route oben liegt (kein Spiel als Route über der Shell);
  /// in [build] über `ModalRoute.of(context)` gelesen.
  bool _routeAktuell = true;

  /// Die Welt-Feier wartet, bis die Shell wieder oben liegt (Issue #38 AP2).
  bool _feierAusstehend = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Musikstart nach dem ersten Frame: kein blockierender Audio-Init im
    // Kaltstart-Pfad (Entwurf N6, Abschnitt 6).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AudioScope.maybeOf(context)?.startBgm();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextProgress = ProgressScope.maybeOf(context);
    if (!identical(nextProgress, _progressController)) {
      _progressController?.removeListener(_onProgressGeaendert);
      _progressController = nextProgress;
      _warWeltBuchVoll = nextProgress?.weltBuchVoll ?? false;
      nextProgress?.addListener(_onProgressGeaendert);
    }
  }

  void _onProgressGeaendert() {
    final controller = _progressController;
    if (controller == null || !mounted) return;
    final jetztVoll = controller.weltBuchVoll;
    if (jetztVoll && !_warWeltBuchVoll) {
      _warWeltBuchVoll = true;
      // Im laufenden Puzzle zeigt zuerst die Belohnungs-Karte das gelöste
      // Puzzle; „Weiter“ ruft dann [PuzzleScreen.onCelebration] auf.
      if (_bereich != ShellBereich.puzzle) {
        _startCelebration();
      }
    } else if (!jetztVoll && _warWeltBuchVoll) {
      _warWeltBuchVoll = false;
    }
  }

  @override
  void dispose() {
    _progressController?.removeListener(_onProgressGeaendert);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Hintergrundmusik pausiert im Hintergrund und startet beim Zurückkehren
  /// neu, sofern sie eingeschaltet ist (Annahme der Nachtrag-3-Spezifikation;
  /// Issue #88 AP3: Ein noch laufender Musikstart wird dabei abgebrochen –
  /// die Abbruchlogik sitzt im AudioService und im Backend). Die Musik hängt
  /// nur am Hintergrundwechsel, nicht an der Pausensteuerung der Spiele.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = AudioScope.maybeOf(context);
    if (audio == null) return;
    switch (state) {
      case AppLifecycleState.resumed:
        audio.resumeFromBackground();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        audio.pauseForBackground();
      case AppLifecycleState.detached:
        break;
    }
  }

  void _zeig(ShellBereich bereich) {
    if (bereich == _bereich) return;
    // AP2 „Stopp bei Screenwechsel“: Der Bereichswechsel ist ein
    // Bildschirmwechsel – die laufende Wiedergabe des alten Bereichs stoppt,
    // der nun sichtbare Bereich meldet seinen Text (wie beim Anzeigen).
    unawaited(VorleseScope.maybeOf(context)?.stoppen() ?? Future<void>.value());
    setState(() => _bereich = bereich);
  }

  void _startCelebration() {
    if (_showCelebration) return;
    if (!_routeAktuell) {
      // Schatzsuche, Mathe-Markt und Duell liegen als Route über der Shell:
      // Erst wenn die Shell wieder oben liegt, ist die Feier sichtbar.
      _feierAusstehend = true;
      return;
    }
    setState(() => _showCelebration = true);
  }

  void _closeCelebration() {
    setState(() => _showCelebration = false);
  }

  /// „Nochmal von vorn“ (Issue #85 AP1, Entwurf zu offenem Punkt 2): Ein
  /// Tipp öffnet zuerst die Erwachsenen-Sperre – ein Kind allein löscht
  /// nichts. Erst nach bestandener Rechenaufgabe läuft der bisherige Ablauf
  /// unverändert weiter: Fortschritt zurücksetzen und die Feier schließen.
  /// Bei Abbruch (X, Zurück-Taste, drei falsche Antworten) bleibt die Feier
  /// unverändert stehen, der Knopf ist für einen neuen Versuch frei.
  Future<void> _nochmalVonVorn() async {
    final bestanden = await zeigeErwachsenenSperre(
      context,
      hinweis: SperreTexte.hinweisNochmalVonVorn,
    );
    if (!bestanden || !mounted) return;
    // Ein Scope ist in der App immer vorhanden.
    ProgressScope.maybeOf(context)?.resetAll();
    _closeCelebration();
  }

  void _schliesseWeltwahl() {
    if (!mounted || !_weltwahlSichtbar) return;
    setState(() => _weltwahlSichtbar = false);
  }

  /// Reiter der unteren Navigation: „Spielen“ ist der Home-Screen, das
  /// Stickerbuch der Buch-Bereich.
  void _onReiter(BilderbuchReiter reiter) => _zeig(switch (reiter) {
    BilderbuchReiter.spielen => ShellBereich.home,
    BilderbuchReiter.buch => ShellBereich.buch,
  });

  void _starteSchatzsuche() {
    final seed = widget.schatzSeed;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: WeltNeutraleRouten.schatzsuche),
        builder: (_) =>
            SchatzsucheScreen(rng: seed == null ? null : math.Random(seed)),
      ),
    );
  }

  void _starteMarkt() {
    final seed = widget.marktSeed;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: WeltNeutraleRouten.markt),
        builder: (_) =>
            MarktScreen(rng: seed == null ? null : math.Random(seed)),
      ),
    );
  }

  void _starteDuell() {
    final seed = widget.duellSeed;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: WeltNeutraleRouten.duell),
        builder: (_) =>
            DuellScreen(rng: seed == null ? null : math.Random(seed)),
      ),
    );
  }

  /// Ein Spiel von der Home-Spieleauswahl starten (N13). Das Puzzeln ist
  /// kein eigener Screen, sondern ein Bereich der Shell – seine Karte wählt
  /// den Bereich; die drei Mathe-Spiele werden als Route gepusht.
  ///
  /// Issue #88 AP4: Mit jedem Spielstart beginnt für die Sprachausgabe eine
  /// neue Sitzung – nach einem gescheiterten Einrichten (z. B. Zeitgrenze)
  /// ist dies der nächste Versuch, entkoppelt vom Spiel. Die drei Routen
  /// melden ihn selbst beim Aufbau ihres Screens; der Puzzle-Bereich hier,
  /// weil er kein eigener Screen ist.
  void _starteSpiel(SpielId id) {
    switch (id) {
      case SpielId.puzzle:
        _zeig(ShellBereich.puzzle);
        VorleseScope.maybeOf(context)?.spielStart();
      case SpielId.schatzsuche:
        _starteSchatzsuche();
      case SpielId.markt:
        _starteMarkt();
      case SpielId.duell:
        _starteDuell();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Abhängigkeit auf den AudioScope: Lautsprecher-Zustand der Kopfleisten
    // und „Ansage“ der Sprechblasen folgen dem Ton-Dienst. Den Fortschritt
    // lesen die Screens selbst aus dem ProgressScope.
    final audio = context
        .dependOnInheritedWidgetOfExactType<AudioScope>()
        ?.notifier;
    final puzzleAktiv = _bereich == ShellBereich.puzzle;

    // Lautsprecher-Knopf aller Kopfleisten: Tippen schaltet den Ton, langes
    // Drücken öffnet die Erwachsenen-Sperre und hinter ihr den Eltern-Bereich
    // (Issue #85 AP2: `showElternBereich` zeigt zuerst den Sperren-Dialog;
    // ohne AudioScope: kein Knopf).
    final VoidCallback? tonSchalten = audio == null
        ? null
        : () {
            audio.toggle();
          };
    final VoidCallback? tonEinstellungen = audio == null
        ? null
        : () {
            showElternBereich(context);
          };
    final tonAn = audio?.isOn ?? true;

    // Sticker-Welt (AP11): Abhängigkeit auf den Scope, damit die Auswahl des
    // ersten Starts mit der Wahl verschwindet.
    final welt =
        context
            .dependOnInheritedWidgetOfExactType<StickerWeltScope>()
            ?.notifier ??
        widget.stickerWelt;

    // Abdeckungen über der Shell: die Weltwahl beim ersten Start (Issue #38
    // AP1: Mädchen/Junge per Bild ohne Lesetext, inkl. kurzer Bestätigungs-
    // Blende ≤ 1,2 s) und die Vollbild-Abschluss-Feier (10_buch_voll).
    // Solange eine davon zu sehen ist, sind alle Bereiche der Shell
    // verdeckt – auch der aktive. Ihr TickerMode ist dann aus (AP2): Unter
    // der Abdeckung wird kein Text vorgelesen und keine Animation getrieben,
    // und beim Freigeben (Abschluss der Weltwahl, Schließen der Feier) meldet
    // der nun sichtbare Bereich seinen Text wie beim ersten Anzeigen.
    final brauchtAuswahl = welt != null && welt.geladen && welt.wert == null;
    if (brauchtAuswahl && !_weltwahlSichtbar) {
      _weltwahlSichtbar = true;
    }
    final auswahlOffen = welt != null && (brauchtAuswahl || _weltwahlSichtbar);
    final bereicheVerdeckt = _showCelebration || auswahlOffen;

    // Issue #38 AP2: Wird das Welt-Buch während eines der Mathe-Spiele voll
    // (die Spiele liegen als Route über der Shell), wartet die Feier, bis die
    // Shell wieder oben liegt – sonst liefe sie ungesehen unter dem Spiel ab
    // und wäre nach ihren 6 s schon wieder zu.
    _routeAktuell = ModalRoute.of(context)?.isCurrent ?? true;
    if (_feierAusstehend && _routeAktuell && !_showCelebration) {
      _feierAusstehend = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startCelebration();
      });
    }

    // Issue #3 AP1: Die Android-Zurück-Geste beendet die App nur noch auf der
    // Startseite. Im Puzzle und im Stickerbuch meldet das System den
    // Zurück-Wunsch an die Shell (`didPop == false`), und sie zeigt den
    // Home-Screen – wie der Reiter „Spielen“.
    return PopScope(
      canPop: _bereich == ShellBereich.home,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _zeig(ShellBereich.home);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final skala = BilderbuchSkala.fuer(
            Size(constraints.maxWidth, constraints.maxHeight),
          );
          // Erst Start, dann Inhalt: Bis die Ablage der Sticker-Welt gelesen
          // ist, steht nur die Wiese – so flackert der Home beim ersten Start
          // nicht auf, bevor die Auswahl (12_sticker_welten) erscheint.
          if (welt != null && !welt.geladen) {
            return BilderbuchSkala(
              faktor: skala,
              child: const BilderbuchHintergrund(
                bild: BilderbuchAssets.bgWiese,
                child: Scaffold(backgroundColor: BilderbuchFarben.durchsichtig),
              ),
            );
          }
          return BilderbuchSkala(
            faktor: skala,
            child: BilderbuchHintergrund(
              bild: BilderbuchAssets.bgWiese,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: Stack(
                  children: [
                    IndexedStack(
                      index: _bereich.index,
                      children: [
                        // Home (01_home): trägt Kopfleiste und Navigation selbst.
                        TickerMode(
                          enabled:
                              !bereicheVerdeckt &&
                              _bereich == ShellBereich.home,
                          child: HomeScreen(
                            onSpiel: _starteSpiel,
                            onReiter: _onReiter,
                            onTon: tonSchalten,
                            onTonLang: tonEinstellungen,
                            tonAn: tonAn,
                            // „Tippen wiederholt die Ansage“: bis zur echten
                            // Sprachausgabe ein kurzer, weicher Klang als Echo.
                            onSprechen: audio?.snap,
                          ),
                        ),
                        // Puzzeln (02_puzzle): Kopfleiste, Fortschritts-Karte,
                        // Brett und Navigation trägt der Screen selbst.
                        TickerMode(
                          enabled: !bereicheVerdeckt && puzzleAktiv,
                          child: PuzzleScreen(
                            active: puzzleAktiv,
                            onCelebration: _startCelebration,
                            repository: widget.puzzleRepository,
                            onReiter: _onReiter,
                            onTon: tonSchalten,
                            onTonLang: tonEinstellungen,
                            tonAn: tonAn,
                          ),
                        ),
                        // Stickerbuch (04_stickerbuch): Kopfleiste, Reiter-
                        // Leiste, Buch-Seite, Sprechblase und Navigation trägt
                        // der Screen selbst. Die Feier löst nur noch das
                        // letzte Puzzle aus ([PuzzleScreen.onCelebration]).
                        TickerMode(
                          enabled:
                              !bereicheVerdeckt &&
                              _bereich == ShellBereich.buch,
                          child: StickerbuchScreen(
                            onPlay: () => _zeig(ShellBereich.puzzle),
                            onZurueck: () => _zeig(ShellBereich.home),
                            onFeier: _startCelebration,
                            onReiter: _onReiter,
                            onTon: tonSchalten,
                            onTonLang: tonEinstellungen,
                            tonAn: tonAn,
                            onSprechen: audio?.snap,
                          ),
                        ),
                      ],
                    ),
                    if (_showCelebration)
                      Positioned.fill(
                        child: CelebrationScreen(
                          welt: welt?.wert,
                          // Die Welt-Feier (Issue #38, Entwurf Abschnitt 4) läuft
                          // ca. 6 s und kehrt dann selbst zum Buch zurück; die
                          // Knöpfe überspringen sie vorher.
                          autoSchliessen: welt?.wert != null,
                          onViewBook: () {
                            _closeCelebration();
                            _zeig(ShellBereich.buch);
                          },
                          onRestart: _nochmalVonVorn,
                        ),
                      ),
                    // Erster Start oder bestehender Spielstand ohne gespeicherte
                    // Wahl (Issue #38 AP1): Weltwahl ohne Lesetext liegt über
                    // allem; das Antippen speichert sofort in SQLite, bestätigt
                    // per Sprachausgabe und blendet innerhalb von ≤ 1,2 s zum
                    // Home über.
                    if (auswahlOffen)
                      Positioned.fill(
                        child: WeltwahlScreen(
                          onWahl: welt.waehle,
                          onFertig: _schliesseWeltwahl,
                          onSprechen: audio?.snap,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
