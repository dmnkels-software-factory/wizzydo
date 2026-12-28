import 'dart:convert' show jsonDecode;
import 'dart:io' show Directory, File;
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/fehlerberichte/fehler_kanal.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_regler.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/aufzeichnender_fehlerkanal.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP3 (Issue #89 – „Erster Start ohne Ton-Einstellungsdatei bleibt
/// still“).
///
/// Geprüfte Akzeptanzkriterien des Arbeitspakets:
///
/// A3.1 „Fehlt die Ton-Einstellungsdatei beim ersten Start, startet die App
///      mit den Standard-Ton-Einstellungen — ohne Fehlermeldung und ohne
///      Absturz.“
/// A3.2 „Wegen der fehlenden Datei geht kein Fehlerbericht an Sentry.“
///
/// Erlebt wie ein Nutzer: Die App öffnen – echter erster Start, das
/// App-Support-Verzeichnis ist ein frischer, leerer Ordner, die App liest ihre
/// Ton-Einstellungen genau wie auf dem Gerät über den `FileAudioPresetStore`
/// (unter `flutter test` würde die Wurzel sonst einen In-Memory-Store
/// verwenden und die Datei nie anfassen). Der Home-Screen erscheint, die
/// Musik läuft (in der Testumgebung ohne Lautsprecher sichtbar nur am
/// Befehl `startLoop`, den die App erst nach der Prüfung der Ton-Datei
/// gibt). Ein Elternteil drückt den Lautsprecher-Knopf lange, besteht die
/// Erwachsenen-Sperre und liest im Eltern-Bereich die Regler: „Standard“
/// gewählt, Musik 80 %, Effekte 100 %. Danach Stickerbuch ansehen und zurück:
/// die App ist voll bedienbar.
///
/// „Kein Bericht an Sentry“ ist über den Fehlerkanal geprüft (die einzige
/// Stelle, über die die App bewusst abgefangene Fehler meldet; produktiv
/// `Sentry.captureException`): Der aufzeichnende Fake der Projekttests
/// ersetzt ihn und muss leer bleiben – beim ersten Start, beim Öffnen des
/// Eltern-Bereichs und nach einem Neustart ohne Speichern. Damit das leere
/// Ergebnis etwas beweist, dreht derselbe Test den Fall um: Eine
/// *beschädigte* Ton-Datei im selben Ordner kommt über denselben Weg als
/// Bericht an („Ton-Einstellungen lesen (Regler): …“) – nur die *fehlende*
/// Datei ist still.
///
/// Fehlerfall vorher: Ohne Existenz-Check warf das Lesen am ersten Start
/// `PathNotFoundException … No such file or directory`, der wie ein echter
/// Lesefehler an Sentry ging – auf jedem Gerät genau einmal, also reines
/// Rauschen.
///
/// A3.3 („Regressionstest nachgestellt und grün“) hat die Prüfart
/// `schritt:flutter test`; der Regressionstest der Entwicklung liegt in
/// `test/audio_preset_store_test.dart` (Gruppe „Regression Issue #89 AP3“).
///
/// Echte Datei-Zugriffe (stat, lesen, schreiben) laufen außerhalb der
/// Fake-Zone der Widget-Tests: Nach dem Start wird kurz auf dem echten
/// Ereignislauf gewartet und die Fortsetzung abgepumpt (Muster
/// `ap38_ap1_weltwahl_abnahme_test`), bis die Musik läuft. Die Schriften
/// Fredoka und Nunito werden geladen, damit Text und Ziffern auf den
/// Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];

  /// Die Ton-Einstellungsdatei, wie die App sie auf dem Gerät anlegt (Design,
  /// Modul `AudioPresetStore`: `audio_einstellungen.json` im
  /// App-Support-Verzeichnis).
  const dateiName = 'audio_einstellungen.json';

  /// Die Standard-Ton-Einstellungen (Preset „Standard“, wie der Eltern-Bereich
  /// sie zeigt): Musik 80 %, Effekte 100 %.
  const standardMusik = 0.8;
  const standardEffekte = 1.0;

  /// Wie oft die Tests echte Datei-Zugriffe (20 ms echtes Warten je Runde)
  /// nachziehen lassen, bevor sie scheitern: 2 s – weit mehr als ein `stat`
  /// oder das Schreiben der kleinen Datei braucht, auch auf belasteter
  /// Maschine; im Regelfall sind es ein bis zwei Runden.
  const warteRunden = 100;

  Finder sheet() => find.byType(ElternBereichSheet);
  Finder inSheet(Finder matching) =>
      find.descendant(of: sheet(), matching: matching);
  Finder segmentSemantics(AudioPreset preset) =>
      inSheet(find.byKey(ElternKeys.preset(preset)));
  Finder reglerSemantics(String kanal) =>
      inSheet(find.byKey(ElternKeys.regler(kanal)));
  Finder reglerTouch(String kanal) =>
      inSheet(find.byKey(ElternKeys.reglerTouch(kanal)));
  Finder regler(String kanal) => find.ancestor(
    of: reglerSemantics(kanal),
    matching: find.byType(ElternRegler),
  );

  /// Wert des Reglers [kanal] („musik“/„effekte“), wie ihn das Sheet zeigt.
  double wertVon(WidgetTester tester, String kanal) =>
      tester.widget<ElternRegler>(regler(kanal)).wert;

  /// Abgelesener Wert des Reglers für Bedienungshilfen („80 %“).
  String? prozentText(WidgetTester tester, String kanal) => tester
      .widget<Semantics>(reglerSemantics(kanal))
      .properties
      .value;

  /// Ob das Preset-Segment [preset] im Sheet als gewählt markiert ist.
  bool segmentGewaehlt(WidgetTester tester, AudioPreset preset) =>
      tester
          .widget<Semantics>(segmentSemantics(preset))
          .properties
          .selected!;

  /// Fehler-Breadcrumbs des Kanals (Kategorie `error` – entsteht nur
  /// zusammen mit einer Fehlermeldung). Navigations-Breadcrumbs sind keine
  /// Meldung und dürfen stehen.
  List<FehlerBreadcrumb> fehlerBreadcrumbs(AufzeichnenderFehlerkanal kanal) =>
      kanal.breadcrumbs
          .where(
            (eintrag) =>
                eintrag.kategorie == FehlerBreadcrumbKategorie.error,
          )
          .toList();

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße so,
  /// wie `main.dart` sie auf dem Gerät erzeugt: Ton-Einstellungen aus der
  /// Datei `audio_einstellungen.json` im [ordner] (`FileAudioPresetStore`
  /// mit dem Standard-Fehlermelder – seine Meldungen gehen an den aktiven
  /// Fehlerkanal). Die Musik läuft über das aufzeichnende Backend. Der
  /// Home-Screen ist sichtbar. Ein neuer [ordner] pro Startmodell, ein neuer
  /// App-Schlüssel je Aufruf (Neustart).
  Future<RecordingSoundBackend> starteAppWieAufDemGeraet(
    WidgetTester tester,
    Size groesse,
    Directory ordner,
  ) async {
    stelleGroesseEin(tester, groesse);
    final backend = RecordingSoundBackend();
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: backend,
        presetStore: FileAudioPresetStore(verzeichnis: () async => ordner),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    return backend;
  }

  /// Lässt echte Datei-Zugriffe der App abschließen und ihre Fortsetzung
  /// abpumpen: kurz auf dem echten Ereignislauf warten, dann pumpen.
  Future<void> echteIoAbpumpen(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }

  /// Wartet, bis die App die Ton-Datei geprüft und die Musik gestartet hat:
  /// Der Audio-Dienst startet die Musik erst *nach* dem Laden der
  /// Einstellungen (`await laden`, dann `startMusic`) – `startLoop` am
  /// Backend beweist also, dass der Datei-Zugriff fertig ist. Jede Meldung
  /// über den Fehlerkanal käme synchron mit diesem Zugriff an.
  Future<void> warteBisMusikLaeuft(
    WidgetTester tester,
    RecordingSoundBackend backend, {
    required String zeitpunkt,
  }) async {
    for (var i = 0; i < warteRunden; i++) {
      if (backend.loopProtokoll.contains('startLoop')) break;
      await echteIoAbpumpen(tester);
    }
    expect(
      backend.loopProtokoll,
      contains('startLoop'),
      reason:
          '$zeitpunkt: Die Musik startet nach der Prüfung der Ton-Datei – '
          'ohne startLoop wurde die Datei nicht geprüft (oder die App hängt). '
          'Backend-Protokoll: ${backend.calls}',
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(backend.istAktiv, isTrue, reason: '$zeitpunkt: Die Musik läuft.');
  }

  /// Wartet (echte Datei-Zugriffe), bis [bedingung] erfüllt ist – höchstens
  /// [warteRunden] Runden; `true` genau dann, wenn sie erfüllt ist.
  Future<bool> warteBis(WidgetTester tester, bool Function() bedingung) async {
    for (var i = 0; i < warteRunden; i++) {
      if (bedingung()) return true;
      await echteIoAbpumpen(tester);
    }
    return bedingung();
  }

  /// Zieht den Daumen des Reglers „Musik“ mit echtem Touch von [von] auf
  /// [nach] (Anteile der Bahn): am Daumen ansetzen, horizontal ziehen,
  /// loslassen – das Loslassen speichert (wie beim Tipp, nur dass die Geste
  /// gegenüber dem Sheet eindeutig ist).
  Future<void> zieheMusikRegler(
    WidgetTester tester, {
    required double von,
    required double nach,
  }) async {
    final bahn = tester.getRect(reglerTouch('musik'));
    // Am Daumen ansetzen (bei 100 % läge seine Mitte auf dem rechten Rand
    // der Fläche – dort nimmt die Fläche keine Treffer mehr an).
    final from = Offset(
      math.min(bahn.left + bahn.width * von, bahn.right - 1),
      bahn.center.dy,
    );
    final to = Offset(bahn.left + bahn.width * nach, bahn.center.dy);
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(to - from);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 150));
  }

  /// Prüft die sichtbaren Standard-Ton-Einstellungen im Eltern-Bereich:
  /// „Standard“ gewählt, „Kindergarten“ nicht, Musik 80 %, Effekte 100 %.
  void erwarteStandardTonSichtbar(WidgetTester tester, String zeitpunkt) {
    expect(sheet(), findsOneWidget, reason: '$zeitpunkt: Eltern-Bereich offen.');
    expect(
      segmentGewaehlt(tester, AudioPreset.standard),
      isTrue,
      reason: '$zeitpunkt: Preset „Standard“ ist gewählt.',
    );
    expect(
      segmentGewaehlt(tester, AudioPreset.kindergarten),
      isFalse,
      reason: '$zeitpunkt: Preset „Kindergarten“ ist nicht gewählt.',
    );
    expect(
      wertVon(tester, 'musik'),
      closeTo(standardMusik, 1e-9),
      reason: '$zeitpunkt: Regler „Musik“ steht auf dem Standard (80 %).',
    );
    expect(
      wertVon(tester, 'effekte'),
      closeTo(standardEffekte, 1e-9),
      reason: '$zeitpunkt: Regler „Effekte“ steht auf dem Standard (100 %).',
    );
    expect(prozentText(tester, 'musik'), '80 %');
    expect(prozentText(tester, 'effekte'), '100 %');
  }

  /// Kein Absturz, keine Fehlermeldung auf dem Bildschirm: keine ungefangene
  /// Ausnahme, keine SnackBar, kein Dialog, kein Fehlertext – und der Text
  /// des Datei-Fehlers („Ton-Einstellungen lesen …“) nirgends zu sehen.
  void erwarteKeineFehlermeldung(WidgetTester tester, String zeitpunkt) {
    expect(
      tester.takeException(),
      isNull,
      reason: '$zeitpunkt: kein Absturz (keine ungefangene Ausnahme).',
    );
    expect(
      find.byType(SnackBar),
      findsNothing,
      reason: '$zeitpunkt: keine Fehlermeldung als SnackBar.',
    );
    expect(
      find.byType(AlertDialog),
      findsNothing,
      reason: '$zeitpunkt: kein (Fehler-)Dialog.',
    );
    expect(
      find.textContaining('Fehler'),
      findsNothing,
      reason: '$zeitpunkt: kein Fehlertext auf dem Bildschirm.',
    );
    expect(
      find.textContaining('Ton-Einstellungen'),
      findsNothing,
      reason:
          '$zeitpunkt: Der Datei-Fehler („Ton-Einstellungen lesen …“) steht '
          'nirgends auf dem Bildschirm.',
    );
  }

  /// Schließt den Eltern-Bereich wie ein Elternteil: Tipp neben das Sheet.
  Future<void> schliesseElternbereich(WidgetTester tester) async {
    await tester.tapAt(const Offset(30, 40));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(sheet(), findsNothing, reason: 'Tipp neben das Sheet schließt es.');
  }

  /// Dekodiert die angezeigten Grafiken und speichert ein Bildschirmfoto nach
  /// `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Frischer, leerer Ordner als App-Support-Verzeichnis (erster Start).
  Directory frischerOrdner(String kennung) {
    final ordner = Directory.systemTemp.createTempSync(kennung);
    addTearDown(() => ordner.deleteSync(recursive: true));
    return ordner;
  }

  // ---- A3.1: Erster Start mit Standard, ohne Fehlermeldung, ohne Absturz --

  for (final (name, groesse) in geraete) {
    testWidgets(
      'A3.1 ($name): Erster Start ohne Ton-Einstellungsdatei → Home erscheint, '
      'Musik läuft, keine Fehlermeldung, kein Absturz; Eltern-Bereich zeigt '
      'die Standard-Ton-Einstellungen („Standard“ gewählt, Musik 80 %, '
      'Effekte 100 %); Stickerbuch und zurück – die App ist bedienbar',
      (tester) async {
        final ordner = frischerOrdner('wizzydo_ap89_ap3_1_');
        final datei = File('${ordner.path}/$dateiName');
        expect(
          datei.existsSync(),
          isFalse,
          reason: 'Vorbedingung erster Start: noch keine Ton-Einstellungsdatei.',
        );
        // Produktiv gingen Meldungen an Sentry; hier an den aufzeichnenden
        // Fake – für A3.1 nur zur Sicherheit, dass nichts Unbeabsichtigtes
        // gemeldet wird.
        final kanal = verwendeAufzeichnendenFehlerkanal();

        // App öffnen – erster Start.
        final backend = await starteAppWieAufDemGeraet(tester, groesse, ordner);
        await warteBisMusikLaeuft(tester, backend, zeitpunkt: 'Erster Start');
        erwarteKeineFehlermeldung(tester, 'Erster Start');
        await foto(tester, 'ap3-erster-start-home-$name');

        // Eltern-Bereich öffnen: langes Drücken auf den Lautsprecher, Sperre
        // bestehen – das Sheet lädt dabei den Ton-Stand (zweiter Lade-Aufruf).
        await oeffneTonEinstellungen(tester);
        await echteIoAbpumpen(tester);
        erwarteStandardTonSichtbar(tester, 'Erster Start');
        erwarteKeineFehlermeldung(tester, 'Eltern-Bereich');
        await foto(tester, 'ap3-erster-start-elternbereich-$name');

        // Schließen und weiterbedienen: Stickerbuch ansehen, zurück zum Home.
        await schliesseElternbereich(tester);
        await tester.tap(find.byKey(navBuch).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byType(StickerbuchScreen),
          findsOneWidget,
          reason: 'Nach dem ersten Start ist das Stickerbuch erreichbar.',
        );
        await tester.tap(find.byKey(navSpielen).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        erwarteHomeScreen(tester);
        erwarteKeineFehlermeldung(tester, 'Nach dem Eltern-Bereich');

        expect(
          kanal.meldungen,
          isEmpty,
          reason: 'Der erste Start mit fehlender Datei meldet nichts.',
        );
        expect(fehlerBreadcrumbs(kanal), isEmpty);
      },
    );

    // ---- A3.2: Kein Fehlerbericht an Sentry -------------------------------

    testWidgets(
      'A3.2 ($name): Wegen der fehlenden Ton-Einstellungsdatei geht kein '
      'Fehlerbericht an Sentry – erster Start, Eltern-Bereich, Neustart ohne '
      'Speichern; Gegenprobe: eine beschädigte Datei kommt über denselben Weg '
      'als Bericht an',
      (tester) async {
        final ordner = frischerOrdner('wizzydo_ap89_ap3_2_');
        final datei = File('${ordner.path}/$dateiName');
        expect(datei.existsSync(), isFalse);
        final kanal = verwendeAufzeichnendenFehlerkanal();

        // 1. Erster Start: Datei fehlt → Home, Musik, keine Meldung.
        var backend = await starteAppWieAufDemGeraet(tester, groesse, ordner);
        await warteBisMusikLaeuft(tester, backend, zeitpunkt: 'Erster Start');
        expect(
          kanal.meldungen,
          isEmpty,
          reason:
              'A3.2: Wegen der fehlenden Datei geht kein Bericht an Sentry '
              '(vorher: „Ton-Einstellungen lesen (Regler): PathNotFoundException '
              '…“).',
        );
        expect(
          fehlerBreadcrumbs(kanal),
          isEmpty,
          reason: 'Auch kein Fehler-Breadcrumb.',
        );

        // Eltern-Bereich öffnen (lädt den Ton-Stand nochmals) und schließen.
        await oeffneTonEinstellungen(tester);
        erwarteStandardTonSichtbar(tester, 'Erster Start');
        await schliesseElternbereich(tester);
        await echteIoAbpumpen(tester);
        await echteIoAbpumpen(tester);
        expect(
          kanal.meldungen,
          isEmpty,
          reason: 'Auch der Eltern-Bereich meldet die fehlende Datei nicht.',
        );
        expect(fehlerBreadcrumbs(kanal), isEmpty);

        // 2. Neustart ohne Speichern: Die Datei fehlt weiterhin → weiterhin
        //    still (kein „zweiter Versuch“, der nun meldet).
        backend = await starteAppWieAufDemGeraet(tester, groesse, ordner);
        await warteBisMusikLaeuft(tester, backend, zeitpunkt: 'Zweiter Start');
        await echteIoAbpumpen(tester);
        await echteIoAbpumpen(tester);
        expect(
          kanal.meldungen,
          isEmpty,
          reason: 'Zweiter Start ohne Speichern: weiterhin kein Bericht.',
        );
        expect(fehlerBreadcrumbs(kanal), isEmpty);

        // 3. Gegenprobe: Eine beschädigte Datei im selben Ordner ist ein
        //    echter Lesefehler und wird wie bisher gemeldet – über denselben
        //    Weg (Datei-Store → Standard-Fehlermelder → Fehlerkanal). Kommt
        //    dieser Bericht an, ist das stille Ergebnis oben belastbar.
        datei.writeAsStringSync('{kein json');
        backend = await starteAppWieAufDemGeraet(tester, groesse, ordner);
        await warteBisMusikLaeuft(tester, backend, zeitpunkt: 'Beschädigte Datei');
        final angekommen = await warteBis(
          tester,
          () => kanal.meldungen.isNotEmpty,
        );
        expect(
          angekommen,
          isTrue,
          reason:
              'Gegenprobe: Eine beschädigte Ton-Datei muss weiterhin '
              'gemeldet werden – bliebe sie aus, wäre das leere Protokoll des '
              'ersten Starts nicht aussagekräftig.',
        );
        // Nachziehen lassen: die Meldung kommt synchron mit dem Datei-Zugriff;
        // hier darf keine zweite mehr dazukommen.
        await echteIoAbpumpen(tester);
        await echteIoAbpumpen(tester);
        expect(
          kanal.meldungen,
          hasLength(1),
          reason: 'Genau ein Bericht: der beschädigte Inhalt (ein Ladevorgang).',
        );
        expect(
          '${kanal.meldungen.single.fehler}',
          startsWith('Ton-Einstellungen lesen (Regler): '),
          reason: 'Der Bericht nennt den Vorgang („lesen (Regler)“).',
        );
        expect(
          fehlerBreadcrumbs(kanal),
          hasLength(1),
          reason: 'Vor der Meldung steht genau ein Fehler-Breadcrumb.',
        );
        // Die App stürzt dabei nicht ab und zeigt den Standard.
        erwarteKeineFehlermeldung(tester, 'Beschädigte Datei');
        await oeffneTonEinstellungen(tester);
        erwarteStandardTonSichtbar(tester, 'Beschädigte Datei');
        if (name == '800x1280') {
          await foto(tester, 'ap3-beschaedigte-datei-elternbereich-$name');
        }
      },
    );

    // ---- Fortsetzung: Nach dem stillen ersten Start speichern und neu
    //      starten: Die Datei wird geschrieben, ihr Wert erscheint, weiterhin
    //      ohne Bericht (der stille Pfad läuft in den normalen über).

    testWidgets(
      'A3.1 Fortsetzung ($name): Nach dem ersten Start zieht ein Elternteil '
      'den Musik-Regler mit dem Finger auf 30 % → die Ton-Einstellungsdatei '
      'entsteht mit diesem Wert → App neu starten → der Eltern-Bereich zeigt '
      '30 % / 100 %, weiterhin ohne Bericht',
      (tester) async {
        final ordner = frischerOrdner('wizzydo_ap89_ap3_3_');
        final datei = File('${ordner.path}/$dateiName');
        final kanal = verwendeAufzeichnendenFehlerkanal();

        var backend = await starteAppWieAufDemGeraet(tester, groesse, ordner);
        await warteBisMusikLaeuft(tester, backend, zeitpunkt: 'Erster Start');
        await oeffneTonEinstellungen(tester);
        erwarteStandardTonSichtbar(tester, 'Erster Start');

        // Musik-Regler mit dem Daumen von 80 % auf 30 % ziehen: setzt den
        // Wert, das Loslassen speichert.
        await zieheMusikRegler(tester, von: standardMusik, nach: 0.3);
        expect(
          wertVon(tester, 'musik'),
          closeTo(0.3, 0.03),
          reason: 'Der Zug setzt „Musik“ auf etwa 30 %.',
        );
        expect(wertVon(tester, 'effekte'), closeTo(standardEffekte, 1e-9));

        // Gespeichert? Die Datei entsteht (echtes Schreiben außerhalb der
        // Fake-Zone) und trägt die beiden Reglerwerte.
        Map<String, Object?>? gespeichert;
        bool lesbar() {
          if (!datei.existsSync()) return false;
          try {
            final inhalt = jsonDecode(datei.readAsStringSync());
            if (inhalt is Map<String, Object?> &&
                inhalt.containsKey('musik') &&
                inhalt.containsKey('effekte')) {
              gespeichert = inhalt;
              return true;
            }
          } on FormatException {
            // noch nicht vollständig geschrieben
          }
          return false;
        }

        String dateiStand() => datei.existsSync()
            ? 'vorhanden, Inhalt: ${datei.readAsStringSync()}'
            : 'nicht vorhanden';
        expect(
          await warteBis(tester, lesbar),
          isTrue,
          reason:
              'Das Speichern nach dem Loslassen legt die Ton-Einstellungsdatei '
              'vollständig an (Datei: $dateiStand(), Regler „Musik“ zeigt '
              '${wertVon(tester, 'musik')}).',
        );
        expect(
          (gespeichert!['musik'] as num).toDouble(),
          closeTo(0.3, 0.03),
          reason: 'In der Datei steht der eingestellte Musik-Wert.',
        );
        expect(
          (gespeichert!['effekte'] as num).toDouble(),
          closeTo(standardEffekte, 1e-9),
          reason: 'Effekte bleiben im Standard.',
        );
        await echteIoAbpumpen(tester);

        // App schließen (Sheet zu) und neu starten: dieselbe Datei.
        await schliesseElternbereich(tester);
        backend = await starteAppWieAufDemGeraet(tester, groesse, ordner);
        await warteBisMusikLaeuft(tester, backend, zeitpunkt: 'Neustart');
        await oeffneTonEinstellungen(tester);
        await echteIoAbpumpen(tester);
        expect(
          wertVon(tester, 'musik'),
          closeTo(0.3, 0.03),
          reason:
              'Nach dem Neustart steht der gespeicherte Musik-Wert am Regler '
              '(Datei: $dateiStand(), Backend-Protokoll: ${backend.calls}).',
        );
        expect(
          prozentText(tester, 'musik'),
          anyOf('29 %', '30 %', '31 %'),
          reason: 'Der Regler liest den gespeicherten Wert (rund 30 %).',
        );
        expect(
          wertVon(tester, 'effekte'),
          closeTo(standardEffekte, 1e-9),
          reason: 'Effekte bleiben im Standard.',
        );
        expect(
          segmentGewaehlt(tester, AudioPreset.standard),
          isFalse,
          reason: 'Eigene Einstellung (30 %/100 %): kein Preset gewählt.',
        );
        expect(
          kanal.meldungen,
          isEmpty,
          reason:
              'Auch das Speichern und das Lesen der vorhandenen Datei melden '
              'nichts.',
        );
        expect(fehlerBreadcrumbs(kanal), isEmpty);
        erwarteKeineFehlermeldung(tester, 'Neustart');
        if (name == '800x1280') {
          await foto(tester, 'ap3-gespeichert-neustart-elternbereich-$name');
        }
      },
    );
  }
}
