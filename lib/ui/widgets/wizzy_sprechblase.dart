import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app_theme.dart';
import '../../runtime_env.dart';
import '../../vorlesen/vorlese_scope.dart';
import '../../vorlesen/vorlese_steuerung.dart';
import 'hintergrund.dart';
import 'ink_flaeche.dart';
import 'skala.dart';

/// Wizzy-Sprechblase (Konvention „Wizzy-Sprechblase“): Wizzy links (170 dp
/// hoch, im Stickerbuch 120 über [hoehe]), rechts die weiße Blase (Radius 28,
/// Nunito 800/26) mit dem Lautsprecher-Kreis in Lila-Hell. Tippen auf die
/// Blase ruft [onSprechen] aus („Tippen wiederholt die Ansage“). [jubel]
/// zeigt die jubelnde Wizzy.
///
/// Touch-Ziel: die ganze Blase, mindestens 72 dp hoch.
///
/// AP2 „Vorlesen“: Die Blase ist der Vorlese-Knopf. Ihr Text wird beim
/// Erscheinen, bei Textwechsel und beim Wieder-Sichtbar-Werden der
/// [VorleseSteuerung] gemeldet (automatisch vorgelesen, [vorleseArt] regelt
/// den Vorrang); ein Tipp stoppt die laufende Wiedergabe und spielt denselben
/// Text erneut ab. Während Wizzy spricht, pulsiert der Lautsprecher-Kreis
/// sanft (Maßstab 1,0 → 1,06, 1,2 s hin und her – nicht unter `flutter test`
/// und nicht bei abgeschalteten Animationen, sonst ruht er). Ohne
/// [VorleseScope] (isolierte Tests) bleibt alles wie zuvor.
class WizzySprechblase extends StatefulWidget {
  const WizzySprechblase({
    super.key,
    required this.text,
    this.textSpan,
    this.onSprechen,
    this.jubel = false,
    this.id = 'sprechblase',
    this.hoehe = BilderbuchMasse.wizzyHoehe,
    this.blaseKey,
    this.textKey,
    this.vorleseArt = VorleseArt.sprechblase,
  });

  /// Der Satz als Klartext (Semantik: „Wizzy sagt: …“).
  final String text;

  /// Satz mit hervorgehobenen Worten (Entwurf 06_mathe_markt: Waren in
  /// Lila-Dunkel) – `null` zeigt [text] flach.
  final InlineSpan? textSpan;

  final VoidCallback? onSprechen;
  final bool jubel;

  /// Key-Endung der Blase (`touch-<id>`).
  final String id;

  /// Höhe von Wizzy in Entwurfsgröße (Standard 170; wird skaliert).
  final double hoehe;

  /// Zusätzlicher Key um die Blase (umschließt das Touch-Ziel), damit ein
  /// Screen den Satz unter seinem eigenen Key findet.
  final Key? blaseKey;

  /// Zusätzlicher Key am Satz-Text (z. B. die Lob-Zeile des Mathe-Markts,
  /// die statt des Satzes in der Blase steht).
  final Key? textKey;

  /// Art des Texts für den Vorrang unter den Meldungen eines Frames
  /// (Standard Sprechblase; der Mathe-Markt meldet seinen Auftrag als
  /// Aufgabe).
  final VorleseArt vorleseArt;

  /// Amplitude des Pulsierens (Maßstab 1,0 → 1,06).
  static const double pulsAmplitude = 0.06;

  /// Dauer des Pulsierens hin und her.
  static const Duration pulsDauer = Duration(milliseconds: 1200);

  @override
  State<WizzySprechblase> createState() => _WizzySprechblaseState();
}

class _WizzySprechblaseState extends State<WizzySprechblase>
    with SingleTickerProviderStateMixin {
  VorleseSteuerung? _steuerung;

  /// Ob das Pulsieren laufen darf: nicht unter `flutter test` (ein endloser
  /// Ticker ließe `pumpAndSettle` nie zur Ruhe kommen) und nicht, wenn das
  /// System Animationen abschaltet.
  bool _pulsErlaubt = false;

  /// Pulsieren des Lautsprecher-Kreises (0 = ruhig, 1 = voll).
  late final AnimationController _puls = AnimationController(
    vsync: this,
    duration: WizzySprechblase.pulsDauer ~/ 2,
  );
  late final CurvedAnimation _pulsKurve = CurvedAnimation(
    parent: _puls,
    curve: Curves.easeInOut,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _steuerungWechsel(VorleseScope.maybeOf(context));
    _pulsErlaubt = !isRunningInTest && !MediaQuery.disableAnimationsOf(context);
    if (vorleseSichtbar(context)) _melden();
    _syncPuls();
  }

  @override
  void didUpdateWidget(WizzySprechblase alt) {
    super.didUpdateWidget(alt);
    _steuerungWechsel(VorleseScope.maybeOf(context));
    if (alt.text != widget.text || alt.vorleseArt != widget.vorleseArt) {
      if (vorleseSichtbar(context)) _melden();
    }
    _syncPuls();
  }

  @override
  void dispose() {
    // Die Blase verschwindet: Ihr Satz ist nicht mehr der aktuelle Text
    // (erscheint er später wieder, liest die Steuerung ihn erneut).
    _steuerung?.vergessen(widget.text);
    _steuerung?.removeListener(_syncPuls);
    _pulsKurve.dispose();
    _puls.dispose();
    super.dispose();
  }

  void _steuerungWechsel(VorleseSteuerung? neu) {
    if (identical(neu, _steuerung)) return;
    _steuerung?.removeListener(_syncPuls);
    _steuerung = neu;
    neu?.addListener(_syncPuls);
  }

  void _melden() {
    if (widget.text.isEmpty) return;
    _steuerung?.melden(widget.text, art: widget.vorleseArt);
  }

  void _wiederholen() {
    widget.onSprechen?.call();
    if (widget.text.isEmpty) return;
    _steuerung?.melden(widget.text, art: widget.vorleseArt, erzwingen: true);
  }

  /// Pulsieren nur, wenn Wizzy gerade diesen Satz spricht.
  bool get _pulsiert {
    final steuerung = _steuerung;
    return _pulsErlaubt &&
        steuerung != null &&
        steuerung.spricht &&
        steuerung.aktuell == widget.text;
  }

  void _syncPuls() {
    if (!mounted) return;
    if (_pulsiert) {
      if (!_puls.isAnimating) _puls.repeat(reverse: true);
    } else if (_puls.isAnimating) {
      _puls
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    final wizzyHoehe = widget.hoehe * skala;
    final radius = BorderRadius.circular(BilderbuchRadien.blase * skala);
    final stil = skaliertext(context, BilderbuchSchrift.blase);
    final span = widget.textSpan;
    final inhalt = span == null
        ? Text(widget.text, key: widget.textKey, style: stil)
        : Text.rich(
            TextSpan(style: stil, children: [span]),
            key: widget.textKey,
          );
    // Ohne Aktion (kein [onSprechen], keine Steuerung) bleibt die Blase
    // statisch wie zuvor.
    final tippbar = widget.onSprechen != null || _steuerung != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Breite des Satz-Textes in der Blase (für die Messung der Zeilen).
        final textBreite =
            constraints.maxWidth -
            2 * BilderbuchMasse.wizzyZeilePadding * skala -
            wizzyHoehe * BilderbuchMasse.wizzyVerhaeltnis -
            6 * skala -
            2 * BilderbuchMasse.blasePaddingHorizontal * skala -
            BilderbuchMasse.blaseGap * skala -
            BilderbuchMasse.lautKreis * skala;
        final paddingVertikal = _blasePaddingVertikal(
          context,
          textBreite,
          stil,
        );
        final blase = Semantics(
          button: tippbar,
          label: 'Wizzy sagt: ${widget.text}',
          child: KeyedSubtree(
            key: widget.blaseKey,
            child: InkFlaeche(
              key: touchKey(widget.id),
              onTap: tippbar ? _wiederholen : null,
              borderRadius: radius,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: BilderbuchMasse.touchMin,
                ),
                padding: EdgeInsets.symmetric(
                  vertical: paddingVertikal,
                  horizontal: BilderbuchMasse.blasePaddingHorizontal * skala,
                ),
                decoration: BoxDecoration(
                  color: BilderbuchFarben.karte,
                  borderRadius: radius,
                  boxShadow: BilderbuchSchatten.blase,
                ),
                child: Row(
                  children: [
                    Expanded(child: inhalt),
                    SizedBox(width: BilderbuchMasse.blaseGap * skala),
                    // Lautsprecher-Kreis: pulsiert, während Wizzy spricht.
                    AnimatedBuilder(
                      animation: _pulsKurve,
                      builder: (context, kind) => Transform.scale(
                        scale:
                            1 + WizzySprechblase.pulsAmplitude * _pulsKurve.value,
                        child: kind,
                      ),
                      child: Container(
                        width: BilderbuchMasse.lautKreis * skala,
                        height: BilderbuchMasse.lautKreis * skala,
                        decoration: const BoxDecoration(
                          color: BilderbuchFarben.lilaHell,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.volume_up,
                            size: BilderbuchMasse.lautIcon * skala,
                            color: BilderbuchFarben.lila,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BilderbuchMasse.wizzyZeilePadding * skala,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              BilderbuchBild(
                widget.jubel
                    ? BilderbuchAssets.wizzyJubel
                    : BilderbuchAssets.wizzy,
                hoehe: wizzyHoehe,
              ),
              SizedBox(width: 6 * skala),
              // Zipfel der Blase: gedrehtes Quadrat, links unten.
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: wizzyHoehe * BilderbuchMasse.blaseUeberBoden,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: -12 * skala,
                        bottom: 26 * skala,
                        child: Transform.rotate(
                          angle: 0.785398,
                          child: Container(
                            width: 22 * skala,
                            height: 22 * skala,
                            color: BilderbuchFarben.karte,
                          ),
                        ),
                      ),
                      blase,
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Innenabstand der Blase oben und unten: 20 im Entwurf. Die Blase endet
  /// 32 % der Wizzy-Höhe über der Unterkante der Zeile; würde ein langer
  /// Satz (drei Zeilen) sie darüber hinaus wachsen lassen, schrumpft der
  /// Innenabstand, bis die Zeile so hoch bleibt wie Wizzy (mindestens 4 dp).
  double _blasePaddingVertikal(
    BuildContext context,
    double textBreite,
    TextStyle stil,
  ) {
    final skala = BilderbuchSkala.of(context);
    final voll = BilderbuchMasse.blasePaddingVertikal * skala;
    if (!textBreite.isFinite || textBreite <= 0) return voll;
    final span = widget.textSpan;
    final text = span == null
        ? TextSpan(text: widget.text, style: stil)
        : TextSpan(style: stil, children: [span]);
    final maler = TextPainter(
      text: text,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: textBreite);
    final textHoehe = maler.height;
    maler.dispose();
    final zeilenHoehe = widget.hoehe * skala;
    final rest =
        zeilenHoehe * (1 - BilderbuchMasse.blaseUeberBoden) - textHoehe;
    if (rest >= 2 * voll) return voll;
    return math.max(4 * skala, rest / 2);
  }
}
