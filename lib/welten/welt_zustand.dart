import 'package:flutter/foundation.dart';

import '../fehlerberichte/fehler_melder.dart';
import '../fehlerberichte/sentry_optionen.dart'
    show bereinigeWeltUndGeschlechtsText;
import 'sticker_welt.dart';

/// Meldet abgefangene Speicher- oder Lesefehler der Welt-Wahl ohne
/// Welt-/Geschlechtsangaben.
typedef WeltFehlerMelder = void Function(Object fehler, StackTrace stackTrace);

/// App-weiter Zustand der gewählten Sticker-Welt (Issue #38, Entwurf
/// Abschnitt 2 und 3).
///
/// Lädt die Wahl beim App-Start aus [store] ([lade]) und speichert jede Wahl
/// sofort lokal ([waehle]). `welt == null` (nach [geladen] == `true`) zeigt
/// an, dass noch keine Welt gewählt wurde – dann erscheint einmalig der
/// Auswahlbildschirm.
class WeltZustand extends ChangeNotifier {
  WeltZustand({
    required this.store,
    WeltFehlerMelder? fehlerMelder,
  }) : wert = store.sofort,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  final StickerWeltStore store;
  final WeltFehlerMelder _fehlerMelder;

  Future<void> _schreibKette = Future<void>.value();
  int _wahlVersion = 0;
  bool _disposed = false;

  /// Gewählte Welt; `null` = noch nicht gewählt.
  StickerWelt? wert;

  /// Alias gemäß Entwurf Abschnitt 3 (`StickerWelt? get welt`).
  StickerWelt? get welt => wert;

  /// Ob die Ablage beim Start bereits gelesen wurde.
  bool geladen = false;

  /// Wartet, bis alle bereits angestoßenen Schreibvorgänge in [store]
  /// abgeschlossen sind (analog zu `ProgressController.ausstehendeSpeicherungen`).
  Future<void> get ausstehendeSpeicherungen => _schreibKette;

  /// Liest die gespeicherte Wahl aus [store] (einmalig beim Start).
  ///
  /// Wurde zwischenzeitlich bereits [waehle] aufgerufen, bleibt die neuere
  /// Auswahl unverändert erhalten.
  Future<void> lade() async {
    final versionVorher = _wahlVersion;
    try {
      final gelesen = await store.read();
      if (_disposed || _wahlVersion != versionVorher) return;
      geladen = true;
      wert = gelesen;
      notifyListeners();
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(_bereinigeFehler(fehler), stackTrace);
      if (_disposed || _wahlVersion != versionVorher) return;
      geladen = true;
      notifyListeners();
    }
  }

  /// Setzt [auswahl], benachrichtigt die Oberfläche sofort und speichert die
  /// Wahl geordnet und dauerhaft lokal in [store].
  Future<void> waehle(StickerWelt auswahl) {
    _wahlVersion++;
    wert = auswahl;
    geladen = true;
    if (!_disposed) {
      notifyListeners();
    }
    final vorher = _schreibKette;
    final naechster = vorher.then((_) async {
      try {
        await store.write(auswahl);
      } on Object catch (fehler, stackTrace) {
        _fehlerMelder(_bereinigeFehler(fehler), stackTrace);
      }
    });
    _schreibKette = naechster;
    return naechster;
  }

  Object _bereinigeFehler(Object fehler) {
    final text = '$fehler';
    final bereinigt = bereinigeWeltUndGeschlechtsText(text);
    if (bereinigt == text) return fehler;
    return StateError(bereinigt);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
