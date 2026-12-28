import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, InkWell;

import '../../../app_theme.dart';
import '../../widgets/skala.dart';

/// Antwort-Blase des Mathe-Markts (Entwurf 07_rechen_duell `.antwort` im
/// Duell-Stil, `screens.css` `.blasen .antwort`): weiße Pille, 128 hoch,
/// Radius 64, Unterrand 8 in F6F3FF-Rand plus weicher Schatten, die Zahl in
/// Fredoka 700/52 Tinte. Touch-Ziel mindestens 72 dp, Key
/// `touch-antwort-markt-<id>` (das Rechen-Duell seit AP7: `touch-<touchId>`);
/// beim Drücken schrumpft sie kurz. Eine falsche Antwort lässt die getippte
/// Blase freundlich orange wackeln – kein Rot, kein X, kein Abzug. Über
/// [enabled] reagiert sie nicht (kurzes Feiern, Runde vorbei).
class AntwortBlase extends StatefulWidget {
  const AntwortBlase({
    super.key,
    required this.id,
    required this.zahl,
    required this.fehlZaehler,
    required this.falschGetippt,
    required this.onTap,
    this.enabled = true,
    this.touchId,
  });

  /// Key-Endung (`touch-antwort-markt-<id>`).
  final String id;

  /// Key-Endung des Touch-Ziels; `null` → `antwort-markt-<id>`.
  final String? touchId;

  /// Ob die Blase antippt (false während des Feierns oder nach Rundenende).
  final bool enabled;

  final int zahl;

  /// Zähler der Fehlversuche der laufenden Aufgabe – jede Erhöhung startet
  /// das Wackeln der zuletzt getippten Blase neu.
  final int fehlZaehler;

  /// Ob diese Blase die zuletzt falsch Getippte war.
  final bool falschGetippt;

  final VoidCallback onTap;

  @override
  State<AntwortBlase> createState() => _AntwortBlaseState();
}

class _AntwortBlaseState extends State<AntwortBlase>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: BilderbuchMasse.antwortWobbleDauer,
  );

  bool _gedrueckt = false;

  @override
  void didUpdateWidget(AntwortBlase oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fehlZaehler > oldWidget.fehlZaehler && widget.falschGetippt) {
      _wobble.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skala = BilderbuchSkala.of(context);
    // Touch-Ziel: nie unter 72 dp, auch wenn der Rest skaliert.
    final hoehe = BilderbuchSkala.touchFuer(
      context,
      BilderbuchMasse.antwortBlasenHoehe,
    );
    final radius = BorderRadius.circular(BilderbuchRadien.antwortBlase * skala);
    return Semantics(
      button: true,
      label: 'Antwort ${widget.zahl}',
      child: AnimatedBuilder(
        animation: _wobble,
        builder: (context, _) {
          final t = _wobble.value;
          final aktiv = t > 0 && t < 1;
          final versatz = aktiv
              ? math.sin(
                      t *
                          BilderbuchMasse.antwortWobbleSchwingungen *
                          2 *
                          math.pi,
                    ) *
                    BilderbuchMasse.antwortWobbleAmplitude *
                    (1 - t) *
                    skala
              : 0.0;
          return Transform.translate(
            offset: Offset(versatz, 0),
            child: Transform.scale(
              scale: _gedrueckt ? BilderbuchMasse.antwortDruckSkala : 1,
              child: SizedBox(
                key: touchKey(widget.touchId ?? 'antwort-markt-${widget.id}'),
                height: hoehe,
                child: Material(
                  color: BilderbuchFarben.durchsichtig,
                  child: InkWell(
                    onTap: widget.enabled ? widget.onTap : null,
                    borderRadius: radius,
                    splashColor: BilderbuchFarben.lila.withValues(alpha: 0.12),
                    highlightColor: BilderbuchFarben.durchsichtig,
                    onHighlightChanged: (an) {
                      if (mounted) setState(() => _gedrueckt = an);
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: !widget.enabled
                            ? BilderbuchFarben.lilaHell
                            : aktiv
                            ? Color.lerp(
                                BilderbuchFarben.karte,
                                BilderbuchFarben.orange,
                                0.6 * (1 - t),
                              )
                            : BilderbuchFarben.karte,
                        borderRadius: radius,
                        boxShadow: BilderbuchSchatten.antwortBlase,
                      ),
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20 * skala),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${widget.zahl}',
                              maxLines: 1,
                              style: skaliertext(
                                context,
                                BilderbuchSchrift.antwortBlase,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
