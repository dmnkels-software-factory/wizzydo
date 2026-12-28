import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../fehlerberichte/sentry_optionen.dart' show WeltNeutraleRouten;
import 'sperre_logik.dart';

/// Texte des Sperren-Dialogs (Issue #85, Entwurf Abschnitt 4): kurze Sätze,
/// nichts Verspieltes – der Dialog richtet sich an Erwachsene.
class SperreTexte {
  SperreTexte._();

  static const String titel = 'Nur für Erwachsene';
  static const String bestatigen = 'Bestätigen';

  /// Bedienhilfen der Symbol-Knöpfe.
  static const String schliessen = 'Schließen';
  static const String zifferLoeschen = 'Letzte Ziffer löschen';

  /// Hinweis der Feier zum vollen Stickerbuch („Nochmal von vorn“).
  static const String hinweisNochmalVonVorn =
      'Bitte löse die Aufgabe. Danach wird der Fortschritt zurückgesetzt.';

  /// Hinweis des Eltern-Bereichs (langer Druck auf den Lautsprecher).
  static const String hinweisElternBereich =
      'Bitte löse die Aufgabe, um die Eltern-Einstellungen zu öffnen.';

  /// Feedback nach einer falschen Antwort – [restlicheVersuche] ist die Zahl
  /// der noch erlaubten Versuche (2 oder 1).
  static String feedback(int restlicheVersuche) {
    final versuch = restlicheVersuche == 1 ? 'Versuch' : 'Versuche';
    return 'Das stimmt nicht. Neue Aufgabe – noch $restlicheVersuche $versuch.';
  }
}

/// Feste Keys der Bedienelemente (Spezifikation Anforderung 11) – die
/// Abnahmetests bauen darauf. Sie sitzen direkt auf den Widgets: `dialog` auf
/// der Dialog-Fläche, `aufgabe` und `antwort` auf den Text-Widgets, alle
/// übrigen auf den tastbaren Widgets selbst.
class SperreKeys {
  SperreKeys._();

  static const Key dialog = ValueKey<String>('sperre_dialog');
  static const Key aufgabe = ValueKey<String>('sperre_aufgabe');
  static const Key antwort = ValueKey<String>('sperre_antwort');
  static const Key zurueck = ValueKey<String>('sperre_zurueck');
  static const Key bestatigen = ValueKey<String>('sperre_bestatigen');
  static const Key schliessen = ValueKey<String>('sperre_schliessen');

  /// Key der Zifferntaste [z] (0–9): `sperre_ziffer_0` … `sperre_ziffer_9`.
  static Key ziffer(int z) => ValueKey<String>('sperre_ziffer_$z');
}

/// Öffnet die Erwachsenen-Sperre als modalen Dialog über dem aktuellen
/// Bildschirm und liefert `true` nur, wenn die Rechenaufgabe gelöst wurde
/// (Entwurf Abschnitt 1). Schließen (X), die Zurück-Taste oder drei falsche
/// Antworten liefern `false` – der Aufrufer führt seine Aktion dann nicht aus
/// und der Bildschirm dahinter bleibt unverändert.

/// [hinweis] ist die Hinweiszeile des Aufrufers ([SperreTexte]); [rng] ist
/// eine Test-Seam für die Aufgabe (ohne: echt zufällig). Die Sperre wird
/// nicht gespeichert – jeder Aufruf verlangt eine neue Aufgabe.
Future<bool> zeigeErwachsenenSperre(
  BuildContext context, {
  String? hinweis,
  math.Random? rng,
}) async {
  final bestanden = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    routeSettings: const RouteSettings(
      name: WeltNeutraleRouten.erwachsenensperre,
    ),
    builder: (_) => ErwachsenenSperreDialog(hinweis: hinweis, rng: rng),
  );
  // Die Zurück-Taste legt die Route ohne Wert ab – wie Schließen: Abbruch.
  return bestanden ?? false;
}

/// Sperren-Dialog (Issue #85, Entwurf Abschnitt 4): modal, zentriert,
/// höchstens 400 dp breit, Inhalt scrollbar. Kopfzeile mit Schloss und
/// „Nur für Erwachsene“, rechts Schließen (X); Hinweiszeile des Aufrufers
/// bzw. das Feedback; Aufgabenkarte „a × b“; Antwortzeile mit Anzeigefeld
/// und Löschen; Ziffernblock 1–9 und 0; darunter „Bestätigen“ (ausgegraut,
/// solange keine Ziffer getippt ist).
///
/// Falsche Antwort: Das Anzeigefeld schüttelt sich einmal (250 ms) mit rotem
/// Rand und zeigt noch die alte Aufgabe, der Hinweis meldet die restlichen
/// Versuche; danach steht die neue Aufgabe mit leerer Eingabe. Nach der
/// dritten falschen Antwort schließt der Dialog sofort ohne Aktion. Richtige
/// Antwort: Der Dialog schließt sofort mit `true`. Keine Sounds, keine
/// Endlos-Animationen – `pumpAndSettle` kommt zur Ruhe.
class ErwachsenenSperreDialog extends StatefulWidget {
  const ErwachsenenSperreDialog({super.key, this.hinweis, this.rng});

  /// Hinweiszeile des Aufrufers (eine der [SperreTexte]-Hinweise); `null` =
  /// ohne Hinweis.
  final String? hinweis;

  /// Startwert der Aufgabe (Test-Seam); `null` = echt zufällig.
  final math.Random? rng;

  @override
  State<ErwachsenenSperreDialog> createState() => _ErwachsenenSperreDialogState();
}

class _ErwachsenenSperreDialogState extends State<ErwachsenenSperreDialog>
    with SingleTickerProviderStateMixin {
  late final SperreLogik _logik = SperreLogik(rng: widget.rng);
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.sperreShakeDauer,
  );

  /// Falsche Aufgabe und Antwort, die während des Schüttelns noch stehen;
  /// `null` = kein Schütteln.
  String? _alteAufgabe;
  String? _alteAntwort;

  /// Feedback nach einer falschen Antwort; `null` = Hinweis des Aufrufers.
  String? _feedback;

  /// Das Schütteln läuft nur, wenn das System Animationen erlaubt.
  bool get _animiert => !MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _shake.addStatusListener(_onShakeStatus);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _onShakeStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    // Schütteln vorbei: die neue Aufgabe (Logik hat sie schon) erscheint.
    setState(() {
      _alteAufgabe = null;
      _alteAntwort = null;
    });
  }

  void _tippeZiffer(int z) => setState(() => _logik.tippeZiffer(z));

  void _loescheZiffer() => setState(() => _logik.loescheZiffer());

  void _schliessen() => Navigator.of(context).pop(false);

  void _bestatigen() {
    if (!_logik.hatEingabe) return;
    final alteAufgabe = _logik.aufgabe.text;
    final alteAntwort = _logik.anzeige;
    switch (_logik.bestatigen()) {
      case SperrePruefung.richtig:
        Navigator.of(context).pop(true);
      case SperrePruefung.abgebrochen:
        Navigator.of(context).pop(false);
      case SperrePruefung.falsch:
        setState(() {
          _feedback = SperreTexte.feedback(_logik.restlicheVersuche);
          if (_animiert) {
            _alteAufgabe = alteAufgabe;
            _alteAntwort = alteAntwort;
            _shake.forward(from: 0);
          }
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final karte = BorderRadius.circular(BilderbuchRadien.sperreKarte);
    final schuettelt = _alteAufgabe != null;
    return Dialog(
      key: SperreKeys.dialog,
      backgroundColor: BilderbuchFarben.karte,
      insetPadding: const EdgeInsets.all(BilderbuchMasse.sperreAussen),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BilderbuchRadien.sperreDialog),
      ),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(
        maxWidth: BilderbuchMasse.sperreBreite,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BilderbuchMasse.sperreInnen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kopfzeile(),
            const SizedBox(height: BilderbuchMasse.sperreLuecke),
            _hinweis(),
            const SizedBox(height: BilderbuchMasse.sperreLuecke),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: BilderbuchMasse.sperreInnen,
                vertical: BilderbuchMasse.sperreLuecke,
              ),
              decoration: BoxDecoration(
                color: BilderbuchFarben.lilaHell,
                borderRadius: karte,
              ),
              child: Text(
                _alteAufgabe ?? _logik.aufgabe.text,
                key: SperreKeys.aufgabe,
                textAlign: TextAlign.center,
                style: BilderbuchSchrift.sperreAufgabe,
              ),
            ),
            const SizedBox(height: BilderbuchMasse.sperreLuecke),
            _antwortzeile(karte, schuettelt),
            const SizedBox(height: BilderbuchMasse.sperreLuecke),
            _ziffernblock(karte),
            const SizedBox(height: BilderbuchMasse.sperreLuecke),
            FilledButton(
              key: SperreKeys.bestatigen,
              onPressed: _logik.hatEingabe ? _bestatigen : null,
              style: FilledButton.styleFrom(
                backgroundColor: BilderbuchFarben.lila,
                foregroundColor: BilderbuchFarben.karte,
                disabledBackgroundColor: BilderbuchFarben.lilaHell,
                disabledForegroundColor: BilderbuchFarben.ink2,
                minimumSize: const Size.fromHeight(
                  BilderbuchMasse.sperreKnopfHoehe,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: BilderbuchMasse.sperreLuecke,
                ),
                shape: RoundedRectangleBorder(borderRadius: karte),
                textStyle: BilderbuchSchrift.sperreKnopf,
              ),
              child: Text(SperreTexte.bestatigen),
            ),
          ],
        ),
      ),
    );
  }

  /// Schloss (24 dp) und Titel, rechts Schließen (X, 48 × 48 dp).
  Widget _kopfzeile() {
    return Row(
      children: [
        const Icon(
          Icons.lock_outline,
          size: BilderbuchMasse.sperreSchloss,
          color: BilderbuchFarben.ink2,
        ),
        const SizedBox(width: BilderbuchMasse.sperreLuecke),
        Expanded(
          child: Text(
            SperreTexte.titel,
            style: BilderbuchSchrift.sperreTitel,
          ),
        ),
        IconButton(
          key: SperreKeys.schliessen,
          tooltip: SperreTexte.schliessen,
          onPressed: _schliessen,
          icon: const Icon(Icons.close),
          constraints: const BoxConstraints.tightFor(
            width: BilderbuchMasse.sperreIkonKnopf,
            height: BilderbuchMasse.sperreIkonKnopf,
          ),
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }

  /// Hinweiszeile: Feedback nach einer falschen Antwort, sonst der Hinweis
  /// des Aufrufers. Mindestens zwei Zeilen hoch, damit der Dialog bei einem
  /// Feedback nicht springt.
  Widget _hinweis() {
    final stil = BilderbuchSchrift.sperreHinweis;
    final text = _feedback ?? widget.hinweis ?? '';
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: (stil.fontSize ?? 0) * (stil.height ?? 1) * 2,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: stil,
        ),
      ),
    );
  }

  /// Anzeigefeld (2 dp Rand, im Fehlerzustand rot) mit der getippten Zahl
  /// oder „—“; schüttelt sich nach einer falschen Antwort einmal. Rechts
  /// daneben Löschen (48 × 48 dp).
  Widget _antwortzeile(BorderRadius karte, bool schuettelt) {
    final anzeige = _alteAntwort ?? _logik.anzeige;
    return Row(
      children: [
        Expanded(
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final t = _shake.value;
              final versatz = schuettelt
                  ? math.sin(t * math.pi * 2 * BilderbuchMasse.sperreShakeSchwingungen) *
                        BilderbuchMasse.sperreShakeAmplitude *
                        (1 - t)
                  : 0.0;
              return Transform.translate(offset: Offset(versatz, 0), child: child);
            },
            child: Container(
              height: BilderbuchMasse.sperreZifferHoehe,
              decoration: BoxDecoration(
                color: BilderbuchFarben.karte,
                borderRadius: karte,
                border: Border.all(
                  color: schuettelt
                      ? BilderbuchFarben.koralle
                      : BilderbuchFarben.zaehlerRand,
                  width: BilderbuchMasse.sperreRand,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                anzeige,
                key: SperreKeys.antwort,
                textAlign: TextAlign.center,
                style: BilderbuchSchrift.sperreAntwort.copyWith(
                  color: anzeige == SperreLogik.platzhalter
                      ? BilderbuchFarben.ink2
                      : null,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: BilderbuchMasse.sperreLuecke),
        IconButton(
          key: SperreKeys.zurueck,
          tooltip: SperreTexte.zifferLoeschen,
          onPressed: _loescheZiffer,
          icon: const Icon(Icons.backspace_outlined),
          constraints: const BoxConstraints.tightFor(
            width: BilderbuchMasse.sperreIkonKnopf,
            height: BilderbuchMasse.sperreIkonKnopf,
          ),
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }

  /// Ziffernblock: 3 × 3 mit 1–9 (je 72 dp hoch), darunter mittig die 0.
  Widget _ziffernblock(BorderRadius karte) {
    Widget taste(int z) => Semantics(
      button: true,
      label: '$z',
      child: Material(
        color: BilderbuchFarben.elternSegmentAus,
        borderRadius: karte,
        child: InkWell(
          key: SperreKeys.ziffer(z),
          borderRadius: karte,
          onTap: () => _tippeZiffer(z),
          child: SizedBox(
            height: BilderbuchMasse.sperreZifferHoehe,
            child: Center(
              child: Text('$z', style: BilderbuchSchrift.sperreZiffer),
            ),
          ),
        ),
      ),
    );
    const luecke = SizedBox(width: BilderbuchMasse.sperreZifferGap);
    Widget zeile(List<Widget> zellen) => Row(
      children: [
        for (var i = 0; i < zellen.length; i++) ...[
          if (i > 0) luecke,
          Expanded(child: zellen[i]),
        ],
      ],
    );
    // Die 0 steht mittig unter der 8: leere Zellen links und rechts halten
    // die drei Spalten des Rasters stabil.
    const leer = SizedBox.shrink();
    final nullTaste = taste(0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var reihe = 0; reihe < 3; reihe++) ...[
          if (reihe > 0)
            const SizedBox(height: BilderbuchMasse.sperreZifferGap),
          zeile(List<Widget>.generate(3, (i) => taste(reihe * 3 + i + 1))),
        ],
        const SizedBox(height: BilderbuchMasse.sperreZifferGap),
        zeile(<Widget>[leer, nullTaste, leer]),
      ],
    );
  }
}
