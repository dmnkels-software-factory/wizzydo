import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../fehlerberichte/fehler_melder.dart';
import '../../runtime_env.dart';
import 'motive_art.dart';
import 'motive_png.dart';
import 'puzzle_repository.dart';

/// Kapazitätsbegrenzter Bild-Cache mit LRU-Reihenfolge (Entwurf, Abschnitt 6):
/// Im Flame-Cache liegen nur das **aktuelle und das nächste Motiv** – ältere
/// werden verdrängt und ihre native Ressource freigegeben (RSS-Budget).
///
/// Reine Klasse ohne Bundle-Zugriff – damit direkt unit-testbar.
class LruImageCache {
  LruImageCache({this.capacity = 2})
    : assert(capacity >= 1, 'Kapazität muss mindestens 1 sein.');

  /// Maximale Anzahl gehaltener Bilder (aktuelles + nächstes = 2).
  final int capacity;

  final LinkedHashMap<String, ui.Image> _entries =
      LinkedHashMap<String, ui.Image>();

  /// Anzahl gehaltener Einträge.
  int get length => _entries.length;

  /// Enthaltene Schlüssel, ältester zuerst (Test/Debug).
  List<String> get keys => List<String>.unmodifiable(_entries.keys);

  /// Bild zum Schlüssel – Zugriff aktualisiert die LRU-Reihenfolge.
  ui.Image? get(String key) {
    final image = _entries.remove(key);
    if (image == null) return null;
    _entries[key] = image;
    return image;
  }

  /// Legt ein Bild ab; überzählige (LRU) Einträge werden entfernt und
  /// disposed. Ein ersetztes Bild mit gleichem Schlüssel wird ebenfalls
  /// freigegeben.
  void put(String key, ui.Image image) {
    final replaced = _entries.remove(key);
    if (replaced != null && !identical(replaced, image)) {
      replaced.dispose();
    }
    _entries[key] = image;
    while (_entries.length > capacity) {
      final evicted = _entries.remove(_entries.keys.first)!;
      evicted.dispose();
    }
  }

  /// Leert den Cache und gibt alle Bilder frei.
  void clear() {
    for (final image in _entries.values) {
      image.dispose();
    }
    _entries.clear();
  }
}

/// Lädt die Puzzle-Motive aus den PNG-Assets (AP5).
///
/// Auf dem Gerät: Dekodierung zur Anzeigegröße (1024 px, Entwurf Abschnitt 6)
/// über die Engine, LRU-Cache mit „aktuelles + nächstes Motiv“, parallele
/// Loads desselben Assets werden zusammengeführt.
///
/// Unter `flutter test` ([isRunningInTest]) liefert die Engine-Dekodierung
/// ihr Ergebnis über den echten Event-Lauf, der unter der Fake-Async-Umgebung
/// von Widget-Tests still steht. Der Test-Modus liest die PNGs deshalb
/// synchron aus dem Paketordner, entpackt und rasterisiert sie in Dart
/// ([ladePngSync]) – dasselbe Motiv wie auf dem Gerät, nur ohne Engine; die
/// Goldens und Abnahme-Bildschirmfotos der Testsuite zeigen so die
/// ausgelieferten Bilder (Issue #44). Scheitert das Laden, fällt
/// `PuzzleGame.loadPuzzle` auf die Malerei ([MotiveArt]) zurück.
class MotiveAssets {
  MotiveAssets._();

  static final LruImageCache _cache = LruImageCache(capacity: 2);
  static final Map<String, Future<ui.Image>> _inFlight =
      <String, Future<ui.Image>>{};

  /// Bereitgestellte Bilder des Test-Modus je Asset (aktuelles, voriges und
  /// nächstes Motiv). Ein Bild bleibt gültig, solange ein Spiel es zeigt –
  /// verdrängte Einträge werden deshalb nicht freigegeben.
  static final LinkedHashMap<String, ui.Image> _testBilder =
      LinkedHashMap<String, ui.Image>();
  static const int _testBilderKapazitaet = 3;

  /// Cache-Zustand für Tests sichtbar.
  @visibleForTesting
  static LruImageCache get debugCache => _cache;

  /// Nur Tests: erzwingt den **echten Dekodier-Pfad** (rootBundle + Codec +
  /// LRU-Cache) auch unter `flutter test` – im Standard-Test-Modus entpackt
  /// Dart die PNGs selbst, weshalb der Geräte-Ablauf (asynchrones Dekodieren
  /// über die Engine) nur hier prüfbar ist; er braucht `runAsync`.
  @visibleForTesting
  static bool debugUseRealDecode = false;

  /// Liefert das Motiv zu [spec] – aus dem Cache oder frisch dekodiert.
  ///
  /// Der zurückgegebene Future **vollendet garantiert** (Erfolg oder Fehler):
  /// `PuzzleGame.loadPuzzle` hängt daran der gesamten Runde – würde er nie
  /// ankommen, bliebe das Spiel für immer im Zustand „Runde noch nicht
  /// geladen“ und keine Lieg-Lassen-Bewegung würde je einrasten.
  static Future<ui.Image> load(PuzzleSpec spec) {
    if (isRunningInTest && !debugUseRealDecode) return _loadImTest(spec);
    final cached = _cache.get(spec.asset);
    if (cached != null) {
      return Future<ui.Image>.value(cached);
    }
    return _inFlight.putIfAbsent(spec.asset, () {
      final future = _decode(spec);
      // Nach Abschluss aufräumen – aber ausdrücklich NICHT das Ergebnis von
      // `whenComplete` zurückgeben: Der Callback darf den gespeicherten
      // Future nicht als Wert zurückgeben (Ausdrucks-Schreibweise
      // `() => _inFlight.remove(...)`), denn `whenComplete` wartet auf einen
      // vom Callback zurückgegebenen Future. Gespeichert wäre genau der
      // zurückgegebene Future selbst – er wartete auf sich selbst und
      // vollendete nie (Ursache des Gerätemängels „Puzzleteile lassen sich
      // nicht ablegen“, nur auf dem echten Dekodier-Pfad wirksam).
      future.whenComplete(() {
        _inFlight.remove(spec.asset);
      }).ignore();
      return future;
    });
  }

  /// Test-Modus: Das PNG zu [spec] liegt unter `flutter test` im Paketordner
  /// (Arbeitsverzeichnis der Tests). Es wird synchron gelesen, in Dart
  /// entpackt und rasterisiert ([ladePngSync], rund eine Sekunde je Motiv) –
  /// der Future vollendet noch im selben Pump (Mikrotask), ganz ohne
  /// `runAsync`. Ein Fehler (Datei fehlt, PNG nicht unterstützt) wird
  /// gemeldet, nicht geschluckt.
  static Future<ui.Image> _loadImTest(PuzzleSpec spec) async {
    final bekannt = _testBilder.remove(spec.asset);
    if (bekannt != null) {
      _testBilder[spec.asset] = bekannt;
      return bekannt;
    }
    final image = ladePngSync(spec.asset);
    _testBilder[spec.asset] = image;
    while (_testBilder.length > _testBilderKapazitaet) {
      _testBilder.remove(_testBilder.keys.first);
    }
    return image;
  }

  /// Bremse der Meldungen fehlgeschlagenen Vorladens (höchstens drei
  /// verschiedene Motive je App-Lauf).
  static final Fehlermeldebremse _preloadBremse = Fehlermeldebremse();

  /// Lädt das nächste Motiv im Hintergrund vor (Entwurf, Abschnitt 6) –
  /// danach ist der Rundenwechsel ohne Dekodier-Ruckel sofort spielbar.
  /// Best-Effort: Ein Fehler beim Vorladen darf nie unbehandelt durchschlagen
  /// (die eigentliche Runde lädt notfalls selbst, siehe `loadPuzzle`-Fallback)
  /// – gemeldet wird er trotzdem (AP3), mit dem Asset-Pfad als technischem
  /// Kontext. Im Standard-Test-Modus gibt es nichts vorzuwärmen: Die Bilder
  /// entstehen synchron beim Laden.
  static Future<void> preload(PuzzleSpec spec) async {
    if (isRunningInTest && !debugUseRealDecode) return;
    try {
      await load(spec);
    } on Object catch (fehler, stackTrace) {
      // Vorladen ist optionales Vorwärmen des Caches – weiterlaufen.
      _preloadBremse.melde(
        FehlerMitKontext(
          kontext: 'Puzzlemotiv vorladen ${spec.asset}',
          ursache: fehler,
        ),
        stackTrace,
        quelle: spec.asset,
      );
    }
  }

  static Future<ui.Image> _decode(PuzzleSpec spec) async {
    final data = await rootBundle.load(spec.asset);
    final codec = await ui.instantiateImageCodec(
      Uint8List.sublistView(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      ),
      targetWidth: MotiveArt.size,
      targetHeight: MotiveArt.size,
    );
    final frame = await codec.getNextFrame();
    _cache.put(spec.asset, frame.image);
    return frame.image;
  }
}
