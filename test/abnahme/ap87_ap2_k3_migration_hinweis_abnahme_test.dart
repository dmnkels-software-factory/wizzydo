import 'dart:io';

import 'package:drift/drift.dart' show MigrationStrategy, Migrator, OpeningDetails;
import 'package:drift/native.dart' show NativeDatabase;
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart' show BilderbuchMasse;
import 'package:lernolino/progress/drift_progress_store.dart';
import 'package:lernolino/progress/fortschritt_db.dart';
import 'package:lernolino/progress/ladefehler.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/home/spielstand_hinweis_dialog.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/welten/sticker_katalog.dart' as welten;
import 'package:lernolino/welten/sticker_welt.dart';
import 'package:material_ui/material_ui.dart'
    show Color, DefaultTextStyle, Text, TextDecoration;
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import '../golden/golden_helfer.dart';
import '../progress/fortschritt_helfer.dart';
import 'abnahme_helfer.dart';
import 'ladefehler_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue #87 „Spielstand schützen: Ladefehler verwerfen die
/// Daten nicht“) – Kriterium K3:
///
/// „Schlägt die Migration fehl, zeigt die App beim Start einen Hinweis mit
/// Weiter-Button; danach ist sie nutzbar; `fortschritt.db` bleibt auch nach
/// einer Spielsitzung unverändert, insbesondere wird nichts umbenannt oder
/// gelöscht.“
///
/// Gespielt wie ein Kind es erlebt: Ein früherer Spielstand (jedes Feld
/// belegt, Prinzessinnen-Welt gewählt) liegt in `fortschritt.db`, aber die
/// Datei steht auf Schema 2 und der Upgrade-Schritt der App wirft – so verhält
/// sich eine fehlerhafte künftige Migration. Die App startet trotzdem: Über
/// dem Startbildschirm erscheint der kindgerechte Hinweis („Oh, hoppla!“,
/// ein tröstlicher Satz ohne Fachwort, Knopf „Weiter“); ein Tipp daneben
/// schließt ihn nicht. Nach „Weiter“ ist die App vollständig nutzbar – das
/// Kind wählt eine Welt und löst ein Puzzle. Trotzdem bleibt `fortschritt.db`
/// byte-identisch, keine `.defekt`-Sicherung, das Verzeichnis ist unverändert.
/// Nach dem Schließen der App lädt der nächste Start (mit intakter Migration)
/// den verschonten Stand – mit der damals gewählten Welt, nicht der aus der
/// Hinweis-Sitzung.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  late Directory tempOrdner;

  setUp(() {
    tempOrdner = Directory.systemTemp.createTempSync('wizzydo_ap87_ap2_k3_');
  });

  tearDown(() {
    if (tempOrdner.existsSync()) {
      tempOrdner.deleteSync(recursive: true);
    }
  });

  /// Alle Dateien des Verzeichnisses mit Prüfsumme – so sieht die Platte aus.
  Map<String, String> plattenStand() {
    return <String, String>{
      for (final eintrag in tempOrdner.listSync())
        eintrag.path.substring(tempOrdner.path.length + 1): dateiHash(
          File(eintrag.path),
        ),
    };
  }

  /// Der Text des Hinweises (Satz unter dem Titel), wie ihn ein Kind liest.
  String hinweisSatz(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(SpielstandHinweisKeys.satz)).data!;

  /// Pumpt in 50-ms-Schritten (höchstens 1 s), bis der Dialog abgeräumt ist –
  /// die Ausblendung (150 ms) endet je nach Frame eine Spur später;
  /// `pumpAndSettle` geht wegen der laufenden Start-Animationen nicht.
  Future<void> erwarteHinweisWeg(WidgetTester tester) async {
    final dialog = find.byKey(SpielstandHinweisKeys.dialog);
    for (var i = 0; i < 20 && dialog.evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(dialog, findsNothing, reason: 'Der Hinweis ist nach „Weiter“ weg.');
  }

  testWidgets(
    'AP87-AP2 K3: Schlägt die Migration fehl, zeigt die App beim Start einen '
    'kindgerechten Hinweis mit Weiter-Button; danach ist sie nutzbar (Welt '
    'wählen, Puzzle lösen); fortschritt.db bleibt nach der Spielsitzung '
    'byte-identisch – nichts wird umbenannt oder gelöscht – und der nächste '
    'Start lädt den Stand',
    (tester) async {
      final datei = File(
        '${tempOrdner.path}/${DriftProgressStore.dateiName}',
      );

      // ---- Frühere Sitzung: Stand und Welt-Wahl liegen in der Datei -------
      await schreibeStand(
        datei,
        stand: vollerStand,
        welt: StickerWelt.prinzessinnen,
      );

      // ---- Eine fehlerhafte Migration steht aus: Datei meldet Schema 2 ----
      // (die App erwartet 3); der Upgrade-Schritt der App wirft (Doppel).
      final roh = sqlite3.open(datei.path);
      roh.execute('PRAGMA user_version = 2');
      roh.close();
      // So sieht die Platte aus, wenn die App startet.
      expect(
        tempOrdner.listSync().map((e) => e.uri.pathSegments.last),
        <String>[DriftProgressStore.dateiName],
        reason: 'Szenario: Nur fortschritt.db liegt im Verzeichnis.',
      );
      final platteBeimStart = plattenStand();
      final hashVorher = dateiHash(datei);

      // ---- App starten wie main(): laden, dann runApp ---------------------
      final gemeldet = <Object>[];
      final store = DriftProgressStore.datei(
        datei,
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        oeffner: (f) async => _FehlgeschlageneMigrationDb(f),
      );
      addTearDown(store.schliessen);
      final geladen = await ladeWieMain(tester, store);
      final sitzung = LadefehlerSitzung(
        datei: datei,
        store: store,
        controller: geladen.controller,
        gemeldet: gemeldet,
      )..ladeDauer = geladen.dauer;
      addTearDown(sitzung.schliessen);

      // Szenario-Prüfung: Die Migration ist wirklich gescheitert – ein
      // „sonstiger“ Fehler (nicht Beschädigung, nicht vorübergehend), einmal
      // gemeldet und nicht wiederholt; die Sitzung läuft ohne Spielstand.
      expect(
        sitzung.controller.ladeErgebnis?.modus,
        SitzungsModus.mitHinweis,
        reason: 'Die fehlgeschlagene Migration führt zum Modus mit Hinweis.',
      );
      expect(
        sitzung.controller.ladeErgebnis?.klasse,
        LadeFehlerKlasse.sonstig,
      );
      expect(
        sitzung.controller.ladeErgebnis?.versuche,
        1,
        reason: 'Ein Migrationsfehler wird nicht wiederholt.',
      );
      expect(
        gemeldet.map(klassifiziereLadeFehler),
        <LadeFehlerKlasse>[LadeFehlerKlasse.sonstig],
        reason: 'Genau der eine Migrationsfehler wurde gemeldet.',
      );
      expect(
        sitzung.controller.state,
        const ProgressState(),
        reason: 'Die Sitzung startet mit leerem Stand.',
      );
      await pumpeAppWieMain(tester, sitzung);

      // ---- Beim Start: der Hinweis über dem Startbildschirm ----------------
      await tester.pump(BilderbuchMasse.hinweisEinblenden);
      await tester.pump(const Duration(milliseconds: 100));
      final dialog = find.byKey(SpielstandHinweisKeys.dialog);
      expect(
        dialog,
        findsOneWidget,
        reason: 'Beim Start erscheint der Hinweis-Dialog.',
      );
      expect(
        find.byType(WeltwahlScreen),
        findsOneWidget,
        reason: 'Unter dem Hinweis steht der Startbildschirm (Weltwahl, '
            'weil die Ersatzsitzung ohne Welt startet).',
      );
      // Kindgerecht: Titel „Oh, hoppla!“, ein tröstlicher Satz ohne
      // Fachwort, Knopf „Weiter“.
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Oh, hoppla!'),
        ),
        findsOneWidget,
      );
      final satz = hinweisSatz(tester);
      expect(satz, isNotEmpty);
      for (final fachwort in const <String>[
        'migration',
        'datenbank',
        'sqlite',
        'sql',
        'schema',
        'datei',
        'fehler',
      ]) {
        expect(
          satz.toLowerCase(),
          isNot(contains(fachwort)),
          reason: 'Der Hinweis enthält kein Fachwort („$fachwort“).',
        );
      }
      expect(
        satz,
        contains('Sticker'),
        reason: 'Der Hinweis tröstet: Der Schatz des Kindes ist noch da.',
      );
      // Sichtbar sauber: Kein Text im Hinweis trägt die gelbe Doppel-
      // Unterstreichung des Fehler-Textstils, den die App sonst für Text
      // ohne Material vergibt (in den Bildern zu #96 stand sie unter Titel,
      // Satz und „Weiter“ – so hätte sie ein Kind auf dem Tablet gesehen).
      final hinweisTexte = find.descendant(
        of: dialog,
        matching: find.byType(Text),
      );
      expect(hinweisTexte, findsNWidgets(3));
      for (final element in hinweisTexte.evaluate()) {
        final text = element.widget as Text;
        final effektiv = DefaultTextStyle.of(element).style.merge(text.style);
        expect(
          effektiv.decoration,
          anyOf(isNull, TextDecoration.none),
          reason: '„${text.data}“ im Hinweis ist nicht unterstrichen.',
        );
        expect(
          effektiv.decorationColor,
          anyOf(isNull, isNot(const Color(0xFFFFFF00))),
          reason: '„${text.data}“ trägt keine gelbe Linie.',
        );
      }
      expect(
        find.descendant(of: dialog, matching: find.text('Weiter')),
        findsOneWidget,
        reason: 'Der Hinweis hat einen Knopf „Weiter“.',
      );
      expect(
        find.byKey(SpielstandHinweisKeys.weiter).hitTestable(),
        findsOneWidget,
        reason: '„Weiter“ ist antippbar.',
      );
      // Ein Tipp neben den Dialog bestätigt ihn nicht.
      await tester.tapAt(const Offset(30, 30));
      await tester.pump();
      expect(
        dialog,
        findsOneWidget,
        reason: 'Der Hinweis ist mit „Weiter“ zu bestätigen – ein Tipp '
            'neben ihm schließt ihn nicht.',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap2-k3-hinweis-beim-start');

      // ---- „Weiter“: Hinweis weg, die App ist nutzbar ---------------------
      await tester.tap(find.byKey(SpielstandHinweisKeys.weiter).hitTestable());
      await tester.pump();
      await tester.pump(BilderbuchMasse.hinweisAusblenden);
      await erwarteHinweisWeg(tester);
      expect(
        find.byType(WeltwahlScreen).hitTestable(),
        findsOneWidget,
        reason: 'Nach „Weiter“ ist der Startbildschirm frei bedienbar.',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap2-k3-nach-weiter-weltwahl');

      // Das Kind wählt – diesmal die Fahrzeuge-Welt – und spielt ein Puzzle.
      await waehleWelt(tester, StickerWelt.fahrzeuge);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Hinweis-Sitzung',
        erwartet: leereAnzeige,
      );
      await oeffnePuzzle(tester);
      expect(find.text('Sticker 1 · Teil 0 von 3'), findsOneWidget);
      await loesePuzzleUndWeiter(tester, erwartetesTeil: 1);
      expect(
        find.text('Sticker 1 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Das gelöste Puzzle zählt in der Sitzung.',
      );
      await zurueckZumHome(tester);
      erwarteHomeKarten(
        tester,
        wo: 'Nach der Sitzung',
        puzzle: 1,
        schaetze: 0,
        markt: 0,
        urkunden: 0,
      );
      expect(
        dialog,
        findsNothing,
        reason: 'Der Hinweis kommt in der Sitzung nicht wieder.',
      );
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap2-k3-home-nach-sitzung');

      // ---- Nach der Spielsitzung: die Datei ist unverändert ---------------
      await sitzung.controller.ausstehendeSpeicherungen;
      // Echte SQLite-Schreiboperation der Welt-Wahl abwarten.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      expect(
        dateiHash(datei),
        hashVorher,
        reason: 'fortschritt.db ist nach der Spielsitzung byte-identisch – '
            'die Sitzung mit Hinweis schreibt nichts hinein.',
      );
      expect(
        defektDatei(datei).existsSync(),
        isFalse,
        reason: 'Nichts wird umbenannt: keine .defekt-Sicherung.',
      );
      expect(
        datei.existsSync(),
        isTrue,
        reason: 'Nichts wird gelöscht: fortschritt.db ist da.',
      );
      expect(
        plattenStand(),
        platteBeimStart,
        reason: 'Das Verzeichnis ist seit dem App-Start unverändert (keine '
            'neuen, gelöschten oder umgeschriebenen Dateien).',
      );

      // ---- App schließen; nächster Start mit intakter Migration -----------
      await schliesseApp(tester, sitzung);

      final sitzung2 = await starteAppWieAufDemGeraet(tester, datei);
      expect(
        sitzung2.gemeldet,
        isEmpty,
        reason: 'Mit intakter Migration lädt der nächste Start fehlerfrei.',
      );
      expect(
        sitzung2.controller.ladeErgebnis?.modus,
        SitzungsModus.normal,
      );
      erwarteHomeScreen(tester);
      expect(
        dialog,
        findsNothing,
        reason: 'Beim fehlerfreien Start gibt es keinen Hinweis.',
      );
      expect(
        find.byType(WeltwahlScreen),
        findsNothing,
        reason: 'Die gespeicherte Welt-Wahl ist da – keine Auswahl.',
      );
      // Der verschonte Stand: alles von damals, nichts aus der Hinweis-Sitzung.
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nächster Start nach der behobenen Migration',
        erwartet: FortschrittsAnzeige.vonStand(vollerStand),
      );
      // Die Welt von damals (Prinzessinnen), nicht die aus der Hinweis-
      // Sitzung gewählte (Fahrzeuge).
      await erwarteMotivImBuch(
        tester,
        motivAsset: welten.StickerKatalog.prinzessinnenMotive[0].assetPfad,
        slot: 0,
      );
      await ladeBilder(tester);
      await bildschirmfoto(
        tester,
        'ap87-ap2-k3-stickerbuch-naechster-start',
      );
      await zurueckZumHome(tester);
      await oeffnePuzzle(tester);
      expect(
        find.text('Sticker 2 · Teil 1 von 3'),
        findsOneWidget,
        reason: 'Der gespeicherte Fortschritt (4 Puzzles) – nicht das eine '
            'Puzzle der Hinweis-Sitzung.',
      );
      await zurueckZumHome(tester);
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap87-ap2-k3-home-naechster-start');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf');
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

/// [FortschrittDb] mit einem Upgrade-Schritt, der wirft – so verhält sich
/// eine fehlerhafte künftige Migration (gleicher Doppel wie in
/// `test/spielstand_hinweis_dialog_test.dart`): Öffnen und Anlegen funktionieren,
/// nur das Upgrade von einem älteren Schema scheitert. Der Rest des Ladens
/// (Klassifikation, Ersatzsitzung, Hinweis) läuft produktiv.
class _FehlgeschlageneMigrationDb extends FortschrittDb {
  _FehlgeschlageneMigrationDb(File datei) : super(NativeDatabase(datei));

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      throw StateError('Migration von $from nach $to fehlgeschlagen');
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
