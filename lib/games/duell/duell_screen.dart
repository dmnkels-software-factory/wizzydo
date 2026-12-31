import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/audio_service.dart';
import '../../core/pause/app_lifecycle_beobachter.dart';
import '../../core/pause/pausen_scope.dart';
import '../../core/pause/pausen_steuerung.dart';
import '../../core/pause/pausierbar.dart';
import '../../core/pause/tick_zaehler.dart';
import '../../mathe/lernstand.dart';
import '../../fehlerberichte/sentry_optionen.dart' show WeltNeutraleRouten;
import '../../progress/progress_controller.dart';
import '../../progress/progress_scope.dart';
import '../../vorlesen/vorlese_scope.dart';
import '../../vorlesen/vorlese_steuerung.dart';
import '../../ui/screens/duel/drache_arena.dart';
import '../../ui/screens/duel/duell_frage_block.dart';
import '../../ui/screens/duel/duell_keys.dart';
import '../../ui/screens/duel/liga_badge.dart';
import '../../ui/screens/duel/serie_badge.dart';
import '../../ui/round_end/round_end_view_data.dart';
import '../../ui/round_end/runden_ende_screen.dart';
import '../../ui/screens/duel/spieler_karte.dart';
import '../../ui/widgets/badge.dart';
import '../../ui/widgets/hintergrund.dart';
import '../../ui/widgets/kopfleiste.dart';
import '../../ui/widgets/skala.dart';
import '../../widgets/sound_settings.dart';
import 'liga_screen.dart';
import 'runde.dart';

/// Spielbildschirm „Blitz-Rechen-Duell“ (N12) im Bilderbuch-Stil (AP7,
/// Entwurf 07_rechen_duell).
///
/// Aufbau: Hintergrund `bg_arena` (Arena mit Sand-Platz), Kopfleiste mit dem
/// runden Zurück-Knopf, dem Liga-Badge (Medaille + „Holz-Liga“, Tippen öffnet
/// die Liga-Übersicht) und dem Lautsprecher; darunter die beiden
/// Spielerkarten „Du“ (Wizzy) und „Funki“ (Drache) mit je fünf Sternen und
/// „VS“ dazwischen, die Badges „N richtig · ×M“ (Flamme) und „N Punkte“;
/// in der Arena rechnet Funki (Grafik `drache_denkt`/`drache`/`drache_freut`)
/// mit seiner Sprechblase („Hmm … 6 mal 4 …“); unten der Zauberspruch des
/// gemeinsamen Generators auf dem Spruch-Band („6 × 4 = ⍰“) und die 3–4
/// Antwort-Blasen (≥ 72 dp, Antippen statt Tastatur).
///
/// Der Punktestand läuft als Sterne (wer zuerst 5 Sterne hat, gewinnt), die
/// Serie als Flammen-Badge (×2 ab 3, ×3 ab 5 richtigen in Folge) und die
/// Punkte als 10 Basis × Multiplikator.
///
/// Funki tippt nach `max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)` (Issue 9
/// AP1: nie unter 8 Sekunden, je Stufe 1–4 der Grundwert 12/12/14/18 s minus
/// Liga-Index) eine mit der Liga oft richtige Antwort an – liegt er daneben,
/// murmelt er freundlich
/// („Hmm … vielleicht 28?“) und das Kind rechnet in Ruhe weiter. Eine falsche
/// Antwort des Kindes kostet die laufende Aufgabe (AP3, Issue 37): Funki holt
/// den Stern, dargestellt genau wie sein Treffer nach Time-out (`drache_freut`,
/// Blase „Ich hab’s! N“, Band an Stelle des Spruch-Bands, Antwort-Blasen
/// gesperrt) – ohne eigenen Hinweis, Wobble oder Ton. Kein Punktabzug, die
/// Serie beginnt von vorn. Steht das Band, weil Funki den Punkt geholt hat,
/// liest das Kind dort den Trost „Funki war schneller! Gleich klappt’s.“
/// statt des Lobs (`DuellFrageBlock.drachePunkt`); nach einer richtigen
/// Antwort bleibt „Super! Weiter geht’s!“.
///
/// Am Rundenende schreibt der Screen Sieg/Niederlage in den
/// [ProgressController] (lib/progress, N12-3): 3 XP je Sieg, Siege für die
/// Liga-Progression; nach 3 Siegen steigt die Liga und die Urkunde der
/// geschafften Liga wird auf dem Rundenende mit Konfetti gefeiert. Das
/// Rundenende selbst ist seit AP9 das gemeinsame [RundenEndeScreen] im
/// Bilderbuch-Stil (Entwurf 09_rundenende): Titel „Duell gewonnen!“ bzw.
/// „Knapp!“, die Zeile mit dem Spielstand, XP nur bei Sieg, die Detail-Zeile
/// (Punkte, beste Serie, Level) und beim Aufstieg die Urkunde-Karte.
///
/// Issue #88 AP1: Das Duell hängt an der zentralen [PausenSteuerung] der App
/// ([PausenKoppelung]): Solange der Eltern-Bereich geöffnet, ein Bottom-Sheet
/// offen oder die App im Hintergrund ist, steht die Duell-Uhr still – Funki
/// kann in der Zeit nicht gewinnen –, und nach dem Schließen bzw. der Rückkehr
/// läuft es an gleicher Stelle weiter (Restdauer unverändert, mindestens
/// [mindestWartezeitNachRueckkehr] Bedenkzeit fürs Kind).
///
/// Issue #88 AP5: Der Ticker endet mit dem Rundenende – nach „Duell
/// gewonnen!“/„Knapp!“ wird kein Tick-Callback mehr ausgeführt (Akku und
/// Wärme auf Fire HD 10 / M10), auch nicht, wenn nach dem Rundenende ein
/// Eltern-Bereich oder Bottom-Sheet geschlossen wird. Im Hintergrund steht er
/// seit AP1/AP7 still. Über [TickZaehler] zählt der Screen seine
/// Tick-Callbacks (Test-Seam).
class DuellScreen extends StatefulWidget {
  const DuellScreen({super.key, this.klasse, this.rng, this.runde});

  /// Mindestwartezeit des Drachen nach Rückkehr aus Hintergrund, Pause oder
  /// einem Zeitsprung im Ticker (AP7, Spezifikation Anforderung 6 /
  /// Akzeptanzkriterium 18): 2 Sekunden.
  static const double mindestWartezeitNachRueckkehr = 2.0;

  /// Höchste Zeitspanne eines einzelnen Ticker-Schritts (AP7): Größere
  /// Sprünge (z. B. nach System-Hänger oder ungemeldeter Pause) werden nicht
  /// vom Drachen-Timer abgezogen, sondern als Rückkehr nach Pause behandelt
  /// und sichern [mindestWartezeitNachRueckkehr].
  static const Duration zeitsprungSchwelle = Duration(seconds: 2);

  /// Klassenstufe des Duells; Standard: aus dem Lernstand in `lib/progress`
  /// (Entscheid A – automatisch gelernt, kein Eltern-Setup).
  final int? klasse;

  /// Injizierbarer Zufallsgenerator (Test-Seam, deterministische Aufgaben
  /// und Drachen-Tipper).
  final math.Random? rng;

  /// Vorgefertigtes Duell (Test-Seam): Das Duell gehört dann dem Aufrufer –
  /// Tests treiben es über `tick`/`debugAntworteRichtig`, ohne Echtzeit.
  final DuellRunde? runde;

  @override
  State<DuellScreen> createState() => _DuellScreenState();
}

class _DuellScreenState extends State<DuellScreen>
    with SingleTickerProviderStateMixin
    implements Pausierbar, TickZaehler {
  DuellRunde? _duell;
  ProgressController? _scopedController;
  ProgressController? _ownController;
  AudioService? _audio;

  /// Rundenbelohnung wurde schon geschrieben (genau einmal pro Duell).
  bool _belohnt = false;

  /// Ob die Runde diesem Screen gehört (disposen) oder injiziert ist.
  bool _eigenesDuell = true;

  /// Urkunden-Stand vor dem Schreiben der Rundenbelohnung – zum Erkennen
  /// des Aufstiegs (N12-3: Urkunden-Vollbild mit Konfetti).
  int _urkundenVor = 0;

  /// Welt-Slots, die vor dem Schreiben der Rundenbelohnung frei waren – mit
  /// dem Urkunden-Index ergibt daraus die Katalogregel den Slot, den die
  /// Urkunde wirklich freischaltet; das Rundenende zeigt genau diesen Sticker
  /// (Issue #89 AP1).
  Set<int> _slotsVor = const <int>{};

  Ticker? _ticker;
  Duration _letzterTick = Duration.zero;

  /// Zentrale Pausenquelle der App (Issue #88 AP1) – aus dem [PausenScope]
  /// über dem Navigator; `null`, wenn der Screen allein gepumpt wird.
  PausenSteuerung? _scopedPausen;

  /// Ersatzsteuerung ohne [PausenScope] (isolierte Tests): gehört dem Screen,
  /// bekommt einen eigenen [AppLifecycleBeobachter] und wird per [PausenScope]
  /// unter dem Screen bereitgestellt, damit der Eltern-Bereich des Screens sie
  /// findet.
  PausenSteuerung? _eigenePausen;
  AppLifecycleBeobachter? _eigenerLifecycle;

  /// Kopplung des Duells an die Steuerung: ruft [pausieren]/[fortsetzen] bei
  /// jedem Wechsel von `pausiert` genau einmal.
  PausenKoppelung? _koppelung;

  /// Ob das Duell gerade pausiert (AP7 + Issue #88 AP1): Im Hintergrund, bei
  /// offenem Eltern-Bereich oder offenem Sheet steht die Duell-Uhr still.
  bool _pausiert = false;

  /// Merkt, dass das Duell tatsächlich pausiert war – erst das Fortsetzen aus
  /// diesem Zustand löst [DuellRunde.sichereMindestWartezeit] aus (ein
  /// doppeltes `resumed` oder ein Ton-Wechsel verlängert nichts).
  bool _warPausiert = false;

  /// Issue #88 AP5 (Test-Seam [TickZaehler]): zählt jeden Aufruf von
  /// [_onTick] – auch einen, der das Duell nicht weiter treibt.
  int _tickAufrufe = 0;

  @override
  int get tickAufrufe => _tickAufrufe;

  @override
  bool get tickerAktiv => _ticker?.isActive ?? false;

  /// Ob die Duellrunde beendet ist (Issue #88 AP5): Danach braucht das Duell
  /// keinen Ticker mehr – `abgeschlossen` ändert sich nicht mehr, und das
  /// Rundenende bringt seine eigene Animation mit.
  bool get _rundeBeendet => _duell?.phase == DuellPhase.abgeschlossen;

  PausenSteuerung get _pausenSteuerung =>
      _scopedPausen ?? (_eigenePausen ??= PausenSteuerung());

  ProgressController get _controller =>
      _scopedController ?? (_ownController ??= ProgressController());

  /// Meldet die Antworten dieses Duells mit Spiel-Kennung an den gemeinsamen
  /// Lernstand (AP5: Der Fehlerzähler gilt je Spiel).
  void _meldeAntwort(bool richtig) => _controller.erfasseMatheAntwort(
    richtig,
    spiel: MatheSpiel.duell,
  );

  /// Vorlese-Steuerung der App (AP2): Solange vorgelesen wird, steht die Uhr
  /// des Duells still (siehe [_onTick]); `null` ohne Scope (isolierte Tests) –
  /// dann läuft die Zeit wie bisher.
  VorleseSteuerung? _vorlesen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopedController = ProgressScope.maybeOf(context);
    _vorlesen = VorleseScope.maybeOf(context);
    // Mit Abhängigkeit: Der Lautsprecher-Knopf folgt dem Schalterzustand.
    _audio = context.dependOnInheritedWidgetOfExactType<AudioScope>()?.notifier;
    if (_duell == null) {
      final injiziert = widget.runde;
      final duell =
          injiziert ??
          DuellRunde(
            klasse: widget.klasse ?? _controller.klasse,
            ligaIndex: _controller.duellLiga,
            rng: widget.rng,
            antwortMelder: _meldeAntwort,
          );
      _eigenesDuell = injiziert == null;
      duell.addListener(_onDuellGeaendert);
      _duell = duell;
      // Issue #88 AP4: Spielstart – das Einrichten der Sprachausgabe läuft
      // entkoppelt (höchstens seine Zeitgrenze), die Antwort-Timer hängen
      // nicht daran; nach einem Fehlschlag ist dies der nächste Versuch.
      _vorlesen?.spielStart();
    }
    _ticker ??= createTicker(_onTick);
    if (_koppelung == null) {
      _scopedPausen = PausenScope.maybeOf(context);
      if (_scopedPausen == null) {
        // Ohne App-Wurzel (isolierte Tests) beobachtet der Screen den
        // Lifecycle selbst – AP7 verhält sich dann wie in der App.
        _eigenerLifecycle = AppLifecycleBeobachter(_pausenSteuerung)
          ..anmelden();
      }
      _koppelung = PausenKoppelung(steuerung: _pausenSteuerung, ziel: this)
        ..koppeln();
    }
  }

  /// Issue #88 AP1 (Pause): Der Ticker stoppt, damit weder Zeit abgezogen
  /// noch Frames angefordert werden – im Hintergrund (AP7), bei offenem
  /// Eltern-Bereich und bei offenem Bottom-Sheet. Die Restdauern bleiben
  /// unverändert; die Pause wird nicht nachgeholt.
  @override
  void pausieren() {
    if (_pausiert) return;
    _pausiert = true;
    _warPausiert = true;
    _tickerStoppen();
  }

  /// Fortsetzen nach der Pause (AP7 + Issue #88 AP1): Der Ticker startet frisch
  /// bei `Duration.zero` und dem Kind ist mindestens
  /// [DuellScreen.mindestWartezeitNachRueckkehr] sicher, bevor Funki tippt.
  ///
  /// Issue #88 AP5: Ist die Runde inzwischen beendet, bleibt der Ticker aus –
  /// er wird nur bei Bedarf neu gestartet.
  @override
  void fortsetzen() {
    if (!_pausiert && (_ticker?.isActive ?? false)) return;
    _pausiert = false;
    if (_warPausiert) {
      _warPausiert = false;
      _duell?.sichereMindestWartezeit(
        DuellScreen.mindestWartezeitNachRueckkehr,
      );
    }
    if (_rundeBeendet) return;
    final ticker = _ticker;
    if (ticker != null && !ticker.isActive) {
      _letzterTick = Duration.zero;
      ticker.start();
    }
  }

  /// Treibt Funkis Timer und das Feiern über die injizierbare Zeit an
  /// (Entwurf Abschnitt 1: keine echten Timer, fakeAsync-fähig).
  ///
  /// AP2: Die Antwortzeit ist fair – Funkis Timer und das kurze Feiern laufen
  /// erst, nachdem das Vorlesen (Aufgabe bzw. Lob) zu Ende ist; während die
  /// Sprachausgabe läuft, wird die verstrichene Zeit nicht gutgeschrieben.
  /// Ohne deutsche Stimme (oder ohne Scope) läuft die Uhr sofort wie bisher.
  ///
  /// AP7 / Issue #88 AP1: Nach Pause, Hintergrund oder einem Zeitsprung über
  /// [DuellScreen.zeitsprungSchwelle] wird die versäumte Zeit verworfen und
  /// dem Drachen mindestens [DuellScreen.mindestWartezeitNachRueckkehr]
  /// Wartezeit gesichert.
  ///
  /// Issue #88 AP5: Jeder Aufruf zählt ([tickAufrufe]); nach dem Rundenende
  /// wird der Ticker in [_onDuellGeaendert] gestoppt – ein verspäteter Aufruf
  /// (der Callback einer schon geplanten Frames) endet sofort.
  void _onTick(Duration elapsed) {
    _tickAufrufe++;
    final spanne = elapsed - _letzterTick;
    _letzterTick = elapsed;
    if (_rundeBeendet) {
      _tickerStoppen();
      return;
    }
    if (_pausiert ||
        (_vorlesen?.spricht ?? false) ||
        spanne <= Duration.zero) {
      return;
    }
    if (spanne > DuellScreen.zeitsprungSchwelle) {
      _duell?.sichereMindestWartezeit(
        DuellScreen.mindestWartezeitNachRueckkehr,
      );
      return;
    }
    _duell?.tick(spanne.inMicroseconds / 1e6);
  }

  /// Stoppt den Ticker (Issue #88 AP5), falls er noch läuft.
  void _tickerStoppen() {
    final ticker = _ticker;
    if (ticker != null && ticker.isActive) {
      ticker.stop();
    }
  }

  @override
  void dispose() {
    _koppelung?.trennen();
    _eigenerLifecycle?.abmelden();
    _ticker?.dispose();
    _duell?.removeListener(_onDuellGeaendert);
    if (_eigenesDuell) {
      _duell?.dispose();
    }
    _ownController?.dispose();
    _eigenePausen?.dispose();
    super.dispose();
  }

  /// Reagiert auf Duell-Ereignisse: Der Screen baut den Zustand der Runde
  /// nach (Aufgabe, Phase, Sterne, Funkis Blase). Das Duell-Ende wird genau
  /// einmal belohnt (XP + Liga-Progression via lib/progress) und mit einem
  /// Erfolgsklang gefeiert.
  ///
  /// Issue #88 AP5: Mit dem Rundenende endet der Ticker – er wird innerhalb
  /// seines eigenen Callbacks gestoppt (das Duell schließt nur über `tick`
  /// ab), was der Ticker erlaubt; er plant dann keinen weiteren Frame.
  void _onDuellGeaendert() {
    if (!mounted) return;
    final duell = _duell;
    if (duell == null) return;
    if (duell.phase == DuellPhase.abgeschlossen) {
      _tickerStoppen();
      if (!_belohnt) {
        _belohnt = true;
        _urkundenVor = _controller.duellUrkunden;
        _slotsVor = _controller.freigeschalteteSlots;
        _controller.onDuellRundeAbgeschlossen(
          sieg: duell.ergebnis?.sieg ?? false,
        );
        _audio?.solved();
      }
    }
    setState(() {});
  }

  void _antworten(int wahl) {
    final duell = _duell;
    if (duell == null || duell.phase != DuellPhase.frage) return;
    final ergebnis = duell.antworten(wahl);
    if (ergebnis == DuellAntwortErgebnis.richtig) {
      _audio?.solved();
    }
    // Falsch (AP3): Die Runde geht an Funki und wird über den Zustands-
    // Listener exakt wie sein Treffer nach Time-out dargestellt – ohne
    // eigenen Ton, Hinweis oder Wobble. Der State-Listener baut neu auf.
  }

  void _zurueck() => Navigator.of(context).maybePop();

  void _ligaAnzeigen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: WeltNeutraleRouten.ligen),
        // „Spielen“ in der Liga-Übersicht (Entwurf 08_ligen) führt zurück
        // ins Duell, aus dem die Übersicht über das Liga-Badge geöffnet wurde.
        builder: (_) => LigaScreen(onSpielen: _zurueck),
      ),
    );
  }

  /// „Nochmal spielen“: frischer Screen (sauberes Duell, frischer Lernstand).
  void _nochmal() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: WeltNeutraleRouten.duell),
        builder: (_) => DuellScreen(rng: widget.rng),
      ),
    );
  }

  /// Funkis Grafik je Phase: überlegt (`drache_denkt`), murmelt daneben
  /// (`drache`), freut sich über einen Treffer (`drache_freut`), wartet
  /// (`drache`).
  static String _dracheBild(DuellRunde duell) => switch (duell.phase) {
    DuellPhase.frage =>
      duell.dracheWahl == null
          ? BilderbuchAssets.dracheDenkt
          : BilderbuchAssets.drache,
    DuellPhase.erfolg || DuellPhase.drache => BilderbuchAssets.dracheFreut,
    DuellPhase.abgeschlossen => BilderbuchAssets.drache,
  };

  /// Funkis Sprechblase je Phase: überlegt laut, murmelt seine (falsche)
  /// Wahl, jubelt über seine richtige – oder schweigt zum Lob-Band.
  static String? _dracheText(DuellRunde duell) {
    final frage = duell.aufgabe;
    final wahl = duell.dracheWahl;
    return switch (duell.phase) {
      DuellPhase.frage when wahl == null =>
        frage == null ? null : DuellTexte.dracheDenkt(frage.zauberspruch),
      DuellPhase.frage =>
        wahl == frage?.antwort
            ? DuellTexte.dracheRichtig(wahl!)
            : DuellTexte.dracheMurmelt(wahl!),
      DuellPhase.drache => DuellTexte.dracheRichtig(wahl!),
      DuellPhase.erfolg || DuellPhase.abgeschlossen => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final duell = _duell;
    if (duell == null) return const SizedBox.expand();
    Widget baum = LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        return BilderbuchSkala(
          faktor: skala,
          child: BilderbuchHintergrund(
            bild: BilderbuchAssets.bgArena,
            child: Scaffold(
              backgroundColor: BilderbuchFarben.durchsichtig,
              // Der Builder liegt unter der BilderbuchSkala: Der Inhalt liest
              // den Maßstab über seinen Kontext (nicht den der LayoutBuilder-
              // Ebene, dort gilt 1,0).
              body: SafeArea(
                child: Builder(builder: (context) => _inhalt(context, duell)),
              ),
            ),
          ),
        );
      },
    );
    // Ohne App-Wurzel stellt der Screen seine Ersatzsteuerung selbst bereit,
    // damit der Eltern-Bereich (Langer Druck auf den Lautsprecher) sie findet.
    final eigene = _eigenePausen;
    if (eigene != null && _scopedPausen == null) {
      baum = PausenScope(steuerung: eigene, child: baum);
    }
    return baum;
  }

  Widget _inhalt(BuildContext context, DuellRunde duell) {
    final skala = BilderbuchSkala.of(context);
    final audio = _audio;
    final aussen = BilderbuchMasse.duellKartenAussen * skala;
    return Stack(
      children: [
        Column(
          children: [
            Kopfleiste(
              zurueckKey: DuellKeys.zurueck,
              onZurueck: _zurueck,
              mitte: LigaBadge(
                key: DuellKeys.ligaInfo,
                liga: duell.liga,
                onTap: _ligaAnzeigen,
              ),
              onTon: audio?.toggle,
              onTonLang: audio == null
                  ? null
                  : () => showSoundSettings(context),
              tonAn: audio?.isOn ?? true,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                aussen,
                BilderbuchMasse.duellKartenOben * skala,
                aussen,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SpielerKarte(
                      key: DuellKeys.kindSterne,
                      name: DuellTexte.du,
                      bild: BilderbuchAssets.wizzy,
                      sterne: duell.kindSterne,
                      bildBreite: BilderbuchMasse.duellAvatarWizzy,
                      bildOben: BilderbuchMasse.duellAvatarWizzyOben,
                    ),
                  ),
                  SizedBox(width: BilderbuchMasse.duellKartenGap * skala),
                  Text(
                    DuellTexte.vs,
                    style: skaliertext(context, BilderbuchSchrift.duellVs),
                  ),
                  SizedBox(width: BilderbuchMasse.duellKartenGap * skala),
                  Expanded(
                    child: SpielerKarte(
                      key: DuellKeys.dracheSterne,
                      name: DuellTexte.funki,
                      bild: BilderbuchAssets.drache,
                      sterne: duell.dracheSterne,
                      rechts: true,
                      avatarFarbe: BilderbuchFarben.duellFunkiAvatar,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                top: BilderbuchMasse.duellBadgesOben * skala,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SerieBadge(
                    key: DuellKeys.streak,
                    richtige: duell.serie,
                    multiplikator: DuellRunde.streakMultiplikator(duell.serie),
                  ),
                  SizedBox(width: BilderbuchMasse.duellBadgesGap * skala),
                  BilderbuchBadge(
                    key: DuellKeys.punkte,
                    text: DuellTexte.punkte(duell.punkte),
                    farbe: BadgeFarbe.weiss,
                    hintergrund: BilderbuchFarben.punkteBadge,
                    stil: BilderbuchSchrift.badge.copyWith(
                      color: BilderbuchFarben.lilaDunkel,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DracheArena(
                      bild: _dracheBild(duell),
                      dracheKey: DuellKeys.drache,
                      blase: _dracheText(duell),
                      blaseKey: duell.dracheWahl == null
                          ? DuellKeys.dracheDenkt
                          : DuellKeys.dracheWahl,
                    ),
                  ),
                ],
              ),
            ),
            DuellFrageBlock(
              duell: duell,
              onAntwort: _antworten,
              drachePunkt: duell.phase == DuellPhase.drache,
            ),
          ],
        ),
        if (duell.phase == DuellPhase.abgeschlossen)
          // Gemeinsames Rundenende (AP9, Entwurf 09_rundenende): füllt den
          // ganzen Screen – auch über der Kopfleiste, die es mit eigener
          // Kopfleiste (Zurück, Lautsprecher) ersetzt.
          Positioned.fill(
            child: RundenEndeScreen(
              daten: RundenEndeViewData.duell(
                ergebnis: duell.ergebnis!,
                aufstieg: _controller.duellUrkunden > _urkundenVor,
                neueLiga: _controller.duellLigaWert,
                urkundenIndex: _controller.duellUrkunden - 1,
                freigeschaltetVor: _slotsVor,
              ),
              onNochmal: _nochmal,
              onFertig: _zurueck,
              zurueckKey: DuellKeys.zurueck,
              onTon: audio?.toggle,
              onTonLang: audio == null
                  ? null
                  : () => showSoundSettings(context),
              tonAn: audio?.isOn ?? true,
            ),
          ),
      ],
    );
  }
}
