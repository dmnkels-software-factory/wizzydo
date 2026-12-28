import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../games/game_registry.dart';
import '../progress/progress_scope.dart';
import '../progress/progress_state.dart';

/// Finale Home-Spieleauswahl (N13, Entwurf Abschnitt 4): 2×2-Karten für die
/// vier Spiele (Puzzle + die drei Mathe-Spiele), je Piktogramm, animierte
/// Vorschau (4-Frame-Loop über 1,5 s) und Stern-Zähler des Spielfortschritts.
/// Die ganze Karte ist tappbar und ≥ 120 dp hoch (Entwurf: „ganze Karte
/// tappbar (≥120 dp hoch)“, UI-Minimum 48 dp).
///
/// Der Eintrag pro Spiel kommt aus der [GameDefinition]-Registrierung und wird
/// nach Sprachvariante gefiltert: DE zeigt alle vier Spiele, RU nur das
/// Puzzle (dessen Inhalte sprachneutral sind). Diese App ist die deutsche
/// Variante – eine RU-Variante existiert in dieser Codebasis nicht.
///
/// Das Puzzeln ist kein eigener Screen, sondern der erste Reiter der
/// [HomeShell]: Seine Karte wählt den Reiter; die drei Mathe-Spiele pusht die
/// Shell als Route.
class SpieleAuswahl extends StatelessWidget {
  const SpieleAuswahl({super.key, required this.onStart, this.variante});

  /// Wird mit der gewählten Spiel-Identität aufgerufen (Start des Spiels).
  final ValueChanged<SpielId> onStart;

  /// Sprachvariante der Auswahl (Standard: deutsch).
  final SpielVariante? variante;

  /// Karten-Höhe: deutlich über dem 48-dp-Minimum und über der 120-dp-Vorgabe
  /// des Entwurfs, damit Daumen die ganze Fläche treffen.
  static const double kartenHoehe = 124;

  @override
  Widget build(BuildContext context) {
    final spiele = GameDefinition.fuerVariante(variante ?? SpielVariante.de);
    // Zeilen zu je zwei Karten (DE: 2×2; der RU-Filter lieferte nur das
    // Puzzle – dann eine Zeile mit einer Karte).
    final zeilen = <Widget>[];
    for (var i = 0; i < spiele.length; i += 2) {
      if (i > 0) zeilen.add(const SizedBox(height: 8));
      zeilen.add(
        Row(
          children: [
            Expanded(
              child: _SpielKarte(
                spiel: spiele[i],
                onStart: () => onStart(spiele[i].id),
              ),
            ),
            if (i + 1 < spiele.length) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _SpielKarte(
                  spiel: spiele[i + 1],
                  onStart: () => onStart(spiele[i + 1].id),
                ),
              ),
            ],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: zeilen),
    );
  }
}

/// Eine Auswahl-Karte: Piktogramm + animierte Vorschau oben, Titel unten,
/// Stern-Zähler rechts. Ganze Fläche tappbar.
class _SpielKarte extends StatelessWidget {
  const _SpielKarte({required this.spiel, required this.onStart});

  final GameDefinition spiel;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        key: ValueKey<String>('home-${spiel.id.name}'),
        onTap: onStart,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: SizedBox(
          height: SpieleAuswahl.kartenHoehe,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Vorschau(spiel: spiel),
                    const Spacer(),
                    _SterneZaehler(spiel: spiel),
                  ],
                ),
                const Spacer(),
                // FittedBox statt fester Größe: Icon + längster Titel
                // („Zahlen-Schatzsuche“) passen auch in der schmalsten
                // Test-Schrift ohne Überlauf.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        spiel.icon,
                        size: 20,
                        color: spiel.farbe,
                        semanticLabel: '${spiel.titel} starten',
                      ),
                      const SizedBox(width: 6),
                      Text(
                        spiel.titel,
                        maxLines: 1,
                        style: AppTextStyles.label.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stern-Zähler einer Karte: wie viel vom Sammelfortschritt des Spiels schon
/// erreicht ist (Puzzle: gelöste Teile 0..15, Schatzsuche/Markt: Sticker-Motive
/// 0..4, Duell: Urkunden 0..4). Liegt kein [ProgressScope] an, zeigt er 0 –
/// die Karte funktioniert trotzdem.
class _SterneZaehler extends StatelessWidget {
  const _SterneZaehler({required this.spiel});

  final GameDefinition spiel;

  @override
  Widget build(BuildContext context) {
    final controller = ProgressScope.maybeOf(context);
    Widget chip(ProgressState state) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: spiel.farbe.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star,
            size: 16,
            color: AppColors.primary,
            semanticLabel: 'Stern-Fortschritt ${spiel.titel}',
          ),
          const SizedBox(width: 3),
          Text(
            '${_wert(state)}/${_max()}',
            style: AppTextStyles.label.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
    if (controller == null) return chip(const ProgressState());
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => chip(controller.state),
    );
  }

  int _wert(ProgressState state) => switch (spiel.id) {
    SpielId.puzzle => state.solvedPuzzles,
    SpielId.schatzsuche => state.schatzSticker,
    SpielId.markt => state.marktSticker,
    SpielId.duell => state.duellUrkunden,
  };

  int _max() => switch (spiel.id) {
    SpielId.puzzle => ProgressState.totalPuzzles,
    SpielId.schatzsuche => ProgressState.schatzStickerCount,
    SpielId.markt => ProgressState.marktStickerCount,
    SpielId.duell => ProgressState.duellUrkundenCount,
  };
}

/// Animierte Vorschau einer Karte: 4-Frame-Sprite-Loop über 1,5 s (375 ms je
/// Motiv), komplett zur Laufzeit gemalt – kein Asset, kein APK-Zuwachs,
/// deterministisch in Goldens (Frame = verstrichene Zeit modulo 1,5 s).
///
/// Respektiert `MediaQuery.disableAnimations` (Entwurf N13, Abschnitt 4):
/// Steht die System-Animation aus, friert die Vorschau auf Frame 0 ein und
/// der Ticker läuft gar nicht erst. Jede Vorschau liegt im eigenen
/// [RepaintBoundary], sodass die Loop nur ihre kleine Fläche neu malt.
class _Vorschau extends StatefulWidget {
  const _Vorschau({required this.spiel});

  final GameDefinition spiel;

  @override
  State<_Vorschau> createState() => _VorschauState();
}

class _VorschauState extends State<_Vorschau>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // didChangeDependencies (nicht initState): Der Schalter aus MediaQuery
    // ist erst hier lesbar – und Änderungen zur Laufzeit werden sofort
    // übernommen (Loop an/aus).
    if (MediaQuery.of(context).disableAnimations) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: const Size.square(46),
          painter: _VorschauPainter(
            vorschau: widget.spiel.vorschau,
            farbe: widget.spiel.farbe,
            frame: (_controller.value * 4).floor().clamp(0, 3),
          ),
        ),
      ),
    );
  }
}

/// Malt ein Vorschau-Motiv in Pose [frame] (0..3): Puzzlestück (tanzt und
/// dreht sich), Schatztruhe (öffnet sich, Münzen blitzen), Münzstapel (wächst
/// und glänzt), Drachenflamme (züngelt in vier Stufen).
class _VorschauPainter extends CustomPainter {
  const _VorschauPainter({
    required this.vorschau,
    required this.farbe,
    required this.frame,
  });

  final SpielVorschau vorschau;
  final Color farbe;
  final int frame;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    switch (vorschau) {
      case SpielVorschau.puzzlestueck:
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate((frame - 1.5) * 0.12);
        final hub = (frame == 1 || frame == 3) ? -2.0 : 0.0;
        _malPuzzlestueck(canvas, size.width * 0.66, hub);
        canvas.restore();
      case SpielVorschau.truhe:
        _malTruhe(canvas, size, frame);
      case SpielVorschau.muenzstapel:
        _malMuenzstapel(canvas, size, frame);
      case SpielVorschau.drachenflamme:
        _malFlamme(canvas, size, frame);
    }
  }

  void _malPuzzlestueck(Canvas canvas, double breite, double hub) {
    final radius = breite * 0.22;
    final rect = Rect.fromCenter(
      center: Offset(0, hub),
      width: breite,
      height: breite,
    );
    final koerper = Paint()
      ..style = PaintingStyle.fill
      ..color = farbe;
    final kontur = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(rrect, koerper);
    canvas.drawRRect(rrect, kontur);
    // Noppe oben + Tülle rechts, damit es als Puzzlestück lesbar bleibt.
    final noppe = Rect.fromCircle(
      center: Offset(0, rect.top),
      radius: breite * 0.16,
    );
    canvas.drawCircle(noppe.center, noppe.width / 2, koerper);
    canvas.drawCircle(noppe.center, noppe.width / 2, kontur);
    final stern = Rect.fromCircle(
      center: Offset(0, hub),
      radius: breite * 0.16,
    );
    _malStern(canvas, stern.center, stern.width / 2, Colors.white);
  }

  void _malTruhe(Canvas canvas, Size size, int frame) {
    final breite = size.width * 0.72;
    final links = size.center(Offset.zero).dx - breite / 2;
    final bodenOben = size.height * 0.62;
    final korpus = Rect.fromLTWH(links, bodenOben, breite, size.height * 0.24);
    final holz = Paint()..color = farbe;
    final gold = Paint()..color = AppColors.primary;
    final weiss = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white;
    // Korpus.
    canvas.drawRRect(
      RRect.fromRectAndRadius(korpus, const Radius.circular(4)),
      holz,
    );
    // Deckel kipmt mit dem Frame auf.
    final winkel = frame * 0.35;
    canvas.save();
    canvas.translate(links, bodenOben);
    canvas.rotate(-winkel);
    final deckel = Rect.fromLTWH(
      0,
      -size.height * 0.22,
      breite,
      size.height * 0.22,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(deckel, const Radius.circular(4)),
      holz,
    );
    canvas.restore();
    // Goldblick aus der Truhe, wächst mit öffnendem Deckel.
    if (frame > 0) {
      final blickHoehe = size.height * 0.08 * frame;
      final goldRect = Rect.fromLTWH(
        links + breite * 0.12,
        bodenOben - blickHoehe,
        breite * 0.76,
        blickHoehe,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(goldRect, const Radius.circular(3)),
        gold,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(korpus, const Radius.circular(4)),
      weiss,
    );
  }

  void _malMuenzstapel(Canvas canvas, Size size, int frame) {
    final muenzen = frame + 1;
    final radius = size.width * 0.2;
    final muenze = Paint()..color = AppColors.primary;
    final rand = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white;
    final basisY = size.height * 0.78;
    for (var i = 0; i < muenzen; i++) {
      final center = Offset(
        size.center(Offset.zero).dx + (i.isEven ? 0 : 1.5),
        basisY - i * (radius * 1.5),
      );
      canvas.drawCircle(center, radius, muenze);
      canvas.drawCircle(center, radius, rand);
    }
    // Glanz-Stern über dem Stapel, nur im letzten Frame.
    if (frame == 3) {
      _malStern(
        canvas,
        Offset(size.width * 0.78, size.height * 0.18),
        radius * 0.7,
        Colors.white,
      );
    }
  }

  void _malFlamme(Canvas canvas, Size size, int frame) {
    final staerken = <double>[0.72, 0.9, 1.0, 0.82];
    final staerke = staerken[frame];
    final basis = Offset(size.width / 2, size.height * 0.82);
    final path = Path()
      ..moveTo(basis.dx, basis.dy)
      ..quadraticBezierTo(
        basis.dx - size.width * 0.3 * staerke,
        basis.dy - size.height * 0.25,
        basis.dx - size.width * 0.12 * staerke,
        basis.dy - size.height * 0.55 * staerke,
      )
      ..quadraticBezierTo(
        basis.dx,
        basis.dy - size.height * 0.8 * staerke,
        basis.dx + size.width * 0.12 * staerke,
        basis.dy - size.height * 0.55 * staerke,
      )
      ..quadraticBezierTo(
        basis.dx + size.width * 0.3 * staerke,
        basis.dy - size.height * 0.25,
        basis.dx,
        basis.dy,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = farbe);
    // Innerer heller Kern.
    final kern = Path()
      ..moveTo(basis.dx, basis.dy)
      ..quadraticBezierTo(
        basis.dx - size.width * 0.12 * staerke,
        basis.dy - size.height * 0.2,
        basis.dx,
        basis.dy - size.height * 0.4 * staerke,
      )
      ..quadraticBezierTo(
        basis.dx + size.width * 0.12 * staerke,
        basis.dy - size.height * 0.2,
        basis.dx,
        basis.dy,
      )
      ..close();
    canvas.drawPath(kern, Paint()..color = AppColors.primary);
  }

  void _malStern(Canvas canvas, Offset center, double radius, Color farbe) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final winkel = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final punkt = Offset(
        center.dx + r * math.cos(winkel),
        center.dy + r * math.sin(winkel),
      );
      if (i == 0) {
        path.moveTo(punkt.dx, punkt.dy);
      } else {
        path.lineTo(punkt.dx, punkt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = farbe);
  }

  @override
  bool shouldRepaint(_VorschauPainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.vorschau != vorschau ||
      oldDelegate.farbe != farbe;
}
