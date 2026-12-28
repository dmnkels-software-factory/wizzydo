import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app_theme.dart';
import '../../../audio/tone_settings.dart';
import '../../widgets/skala.dart';
import 'eltern_keys.dart';

/// Regler des Eltern-Bereichs (Entwurf 11_eltern, `build.py` „regler“):
/// Beschriftung (Nunito 800/24, 150 breit), 18 Lücke, Bahn 18 hoch in
/// Lila-Hell mit Füllung in Lila bis zum Wert, Daumen 40 (weiß, weicher
/// Schatten) mittig auf der Bahn.
///
/// Die Zeile ist 72 dp hoch ([BilderbuchMasse.touchMin]) und die Bahn liegt
/// mittig darin – die ganze Bahn-Breite ist die Touch-Fläche (Key
/// `touch-eltern-<kanal>`). Tippen auf die Bahn und horizontales Ziehen
/// setzen den Wert; während der Bewegung ruft [onChanged] jeden Zwischenwert
/// ab (wirkt sofort am Ton), mit dem Loslassen folgt [onFertig] (speichern).
class ElternRegler extends StatefulWidget {
  const ElternRegler({
    super.key,
    required this.kanal,
    required this.label,
    required this.wert,
    required this.onChanged,
    required this.onFertig,
  });

  /// Kennung (`musik` bzw. `effekte`) für die Keys.
  final String kanal;

  /// Beschriftung links („Musik“, „Effekte“).
  final String label;

  /// Aktueller Wert 0–1 (aus dem Audio-Dienst).
  final double wert;

  /// Zwischenwert während einer Bewegung oder nach einem Tipp.
  final ValueChanged<double> onChanged;

  /// Ende der Bewegung (Loslassen, Tipp oder Bedienungshilfe).
  final VoidCallback onFertig;

  @override
  State<ElternRegler> createState() => _ElternReglerState();
}

class _ElternReglerState extends State<ElternRegler> {
  /// Wert während der Bewegung; `null` = der Dienst steht für die Anzeige.
  double? _zugWert;

  double get _anzeige => ToneSettings.klemme(_zugWert ?? widget.wert);

  void _setze(double dx, double bahnBreite) {
    final wert = ToneSettings.klemme(dx / bahnBreite);
    setState(() => _zugWert = wert);
    widget.onChanged(wert);
  }

  void _fertig() {
    setState(() => _zugWert = null);
    widget.onFertig();
  }

  void _schritt(double delta) {
    widget.onChanged(ToneSettings.klemme(_anzeige + delta));
    widget.onFertig();
  }

  @override
  Widget build(BuildContext context) {
    final s = BilderbuchSkala.of(context);
    final wert = _anzeige;
    final bahn = BilderbuchMasse.elternReglerBahnHoehe * s;
    final daumen = BilderbuchMasse.elternReglerDaumen * s;
    final ecken = BorderRadius.circular(BilderbuchRadien.elternReglerBahn * s);
    return Row(
      children: [
        SizedBox(
          width: BilderbuchMasse.elternReglerLabel * s,
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: skaliertext(context, BilderbuchSchrift.elternReglerLabel),
          ),
        ),
        SizedBox(width: BilderbuchMasse.elternReglerGap * s),
        Expanded(
          child: SizedBox(
            height: BilderbuchMasse.touchMin,
            child: Semantics(
              key: ElternKeys.regler(widget.kanal),
              slider: true,
              label: widget.label,
              value: '${ToneSettings.prozent(wert)} %',
              increasedValue:
                  '${ToneSettings.prozent(wert + BilderbuchMasse.elternReglerSchritt)} %',
              decreasedValue:
                  '${ToneSettings.prozent(wert - BilderbuchMasse.elternReglerSchritt)} %',
              onIncrease: () => _schritt(BilderbuchMasse.elternReglerSchritt),
              onDecrease: () => _schritt(-BilderbuchMasse.elternReglerSchritt),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bahnBreite = math.max(1.0, constraints.maxWidth);
                  return GestureDetector(
                    key: ElternKeys.reglerTouch(widget.kanal),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) =>
                        _setze(details.localPosition.dx, bahnBreite),
                    // Tipp: Wert setzen, dann wie beim Loslassen übernehmen.
                    onTap: _fertig,
                    // Die Fläche verliert die Geste (z. B. Ziehen am Sheet
                    // selbst): der Dienst steht wieder für die Anzeige.
                    onTapCancel: () => setState(() => _zugWert = null),
                    onHorizontalDragStart: (details) =>
                        _setze(details.localPosition.dx, bahnBreite),
                    onHorizontalDragUpdate: (details) =>
                        _setze(details.localPosition.dx, bahnBreite),
                    onHorizontalDragEnd: (_) => _fertig(),
                    onHorizontalDragCancel: _fertig,
                    child: Stack(
                      // Daumen (40 dp) sitzt zentriert auf den Bahn-Enden
                      // (0 % / 100 %): ohne Clip.none schneidet der Stack ihn
                      // dort exakt mittig ab (Hinweis Sichtprüfung PR #63).
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: bahn,
                          decoration: BoxDecoration(
                            color: BilderbuchFarben.lilaHell,
                            borderRadius: ecken,
                          ),
                          child: ClipRRect(
                            borderRadius: ecken,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: wert,
                                child: Container(
                                  color: BilderbuchFarben.lila,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: wert * bahnBreite - daumen / 2,
                          child: Container(
                            width: daumen,
                            height: daumen,
                            decoration: BoxDecoration(
                              color: BilderbuchFarben.karte,
                              shape: BoxShape.circle,
                              boxShadow: BilderbuchSchatten.reglerDaumen(s),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
