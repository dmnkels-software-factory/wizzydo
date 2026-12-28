import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../app_theme.dart';
import '../ui/widgets/skala.dart';
import '../vorlesen/vorlese_meldung.dart';

/// Läuft ein Hinweis-Banner gerade, und mit welchem Text?
///
/// Der Screen besitzt eine Instanz (mit `TickerProvider`), lauscht auf sie
/// (`addListener` → `setState`) und baut [HinweisBanner] nur, solange
/// [sichtbar] gilt. [zeigen] startet die Bewegung von vorn – jede neue
/// Eingabe ersetzt den laufenden Hinweis; [beenden] entfernt ihn sofort
/// (neues Geld auf dem Tisch, gelöster Auftrag, Rundenende).
///
/// Kein Timer, kein Dauerticker: Ein einzelner [AnimationController] läuft
/// über Einblenden (200 ms), Halt (3 s) und Ausblenden (200 ms) und stoppt
/// danach von selbst (Entwurf Abschnitt 6). In Tests läuft er mit
/// `tester.pump(...)` über die Fake-Zeit.
class HinweisBannerSteuerung extends ChangeNotifier {
  HinweisBannerSteuerung({required TickerProvider vsync})
    : _controller = AnimationController(vsync: vsync, duration: gesamtDauer) {
    _controller.addStatusListener(_onStatus);
  }

  /// Einblenden (200 ms) + Halt (3 s) + Ausblenden (200 ms).
  static const Duration gesamtDauer = Duration(milliseconds: 3400);

  final AnimationController _controller;

  /// Deckkraft: 0 → 1 beim Einblenden, hält, 1 → 0 beim Ausblenden.
  late final Animation<double> deckkraft = _controller.drive(
    TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: BilderbuchMasse.hinweisBannerEinblenden.inMilliseconds
            .toDouble(),
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1),
        weight: BilderbuchMasse.hinweisBannerDauer.inMilliseconds.toDouble(),
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 0),
        weight: BilderbuchMasse.hinweisBannerAusblenden.inMilliseconds
            .toDouble(),
      ),
    ]),
  );

  /// Größe: 0,92 → 1,0 beim Einblenden, danach unverändert (das Ausblenden
  /// ist reines Fade).
  late final Animation<double> groesse = _controller.drive(
    TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: BilderbuchMasse.hinweisBannerSkalaVon,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: BilderbuchMasse.hinweisBannerEinblenden.inMilliseconds
            .toDouble(),
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1),
        weight:
            (BilderbuchMasse.hinweisBannerDauer.inMilliseconds +
                    BilderbuchMasse.hinweisBannerAusblenden.inMilliseconds)
                .toDouble(),
      ),
    ]),
  );

  String? _text;

  /// Angezeigter Satz; `null`, solange kein Banner läuft.
  String? get text => _text;

  /// Ob der Screen gerade ein Banner baut.
  bool get sichtbar => _text != null;

  /// Zeigt [text] – von vorn, auch wenn schon ein Banner lief.
  void zeigen(String text) {
    _text = text;
    _controller.forward(from: 0);
    notifyListeners();
  }

  /// Entfernt das Banner sofort (neue Eingabe, gelöster Auftrag, Rundenende).
  void beenden() {
    if (_text == null) return;
    _text = null;
    _controller.stop();
    notifyListeners();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _text = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

/// Gemeinsames Hinweis-Banner der Mathe-Spiele (Issue 86, Entwurf Abschnitt
/// 5): ein Hinweis, **keine** Fehlerreaktion – hellgelbes Rechteck
/// (Radius 24), links ein Kreis mit weißer Glühbirne (für Nichtleser), der
/// Satz in Fredoka 600/22 zentriert, weicher Schatten. Es blockiert nichts
/// ([IgnorePointer]): Das Kind spielt weiter, jeder Tipp geht hindurch.
///
/// Der Screen setzt es 24 dp über dem „Bezahlen“-Knopf bzw. der Optionsreihe
/// (24 dp Seitenrand) und legt die Bewegung über [HinweisBannerSteuerung]
/// an ([deckkraft], [groesse]). Der Text wird wie jeder Hinweis vorgelesen
/// (AP2, [VorleseMeldung]); ohne VorleseScope passiert nichts.
class HinweisBanner extends StatelessWidget {
  const HinweisBanner({
    super.key = HinweisBanner.schluessel,
    required this.text,
    required this.deckkraft,
    required this.groesse,
  });

  /// Key des Banners für Tests (Typ und Key sind in beiden Spielen gleich,
  /// nur der Text unterscheidet die Fälle).
  static const Key schluessel = ValueKey<String>('hinweis_banner');

  /// Der Hinweis-Satz (höchstens 8 Wörter, maximal 2 Zeilen).
  final String text;

  /// Deckkraft 0…1 ([HinweisBannerSteuerung.deckkraft]).
  final Animation<double> deckkraft;

  /// Größe 0,92…1 ([HinweisBannerSteuerung.groesse]).
  final Animation<double> groesse;

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[deckkraft, groesse]),
        builder: (context, _) => Opacity(
          opacity: deckkraft.value,
          child: Transform.scale(
            scale: groesse.value,
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: BilderbuchMasse.hinweisBannerPaddingVertikal * skala,
                horizontal:
                    BilderbuchMasse.hinweisBannerPaddingHorizontal * skala,
              ),
              decoration: BoxDecoration(
                color: BilderbuchFarben.hinweisBanner,
                borderRadius: BorderRadius.circular(
                  BilderbuchMasse.hinweisBannerRadius * skala,
                ),
                boxShadow: BilderbuchSchatten.hinweisBanner,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: BilderbuchMasse.hinweisBannerKreis * skala,
                    height: BilderbuchMasse.hinweisBannerKreis * skala,
                    decoration: const BoxDecoration(
                      color: BilderbuchFarben.hinweisBannerKreis,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.lightbulb,
                        size: BilderbuchMasse.hinweisBannerIcon * skala,
                        color: BilderbuchFarben.karte,
                      ),
                    ),
                  ),
                  SizedBox(width: BilderbuchMasse.hinweisBannerGap * skala),
                  Flexible(
                    child: VorleseMeldung(
                      text: text,
                      child: Text(
                        text,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: skaliertext(
                          context,
                          BilderbuchSchrift.hinweisBanner,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
