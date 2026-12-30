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
import '../../progress/progress_controller.dart';
import '../../progress/progress_scope.dart';
import '../../vorlesen/vorlese_scope.dart';
import '../../vorlesen/vorlese_steuerung.dart';
import '../../ui/round_end/round_end_view_data.dart';
import '../../ui/round_end/runden_ende_screen.dart';
import '../../ui/screens/market/antwort_blase.dart';
import '../../ui/screens/market/geld_schlitten.dart';
import '../../ui/screens/market/markt_keys.dart';
import '../../ui/screens/market/markt_layout.dart';
import '../../ui/screens/market/tisch_karte.dart';
import '../../ui/screens/market/waren_regal.dart';
import '../../ui/widgets/bonbon_knopf.dart';
import '../../ui/widgets/hintergrund.dart';
import '../../ui/widgets/kopfleiste.dart';
import '../../ui/widgets/skala.dart';
import '../../ui/widgets/wizzy_sprechblase.dart';
import '../../widgets/hinweis_banner.dart';
import '../../widgets/sound_settings.dart';
import 'kasse.dart';
import 'runde.dart';
import 'szenarien.dart';

/// Spielbildschirm „Mathe-Markt“ im Bilderbuch-Stil (AP6, Entwurf
/// 06_mathe_markt).
///
/// Aufbau von oben nach unten: Kopfleiste mit dem runden Zurück-Knopf und dem
/// Lautsprecher (kein Titel, keine Zähler), die Markise (`markise.png`, volle
/// Breite), die Waren-Reihe mit Grafiken aus `assets/ui/` und Preisschildern
/// (Apfel, Ball, Buch), der Holzbalken, Wizzy mit dem Auftrag in der
/// Sprechblase (Waren und Geldbeträge in Lila-Dunkel hervorgehoben), die
/// Tisch-Karte „Auf dem Tisch“ mit dem gelegten Spielgeld (Münzen und
/// Scheine) und der Summe, der Geld-Schlitten mit den Scheinen und
/// Münzen der Kasse und unten die Knöpfe „Zurück“ und „Bezahlen“. Beim
/// Stapel-Vergleich und beim Teilen stehen statt Tisch, Schlitten und Knöpfen
/// Antwort-Blasen unter der Sprechblase.
///
/// Jeder Tipp auf ein Geldstück legt es auf den Tisch (die Summe wächst
/// sichtbar), „Zurück“ räumt ab, die Kasse prüft den Betrag erst auf Druck.
/// **Kein Zeitdruck** (Kriterium N11-3): [MarktRunde.tick] treibt
/// ausschließlich das kurze Lob nach einem gelösten Auftrag an – Wizzy
/// jubelt, „Super! Die Kasse klingelt!“ steht in der Blase, der Tisch glüht
/// mint. Ein **neuer** falscher Betrag lässt die Tisch-Karte freundlich
/// orange wackeln (Hinweis statt „Auf dem Tisch“, Summe in Orange), derselbe
/// Auftrag bleibt gestellt – kein Punktabzug, kein Rot, kein X.
///
/// Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP1): Jede falsche
/// Summe wird pro Auftrag höchstens einmal an den Lernstand gemeldet
/// (`RundenFehlerzaehler` in `lib/mathe/`), „Bezahlen“ bei leerem Tisch gar
/// nicht. Beides zeigt statt der Fehlerreaktion das gemeinsame
/// [HinweisBanner] über dem Knopf („Leg erst Geld auf den Tisch!“ bzw.
/// „Schon probiert! Rechne noch mal.“), bei leerem Tisch wackelt der Knopf
/// kurz – kein Ton, keine orange Tisch-Karte. Das Feedback beim ersten Tipp
/// auf eine falsche Summe bleibt wie bisher.
///
/// Issue #7: Der Stapel-Vergleich ist zweistufig (`MarktRunde.stapelWaehlen`).
/// Schritt 1 zeigt „Welcher Stapel hat mehr Äpfel?“ und nur die beiden
/// Stapel – jede Stapel-Karte sitzt in einer Tap-Fläche von mindestens
/// 72 × 72 dp ([BilderbuchMasse.marktStapelTrefferflaecheMin], Key
/// `touch-stapel-markt-a`/`-b`). Ein falscher Stapel spielt nur den
/// bestehenden Fehlerklang (kein Versuch, keine Meldung, der Schritt bleibt,
/// beliebig oft); der größere Stapel wechselt zu Schritt 2: „Wie viele
/// mehr?“ und die Antwort-Blasen erscheinen – ab hier wie bisher. Der
/// Auftrag zählt genau einmal, mit der richtigen Zahl.
///
/// Die Runde endet nach fünf Kundenaufträgen mit der Belohnung: Sterne
/// (1–3 nach Erfolgsquote), XP (1 je Auftrag), Münz-Bonus und das nächste
/// Markt-Sticker-Motiv – geschrieben in den [ProgressController]
/// (lib/progress, N11-4). Das Rundenende ist seit AP9 das gemeinsame
/// [RundenEndeScreen] im Bilderbuch-Stil (Entwurf 09_rundenende).
///
/// Issue #89 AP2: Die Karte „Neuer Sticker“ erscheint im Rundenende nur,
/// wenn die Runde wirklich ein neues Motiv freigeschaltet hat (Runden 1–4);
/// ab der 5. Runde sind alle vier Motive im Album, der Zähler wächst nicht
/// mehr – dann zeigt das Rundenende Sterne, XP und Münzen ohne Sticker-Karte
/// (kein Platzhalter, kein Layout-Sprung).
///
/// Issue #88 AP5: Der Ticker des Markts startet mit der Runde, endet mit dem
/// Rundenende und steht bei Pause still (Entwurf: „Ticker-Start bei
/// Rundenbeginn, Stopp bei Rundenende und bei Pause; Neustart nur bei
/// Bedarf“) – nach „Runde geschafft!“ und im Hintergrund wird kein
/// Tick-Callback mehr ausgeführt (Akku und Wärme auf Fire HD 10 / M10). Dazu
/// hängt der Markt seit AP5 an der zentralen [PausenSteuerung] der App
/// ([PausenKoppelung], wie Duell und Schatzsuche): Bei offenem Eltern-Bereich,
/// offenem Bottom-Sheet und im Hintergrund steht das Lob still und läuft nach
/// dem Schließen an gleicher Stelle weiter. Über [TickZaehler] zählt der
/// Screen seine Tick-Callbacks (Test-Seam).
class MarktScreen extends StatefulWidget {
  const MarktScreen({super.key, this.klasse, this.rng, this.runde});

  /// Klassenstufe der Runde; Standard: aus dem Lernstand in `lib/progress`
  /// (Entscheid A – automatisch gelernt, kein Eltern-Setup).
  final int? klasse;

  /// Injizierbarer Zufallsgenerator (Test-Seam, deterministische Aufgaben).
  final math.Random? rng;

  /// Vorgefertigte Runde (Test-Seam): Die Runde gehört dann dem Aufrufer –
  /// Tests treiben sie über `tick`/`debugLoeseAuftrag`, ohne Echtzeit.
  final MarktRunde? runde;

  @override
  State<MarktScreen> createState() => _MarktScreenState();
}

class _MarktScreenState extends State<MarktScreen>
    with TickerProviderStateMixin
    implements Pausierbar, TickZaehler {
  MarktRunde? _runde;
  ProgressController? _scopedController;
  ProgressController? _ownController;
  AudioService? _audio;

  /// Rundenbelohnung wurde schon geschrieben (genau einmal pro Runde).
  bool _belohnt = false;

  /// Markt-Sticker-Zähler, bevor dieser Screen die Rundenbelohnung schreibt
  /// (Issue #89 AP2): Ist er nach der Belohnung gewachsen, hat die Runde
  /// wirklich ein neues Motiv freigeschaltet und das Rundenende zeigt die
  /// Karte „Neuer Sticker“ – ab der 5. Runde (alle vier Motive frei) wächst
  /// er nicht mehr, dann bleibt die Karte weg. Beim Annehmen einer Runde
  /// steht er auf dem aktuellen Zähler (eine schon fertige Runde schreibt
  /// keine Belohnung mehr und zeigt deshalb keinen Sticker).
  int _marktStickerVor = 0;

  /// Ob die Runde diesem Screen gehört (disposen) oder injiziert ist.
  bool _eigeneRunde = true;

  /// Zähler der Runden dieses Screens: „Nochmal“ hebt ihn an, der Spielbereich
  /// entsteht darunter mit neuem Schlüssel.
  int _durchlauf = 0;

  /// Anzahl falscher Versuche des aktuellen Auftrags (startet das Wobble
  /// der Tisch-Karte bzw. der getippten Antwort-Blase und zeigt den Hinweis;
  /// wird je Auftrag neu gestellt).
  int _fehlZaehler = 0;

  /// Zuletzt falsch getippte Antwort – diese Blase wackelt.
  int? _letzteFalsche;

  Ticker? _ticker;
  Duration _letzterTick = Duration.zero;

  /// Zentrale Pausenquelle der App (Issue #88 AP5) – aus dem [PausenScope]
  /// über dem Navigator; `null`, wenn der Screen allein gepumpt wird.
  PausenSteuerung? _scopedPausen;

  /// Ersatzsteuerung ohne [PausenScope] (isolierte Tests): gehört dem Screen,
  /// bekommt einen eigenen [AppLifecycleBeobachter] und wird per [PausenScope]
  /// unter dem Screen bereitgestellt, damit der Eltern-Bereich des Screens sie
  /// findet (gleiches Muster wie Duell und Schatzsuche).
  PausenSteuerung? _eigenePausen;
  AppLifecycleBeobachter? _eigenerLifecycle;

  /// Kopplung des Markts an die Steuerung: ruft [pausieren]/[fortsetzen] bei
  /// jedem Wechsel von `pausiert` genau einmal.
  PausenKoppelung? _koppelung;

  /// Ob der Markt gerade pausiert (Issue #88 AP5): Im Hintergrund, bei offenem
  /// Eltern-Bereich oder offenem Sheet steht das Lob still.
  bool _pausiert = false;

  /// Issue #88 AP5 (Test-Seam [TickZaehler]): zählt jeden Aufruf von
  /// [_onTick] – auch einen, der die Runde nicht weiter treibt.
  int _tickAufrufe = 0;

  @override
  int get tickAufrufe => _tickAufrufe;

  @override
  bool get tickerAktiv => _ticker?.isActive ?? false;

  PausenSteuerung get _pausenSteuerung =>
      _scopedPausen ?? (_eigenePausen ??= PausenSteuerung());

  /// Vorlese-Steuerung der App (AP2): Der Spielstart des Markts stößt darüber
  /// das Einrichten der Sprachausgabe entkoppelt an (Issue #88 AP4); `null`
  /// ohne Scope (isolierte Tests).
  VorleseSteuerung? _vorlesen;

  /// Freundliches Wackeln der Tisch-Karte nach einem falschen Betrag.
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.marktWobbleDauer,
  );

  /// Hinweis-Banner bei leerem Tisch und wiederholtem Tipp (Issue 86): ein
  /// Hinweis statt der Fehlerreaktion; transienter Zustand dieses Screens,
  /// mit ihm entsorgt.
  late final HinweisBannerSteuerung _banner = HinweisBannerSteuerung(
    vsync: this,
  )..addListener(_onBannerGeaendert);

  /// Kurzes Wackeln des „Bezahlen“-Knopfs beim Hinweis bei leerem Tisch
  /// (Issue 86): zwei Ausschläge, 350 ms, dann von selbst still.
  late final AnimationController _knopfWobble = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.hinweisWobbleDauer,
  );

  void _onBannerGeaendert() {
    if (mounted) setState(() {});
  }

  ProgressController get _controller =>
      _scopedController ?? (_ownController ??= ProgressController());

  /// Meldet die Antworten dieses Mathe-Markts mit Spiel-Kennung an den
  /// gemeinsamen Lernstand (AP5: Der Fehlerzähler gilt je Spiel).
  void _meldeAntwort(bool richtig) =>
      _controller.erfasseMatheAntwort(richtig, spiel: MatheSpiel.markt);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopedController = ProgressScope.maybeOf(context);
    _vorlesen = VorleseScope.maybeOf(context);
    // Mit Abhängigkeit: Der Lautsprecher-Knopf folgt dem Schalterzustand.
    _audio = context.dependOnInheritedWidgetOfExactType<AudioScope>()?.notifier;
    if (_runde == null) {
      final injizierte = widget.runde;
      final runde =
          injizierte ??
          MarktRunde(
            klasse: widget.klasse ?? _controller.klasse,
            rng: widget.rng,
            antwortMelder: _meldeAntwort,
          );
      _eigeneRunde = injizierte == null;
      _marktStickerVor = _controller.marktSticker;
      runde.addListener(_onRundeGeaendert);
      _runde = runde;
      // Issue #88 AP4: Spielstart – das Einrichten der Sprachausgabe läuft
      // entkoppelt (höchstens seine Zeitgrenze); nach einem Fehlschlag ist
      // dies der nächste Versuch.
      _vorlesen?.spielStart();
    }
    _ticker ??= createTicker(_onTick);
    if (_koppelung == null) {
      _scopedPausen = PausenScope.maybeOf(context);
      if (_scopedPausen == null) {
        // Ohne App-Wurzel (isolierte Tests) beobachtet der Screen den
        // Lifecycle selbst – wie in der App.
        _eigenerLifecycle = AppLifecycleBeobachter(_pausenSteuerung)
          ..anmelden();
      }
      _koppelung = PausenKoppelung(steuerung: _pausenSteuerung, ziel: this)
        ..koppeln();
    }
    // Issue #88 AP5: Der Ticker läuft genau, solange die Runde läuft und
    // nicht pausiert ist (das Koppeln hat den Zustand schon abgeglichen).
    _tickBedarfAnpassen();
  }

  /// Treibt das Lob zwischen zwei Aufträgen über die injizierbare Zeit an
  /// (Entwurf Abschnitt 1: keine echten Timer, fakeAsync-fähig).
  ///
  /// Issue #88 AP5: Jeder Aufruf zählt ([tickAufrufe]); die Zeit spannt sich
  /// vom vorigen Aufruf, nach einem Neustart (Rundenbeginn, Fortsetzen) von
  /// null – pausierte Zeit wird nicht nachgeholt.
  void _onTick(Duration elapsed) {
    _tickAufrufe++;
    final dt = (elapsed - _letzterTick).inMicroseconds / 1e6;
    _letzterTick = elapsed;
    _runde?.tick(dt);
  }

  /// Issue #88 AP5 (Entwurf: „Ticker-Start bei Rundenbeginn, Stopp bei
  /// Rundenende und bei Pause; Neustart nur bei Bedarf“): Gleicht den Ticker
  /// mit dem Bedarf ab – er läuft genau, solange die Runde nicht beendet und
  /// nicht pausiert ist. Ein Neustart beginnt bei null (keine Nachholjagd).
  void _tickBedarfAnpassen() {
    final ticker = _ticker;
    if (ticker == null) return;
    final noetig =
        !_pausiert && _runde?.phase != MarktRundenPhase.abgeschlossen;
    if (noetig) {
      if (!ticker.isActive) {
        _letzterTick = Duration.zero;
        ticker.start();
      }
    } else if (ticker.isActive) {
      ticker.stop();
    }
  }

  /// Issue #88 AP5 (Pause): Der Ticker stoppt, damit weder das Lob weiter
  /// läuft noch Frames angefordert werden – im Hintergrund, bei offenem
  /// Eltern-Bereich und bei offenem Bottom-Sheet. Die Restdauer bleibt.
  @override
  void pausieren() {
    if (_pausiert) return;
    _pausiert = true;
    _tickBedarfAnpassen();
  }

  /// Fortsetzen nach der Pause: Das Lob läuft an gleicher Stelle weiter; nach
  /// Rundenende bleibt der Ticker aus (Neustart nur bei Bedarf).
  @override
  void fortsetzen() {
    if (!_pausiert) return;
    _pausiert = false;
    _tickBedarfAnpassen();
  }

  @override
  void dispose() {
    _koppelung?.trennen();
    _eigenerLifecycle?.abmelden();
    _ticker?.dispose();
    _wobble.dispose();
    _banner
      ..removeListener(_onBannerGeaendert)
      ..dispose();
    _knopfWobble.dispose();
    _runde?.removeListener(_onRundeGeaendert);
    if (_eigeneRunde) {
      _runde?.dispose();
    }
    _ownController?.dispose();
    _eigenePausen?.dispose();
    super.dispose();
  }

  /// Reagiert auf Runden-Ereignisse: Rundenende genau einmal belohnen
  /// (XP + Münzen + Markt-Sticker via lib/progress) und den Erfolgsklang
  /// spielen; bei einem neuen Auftrag Hinweis- und Wobble-Zähler zurücksetzen.
  ///
  /// Issue #88 AP5: Mit dem Rundenende endet der Ticker – er wird innerhalb
  /// seines eigenen Callbacks gestoppt (die Runde schließt nur über `tick`
  /// ab), was der Ticker erlaubt; er plant dann keinen weiteren Frame.
  void _onRundeGeaendert() {
    if (!mounted) return;
    final runde = _runde;
    if (runde == null) return;
    if (runde.phase == MarktRundenPhase.einkauf) {
      _fehlZaehler = 0;
      _letzteFalsche = null;
    } else {
      // Lob oder Rundenende: Ein laufender Hinweis hat nichts mehr zu sagen.
      _banner.beenden();
    }
    if (runde.phase == MarktRundenPhase.abgeschlossen) {
      _tickBedarfAnpassen();
    }
    if (runde.phase == MarktRundenPhase.abgeschlossen && !_belohnt) {
      _belohnt = true;
      // Issue #89 AP2: Der Zähler vor der Belohnung entscheidet, ob die
      // Runde wirklich einen neuen Sticker freigeschaltet hat.
      _marktStickerVor = _controller.marktSticker;
      _controller.onMarktRundeAbgeschlossen(
        xp: runde.ergebnis?.xp ?? 0,
        muenzen: runde.ergebnis?.muenzBonus ?? 0,
      );
      _audio?.solved();
    }
    setState(() {});
  }

  void _hinlegen(GeldStueck stueck) {
    // Jede neue Eingabe beendet den Hinweis sofort (Entwurf Abschnitt 4).
    _banner.beenden();
    _runde?.hinlegen(stueck);
    _audio?.snap();
  }

  void _zuruecklegen() {
    _banner.beenden();
    _runde?.zuruecklegen();
  }

  void _bezahlen() {
    final runde = _runde;
    if (runde == null || runde.phase != MarktRundenPhase.einkauf) return;
    switch (runde.bezahlen()) {
      case MarktAntwortErgebnis.richtig:
        _banner.beenden();
        _audio?.solved();
      case MarktAntwortErgebnis.falsch:
        _neuerFehler();
      case MarktAntwortErgebnis.wiederholt:
        _hinweis(MarktTexte.hinweisWiederholt);
      case MarktAntwortErgebnis.leererTisch:
        _hinweis(MarktTexte.hinweisLeererTisch);
        _knopfWobble.forward(from: 0);
    }
  }

  void _antworten(int wahl) {
    final runde = _runde;
    if (runde == null || runde.phase != MarktRundenPhase.einkauf) return;
    switch (runde.antworten(wahl)) {
      case MarktAntwortErgebnis.richtig:
        _banner.beenden();
        _audio?.solved();
      case MarktAntwortErgebnis.falsch:
        _neuerFehler();
        setState(() => _letzteFalsche = wahl);
      case MarktAntwortErgebnis.wiederholt:
      case MarktAntwortErgebnis.leererTisch:
        _hinweis(MarktTexte.hinweisWiederholtBlase);
    }
  }

  /// Tipp auf den Stapel [stapel] (0 = A, 1 = B) in Schritt 1 des
  /// Stapel-Vergleichs (Issue #7): Der größere Stapel wechselt die Runde in
  /// Schritt 2 (Rebuild über den Runden-Listener); der kleinere spielt nur
  /// den bestehenden Fehlerklang – Anzeige und Schritt bleiben, kein Versuch,
  /// keine Meldung an den Lernstand.
  void _stapelWaehlen(int stapel) {
    final runde = _runde;
    if (runde == null || runde.phase != MarktRundenPhase.einkauf) return;
    if (runde.stapelWaehlen(stapel) == MarktStapelErgebnis.falsch) {
      _audio?.wrong();
    }
  }

  /// Neuer Fehler (Issue 86): die bestehende Fehlerreaktion bleibt unverändert
  /// – weicher Klang, die Tisch-Karte wackelt orange mit ihrem Hinweis, kein
  /// Abzug.
  void _neuerFehler() {
    _banner.beenden();
    setState(() => _fehlZaehler++);
    _wobble.forward(from: 0);
    _audio?.wrong();
  }

  /// Hinweis statt Fehlerreaktion (leerer Tisch, wiederholter Tipp): Das
  /// Banner trägt den Satz, die Tisch-Karte zeigt ihn nicht, kein Ton –
  /// nichts davon sieht nach einem neuen Fehler aus.
  void _hinweis(String text) {
    setState(() {
      _fehlZaehler = 0;
      _letzteFalsche = null;
    });
    _banner.zeigen(text);
  }

  void _zurueck() => Navigator.of(context).maybePop();

  /// „Nochmal spielen“: eine frische Runde im selben Screen (kein
  /// Seitenwechsel) – das Rundenende verschwindet mit dem Tap, der erste
  /// Frame zeigt den neuen Kundenauftrag; saubere Runde.
  void _nochmal() {
    final alte = _runde;
    if (alte != null) {
      alte.removeListener(_onRundeGeaendert);
      if (_eigeneRunde) alte.dispose();
    }
    final runde = MarktRunde(
      klasse: widget.klasse ?? _controller.klasse,
      rng: widget.rng,
      antwortMelder: _meldeAntwort,
    );
    runde.addListener(_onRundeGeaendert);
    _banner.beenden();
    setState(() {
      _eigeneRunde = true;
      _runde = runde;
      _belohnt = false;
      _fehlZaehler = 0;
      _letzteFalsche = null;
      // Neuer Schlüssel: Regal, Kasse und Tisch entstehen neu, keine
      // Animation der alten Runde bleibt hängen.
      _durchlauf++;
    });
    // Issue #88 AP5: Neue Runde – der Ticker wird nur bei Bedarf neu
    // gestartet (nach dem Rundenende war er aus; in einer Pause bleibt er es).
    _tickBedarfAnpassen();
  }

  @override
  Widget build(BuildContext context) {
    final runde = _runde;
    if (runde == null) return const SizedBox.expand();
    Widget baum = Scaffold(
      backgroundColor: BilderbuchFarben.durchsichtig,
      body: BilderbuchHintergrund(
        bild: BilderbuchAssets.bgMarkt,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final flaeche = Size(constraints.maxWidth, constraints.maxHeight);
              final skala = BilderbuchSkala.fuer(flaeche);
              final layout = MarktLayout.fuer(
                flaeche: flaeche,
                blaseHoehe: BilderbuchMasse.marktWizzyHoehe * skala,
                stuecke: runde.kasse.geldStuecke,
                mitKasse: runde.auftrag?.istKassenAuftrag ?? false,
              );
              return KeyedSubtree(
                key: ValueKey<int>(_durchlauf),
                child: BilderbuchSkala(
                  faktor: skala,
                  child: Builder(
                    builder: (context) => _inhalt(context, runde, layout),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    // Ohne App-Wurzel stellt der Screen seine Ersatzsteuerung selbst bereit,
    // damit der Eltern-Bereich (Langer Druck auf den Lautsprecher) sie findet.
    final eigene = _eigenePausen;
    if (eigene != null && _scopedPausen == null) {
      baum = PausenScope(steuerung: eigene, child: baum);
    }
    return baum;
  }

  /// Wizzys Satz zum Auftrag – je Schritt beim Stapel-Vergleich (Issue #7):
  /// Schritt 1 „Welcher Stapel hat mehr Äpfel?“, Schritt 2 „Wie viele mehr?“
  /// (Texte bei `MarktAuftrag` in `szenarien.dart`); alle anderen Aufträge
  /// über [MarktSatz.fuer].
  MarktSatz _satzFuer(MarktAuftrag auftrag, MarktRunde runde) {
    if (auftrag.art == MarktAuftragArt.vergleich) {
      return MarktSatz(
        runde.stapelwahlOffen
            ? auftrag.frageStapelwahl
            : auftrag.frageZahlenwahl,
      );
    }
    return MarktSatz.fuer(auftrag);
  }

  /// Waren-Reihe des Auftrags: beim Stapel-Vergleich die antippbaren Stapel
  /// ([_StapelRegal], Issue #7) – in Schritt 1 meldet jeder Tipp die Wahl der
  /// Runde, danach (und im Lob) reagiert kein Stapel; sonst das Regal wie
  /// bisher.
  Widget _regalFuer(MarktAuftrag auftrag, MarktRunde runde, double bildHoehe) {
    if (auftrag.art != MarktAuftragArt.vergleich) {
      return WarenRegal(auftrag: auftrag, bildHoehe: bildHoehe);
    }
    return _StapelRegal(
      auftrag: auftrag,
      bildHoehe: bildHoehe,
      onStapel: runde.stapelwahlOffen ? _stapelWaehlen : null,
    );
  }

  Widget _inhalt(BuildContext context, MarktRunde runde, MarktLayout layout) {
    final skala = layout.skala;
    final audio = _audio;
    final auftrag = runde.auftrag;
    final mitKasse = auftrag?.istKassenAuftrag ?? false;
    final lob = runde.phase == MarktRundenPhase.lob;
    final satz = auftrag == null ? null : _satzFuer(auftrag, runde);
    final blaseStil = skaliertext(context, BilderbuchSchrift.blase);
    // Das Rundenende liegt als Vollbild-Abdeckung über dem ganzen Screen.
    // Unter ihr ist die Runde nicht zu sehen – der TickerMode ist aus, sobald
    // die Runde abgeschlossen ist (AP2): Die Sprechblase springt dort von der
    // Lob-Zeile auf den Satz des gelösten letzten Auftrags zurück, was unter
    // der Abdeckung kein neuer Text zum Vorlesen ist (und nichts animiert).
    final rundeSichtbar = runde.phase != MarktRundenPhase.abgeschlossen;
    return Stack(
      children: [
        TickerMode(
          enabled: rundeSichtbar,
          child: Column(
            children: [
              Kopfleiste(
                zurueckKey: MarktKeys.zurueck,
                onZurueck: _zurueck,
                onTon: audio?.toggle,
                onTonLang: audio == null
                    ? null
                    : () => showSoundSettings(context),
                tonAn: audio?.isOn ?? true,
              ),
              SizedBox(height: BilderbuchMasse.markiseOben * skala),
              // Markise: volle Breite im Bildverhältnis 800 × 56.
              BilderbuchBild(
                BilderbuchAssets.markise,
                breite: layout.breite,
                hoehe:
                    layout.breite *
                    BilderbuchMasse.markiseHoehe /
                    BilderbuchMasse.markiseBreite,
                fit: BoxFit.fill,
              ),
              if (auftrag != null)
                _regalFuer(auftrag, runde, layout.wareBildHoehe),
              SizedBox(height: BilderbuchMasse.marktBalkenOben * skala),
              // Holzbalken unter der Waren-Reihe.
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: BilderbuchMasse.marktBalkenAussen * skala,
                ),
                child: Container(
                  height: BilderbuchMasse.marktBalkenHoehe * skala,
                  decoration: BoxDecoration(
                    color: BilderbuchFarben.marktBalken,
                    borderRadius: BorderRadius.circular(
                      BilderbuchMasse.marktBalkenHoehe / 2 * skala,
                    ),
                  ),
                ),
              ),
              SizedBox(height: layout.blaseOben),
              // Wizzy mit dem Auftrag – im Lob jubelt sie und der Satz weicht
              // der Lob-Zeile (unter demselben Blasen-Key).
              WizzySprechblase(
                hoehe: BilderbuchMasse.marktWizzyHoehe,
                blaseKey: MarktKeys.spruch,
                textKey: lob ? MarktKeys.lob : null,
                id: 'markt-spruch',
                text: lob ? MarktTexte.lob : (satz?.text ?? ''),
                textSpan: lob || satz == null
                    ? null
                    : satz.span(
                        blaseStil,
                        akzentFarbe: BilderbuchFarben.lilaDunkel,
                      ),
                jubel: lob,
                onSprechen: audio?.snap,
              ),
              if (mitKasse) ...[
                TischKarte(
                  gelegt: runde.kasse.gelegt,
                  summe: runde.kasse.summe,
                  zeile: auftrag?.art == MarktAuftragArt.verkaeufer
                      ? MarktTexte.wechselgeld
                      : MarktTexte.tisch,
                  falsch:
                      runde.phase == MarktRundenPhase.einkauf &&
                      _fehlZaehler > 0,
                  lob: lob,
                  wobble: _wobble,
                ),
                GeldSchlitten(
                  stuecke: runde.kasse.geldStuecke,
                  onHinlegen: _hinlegen,
                ),
                const Spacer(),
                _KnopfReihe(
                  skala: skala,
                  onZurueck: _zuruecklegen,
                  onBezahlen: _bezahlen,
                  wobble: _knopfWobble,
                ),
              ] else if (auftrag != null && !runde.stapelwahlOffen)
                // Issue #7: In Schritt 1 des Stapel-Vergleichs gibt es die
                // Blasen nicht im Baum – erst nach der Wahl des größeren
                // Stapels (Schritt 2) erscheinen sie.
                _AntwortBlasen(
                  skala: skala,
                  optionen: auftrag.aufgabe.optionen,
                  fehlZaehler: _fehlZaehler,
                  letzteFalsche: _letzteFalsche,
                  onAntwort: _antworten,
                  banner: _banner,
                ),
            ],
          ),
        ),
        // Hinweis-Banner (Issue 86): 24 dp über dem „Bezahlen“-Knopf, 24 dp
        // Seitenrand, nicht blockierend – nur solange ein Hinweis läuft.
        if (mitKasse && _banner.sichtbar)
          Positioned(
            left: BilderbuchMasse.hinweisBannerSeiten * skala,
            right: BilderbuchMasse.hinweisBannerSeiten * skala,
            bottom:
                (BilderbuchSkala.touchMit(skala, BilderbuchMasse.knopfHoehe) +
                BilderbuchMasse.marktKnopfUnten * skala +
                BilderbuchMasse.hinweisBannerUeber * skala),
            child: HinweisBanner(
              text: _banner.text!,
              deckkraft: _banner.deckkraft,
              groesse: _banner.groesse,
            ),
          ),
        if (runde.phase == MarktRundenPhase.abgeschlossen)
          // Gemeinsames Rundenende (AP9, Entwurf 09_rundenende): füllt den
          // ganzen Screen – auch über der Kopfleiste, die es mit eigener
          // Kopfleiste (Zurück, Lautsprecher) ersetzt.
          Positioned.fill(
            child: RundenEndeScreen(
              daten: RundenEndeViewData.markt(
                ergebnis: runde.ergebnis!,
                stickerIndex: _controller.marktSticker - 1,
                // Issue #89 AP2: „Neuer Sticker“ nur, wenn die Belohnung den
                // Zähler wirklich wachsen ließ (ab der 5. Runde: nein).
                neuerSticker: _controller.marktSticker > _marktStickerVor,
              ),
              onNochmal: _nochmal,
              onFertig: _zurueck,
              zurueckKey: MarktKeys.zurueck,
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

/// Knöpfe „Zurück“ (weiß, Bogen-Pfeil, 1 Teil) und „Bezahlen“ (Mint, Haken,
/// 1,6 Teile): 20 zwischen ihnen, 34 außen, 40 unten, 96 hoch (Touch-Ziel
/// nie unter 72 dp). Die Keys [MarktKeys.zuruecklegen] und [MarktKeys.bezahlen]
/// liegen auf den Knöpfen (bestehende Tests bleiben stabil). Der
/// „Bezahlen“-Knopf wackelt kurz bei einem Hinweis bei leerem Tisch (Issue
/// 86, [wobble]; 0 = Ruhe).
class _KnopfReihe extends StatelessWidget {
  const _KnopfReihe({
    required this.skala,
    required this.onZurueck,
    required this.onBezahlen,
    required this.wobble,
  });

  final double skala;
  final VoidCallback onZurueck;
  final VoidCallback onBezahlen;
  final Animation<double> wobble;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BilderbuchMasse.marktKnopfAussen * skala,
        0,
        BilderbuchMasse.marktKnopfAussen * skala,
        BilderbuchMasse.marktKnopfUnten * skala,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: BonbonKnopf(
              key: MarktKeys.zuruecklegen,
              id: 'markt-zuruecklegen',
              label: MarktTexte.zuruecklegen,
              icon: Icons.undo,
              farbe: BonbonFarbe.weiss,
              onTap: onZurueck,
            ),
          ),
          SizedBox(width: BilderbuchMasse.marktKnopfGap * skala),
          Expanded(
            flex: 8,
            child: AnimatedBuilder(
              animation: wobble,
              builder: (context, child) {
                final t = wobble.value;
                final aktiv = t > 0 && t < 1;
                final versatz = aktiv
                    ? math.sin(
                            t *
                                BilderbuchMasse.hinweisWobbleSchwingungen *
                                2 *
                                math.pi,
                          ) *
                          BilderbuchMasse.hinweisWobbleAmplitude *
                          (1 - t) *
                          skala
                    : 0.0;
                return Transform.translate(
                  offset: Offset(versatz, 0),
                  child: child,
                );
              },
              child: BonbonKnopf(
                key: MarktKeys.bezahlen,
                id: 'markt-bezahlen',
                label: MarktTexte.bezahlen,
                icon: Icons.check,
                farbe: BonbonFarbe.mint,
                onTap: onBezahlen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Antwort-Blasen des Stapel-Vergleichs und des Teilens (24 unter der
/// Wizzy-Zeile, 40 außen, 18 zwischen den Blasen): die Optionen der Aufgabe,
/// jede Blase eine Touch-Fläche von mindestens 72 dp; die falsch getippte
/// Blase wackelt freundlich orange. Das Hinweis-Banner (Issue 86, [banner])
/// liegt 24 dp unter der Blasen-Reihe in der freien Fläche – die Reihe selbst
/// bleibt unberührt.
class _AntwortBlasen extends StatelessWidget {
  const _AntwortBlasen({
    required this.skala,
    required this.optionen,
    required this.fehlZaehler,
    required this.letzteFalsche,
    required this.onAntwort,
    required this.banner,
  });

  final double skala;
  final List<int> optionen;
  final int fehlZaehler;
  final int? letzteFalsche;
  final void Function(int wahl) onAntwort;
  final HinweisBannerSteuerung banner;

  @override
  Widget build(BuildContext context) {
    final blasenHoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.antwortBlasenHoehe,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            BilderbuchMasse.warenAussen * skala,
            BilderbuchMasse.marktBlasenOben * skala,
            BilderbuchMasse.warenAussen * skala,
            0,
          ),
          child: Row(
            children: [
              for (var i = 0; i < optionen.length; i++) ...[
                if (i > 0) SizedBox(width: BilderbuchMasse.antwortGap * skala),
                Expanded(
                  child: AntwortBlase(
                    key: MarktKeys.antwort(i),
                    id: '$i',
                    zahl: optionen[i],
                    fehlZaehler: fehlZaehler,
                    falschGetippt: letzteFalsche == optionen[i],
                    onTap: () => onAntwort(optionen[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (banner.sichtbar)
          Positioned(
            left: BilderbuchMasse.hinweisBannerSeiten * skala,
            right: BilderbuchMasse.hinweisBannerSeiten * skala,
            top:
                BilderbuchMasse.marktBlasenOben * skala +
                blasenHoehe +
                BilderbuchMasse.hinweisBannerUeber * skala,
            child: HinweisBanner(
              text: banner.text!,
              deckkraft: banner.deckkraft,
              groesse: banner.groesse,
            ),
          ),
      ],
    );
  }
}

/// Waren-Reihe des Stapel-Vergleichs (Issue #7): die beiden Stapel-Karten
/// ([StapelKarte]) in demselben Aufbau wie [WarenRegal] – 40 oben, 60
/// außen, jede Stelle halb so breit wie die Reihe, die Karte höchstens so
/// breit wie das Bild bei voller Höhe (Verhältnis
/// [BilderbuchMasse.marktStapelVerhaeltnis]) – aber jede Karte in einer
/// eigenen Tap-Fläche ([_StapelTouch]), damit das Kind den Stapel wählen
/// kann. Die Keys [MarktKeys.stapelA]/[MarktKeys.stapelB] liegen auf der
/// Tap-Fläche (sie umschließt die Karte, Preisschild und Äpfel bleiben ihre
/// Nachfahren): So ist der Stapel auch zwischen den Äpfeln antreffbar und
/// `find.byKey(...).hitTestable()` findet ihn. Über [onStapel] bekommt die
/// Runde den Tipp (0 = A, 1 = B); ohne Callback (Schritt 2, Lob,
/// Rundenende) reagiert kein Stapel. Das sichtbare Layout ist das der
/// anderen Waren-Reihen.
class _StapelRegal extends StatelessWidget {
  const _StapelRegal({
    required this.auftrag,
    required this.bildHoehe,
    this.onStapel,
  });

  final MarktAuftrag auftrag;
  final double bildHoehe;

  /// Meldet den Tipp auf einen Stapel (0 = A, 1 = B); `null` = inert.
  final void Function(int stapel)? onStapel;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: BilderbuchMasse.warenOben * skala,
        left: BilderbuchMasse.warenAussen * skala,
        right: BilderbuchMasse.warenAussen * skala,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Wie WarenRegal: Jede Stelle gleich breit (Platz der Reihe
          // geteilt durch die zwei Stapel), die Karte höchstens so breit wie
          // das Bild bei voller Höhe.
          final platz = constraints.maxWidth / 2;
          final breite = math.min(
            bildHoehe * BilderbuchMasse.marktStapelVerhaeltnis,
            platz,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 2; i++)
                Expanded(
                  child: Center(
                    child: _StapelTouch(
                      key: i == 0 ? MarktKeys.stapelA : MarktKeys.stapelB,
                      seite: i == 0 ? 'a' : 'b',
                      antippbar: onStapel != null,
                      onTap: onStapel == null ? null : () => onStapel!(i),
                      child: StapelKarte(
                        zahl: i == 0 ? auftrag.stapelA : auftrag.stapelB,
                        aepfel: i == 0 ? auftrag.stapelA : auftrag.stapelB,
                        breite: breite,
                        bildHoehe: bildHoehe,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Tap-Fläche um eine Stapel-Karte (Issue #7): der Key der Karte
/// ([MarktKeys.stapelA]/[MarktKeys.stapelB]) liegt auf dieser Fläche, der
/// `touch`-Key der Konvention (`touch-stapel-markt-<seite>`) auf dem
/// [GestureDetector] darin. Mindestens
/// [BilderbuchMasse.marktStapelTrefferflaecheMin] breit und hoch – eine
/// unsichtbare Polsterfläche um die Karte, die nichts verschiebt, weil die
/// Karte in den Zielgrößen ohnehin größer ist. Die Fläche trifft überall
/// (`HitTestBehavior.opaque`), auch zwischen den Äpfeln, wo die Karte allein
/// nichts träfe; in Schritt 1 ein Knopf in der Semantik, ohne [onTap]
/// (Schritt 2) inert. Die beiden Flächen überlappen nie: Jede füllt ihre
/// Hälfte der Reihe.
class _StapelTouch extends StatelessWidget {
  const _StapelTouch({
    super.key,
    required this.seite,
    required this.antippbar,
    required this.onTap,
    required this.child,
  });

  /// Key-Endung (`a` oder `b`).
  final String seite;

  /// Ob der Stapel gerade wählbar ist (Schritt 1).
  final bool antippbar;

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final min = BilderbuchMasse.marktStapelTrefferflaecheMin;
    return Semantics(
      button: antippbar,
      child: GestureDetector(
        key: touchKey('stapel-markt-$seite'),
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: min, minHeight: min),
          child: child,
        ),
      ),
    );
  }
}
