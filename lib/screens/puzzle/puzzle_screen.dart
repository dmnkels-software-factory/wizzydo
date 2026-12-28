import 'dart:async';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/audio_service.dart';
import '../../progress/progress_controller.dart';
import '../../progress/progress_scope.dart';
import '../../progress/progress_state.dart';
import '../../ui/screens/puzzle/puzzle_fortschritts_karte.dart';
import '../../ui/screens/puzzle_done/puzzle_belohnung.dart';
import '../../ui/sticker/sticker_welt.dart';
import '../../ui/widgets/kopfleiste.dart';
import '../../ui/widgets/skala.dart';
import '../../ui/widgets/untere_navigation.dart';
import 'motive_cache.dart';
import 'puzzle_game.dart';
import 'puzzle_repository.dart';

/// Bisheriger Name der Belohnung (AP4). Derselbe Typ wie [PuzzleBelohnung] –
/// die gemeinsamen Abnahme-Helfer der Rolle Test (`abnahme_helfer.dart`)
/// finden das Overlay weiterhin unter diesem Namen.
typedef StickerRewardOverlay = PuzzleBelohnung;

/// Spielbildschirm „Puzzeln“ im Bilderbuch-Stil (AP3/4, UI-Upgrade AP2).
///
/// Aufbau nach Entwurf 02_puzzle: Kopfleiste mit Stern- und Münz-Pille und
/// Lautsprecher (kein Zurück-Knopf – zurück führt der Reiter „Spielen“),
/// Fortschritts-Karte („Sticker N · Teil T von 3“ mit Balken), darunter das
/// Flame-Puzzle auf weißer Karte mit Ablage, unten die untere Navigation
/// („Spielen“ aktiv). Gelöste Puzzles werden an den [ProgressController]
/// gemeldet (AP2-Anbindung); der Erfolgsmoment (Konfetti/Brett-Hüpfer) läuft
/// im Spiel, danach erscheint die Belohnung (Entwurf 03_puzzle_geschafft,
/// [PuzzleBelohnung]) über Kopfleiste und Fortschritts-Karte, während die
/// Spielfläche (Brett, Teile, Konfetti) unsichtbar wird – die Karte steht
/// frei auf Wiese und Himmel; die untere Navigation bleibt bedienbar.
/// „Weiter“ lädt das nächste Motiv und blendet die Spielfläche wieder ein;
/// bei vollem Buch geht es in die Abschluss-Feier über ([onCelebration]).
///
/// N1: Wann das Overlay kommt, entscheidet allein die Rundenphase aus dem
/// Spiel ([PuzzleGame.phase]) – ein Zustand, kein einmaliger Callback. Der
/// 600-ms-Timer der Kette gehört diesem State und wird bei Dispose sowie
/// über Reiterwechsel/Hintergrund hinweg sauber geführt.
class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    this.active = true,
    this.onCelebration,
    this.repository,
    this.onReiter,
    this.onTon,
    this.onTonLang,
    this.tonAn = true,
  });

  /// Ob dieser Bereich gerade sichtbar ist. Das HomeShell setzt es beim
  /// Reiterwechsel – unsichtbar wird das Flame-Game pausiert (Entwurf,
  /// Risiko 3: keine Ressourcen im Hintergrund).
  final bool active;

  /// Wird aufgerufen, wenn bei vollem Buch „Weiter“ gedrückt wird –
  /// Übergang zur Abschluss-Feier (AP4, Entwurf Abschnitt 4).
  final VoidCallback? onCelebration;

  /// Injizierbares Repository (Test-Seam, Muster wie `runde:` bei den
  /// Mathe-Spielen): ohne Angabe mischt die App echt zufällig. Mit einem
  /// geseedeten `Random` wird die Ablage-Reihenfolge deterministisch –
  /// Grundlage für die reproduzierbaren Pixel-Goldens der ganzen HomeShell
  /// (N13; siehe `test/golden/home_golden_test.dart`). Dieselbe Instanz
  /// versorgt Screen (Motivwahl) und Spiel (Ablage-Mischung).
  final PuzzleRepository? repository;

  /// Reiter der unteren Navigation („Spielen“ = Home, „Stickerbuch“).
  final ValueChanged<BilderbuchReiter>? onReiter;

  /// Lautsprecher-Knopf: Tippen schaltet den Ton; `null` blendet ihn aus.
  final VoidCallback? onTon;

  /// Langes Drücken auf den Lautsprecher-Knopf (Ton-Einstellungen).
  final VoidCallback? onTonLang;

  /// Ton an (Lautsprecher mit Wellen) oder aus (durchgestrichen).
  final bool tonAn;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen>
    with WidgetsBindingObserver {
  late final PuzzleRepository _repository =
      widget.repository ?? PuzzleRepository();
  late final PuzzleGame _game;
  ProgressController? _scopedController;
  ProgressController? _ownController;
  AudioService? _audio;

  int _puzzleNumber = 1;
  bool _showSuccess = false;
  bool _appVisible = true;

  /// Timer der Belohnungskette (N1): lebt beim Screen-Widget und wird bei
  /// Dispose sicher abgeräumt – kein Callback, der nach dem Entfernen noch
  /// feuert, und kein im Game versteckter Countdown, der bei pausiertem Loop
  /// stehen bleiben kann.
  Timer? _rewardTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = PuzzleGame(
      onPuzzleSolved: _onPuzzleSolved,
      repository: _repository,
      onBereit: _onSpielBereit,
    );
    _game.phase.addListener(_onRoundPhase);
    _loadPuzzle();
    // Bewusst nicht sofort pausieren: Das Game muss erst montieren (Teile,
    // Drag-Erkennung), sonst nimmt es nach dem Öffnen den ersten Zug nicht
    // an – siehe [PuzzleGame.bereit]. [_onSpielBereit] pausiert danach.
  }

  /// Das Spiel ist montiert: Jetzt gilt die Sichtbarkeit des Bereichs.
  void _onSpielBereit() {
    if (mounted) _syncPaused();
  }

  @override
  void didUpdateWidget(PuzzleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPaused();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _rewardTimer?.cancel();
    _game.phase.removeListener(_onRoundPhase);
    _game.audioCues = AudioCues.none;
    _ownController?.dispose();
    _game.dispose();
    super.dispose();
  }

  /// Fortschritt kommt aus dem [ProgressScope] von `main`; nur falls kein
  /// Scope bereitsteht (isolierte Tests), fällt der Screen auf einen eigenen
  /// Controller zurück.
  ProgressController get _controller =>
      _scopedController ?? (_ownController ??= ProgressController());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopedController = ProgressScope.maybeOf(context);
    _wireAudioCues();
    _syncPaused();
  }

  /// N7: Verdrahtet die Cues des Games mit dem AudioService aus dem
  /// AudioScope. Das Game feuert die Cues immer; ob ein Ton ertönt,
  /// entscheidet allein der Dienst (Schalter-Gating). Ohne Scope (isolierte
  /// Tests) bleibt das No-Op-Default des Games aktiv.
  void _wireAudioCues() {
    _audio = AudioScope.maybeOf(context);
    final audio = _audio;
    if (audio == null) return;
    _game.audioCues = AudioCues(
      onPlaced: audio.snap,
      onReturned: audio.wrong,
      onSolved: audio.solved,
    );
  }

  /// Pausiert das Game, solange der Bereich unsichtbar ist – aber erst, wenn
  /// es montiert ist ([PuzzleGame.bereit]): Vorher muss das GameWidget sein
  /// einmaliges `update(0)` ausführen dürfen, damit Teile und Drag-Erkennung
  /// angemeldet sind.
  void _syncPaused() {
    _game.paused = !(widget.active && _appVisible) && _game.bereit;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appVisible = state == AppLifecycleState.resumed;
    _syncPaused();
  }

  void _onPuzzleSolved(PuzzleSpec spec) {
    // Genau ein Teil pro gelöstem Puzzle (Anforderung 5) – clamped bei 15.
    // Feuert synchron beim Übergang in `celebrating` (N1); das Overlay zeigt
    // der Phase-Listener, nicht dieser Callback.
    _controller.onPuzzleSolved();
  }

  /// N1: Reagiert auf die Rundenphase aus dem Spiel. `celebrating` startet
  /// genau einen Belohnungs-Timer – der Erfolgsmoment (Konfetti + Brett-
  /// Hüpfer) läuft die 600 ms im Spiel, danach erscheint das Overlay.
  void _onRoundPhase() {
    if (!mounted) return;
    if (_game.phase.value != RoundPhase.celebrating) return;
    _rewardTimer?.cancel();
    _rewardTimer = Timer(const Duration(milliseconds: 600), _showReward);
  }

  /// Zeigt die Belohnung. Ist der Bereich gerade unsichtbar (Reiter
  /// gewechselt / App im Hintergrund), friert die Kette ein und läuft nach
  /// dem Resume weiter – nichts geht verloren (N1).
  void _showReward() {
    if (!mounted) return;
    if (!(widget.active && _appVisible)) {
      _rewardTimer?.cancel();
      _rewardTimer = Timer(const Duration(milliseconds: 100), _showReward);
      return;
    }
    setState(() => _showSuccess = true);
    if (_game.phase.value == RoundPhase.celebrating) {
      _game.phase.value = RoundPhase.awaitingNext;
    }
  }

  /// „Weiter“ in der Belohnung: bei vollem Buch Übergang zur Abschluss-Feier
  /// (Entwurf Abschnitt 4), sonst nächstes Motiv.
  void _onNextPressed() {
    _rewardTimer?.cancel();
    // Feier: ohne Sticker-Welt das alte 5-Sticker-Puzzle-Buch, mit gewählter
    // Welt (Prinzessinnen oder Fahrzeuge, Issue #38 AP2/AP3) erst das volle
    // 15-Slot-Welt-Buch.
    if (_controller.state.weltBuchVoll ||
        (_controller.state.bookComplete && !_hatStickerWelt)) {
      widget.onCelebration?.call();
    }
    _loadNextPuzzle();
  }

  /// Ob eine 15-Slot-Sticker-Welt aktiv ist: dann zählt das 15-Slot-Welt-Buch,
  /// nicht mehr das alte 5-Sticker-Puzzle-Buch („Stickerbuch voll: 5/5“).
  bool get _hatStickerWelt => StickerWeltScope.weltVon(context) != null;

  void _loadNextPuzzle() {
    setState(() {
      _showSuccess = false;
      _puzzleNumber += 1;
    });
    _loadPuzzle();
  }

  /// Lädt das Motiv der laufenden Runde in die wiederverwendete Game-Instanz
  /// und hält das **nächste** Motiv im Cache warm (Entwurf, Abschnitt 6: nur
  /// aktuelles + nächstes Motiv, ruckelfreier Wechsel).
  void _loadPuzzle() {
    final spec = _repository.specForPuzzleNumber(_puzzleNumber);
    _game.loadPuzzle(spec);
    // Round-Robin: nach dem 15. Motiv folgt wieder das erste.
    final next = _repository.specForPuzzleNumber(_puzzleNumber + 1);
    unawaited(MotiveAssets.preload(next));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        // Das Layout des Spiels (Brett, Ablage) folgt demselben Maßstab.
        _game.skala = skala;
        return BilderbuchSkala(
          faktor: skala,
          child: Material(
            color: Colors.transparent,
            child: SafeArea(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _inhalt(context, skala),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inhalt(BuildContext context, double skala) {
    final state = _controller.state;
    // Welcher Sticker hat gerade das neue Teil bekommen? Nach dem n-ten
    // gelösten Puzzle ist es Sticker ((n-1) ~/ 3) mit Teil ((n-1) % 3) + 1 –
    // auch beim 15. Puzzle (Sticker 5, Teil 3 = Buch voll). Während der
    // Belohnung zeigt die Fortschritts-Karte genau dieses neue Teil (Entwurf
    // 03: „Sticker 2 · Teil 3 von 3“, Balken voll); erst danach das nächste.
    final solved = state.solvedPuzzles;
    final rewardedIndex = ((solved - 1) ~/ ProgressState.partsPerSticker).clamp(
      0,
      ProgressState.stickerCount - 1,
    );
    final rewardedPart = solved - rewardedIndex * ProgressState.partsPerSticker;
    final belohnt = _showSuccess && !state.bookComplete && rewardedPart >= 1;
    // Mit aktiver Sticker-Welt füllen die 15 Puzzles nur die Slots 0–4 des
    // Welt-Buchs: „voll“ ist dort erst das Welt-Buch (15/15).
    final buchVoll = state.bookComplete && !_hatStickerWelt;
    final stickerId = belohnt
        ? rewardedIndex + 1
        : buchVoll
        ? ProgressState.stickerCount
        : state.currentStickerIndex + 1;
    final teile = belohnt
        ? rewardedPart
        : buchVoll
        ? ProgressState.partsPerSticker
        : state.partsOfCurrent;

    final navHoehe = UntereNavigation.hoehe(context);
    return Stack(
      children: [
        Column(
          children: [
            Kopfleiste(
              sterne: state.xp,
              muenzen: state.muenzen,
              onTon: widget.onTon,
              onTonLang: widget.onTonLang,
              tonAn: widget.tonAn,
            ),
            SizedBox(height: BilderbuchMasse.fortschrittOben * skala),
            PuzzleFortschrittsKarte(
              stickerId: stickerId,
              teile: teile,
              von: ProgressState.partsPerSticker,
              buchVoll: buchVoll,
              // AP2: Während des Erfolgsmoments und der Belohnung schweigt
              // die Karte – das Lob der Belohnung sagt den Fortschritt.
              vorlesen:
                  !_showSuccess && _game.phase.value != RoundPhase.celebrating,
            ),
            // Während der Belohnung (Entwurf 03_puzzle_geschafft) steht die
            // Karte frei auf Wiese und Himmel: Brett, Teile und Konfetti der
            // Spielfläche werden unsichtbar. Zustand, Game-Loop und Größe
            // bleiben erhalten (das GameWidget bleibt im Baum, nur sein Bild
            // wird nicht mehr gemalt) – „Weiter“ lädt das nächste Motiv in
            // dieselbe Instanz, die pausierbare Kette (N1) bleibt unberührt.
            // Der Wechsel ist absichtlich sofort statt eines Blendens: Bilder
            // der Belohnung zeigen so nie Brett-Teile im Spalt zur
            // Fortschritts-Karte. Eingabe und Semantik sind über die
            // Belohnung hinaus hier gesperrt.
            Expanded(
              child: IgnorePointer(
                ignoring: _showSuccess,
                child: ExcludeSemantics(
                  excluding: _showSuccess,
                  child: Opacity(
                    opacity: _showSuccess ? 0 : 1,
                    child: GameWidget(game: _game),
                  ),
                ),
              ),
            ),
            UntereNavigation(
              aktiv: BilderbuchReiter.spielen,
              onSelect: widget.onReiter ?? (_) {},
            ),
          ],
        ),
        // Belohnung über Kopfleiste, Fortschritts-Karte und (unsichtbarer)
        // Spielfläche; die untere Navigation bleibt bedienbar (Reiter
        // „Spielen“ führt zurück zum Home, die Kette pausiert dann bis zur
        // Rückkehr, N1).
        if (_showSuccess)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: navHoehe,
            child: PuzzleBelohnung(
              stickerId: rewardedIndex + 1,
              teile: rewardedPart.clamp(1, ProgressState.partsPerSticker),
              von: ProgressState.partsPerSticker,
              buchVoll: _hatStickerWelt ? state.weltBuchVoll : state.bookComplete,
              onWeiter: _onNextPressed,
            ),
          ),
      ],
    );
  }
}
