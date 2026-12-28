import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox, UniqueKey;
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;

import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/data/welt_wahl.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/welten/sticker_welt.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart' show bildMitAsset;
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Helfer der Abnahmetests zu Issue #87 („Spielstand schützen: Ladefehler
/// verwerfen die Daten nicht“): die App startet genau wie auf dem Gerät –
/// `main()` lädt den Fortschritt vor `runApp` aus der lokalen SQLite-Datei
/// (`ProgressController.ladenAusStore(DriftProgressStore…)`), die Welt-Wahl
/// teilt sich dieselbe Datenbankverbindung (`DriftStickerWeltStore.
/// mitDatenbankLieferant(progressStore.oeffneDatenbank)`), und die Wurzel ist
/// `LernolinoApp(progressController: …, stickerWeltStore: …)`. Nur der
/// Ablageort ist ein Testverzeichnis statt des App-Support-Verzeichnisses.
///
/// Das Laden läuft mit der Testuhr: Die Wiederholung vorübergehender Fehler
/// wartet produktiv mit `Future.delayed(500 ms)`; der Abnahmetest dreht die
/// Testzeit weiter, während das Laden läuft, und erlebt so die sechs Versuche
/// und die Sperrung durch eine zweite, exklusiv gesperrte SQLite-Verbindung
/// auf derselben Datei – ohne den produktiven Code zu verdoppeln.

/// Gesperrte `fortschritt.db` wie durch einen anderen Prozess: eine zweite
/// SQLite-Verbindung im exklusiven Sperrmodus (`PRAGMA locking_mode =
/// EXCLUSIVE; BEGIN EXCLUSIVE`) blockiert auch Leser – so scheitert das
/// Öffnen der App mit `SQLITE_BUSY`. Die Sperre endet erst mit dem Schließen
/// der Sperrverbindung (ein `ROLLBACK` allein gibt sie nicht frei).
class DateiSperre {
  DateiSperre(File datei) : _db = sqlite3.open(datei.path) {
    _db.execute('PRAGMA locking_mode = EXCLUSIVE');
    _db.execute('BEGIN EXCLUSIVE');
  }

  final Database _db;
  bool _aktiv = true;

  /// Ob die Sperre noch hält.
  bool get aktiv => _aktiv;

  /// Hebt die Sperre auf (Transaktion zurück, Verbindung zu) – mehrfach
  /// aufrufbar; danach ist die Datei wieder frei.
  void aufheben() {
    if (!_aktiv) return;
    _aktiv = false;
    try {
      _db.execute('ROLLBACK');
    } on Object {
      // Transaktion war schon beendet.
    }
    _db.close();
  }
}

/// Eine App-Sitzung wie auf dem Gerät: der Fortschritt wurde vor `runApp` aus
/// der SQLite-Datei geladen, die Wurzel ist `LernolinoApp(progressController:
/// …)`. [gemeldet] sammelt die Fehlermeldungen des Stores (Sentry-Ersatz),
/// damit der Test prüfen kann, welche Fehlerklasse das Laden wirklich sah.
class LadefehlerSitzung {
  LadefehlerSitzung({
    required this.datei,
    required this.store,
    required this.controller,
    required this.gemeldet,
  });

  /// Die Fortschrittsdatei der Sitzung (`fortschritt.db` im Testverzeichnis).
  final File datei;

  /// Die Ablage der Sitzung (eine SQLite-Datei im Testverzeichnis).
  final DriftProgressStore store;

  /// Der Controller der App (einzige Zustandsquelle der UI).
  final ProgressController controller;

  /// Vom Store gemeldete Ladefehler (je Fehlerklasse einer je Laden).
  final List<Object> gemeldet;

  /// Testzeit, die der Start gedauert hat (inkl. Wiederholungen) – so lange
  /// hätte ein Kind auf den Start gewartet.
  Duration? ladeDauer;

  bool _geschlossen = false;

  /// Schließt die Sitzung (Controller und Datenbank) – beliebig oft aufrufbar.
  Future<void> schliessen() async {
    if (_geschlossen) return;
    _geschlossen = true;
    controller.dispose();
    await store.schliessen();
  }
}

/// SHA-256 einer Datei als Hex-Text (Byte-Vergleich vorher/nachher).
String dateiHash(File datei) =>
    sha256.convert(datei.readAsBytesSync()).toString();

/// Die Sicherung, unter der eine beschädigte `fortschritt.db` abgelegt wird.
File defektDatei(File datei) =>
    File('${datei.path}${DriftProgressStore.defektEndung}');

/// Legt einen Spielstand und eine Welt-Wahl so in der Datei ab, wie eine
/// frühere App-Sitzung sie hinterlassen hat – mit dem Produktions-Store, dann
/// alles geschlossen. So sieht `fortschritt.db` vor einem App-Start aus.
Future<void> schreibeStand(
  File datei, {
  required ProgressState stand,
  required StickerWelt welt,
}) async {
  final store = DriftProgressStore.datei(datei);
  await store.speichern(stand);
  final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
    store.oeffneDatenbank,
  );
  await weltStore.write(welt);
  await store.schliessen();
}

/// Lädt den Fortschritt wie `main()` vor `runApp`: `ProgressController.
/// ladenAusStore(store)`. Die Wiederholungen des Stores warten produktiv mit
/// `Future.delayed(500 ms)` – hier lässt die Testuhr sie ablaufen: Solange
/// das Laden läuft, wird die Zeit in 50-ms-Schritten weitergedreht (pump).
/// [waehrendDesLadens] wird nach jedem Schritt mit der bisherigen Testzeit
/// aufgerufen (z. B. um die Sperre bei 700 ms aufzuheben). Gibt den Controller
/// und die Testzeit zurück, die der Start gedauert hat – so lange hätte ein
/// Kind auf den Startbildschirm gewartet.
Future<({ProgressController controller, Duration dauer})> ladeWieMain(
  WidgetTester tester,
  DriftProgressStore store, {
  void Function(Duration testzeit)? waehrendDesLadens,
}) async {
  var fertig = false;
  Object? fehler;
  StackTrace? stackTrace;
  ProgressController? geladen;
  ProgressController.ladenAusStore(store).then((controller) {
    fertig = true;
    geladen = controller;
  }, onError: (Object geworfen, StackTrace st) {
    fertig = true;
    fehler = geworfen;
    stackTrace = st;
  });
  var testzeit = Duration.zero;
  const schritt = Duration(milliseconds: 50);
  while (!fertig) {
    await tester.pump(schritt);
    testzeit += schritt;
    waehrendDesLadens?.call(testzeit);
    if (testzeit > const Duration(seconds: 30)) {
      fail('Das Laden des Spielstands hat nach 30 s Testzeit kein Ende '
          'gefunden (erwartet sind höchstens 2,5 s Wiederholungen).');
    }
  }
  if (fehler != null) Error.throwWithStackTrace(fehler!, stackTrace!);
  return (controller: geladen!, dauer: testzeit);
}

/// Pumpt die echte App-Wurzel auf einer Sitzung (wie `runApp` in `main()`),
/// in der Größe des Zielgeräts, und wartet, bis die Ablage der Welt-Wahl
/// gelesen ist: Dann erscheint entweder die Weltwahl (kein Stand, wie beim
/// ersten Start) oder der Home-Screen.
Future<void> pumpeAppWieMain(
  WidgetTester tester,
  LadefehlerSitzung sitzung,
) async {
  stelleGroesseEin(tester, grossGeraet);
  final weltStore = DriftStickerWeltStore.mitDatenbankLieferant(
    sitzung.store.oeffneDatenbank,
  );
  await tester.pumpWidget(
    LernolinoApp(
      key: UniqueKey(),
      soundBackend: RecordingSoundBackend(),
      presetStore: InMemoryAudioPresetStore(),
      progressController: sitzung.controller,
      stickerWeltStore: weltStore,
      schatzSeed: spielSeed,
      marktSeed: spielSeed,
      duellSeed: spielSeed,
    ),
  );
  await tester.pump();
  // Echte SQLite-Leseoperationen laufen asynchron außerhalb der Fake-Zone.
  for (var i = 0; i < 40; i++) {
    if (find.byType(WeltwahlScreen).hitTestable().evaluate().isNotEmpty) {
      break;
    }
    if (find.byKey(homePuzzle).hitTestable().evaluate().isNotEmpty) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 200));
}

/// Erzeugt die Sitzung und startet die App wie auf dem Gerät: laden (wie
/// `main()`), Wurzel pumpen, dann Weltwahl oder Home abwarten. [sperre] wird
/// für den Aufräumer registriert (hält sie am Testende noch, wird sie
/// aufgehoben). Die Sitzung wird am Testende geschlossen, falls der Test es
/// nicht schon getan hat (mehrfach aufrufbar).
Future<LadefehlerSitzung> starteAppWieAufDemGeraet(
  WidgetTester tester,
  File datei, {
  void Function(Duration testzeit)? waehrendDesLadens,
  DateiSperre? sperre,
}) async {
  final gemeldet = <Object>[];
  final store = DriftProgressStore.datei(
    datei,
    fehlerMelder: (fehler, _) => gemeldet.add(fehler),
  );
  addTearDown(store.schliessen);
  if (sperre != null) addTearDown(sperre.aufheben);
  final geladen = await ladeWieMain(
    tester,
    store,
    waehrendDesLadens: waehrendDesLadens,
  );
  final sitzung = LadefehlerSitzung(
    datei: datei,
    store: store,
    controller: geladen.controller,
    gemeldet: gemeldet,
  )..ladeDauer = geladen.dauer;
  addTearDown(sitzung.schliessen);
  await pumpeAppWieMain(tester, sitzung);
  return sitzung;
}

/// Schließt die App wie ein Kind, das sie wegwischt: Widget-Baum weg, dann
/// Controller und Datenbank schließen (für den Neustart auf derselben Datei).
Future<void> schliesseApp(WidgetTester tester, LadefehlerSitzung sitzung) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await sitzung.schliessen();
}

/// Wählt wie ein Kind die Sticker-Welt auf dem Auswahlbildschirm (Bild
/// antippen, kurze Bestätigung abwarten) – danach ist der Home-Screen da.
Future<void> waehleWelt(WidgetTester tester, StickerWelt welt) async {
  expect(
    find.byType(WeltwahlScreen).hitTestable(),
    findsOneWidget,
    reason: 'Der Auswahlbildschirm der Sticker-Welt muss sichtbar sein.',
  );
  await tester.tap(find.byKey(WeltwahlKeys.karteTouch(welt)).hitTestable());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1200));
  await tester.pump();
  expect(
    find.byType(WeltwahlScreen),
    findsNothing,
    reason: 'Nach der Wahl verschwindet der Auswahlbildschirm.',
  );
  erwarteHomeScreen(tester);
}

/// Öffnet das Stickerbuch und prüft, dass Slot [slot] das Motiv [motive]
/// zeigt (freigeschaltet) – so liest ein Kind, welche Welt gewählt ist.
/// Danach ist das Buch noch offen.
Future<void> erwarteMotivImBuch(
  WidgetTester tester, {
  required String motivAsset,
  required int slot,
}) async {
  await tester.tap(find.byKey(navBuch).hitTestable());
  await tester.pump(const Duration(milliseconds: 400));
  expect(
    find.byKey(StickerbuchKeys.raster).hitTestable(),
    findsOneWidget,
    reason: '15-Slot-Stickerbuch ist geöffnet',
  );
  expect(
    find.descendant(
      of: find.byKey(StickerbuchKeys.slot(slot)),
      matching: bildMitAsset(motivAsset),
    ),
    findsOneWidget,
    reason: 'Slot $slot muss das Motiv $motivAsset zeigen.',
  );
}

/// Ein leerer Start, wie ein Kind die App am ersten Tag sieht.
const FortschrittsAnzeige leereAnzeige = FortschrittsAnzeige(
  stufe: '1',
  sterne: 0,
  muenzen: ProgressState.startMuenzen,
  puzzle: 0,
  schaetze: 0,
  markt: 0,
  urkunden: 0,
  buchSticker: 0,
  liga: 'Holz-Liga',
);
