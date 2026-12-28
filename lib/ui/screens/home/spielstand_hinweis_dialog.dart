import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app_theme.dart';
import '../../../fehlerberichte/sentry_optionen.dart' show WeltNeutraleRouten;
import '../../../progress/ladefehler.dart' show LadeErgebnis, SitzungsModus;
import '../../../vorlesen/vorlese_meldung.dart';
import '../../widgets/skala.dart' show touchKey;

/// Texte des Hinweis-Dialogs beim Start (Issue #87 AP2, Entwurf Abschnitt 4):
/// kindgerecht, kein Fachwort wie „Migration“ oder „Datenbank“, kurzer
/// tröstlicher Satz mit einer einzigen Botschaft – der Schatz ist sicher.
class SpielstandHinweisTexte {
  SpielstandHinweisTexte._();

  static const String titel = 'Oh, hoppla!';

  /// Der Satz unter dem Titel; er wird vorgelesen (AP2 Vorlesen).
  static const String satz =
      'Heute konnte dein Spiel nicht richtig geladen werden. '
      'Keine Sorge – deine Sticker und deine Welt sind noch da! '
      'Du kannst trotzdem schon spielen.';

  static const String weiter = 'Weiter';

  /// Semantik der Abdunkelung (nur Bedienhilfen; ein Tipp darauf schließt
  /// den Dialog nicht).
  static const String deckelSemantik = 'Hinweis „Oh, hoppla!“ – Weiter unten';
}

/// Feste Keys des Hinweis-Dialogs (Abnahmetests bauen darauf): `dialog` auf
/// der Karte, `titel`/`satz` auf den Text-Widgets, `weiter` auf der
/// Touch-Fläche des Knopfs (Projekt-Präfix `touch-`).
class SpielstandHinweisKeys {
  SpielstandHinweisKeys._();

  static const Key dialog = ValueKey<String>('spielstand_hinweis');
  static const Key titel = ValueKey<String>('spielstand_hinweis_titel');
  static const Key satz = ValueKey<String>('spielstand_hinweis_text');
  static final Key weiter = touchKey('spielstand-hinweis-weiter');
}

/// Öffnet den Hinweis-Dialog modal über dem Startbildschirm und endet, sobald
/// er geschlossen ist – durch „Weiter“ oder die Zurück-Taste (beides wirkt
/// gleich: Bestätigen, damit kein Kind am Dialog festhängt). Ein Tipp neben
/// den Dialog schließt ihn nicht. Die Route trägt den weltneutralen Namen
/// [WeltNeutraleRouten.spielstandHinweis] (Navigations-Breadcrumb).
Future<void> zeigeSpielstandHinweis(BuildContext context) async {
  await Navigator.of(
    context,
    rootNavigator: true,
  ).push<void>(SpielstandHinweisRoute());
}

/// Anteil der Einblendzeit, in dem die Abdunkelung vollendet ist (200 von
/// 250 ms, Entwurf: „Overlay-Fade 200 ms“).
final double _deckelAnteil =
    BilderbuchMasse.hinweisDeckelEinblenden.inMilliseconds /
    BilderbuchMasse.hinweisEinblenden.inMilliseconds;

/// Route des Hinweis-Dialogs (Issue #87 AP2, Entwurf Abschnitt 5): modal,
/// nicht durch Antippen der Abdunkelung zu schließen; Einblenden 250 ms als
/// Fade plus Skala 0,92 → 1,0 (easeOutCubic), die Abdunkelung (Schwarz 35 %)
/// blendet in 200 ms ein; Ausblenden 150 ms. Keine Loop-, Blink- oder
/// Soundeffekte – `pumpAndSettle` kommt zur Ruhe.
class SpielstandHinweisRoute extends RawDialogRoute<void> {
  SpielstandHinweisRoute()
    : super(
        settings: const RouteSettings(
          name: WeltNeutraleRouten.spielstandHinweis,
        ),
        pageBuilder: (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) => const SpielstandHinweisDialog(),
        transitionBuilder: _uebergang,
        transitionDuration: BilderbuchMasse.hinweisEinblenden,
        barrierColor: BilderbuchFarben.hinweisDeckel,
        barrierDismissible: false,
        barrierLabel: SpielstandHinweisTexte.deckelSemantik,
      );

  @override
  Duration get reverseTransitionDuration =>
      BilderbuchMasse.hinweisAusblenden;

  /// Die Abdunkelung ist nach 200 ms vollständig, die Karte blendet über die
  /// ganzen 250 ms ein.
  @override
  Curve get barrierCurve => Interval(0, _deckelAnteil);

  static Widget _uebergang(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final kurve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: kurve,
      child: ScaleTransition(
        scale: Tween<double>(
          begin: BilderbuchMasse.hinweisSkalaVon,
          end: 1.0,
        ).animate(kurve),
        child: child,
      ),
    );
  }
}

/// Startbildschirm-Host des Hinweises (Issue #87 AP2): Läuft die Sitzung im
/// [SitzungsModus.mitHinweis] (sonstiger Ladefehler, z. B. eine
/// fehlgeschlagene Migration), erscheint der Startbildschirm ([child]) und
/// darüber nach dem ersten Frame **einmalig** der Hinweis-Dialog. In den
/// anderen Modi passiert nichts. Der Modus wechselt während der Sitzung
/// nicht – [ladeErgebnis] wird nur beim Einhängen gelesen.
class SpielstandHinweisBeimStart extends StatefulWidget {
  const SpielstandHinweisBeimStart({
    super.key,
    required this.ladeErgebnis,
    required this.child,
  });

  /// Ergebnis des Ladens vor dem Start; `null` = ohne Hinweis.
  final LadeErgebnis? ladeErgebnis;

  /// Der Startbildschirm (bleibt unverändert unter dem Dialog).
  final Widget child;

  @override
  State<SpielstandHinweisBeimStart> createState() =>
      _SpielstandHinweisBeimStartState();
}

class _SpielstandHinweisBeimStartState extends State<SpielstandHinweisBeimStart> {
  @override
  void initState() {
    super.initState();
    if (widget.ladeErgebnis?.modus != SitzungsModus.mitHinweis) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(zeigeSpielstandHinweis(context));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Hinweis-Dialog (Issue #87 AP2, Entwurf Abschnitt 4–5): weltneutral, weil
/// er vor der Weltwahl erscheint. Karte aus Creme-Weiß (Radius 28, weicher
/// Schatten, Breite min(70 % der Bildschirmbreite, 480), Innenabstand 24)
/// mit der Schatztruhe (120, aus Flutter-Primitiven – trägt die Botschaft
/// „dein Schatz ist sicher“ auch ohne Lesekenntnis), dem Titel „Oh, hoppla!“
/// (Fredoka 700/30), dem Satz (Nunito 700/20, Zeilenhöhe 1,4, zentriert,
/// wird vorgelesen) und dem Knopf „Weiter“ (64 hoch, Radius 18, über die
/// volle Kartenbreite; Touch-Fläche 72). Der Inhalt ist bei kleiner Fläche
/// scrollbar.
///
/// Die Route ist ein `RawDialogRoute` ohne `Scaffold`: Ohne eigenes
/// `Material` erbten die Texte den Fehler-Textstil, den `MaterialApp` als
/// `DefaultTextStyle` setzt (gelb, doppelt unterstrichen) – die Text-Stile
/// der Tokens überschreiben nur Schrift, Größe, Gewicht und Farbe, nicht
/// die Dekoration. Das transparente `Material` setzt den Textstil des
/// Themas, so wie es `Dialog` tut, und malt nichts.
class SpielstandHinweisDialog extends StatelessWidget {
  const SpielstandHinweisDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final breite = math.min(
      MediaQuery.sizeOf(context).width * BilderbuchMasse.hinweisBreitenAnteil,
      BilderbuchMasse.hinweisBreiteMax,
    );
    final radius = BorderRadius.circular(BilderbuchRadien.hinweisKarte);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BilderbuchMasse.hinweisAussen),
          child: Center(
            child: SingleChildScrollView(
              child: Container(
                key: SpielstandHinweisKeys.dialog,
                width: breite,
                padding: const EdgeInsets.all(BilderbuchMasse.hinweisInnen),
                decoration: BoxDecoration(
                  color: BilderbuchFarben.hinweisKarte,
                  borderRadius: radius,
                  boxShadow: BilderbuchSchatten.hinweisKarte,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Center(
                      child: SizedBox.square(
                        dimension: BilderbuchMasse.hinweisIllustration,
                        child: CustomPaint(painter: _TruhenMaler()),
                      ),
                    ),
                    const SizedBox(height: BilderbuchMasse.hinweisTitelAbstand),
                    const Text(
                      SpielstandHinweisTexte.titel,
                      key: SpielstandHinweisKeys.titel,
                      textAlign: TextAlign.center,
                      style: BilderbuchSchrift.hinweisTitel,
                    ),
                    const SizedBox(height: BilderbuchMasse.hinweisTextAbstand),
                    const VorleseMeldung(
                      text: SpielstandHinweisTexte.satz,
                      child: Text(
                        SpielstandHinweisTexte.satz,
                        key: SpielstandHinweisKeys.satz,
                        textAlign: TextAlign.center,
                        style: BilderbuchSchrift.hinweisText,
                      ),
                    ),
                    const SizedBox(height: BilderbuchMasse.hinweisKnopfAbstand),
                    _WeiterKnopf(
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Knopf „Weiter“ des Hinweis-Dialogs: sichtbar 64 hoch (Radius 18, Gelb,
/// Text Dunkelbraun, Fredoka 700/24) über die volle Kartenbreite, Druck-
/// Rückmeldung als Skala 0,97 (100 ms). Die Touch-Fläche ist
/// [BilderbuchMasse.touchMin] hoch (Konvention: nie unter 72 dp) – der
/// sichtbare Knopf sitzt darin mittig.
class _WeiterKnopf extends StatefulWidget {
  const _WeiterKnopf({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_WeiterKnopf> createState() => _WeiterKnopfState();
}

class _WeiterKnopfState extends State<_WeiterKnopf> {
  bool _gedrueckt = false;

  void _druecken(bool gedrueckt) {
    if (mounted && _gedrueckt != gedrueckt) {
      setState(() => _gedrueckt = gedrueckt);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: SpielstandHinweisTexte.weiter,
      child: GestureDetector(
        key: SpielstandHinweisKeys.weiter,
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => _druecken(true),
        onTapUp: (_) => _druecken(false),
        onTapCancel: () => _druecken(false),
        child: SizedBox(
          height: BilderbuchMasse.touchMin,
          child: Center(
            child: AnimatedScale(
              scale: _gedrueckt ? BilderbuchMasse.hinweisDruckSkala : 1.0,
              duration: BilderbuchMasse.hinweisDruckDauer,
              curve: Curves.easeOut,
              child: Container(
                height: BilderbuchMasse.hinweisKnopfHoehe,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: BilderbuchFarben.hinweisKnopf,
                  borderRadius: BorderRadius.circular(
                    BilderbuchRadien.hinweisKnopf,
                  ),
                ),
                child: const Text(
                  SpielstandHinweisTexte.weiter,
                  maxLines: 1,
                  style: BilderbuchSchrift.hinweisKnopf,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Schatztruhe der Illustration aus Flutter-Primitiven (Entwurf: Körper
/// Orange, Deckel Braun, Schloss/Stern Gelb; flach, ohne Umriss): ein
/// brauner gewölbter Deckel über dem orangenen Korpus mit zwei Brettern und
/// dem gelben Stern als Schloss auf der Fuge.
class _TruhenMaler extends CustomPainter {
  const _TruhenMaler();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / BilderbuchMasse.hinweisIllustration;
    final korper = Paint()..color = BilderbuchFarben.hinweisTruheKorper;
    final deckel = Paint()..color = BilderbuchFarben.hinweisTruheDeckel;
    final schloss = Paint()..color = BilderbuchFarben.hinweisTruheSchloss;
    final brett = Paint()
      ..color = BilderbuchFarben.hinweisTruheDeckel.withValues(alpha: 0.22)
      ..strokeWidth = 2 * s
      ..style = PaintingStyle.stroke;

    // Korpus.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(12 * s, 52 * s, 96 * s, 54 * s),
        Radius.circular(10 * s),
      ),
      korper,
    );
    // Zwei Bretter.
    for (final x in const <double>[44, 76]) {
      canvas.drawLine(
        Offset(x * s, 64 * s),
        Offset(x * s, 98 * s),
        brett,
      );
    }
    // Gewölbter Deckel (oben stark, unten schwach gerundet).
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(12 * s, 22 * s, 96 * s, 34 * s),
        topLeft: Radius.circular(24 * s),
        topRight: Radius.circular(24 * s),
        bottomLeft: Radius.circular(4 * s),
        bottomRight: Radius.circular(4 * s),
      ),
      deckel,
    );
    // Stern als Schloss auf der Fuge.
    canvas.drawPath(_sternPfad(Offset(60 * s, 57 * s), 16 * s, 7 * s), schloss);
  }

  /// Fünfzackiger Stern um [mitte] mit Außenradius [aussen] und Innenradius
  /// [innen], erste Spitze oben.
  static Path _sternPfad(Offset mitte, double aussen, double innen) {
    final pfad = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? aussen : innen;
      final winkel = -math.pi / 2 + i * math.pi / 5;
      final punkt = mitte + Offset(
        math.cos(winkel) * radius,
        math.sin(winkel) * radius,
      );
      if (i == 0) {
        pfad.moveTo(punkt.dx, punkt.dy);
      } else {
        pfad.lineTo(punkt.dx, punkt.dy);
      }
    }
    return pfad..close();
  }

  @override
  bool shouldRepaint(covariant _TruhenMaler oldDelegate) => false;
}
