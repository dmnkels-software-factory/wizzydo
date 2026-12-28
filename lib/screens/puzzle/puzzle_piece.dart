import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import '../../app_theme.dart';

/// Ein ziehbares Puzzle-Teil (AP3), im Bilderbuch-Stil (Entwurf 02_puzzle).
///
/// Das Teil zeichnet seinen Ausschnitt (`srcRect`) aus dem Motiv-Bild, liegt
/// in der Ablage verkleinert mit weißem Stanzrand (5 dp), Schatten und leicht
/// gedreht ([homeAngle]); beim Greifen wird es groß (Skalierung 1,08, leichte
/// Neigung) und dreht sich gerade. Eingerastet füllt es sein Feld mit einem
/// Innenrand aus Weiß 60 %. Ob ein Loslassen erfolgreich ist, entscheidet der
/// `PuzzleGame` über [onDrop]; das Teil selbst spielt nur Snap-Bounce bzw.
/// Rückfederung (elasticOut, kein rotes X, keine Bestrafung).
///
/// Der Anker ist die Mitte: [position] ist das Zentrum des Teils – Drehung
/// und Skalierung laufen um die Mitte, das Feld-Zentrum ist das Ziel des
/// Einrastens. Die **Basisgröße** (`size` bei Skalierung 1.0) entspricht der
/// Feldgröße im Brett – der `PuzzleGame` setzt sie im Layout auf die
/// Zellenkante. Die natürliche Kante des Motiv-Ausschnitts (z. B. 300 px)
/// wird nie dargestellt; sie ist nur Fallback, bis das erste Layout lief.
///
/// Ein-Finger-Regel (AP8): Legen mehrere Finger gleichzeitig auf demselben
/// Teil auf, bewegt nur der führende Finger ([activePointerId]) das Teil –
/// weitere Finger auf demselben Teil erzeugen keine doppelte Bewegung. Das
/// Teil wird erst abgelegt, wenn der letzte noch aufliegende Finger
/// losgelassen (bzw. abgebrochen) wird; hebt das Kind den ersten Finger,
/// während ein zweiter noch aufliegt, übernimmt der verbleibende Finger
/// nahtlos ohne Positionssprung.
class PuzzlePiece extends PositionComponent with DragCallbacks {
  PuzzlePiece({
    required this.pieceId,
    required this.motiveImage,
    required this.srcRect,
    required this.onDrop,
    Vector2? homePosition,
  }) : _home = homePosition ?? Vector2.zero(),
       super(size: Vector2.all(srcRect.width), anchor: Anchor.center);

  /// Teile-Nummer 0..8; im Prototyp identisch mit dem richtigen Feld.
  final int pieceId;

  /// Meldet das Loslassen an den `PuzzleGame` (Brett-Koordinaten).
  final void Function(PuzzlePiece piece) onDrop;

  /// Motiv-Bild (Inhalt wird beim Motivwechsel ausgetauscht, siehe
  /// [updateMotive]).
  ui.Image motiveImage;

  /// Ausschnitt aus dem Motiv (eines von 9 Feldern).
  Rect srcRect;

  /// Maßstab des Bilderbuch-Layouts; gesetzt vom `PuzzleGame` im Layout.
  double skala = 1;

  /// Wohnort in der Ablage (Mitte; Layout im `PuzzleGame`).
  Vector2 _home;

  /// Ruhe-Winkel in der Ablage (Bogenmaß; „Teile leicht gedreht“).
  double homeAngle = 0;

  /// Skalierung in der Ablage (kleiner als 1).
  double homeScale = 1.0;

  /// Sitzt das Teil richtig im Brett – dann nicht mehr greifbar.
  bool placed = false;

  /// Aktive Zeiger (Pointer-IDs), die dieses Teil gerade festhalten – in
  /// Reihenfolge des Aufsetzens (AP8).
  final List<int> _activePointers = <int>[];

  /// Guard gegen Flames Basis-`onDragCancel`: `DragCallbacks.onDragCancel`
  /// ruft intern `onDragEnd(event.toDragEnd())` auf. Während eines Cancels
  /// darf `onDragEnd` weder den Zeiger entfernen noch [onDrop] auslösen.
  int? _cancellingPointerId;

  /// Wird gerade von mindestens einem Finger gehalten – ein Layout darf es
  /// nicht an seinen Wohnort setzen.
  bool get dragging => _activePointers.isNotEmpty;

  @override
  bool get isDragged => dragging;

  /// Pointer-ID des aktuell führenden Fingers oder `null`, wenn das Teil
  /// nicht gegriffen ist.
  int? get activePointerId =>
      _activePointers.isEmpty ? null : _activePointers.first;

  /// Kurzer oranger Puls nach einem Fehlversuch (weiches Feedback).
  double _wrongPulse = 0;

  _PieceTween? _activeTween;

  bool get isAnimating => _activeTween != null;

  /// Wohnort in der Ablage (Mitte).
  Vector2 get home => _home;

  set home(Vector2 value) => _home = value.clone();

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (placed) return;
    if (_activePointers.contains(event.pointerId)) return;
    final warLeer = _activePointers.isEmpty;
    _activePointers.add(event.pointerId);
    if (!warLeer) return;
    priority = 100; // Gegriffenes Teil liegt über allem.
    _activeTween = null;
    _animateTo(
      position: position.clone(),
      scale: 1.08,
      angle: 0.035,
      duration: 0.12,
      curve: _Curves.easeOutBack,
    );
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (placed) return;
    if (_activePointers.isEmpty || _activePointers.first != event.pointerId) {
      return;
    }
    _activeTween = null;
    // Canvas-Delta (nicht localDelta): Teile sind in der Ablage skaliert,
    // localDelta wäre um den Skalierungsfaktor vergrößert.
    position += event.canvasDelta;
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (_cancellingPointerId == event.pointerId) return;
    if (!_activePointers.remove(event.pointerId)) return;
    if (_activePointers.isNotEmpty) return;
    if (placed) return;
    onDrop(this);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    _cancellingPointerId = event.pointerId;
    try {
      super.onDragCancel(event);
    } finally {
      _cancellingPointerId = null;
    }
    if (!_activePointers.remove(event.pointerId)) return;
    if (_activePointers.isNotEmpty) return;
    if (placed) return;
    springHome();
  }

  @override
  void onRemove() {
    _activePointers.clear();
    _cancellingPointerId = null;
    super.onRemove();
  }

  /// Rastet im richtigen Feld ein: Snap mit Überschwingen (easeOutBack) auf
  /// die Feldmitte.
  void snapToSlot(Vector2 slotCenter) {
    placed = true;
    _activePointers.clear();
    _cancellingPointerId = null;
    _wrongPulse = 0;
    position = slotCenter.clone();
    _activeTween = _PieceTween(
      from: _PieceState(position: slotCenter.clone(), scale: 1.16, angle: 0.03),
      to: _PieceState(position: slotCenter.clone(), scale: 1.0, angle: 0),
      duration: 0.22,
      curve: _Curves.easeOutBack,
    );
    priority = 20 + pieceId;
  }

  /// Federt sanft in die Ablage zurück (Fehlversuch, 350 ms elasticOut).
  void springHome() {
    _wrongPulse = 1;
    _animateTo(
      position: _home.clone(),
      scale: homeScale,
      angle: homeAngle,
      duration: 0.35,
      curve: _Curves.elasticOut,
    );
    priority = 10 + pieceId;
  }

  /// Austausch für den nächsten Puzzle-Durchlauf: dieselbe Teil-Instanz wird
  /// wiederverwendet (Entwurf Abschnitt 1: eine Game-Instanz, Motivwechsel).
  void updateMotive(ui.Image image, Rect srcRect, Vector2 home) {
    motiveImage = image;
    this.srcRect = srcRect;
    _home = home.clone();
    placed = false;
    _activePointers.clear();
    _cancellingPointerId = null;
    _wrongPulse = 0;
    _activeTween = null;
    angle = homeAngle;
    scale = Vector2.all(homeScale);
    position = home.clone();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_wrongPulse > 0) {
      _wrongPulse = math.max(0, _wrongPulse - dt / 0.45);
    }
    _activeTween?.advance(dt, this);
  }

  void _animateTo({
    required Vector2 position,
    required double scale,
    required double angle,
    required double duration,
    required double Function(double t) curve,
  }) {
    _activeTween = _PieceTween(
      from: _PieceState(
        position: this.position.clone(),
        scale: this.scale.x,
        angle: this.angle,
      ),
      to: _PieceState(position: position, scale: scale, angle: angle),
      duration: duration,
      curve: curve,
    );
  }

  @override
  void render(Canvas canvas) {
    // Maße in Entwurfs-dp werden über die aktuelle Skalierung des Teils in
    // lokale Einheiten umgerechnet, damit Stanzrand und Radius auf dem
    // Bildschirm unabhängig von der Ablage-Größe gleich bleiben.
    final k = skala / math.max(0.01, scale.x);
    final rect = Offset.zero & Size(size.x, size.y);

    if (placed) {
      final rrect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(BilderbuchRadien.brettZelle * k),
      );
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawImageRect(
        motiveImage,
        srcRect,
        rect,
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
      // Innenrand (Weiß 60 %) wie im Entwurf: `inset 0 0 0 3px`.
      final dicke = BilderbuchMasse.brettZellenRand * k;
      canvas.drawRRect(
        rrect.deflate(dicke / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = dicke
          ..color = BilderbuchFarben.zelleRand,
      );
      return;
    }

    final stanz = BilderbuchMasse.ablageStanzRand * k;
    final radius = BilderbuchRadien.ablageTeil * k;
    final innen = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final aussen = RRect.fromRectAndRadius(
      rect.inflate(stanz),
      Radius.circular(radius + stanz),
    );

    if (_wrongPulse > 0) {
      canvas.drawRRect(
        aussen.inflate(3 * k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * k
          ..color = BilderbuchFarben.orange.withValues(alpha: _wrongPulse * 0.8),
      );
    }
    // Weicher Schatten außerhalb des Bretts – Tiefe in der Ablage und beim
    // Ziehen.
    canvas.drawRRect(
      aussen.shift(Offset(0, 12 * k)),
      Paint()
        ..color = BilderbuchFarben.ablageSchatten
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * k),
    );
    // Weißer Stanzrand.
    canvas.drawRRect(aussen, Paint()..color = BilderbuchFarben.karte);

    canvas.save();
    canvas.clipRRect(innen);
    canvas.drawImageRect(
      motiveImage,
      srcRect,
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }
}

/// Zustand einer Teil-Animation.
class _PieceState {
  const _PieceState({required this.position, this.scale = 1.0, this.angle = 0});

  final Vector2 position;
  final double scale;
  final double angle;
}

class _PieceTween {
  _PieceTween({
    required this.from,
    required this.to,
    required this.duration,
    required this.curve,
  });

  final _PieceState from;
  final _PieceState to;

  /// Dauer in Sekunden.
  final double duration;
  final double Function(double t) curve;

  double _elapsed = 0;

  void advance(double dt, PuzzlePiece piece) {
    _elapsed += dt;
    final t = (duration <= 0 ? 1.0 : _elapsed / duration).clamp(0.0, 1.0);
    final eased = curve(t);
    piece.position.setValues(
      from.position.x + (to.position.x - from.position.x) * eased,
      from.position.y + (to.position.y - from.position.y) * eased,
    );
    piece.scale = Vector2.all(from.scale + (to.scale - from.scale) * eased);
    piece.angle = from.angle + (to.angle - from.angle) * eased;
    if (t >= 1) {
      piece.position.setFrom(to.position);
      piece.scale = Vector2.all(to.scale);
      piece.angle = to.angle;
      piece._activeTween = null;
    }
  }
}

/// Bewegungs-Tokens des Entwurfs (Abschnitt 5) als reine Funktionen.
class _Curves {
  _Curves._();

  static double easeOutBack(double t) {
    const c1 = 1.70158;
    const c3 = c1 + 1;
    final u = t - 1;
    return 1 + c3 * u * u * u + c1 * u * u;
  }

  static double elasticOut(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    final p = t - 1;
    return math.pow(2, 10 * p).toDouble() *
            math.sin((p * 10 - 0.75) * (2 * math.pi / 3)) +
        1;
  }
}
