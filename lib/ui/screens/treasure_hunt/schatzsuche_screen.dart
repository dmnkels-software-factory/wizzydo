import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app_theme.dart';
import '../../../audio/audio_scope.dart';
import '../../../audio/audio_service.dart';
import '../../../core/pause/app_lifecycle_beobachter.dart';
import '../../../core/pause/pausen_scope.dart';
import '../../../core/pause/pausen_steuerung.dart';
import '../../../core/pause/pausierbar.dart';
import '../../../games/schatzsuche/runde.dart';
import '../../../games/schatzsuche/welt.dart';
import '../../../mathe/lernstand.dart';
import '../../../progress/progress_controller.dart';
import '../../../progress/progress_scope.dart';
import '../../../vorlesen/vorlese_scope.dart';
import '../../../vorlesen/vorlese_steuerung.dart';
import '../../../widgets/hinweis_banner.dart';
import '../../../widgets/sound_settings.dart';
import '../../round_end/round_end_view_data.dart';
import '../../round_end/runden_ende_screen.dart';
import '../../widgets/hintergrund.dart';
import '../../widgets/kopfleiste.dart';
import '../../widgets/skala.dart';
import 'fackel_pille.dart';
import 'schatz_frage_block.dart';
import 'schatz_karte.dart';
import 'schatz_keys.dart';

/// Spielbildschirm „Zahlen-Schatzsuche“ (N10) im Bilderbuch-Stil (AP5,
/// Entwurf 05_schatzsuche).
///
/// Aufbau: Hintergrund `bg_karte` (Insel mit Pfad), Kopfleiste mit dem runden
/// Zurück-Knopf, der Fackel-Pille (eine Flamme je Truhe, geöffnete brennen)
/// und dem Lautsprecher; auf der Karte die Truhen des Pfads – oben die zuletzt
/// geöffnete, in der Mitte die aktuelle mit warmem Glühen und Wizzy daneben,
/// darunter die nächste blasser – und unten der Zauberspruch: Badge
/// „Zauberspruch“, Spruch-Band „7 + 5 = ⍰“ und die 3–4 Antwort-Kristalle
/// (≥ 72 dp, Antippen statt Tastatur).
///
/// Falsche Antworten wackeln freundlich orange – kein Punktabzug, kein rotes
/// X (keine Bestrafungs-Mechanik), der Hinweis steht in der Badge-Zeile. Läuft
/// das Zeitfenster ab, kommt dieselbe Aufgabe mit neu brennendem Glühen
/// erneut. Nach dem Öffnen läuft Wizzy zur nächsten Truhe und die Karte rückt
/// nach; das Rundenende (Sterne 1–3 nach Erfolgsquote, XP 1 je Truhe + 2
/// Bonus, nächstes Schatz-Sticker-Motiv) ist seit AP9 das gemeinsame
/// [RundenEndeScreen] im Bilderbuch-Stil (Entwurf 09_rundenende) – geschrieben
/// in den [ProgressController] (lib/progress).
///
/// Issue #89 AP2: Die Karte „Neuer Sticker“ erscheint im Rundenende nur,
/// wenn die Runde wirklich ein neues Motiv freigeschaltet hat (Runden 1–4);
/// ab der 5. Runde sind alle vier Motive im Album, der Zähler wächst nicht
/// mehr – dann zeigt das Rundenende Sterne und XP ohne Sticker-Karte (kein
/// Platzhalter, kein Layout-Sprung).
///
/// Mehrfach-Tipps zählen nicht als Fehler (Issue 86, AP2): Jede falsche Option
/// wird pro Aufgabe höchstens einmal an den Lernstand gemeldet
/// (`RundenFehlerzaehler` in `lib/mathe/`, eine Instanz je Truhe). Die
/// Fehlerreaktion beim ersten Tipp auf eine neue falsche Option bleibt
/// unverändert; ein wiederholter Tipp auf dieselbe falsche Option zeigt statt
/// ihrer das gemeinsame [HinweisBanner] („Schon probiert! Such eine andere
/// Zahl.“) über dem Spruch-Band, der Kristall wackelt kurz sanft – kein Ton,
/// kein Orange, kein Versuch. Die Kristalle bleiben immer bedienbar. Jede
/// neue Eingabe beendet das Banner; der Hinweis wird vorgelesen (AP2).
///
/// Flame bleibt im Einsatz (Design, Abschnitt 1): [SchatzWelt] treibt im
/// Spiel-Loop die Rundenlogik, die Animationen der Karte und das Konfetti;
/// die Karte selbst malt [SchatzKarte] aus den Grafiken in `assets/ui/`.
///
/// Issue #11 AP1: Nach einer richtigen Antwort wackelt die Truhe, klappt
/// sichtbar auf (Ebenen `truhe_*.png`: Strahlen, Deckel, Schatz, Kiste) und
/// wächst nach oben; das Konfetti bricht erst mit dem Aufklappen heraus. Bei
/// abgeschalteten Animationen (`MediaQuery.disableAnimations`) steht sie
/// sofort offen – der Screen meldet die Einstellung über
/// [SchatzWelt.animationenAus] an die Welt, alles hängt weiter am Spiel-Loop.
///
/// Issue #88 AP2: Die Schatzsuche hängt an der zentralen [PausenSteuerung]
/// der App ([PausenKoppelung]): Solange der Eltern-Bereich geöffnet, ein
/// Bottom-Sheet offen oder die App im Hintergrund ist, steht der Spiel-Loop
/// der Welt still – Spielzeit, das Zeitfenster der aktuellen Truhe und der
/// Lauf zur nächsten Truhe laufen nicht ab und werden nicht nachgeholt; nach
/// dem Schließen bzw. der Rückkehr bleibt ein Fenster genau so lange offen,
/// wie es beim Öffnen offen war. Alle Fristen sind Restdauern in [SchatzRunde]
/// (kein `DateTime.now()`, keine Timer), die nur über `tick` wandern.
class SchatzsucheScreen extends StatefulWidget {
  const SchatzsucheScreen({super.key, this.klasse, this.rng, this.runde});

  /// Klassenstufe der Runde; Standard: aus dem Lernstand in `lib/progress`
  /// (Entscheid A – automatisch gelernt, kein Eltern-Setup).
  final int? klasse;

  /// Injizierbarer Zufallsgenerator (Test-Seam, deterministische Aufgaben).
  final math.Random? rng;

  /// Vorgefertigte Runde (Test-Seam): Die Runde gehört dann dem Aufrufer –
  /// Tests treiben sie über `tick`/`debugLoeseTruhe` und prüfen die Reaktion
  /// der Oberfläche, ohne auf Echtzeit zu warten.
  final SchatzRunde? runde;

  @override
  State<SchatzsucheScreen> createState() => _SchatzsucheScreenState();
}

class _SchatzsucheScreenState extends State<SchatzsucheScreen>
    with TickerProviderStateMixin
    implements Pausierbar {
  SchatzRunde? _runde;
  SchatzWelt? _welt;
  ProgressController? _scopedController;
  ProgressController? _ownController;
  AudioService? _audio;

  /// Zentrale Pausenquelle der App (Issue #88 AP2) – aus dem [PausenScope]
  /// über dem Navigator; `null`, wenn der Screen allein gepumpt wird.
  PausenSteuerung? _scopedPausen;

  /// Ersatzsteuerung ohne [PausenScope] (isolierte Tests): gehört dem Screen,
  /// bekommt einen eigenen [AppLifecycleBeobachter] und wird per [PausenScope]
  /// unter dem Screen bereitgestellt, damit der Eltern-Bereich des Screens sie
  /// findet.
  PausenSteuerung? _eigenePausen;
  AppLifecycleBeobachter? _eigenerLifecycle;

  /// Kopplung der Schatzsuche an die Steuerung: ruft [pausieren]/[fortsetzen]
  /// bei jedem Wechsel von `pausiert` genau einmal.
  PausenKoppelung? _koppelung;

  /// Ob die Schatzsuche gerade pausiert (Issue #88 AP2): Im Hintergrund, bei
  /// offenem Eltern-Bereich oder offenem Sheet steht die Welt still. Eine
  /// neue Runde („Nochmal“) übernimmt den Zustand.
  bool _pausiert = false;

  PausenSteuerung get _pausenSteuerung =>
      _scopedPausen ?? (_eigenePausen ??= PausenSteuerung());

  /// Vorlese-Steuerung der App (AP2): Das Zeitfenster einer Frage wartet, bis
  /// das Vorlesen zu Ende ist; `null` ohne Scope (isolierte Tests).
  VorleseSteuerung? _vorlesen;

  /// Rundenbelohnung wurde schon geschrieben (genau einmal pro Runde).
  bool _belohnt = false;

  /// Schatz-Sticker-Zähler, bevor dieser Screen die Rundenbelohnung schreibt
  /// (Issue #89 AP2): Ist er nach der Belohnung gewachsen, hat die Runde
  /// wirklich ein neues Motiv freigeschaltet und das Rundenende zeigt die
  /// Karte „Neuer Sticker“ – ab der 5. Runde (alle vier Motive frei) wächst
  /// er nicht mehr, dann bleibt die Karte weg. Beim Annehmen einer Runde
  /// steht er auf dem aktuellen Zähler (eine schon fertige Runde schreibt
  /// keine Belohnung mehr und zeigt deshalb keinen Sticker).
  int _schatzStickerVor = 0;

  /// Ob die Runde diesem Screen gehört (disposing) oder injiziert ist.
  bool _eigeneRunde = true;

  /// Anzahl falscher Antworten dieser Station (startet das Kristall-Wobble).
  int _fehlZaehler = 0;

  /// Zuletzt falsch getippte Zahl – dieser Kristall wackelt.
  int? _letzteFalsche;

  /// Zahl der Hinweise bei wiederholtem Tipp auf dieselbe falsche Option
  /// (Issue 86) – jede Erhöhung startet das sanfte Wackeln des getippten
  /// Kristalls; [SchatzTexte.hinweisWiederholt] steht im Banner.
  int _hinweisZaehler = 0;

  /// Zuletzt wiederholt getippte Zahl – dieser Kristall wackelt sanft.
  int? _hinweisGetippt;

  /// Hinweis-Banner bei wiederholtem Tipp (Issue 86): transienter Zustand
  /// dieses Screens, mit ihm entsorgt; ein Controller, der nach dem
  /// Ausblenden von selbst still steht.
  late final HinweisBannerSteuerung _banner = HinweisBannerSteuerung(
    vsync: this,
  )..addListener(_onBannerGeaendert);

  /// Zähler für den freundlichen Hinweis bei falscher Antwort: nur zeigen,
  /// solange kein neuer Erfolg kam. Ein abgelaufenes Zeitfenster erhöht
  /// `runde.versuche` nicht (Issue #2) und zeigt deshalb keinen Hinweis.
  int _versucheBeiLetztemErfolg = 0;

  /// Zähler der Runden dieses Screens: „Nochmal“ hebt ihn an, der Spielbereich
  /// (Karte, Welt, Frage-Block) entsteht darunter mit neuem Schlüssel.
  int _durchlauf = 0;

  ProgressController get _controller =>
      _scopedController ?? (_ownController ??= ProgressController());

  /// Meldet die Antworten dieser Schatzsuche mit Spiel-Kennung an den
  /// gemeinsamen Lernstand (AP5: Der Fehlerzähler gilt je Spiel).
  void _meldeAntwort(bool richtig) =>
      _controller.erfasseMatheAntwort(richtig, spiel: MatheSpiel.schatzsuche);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scopedController = ProgressScope.maybeOf(context);
    _vorlesen = VorleseScope.maybeOf(context);
    // Issue #11 AP1: Abgeschaltete Animationen (`MediaQuery.disableAnimations`)
    // erreicht die Welt – die Truhe springt dann sofort in den offenen
    // Zustand, ohne Wackeln, Aufklappen und Konfetti. Mit Abhängigkeit, damit
    // ein Wechsel zur Laufzeit ankommt.
    _animationenAus = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _welt?.animationenAus = _animationenAus;
    // Mit Abhängigkeit: Der Lautsprecher-Knopf folgt dem Schalterzustand.
    _audio = context.dependOnInheritedWidgetOfExactType<AudioScope>()?.notifier;
    if (_runde == null) {
      final injizierte = widget.runde;
      final runde =
          injizierte ??
          SchatzRunde(
            klasse: widget.klasse ?? _controller.klasse,
            rng: widget.rng,
            antwortMelder: _meldeAntwort,
          );
      _eigeneRunde = injizierte == null;
      _schatzStickerVor = _controller.schatzSticker;
      runde.addListener(_onRundeGeaendert);
      _runde = runde;
      _welt = _neueWelt(runde);
      _versucheBeiLetztemErfolg = 0;
      // Issue #88 AP4: Spielstart – das Einrichten der Sprachausgabe läuft
      // entkoppelt (höchstens seine Zeitgrenze), das Zeitfenster der Frage
      // hängt nicht daran; nach einem Fehlschlag ist dies der nächste Versuch.
      _vorlesen?.spielStart();
    }
    if (_koppelung == null) {
      _scopedPausen = PausenScope.maybeOf(context);
      if (_scopedPausen == null) {
        // Ohne App-Wurzel (isolierte Tests) beobachtet der Screen den
        // Lifecycle selbst – wie zuvor über den eigenen Beobachter.
        _eigenerLifecycle = AppLifecycleBeobachter(_pausenSteuerung)
          ..anmelden();
      }
      _koppelung = PausenKoppelung(steuerung: _pausenSteuerung, ziel: this)
        ..koppeln();
    }
  }

  /// Ob die Animationen abgeschaltet sind (`MediaQuery.disableAnimations`,
  /// Issue #11 AP1) – aus dem Kontext gelesen, an jede Welt weitergegeben.
  bool _animationenAus = false;

  /// Die Welt einer Runde: Sie erfährt über den Scope, ob gerade vorgelesen
  /// wird – das Zeitfenster einer Frage beginnt erst nach dem Vorlesen
  /// (AP2, siehe [SchatzWelt.sprichtVorlesen]) – und ob Animationen
  /// abgeschaltet sind ([SchatzWelt.animationenAus]).
  SchatzWelt _neueWelt(SchatzRunde runde) => SchatzWelt(
    runde: runde,
    sprichtVorlesen: () => _vorlesen?.spricht ?? false,
  )..animationenAus = _animationenAus;

  @override
  void dispose() {
    _koppelung?.trennen();
    _eigenerLifecycle?.abmelden();
    _runde?.removeListener(_onRundeGeaendert);
    if (_eigeneRunde) {
      _runde?.dispose();
    }
    _banner
      ..removeListener(_onBannerGeaendert)
      ..dispose();
    _ownController?.dispose();
    _eigenePausen?.dispose();
    super.dispose();
  }

  void _onBannerGeaendert() {
    if (mounted) setState(() {});
  }

  /// Issue #88 AP2 (Pause): Der Spiel-Loop der Welt stoppt – keine `update`-
  /// Aufrufe mehr, weder für die Rundenlogik (Zeitfenster, Lauf) noch für die
  /// Animationen der Karte; die Restdauern bleiben unverändert, die Pause wird
  /// nicht nachgeholt. Gilt bei offenem Eltern-Bereich, offenem Bottom-Sheet
  /// und im Hintergrund.
  @override
  void pausieren() {
    if (_pausiert) return;
    _pausiert = true;
    _welt?.paused = true;
  }

  /// Fortsetzen nach der Pause: Der Loop läuft an gleicher Stelle weiter. Der
  /// erste Tick nach dem Neustart der Loop hat die Länge 0 (Flame setzt den
  /// Zeitstempel beim Start zurück), sodass die pausierte Zeit nicht
  /// nachträglich vom Zeitfenster abgezogen wird.
  @override
  void fortsetzen() {
    if (!_pausiert) return;
    _pausiert = false;
    _welt?.paused = false;
  }

  /// Reagiert auf Runden-Ereignisse: Rundenende genau einmal belohnen
  /// (XP + Schatz-Sticker via lib/progress) und dazu den Erfolgsklang
  /// spielen; sonst nur neu zeichnen (Band/Kristalle/Hinweis/Fackel-Pille).
  /// Truhe offen oder Runde zu Ende: Ein laufender Hinweis hat nichts mehr
  /// zu sagen (Issue 86).
  void _onRundeGeaendert() {
    if (!mounted) return;
    final runde = _runde;
    if (runde == null) return;
    if (runde.phase != SchatzRundenPhase.frage) _banner.beenden();
    if (runde.phase == SchatzRundenPhase.abgeschlossen && !_belohnt) {
      _belohnt = true;
      // Issue #89 AP2: Der Zähler vor der Belohnung entscheidet, ob die
      // Runde wirklich einen neuen Sticker freigeschaltet hat.
      _schatzStickerVor = _controller.schatzSticker;
      _controller.onSchatzRundeAbgeschlossen(xp: runde.ergebnis?.xp ?? 0);
      _audio?.solved();
    }
    setState(() {});
  }

  void _antworten(int wahl) {
    final runde = _runde;
    if (runde == null || runde.phase != SchatzRundenPhase.frage) return;
    switch (runde.antworten(wahl)) {
      case AntwortErgebnis.richtig:
        _versucheBeiLetztemErfolg = runde.versuche;
        _banner.beenden();
        _audio?.snap();
      case AntwortErgebnis.falsch:
        _neuerFehler(wahl);
      case AntwortErgebnis.wiederholt:
        _hinweis(wahl);
    }
    // Der Zustands-Listener baut über setState neu auf.
  }

  /// Neuer Fehler (erste falsche Option dieser Aufgabe): die bestehende
  /// Fehlerreaktion bleibt unverändert – weicher Klang, der getippte Kristall
  /// wackelt orange, der Hinweis steht in der Badge-Zeile, kein Abzug.
  void _neuerFehler(int wahl) {
    _banner.beenden();
    setState(() {
      _fehlZaehler++;
      _letzteFalsche = wahl;
    });
    _audio?.wrong();
  }

  /// Wiederholter Tipp auf eine bereits gezählte falsche Option (Issue 86):
  /// Hinweis statt Fehlerreaktion – das Banner trägt den Satz, der Kristall
  /// wackelt kurz sanft, kein Ton, kein Orange, kein Versuch. Die Runde meldet
  /// nichts, deshalb baut hier das setState neu auf.
  void _hinweis(int wahl) {
    setState(() {
      _hinweisZaehler++;
      _hinweisGetippt = wahl;
    });
    _banner.zeigen(SchatzTexte.hinweisWiederholt);
  }

  void _zurueck() => Navigator.of(context).maybePop();

  /// „Nochmal spielen“: eine frische Runde im selben Screen (kein
  /// Seitenwechsel) – das Rundenende verschwindet mit dem Tap, der erste
  /// Frame zeigt die neue Aufgabe; saubere Runde, saubere Welt.
  void _nochmal() {
    final alte = _runde;
    if (alte != null) {
      alte.removeListener(_onRundeGeaendert);
      if (_eigeneRunde) alte.dispose();
    }
    final runde = SchatzRunde(
      klasse: widget.klasse ?? _controller.klasse,
      rng: widget.rng,
      antwortMelder: _meldeAntwort,
    );
    runde.addListener(_onRundeGeaendert);
    final welt = _neueWelt(runde);
    // Die neue Welt übernimmt den Pausenzustand: Ist die Schatzsuche gerade
    // pausiert (Issue #88 AP2), startet ihr Loop erst mit dem Fortsetzen.
    welt.paused = _pausiert;
    _banner.beenden();
    setState(() {
      _eigeneRunde = true;
      _runde = runde;
      _welt = welt;
      _belohnt = false;
      _fehlZaehler = 0;
      _letzteFalsche = null;
      _hinweisZaehler = 0;
      _hinweisGetippt = null;
      _versucheBeiLetztemErfolg = 0;
      // Neuer Schlüssel: Karte, Welt (GameWidget) und Frage-Block entstehen
      // neu, keine Animation der alten Runde bleibt hängen.
      _durchlauf++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final runde = _runde;
    final welt = _welt;
    if (runde == null || welt == null) {
      return const SizedBox.expand();
    }
    Widget baum = LayoutBuilder(
      builder: (context, constraints) {
        final skala = BilderbuchSkala.fuer(
          Size(constraints.maxWidth, constraints.maxHeight),
        );
        // Höhe der Kopfleiste im Entwurfs-Rahmen (800 × 1280): Außenabstand
        // oben plus runder Knopf (Touch-Ziel nie unter 72 dp) – darunter
        // beginnt die Karte; die Truhen stehen in Entwurfs-Koordinaten
        // absolut zum Screen, deshalb der Versatz.
        final kopfImEntwurf =
            BilderbuchMasse.kopfPadding +
            BilderbuchSkala.touchMit(skala, BilderbuchMasse.rund) / skala;
        // Karten-Maßstab an die Welt: daraus rechnet sie die Mitte der
        // aktuellen Truhe (Ursprung des Konfetti) in Karten-Koordinaten.
        welt.ansicht.karteEinrichten(
          skala: skala,
          versatz: Offset(0, -kopfImEntwurf * skala),
        );
        return KeyedSubtree(
          key: ValueKey<int>(_durchlauf),
          child: BilderbuchSkala(
            faktor: skala,
            child: BilderbuchHintergrund(
              bild: BilderbuchAssets.bgKarte,
              child: Scaffold(
                backgroundColor: BilderbuchFarben.durchsichtig,
                // Der Builder liegt unter der BilderbuchSkala: Der Inhalt liest
                // den Maßstab über seinen Kontext (nicht den der LayoutBuilder-
                // Ebene, dort gilt 1,0 – auf 600 × 960 standen die Truhen und
                // Wizzy deshalb 18 dp zu tief).
                body: SafeArea(
                  child: Builder(
                    builder: (context) =>
                        _inhalt(context, runde, welt, kopfImEntwurf),
                  ),
                ),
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

  Widget _inhalt(
    BuildContext context,
    SchatzRunde runde,
    SchatzWelt welt,
    double kopfImEntwurf,
  ) {
    final audio = _audio;
    return Stack(
      children: [
        Column(
          children: [
            Kopfleiste(
              zurueckKey: SchatzKeys.zurueck,
              onZurueck: _zurueck,
              mitte: FackelPille(
                anzahl: runde.truhenZahl,
                offen: runde.geoeffneteTruhen,
              ),
              onTon: audio?.toggle,
              onTonLang: audio == null
                  ? null
                  : () => showSoundSettings(context),
              tonAn: audio?.isOn ?? true,
            ),
            Expanded(
              child: Stack(
                children: [
                  // Karte: Hintergrundleistbild (bg_karte) liegt unter dem
                  // ganzen Screen; hier Truhen und Wizzy darüber.
                  Positioned.fill(
                    child: SchatzKarte(
                      ansicht: welt.ansicht,
                      ursprung: Offset(0, -kopfImEntwurf),
                    ),
                  ),
                  // Flame: nur noch Konfetti, durchsichtig, ohne Eingaben.
                  Positioned.fill(
                    child: IgnorePointer(child: GameWidget(game: welt)),
                  ),
                ],
              ),
            ),
            SchatzFrageBlock(
              runde: runde,
              falsch: runde.versuche > _versucheBeiLetztemErfolg,
              fehlZaehler: _fehlZaehler,
              letzteFalsche: _letzteFalsche,
              onAntwort: _antworten,
              banner: _banner,
              hinweisZaehler: _hinweisZaehler,
              hinweisGetippt: _hinweisGetippt,
            ),
          ],
        ),
        if (runde.phase == SchatzRundenPhase.abgeschlossen)
          // Gemeinsames Rundenende (AP9, Entwurf 09_rundenende): füllt den
          // ganzen Screen – auch über der Kopfleiste, die es mit eigener
          // Kopfleiste (Zurück, Lautsprecher) ersetzt.
          Positioned.fill(
            child: RundenEndeScreen(
              daten: RundenEndeViewData.schatzsuche(
                ergebnis: runde.ergebnis!,
                stickerIndex: _controller.schatzSticker - 1,
                // Issue #89 AP2: „Neuer Sticker“ nur, wenn die Belohnung den
                // Zähler wirklich wachsen ließ (ab der 5. Runde: nein).
                neuerSticker: _controller.schatzSticker > _schatzStickerVor,
              ),
              onNochmal: _nochmal,
              onFertig: _zurueck,
              zurueckKey: SchatzKeys.zurueck,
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
