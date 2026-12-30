import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/kasse.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/mathe/generator.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/market/geld_stueck.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/market/waren_regal.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';

/// AP9 (Issue 37 „Markt: große Beträge ohne Dauertippen“), geändert mit
/// Issue #111 (kein 1000-€-Schein):
/// - Kriterium 21: Im Markt (Klasse 4) ist jede Aufgabe mit höchstens sechs
///   Tipps lösbar (Obergrenze 2.000 €, gelegt mit mehreren 500ern).
/// - Kriterium 22 (neu gefasst): Es gibt keinen 1000-€-Schein, weder im
///   Geld-Schlitten noch in den Sätzen der Verkäufer-Aufgaben; 1000 € und
///   2000 € lassen sich mit 500-€-Scheinen legen und bezahlen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Unabhängige gierige Stückzahl (prüft die Kasse nicht gegen sich selbst).
  int zaehleGierigeScheine(int betrag, List<int> werte) {
    final sortiert = [...werte]..sort((a, b) => b.compareTo(a));
    var rest = betrag;
    var tipps = 0;
    while (rest > 0) {
      final naechster = sortiert.firstWhere((w) => w <= rest);
      rest -= naechster;
      tipps++;
    }
    return tipps;
  }

  /// Asset-Pfad eines Image-Widgets (auch in ResizeImage verpackt).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  group('AP9-21: Klasse-4-Markt ≤ 2.000 € und jede Aufgabe in ≤ 6 Tipps lösbar', () {
    test('Property-Test über 600 Seeds (3.000 Aufgaben): alle Kassen-Aufträge '
        '≤ 2.000 € und gierig in ≤ 6 Tipps lösbar (inkl. Bezahlen-Knopf)', () {
      final kasse4 = Kasse.fuerKlasse(4);
      final werte4 = kasse4.geldStuecke.map((s) => s.wert).toList();
      var kundenGesehen = 0;
      var verkaeuferGesehen = 0;
      var vielfachGesehen = 0;
      var blasenGesehen = 0;
      var ueberTausend = 0;
      var exakt1000 = 0;
      var exakt2000 = 0;
      var maxGeldTipps = 0;

      for (var seed = 0; seed < 600; seed++) {
        final runde = MarktRunde(klasse: 4, rng: math.Random(seed));
        for (var i = 0; i < MarktRunde.auftraegeZahlStandard; i++) {
          final auftrag = runde.auftrag!;
          final lage =
              'Seed $seed, Auftrag $i (${auftrag.art.name}): '
              '${auftrag.aufgabe}';
          if (auftrag.istKassenAuftrag) {
            final ziel = auftrag.zielBetrag;
            expect(ziel, greaterThan(0), reason: lage);
            expect(
              ziel,
              lessThanOrEqualTo(MatheGenerator.marktObergrenzeKlasse4),
              reason: '$lage: Obergrenze 2.000 € überschritten',
            );
            final tipps = zaehleGierigeScheine(ziel, werte4);
            expect(
              tipps,
              kasse4.gierigeTipps(ziel),
              reason: '$lage: Kasse.gierigeTipps stimmt überein',
            );
            expect(
              tipps,
              lessThanOrEqualTo(6),
              reason: '$lage: $ziel € braucht $tipps Scheine (> 6)',
            );
            // Selbst inklusive des Bezahlen-Tipps höchstens 6 Tipps.
            expect(
              tipps + 1,
              lessThanOrEqualTo(6),
              reason: '$lage: $ziel € braucht $tipps Scheine + Bezahlen (> 6)',
            );
            if (tipps > maxGeldTipps) maxGeldTipps = tipps;
            if (ziel >= 1000) ueberTausend++;
            if (ziel == 1000) exakt1000++;
            if (ziel == 2000) exakt2000++;

            if (auftrag.art == MarktAuftragArt.kunde) {
              kundenGesehen++;
              expect(auftrag.waren[0].preis % 100, 0, reason: lage);
              expect(auftrag.waren[1].preis % 100, 0, reason: lage);
              expect(
                auftrag.waren[0].preis + auftrag.waren[1].preis,
                ziel,
                reason: lage,
              );
            } else if (auftrag.art == MarktAuftragArt.verkaeufer) {
              verkaeuferGesehen++;
              expect(
                auftrag.schein,
                anyOf(200, 500),
                reason: '$lage: Verkäufer-Schein (kein 1000-€-Schein)',
              );
              expect(
                auftrag.schein! - auftrag.waren.single.preis,
                ziel,
                reason: lage,
              );
            } else if (auftrag.art == MarktAuftragArt.vielfach) {
              vielfachGesehen++;
              final n = auftrag.aufgabe.zahlen.first;
              final p = auftrag.aufgabe.zahlen.last;
              expect(
                n,
                inInclusiveRange(3, 6),
                reason: '$lage: Regal, Satz und Betrag stimmen überein (n ≤ 6)',
              );
              expect(auftrag.waren, hasLength(n), reason: lage);
              final satz = MarktSatz.fuer(auftrag).text;
              expect(satz, contains('Ich nehme $n '), reason: lage);
              expect(satz, contains('für je $p €'), reason: lage);
              expect(n * p, ziel, reason: lage);
            }
          } else {
            blasenGesehen++;
            // Vergleich / Teilen: ein Tipp auf die richtige Antwort-Blase.
            expect(
              auftrag.aufgabe.optionen,
              contains(auftrag.aufgabe.antwort),
              reason: lage,
            );
          }

          runde.debugLoeseAuftrag();
          runde.tick(MarktRunde.lobDauer);
        }
        expect(runde.phase, MarktRundenPhase.abgeschlossen);
      }

      expect(kundenGesehen, 600);
      expect(verkaeuferGesehen, 600);
      expect(vielfachGesehen, 600);
      expect(blasenGesehen, 1200);
      expect(ueberTausend, greaterThan(200), reason: 'Beträge ab 1000 € kommen regelmäßig vor');
      expect(exakt1000, greaterThan(10), reason: 'Betrag 1000 € kommt vor');
      expect(exakt2000, greaterThan(10), reason: 'Obergrenze 2000 € wird erreicht');
      expect(maxGeldTipps, lessThanOrEqualTo(5));
    });

    test('Geld-Generator Klasse 4 liefert für 1.000 Seeds je Geld-Familie '
        'gültige Beträge ≤ 2.000 € und ≤ 6 Tipps', () {
      const generator = MatheGenerator();
      final kasse4 = Kasse.fuerKlasse(4);
      for (final familie in const <Aufgabenfamilie>[
        Aufgabenfamilie.geldSumme,
        Aufgabenfamilie.wechselgeld,
        Aufgabenfamilie.vielfache,
      ]) {
        for (var seed = 0; seed < 1000; seed++) {
          final aufgabe = generator.erzeuge(
            klasse: 4,
            familien: {familie},
            rng: math.Random(seed * 19 + familie.index),
          );
          expect(aufgabe.antwort, greaterThan(0));
          expect(
            aufgabe.antwort,
            lessThanOrEqualTo(2000),
            reason: '$familie Seed $seed: ${aufgabe.antwort} > 2000',
          );
          expect(
            kasse4.gierigeTipps(aufgabe.antwort),
            lessThanOrEqualTo(5),
            reason: '$familie Seed $seed: ${aufgabe.antwort} braucht zu viele Tipps',
          );
        }
      }
    });
  });

  group('AP9-22 (geändert mit #111): Kein 1000-€-Schein, große Beträge mit 500ern', () {
    test('assets/ui/schein_500.png liegt im Bundle, ist ein gültiges PNG '
        'im Schein-Verhältnis (~1,81) und kompakt', () async {
      const pfad = BilderbuchAssets.schein500;
      expect(pfad, 'assets/ui/schein_500.png');
      final datei = File(pfad);
      expect(datei.existsSync(), isTrue, reason: '$pfad muss existieren');
      final bytes = datei.readAsBytesSync();
      // PNG-Signatur: 89 50 4E 47 0D 0A 1A 0A.
      const magic = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      for (var i = 0; i < magic.length; i++) {
        expect(bytes[i], magic[i], reason: 'PNG-Signatur Byte $i');
      }
      expect(bytes.length, lessThan(512 * 1024), reason: 'Kompakt fürs APK-Budget');

      final bundleDaten = await rootBundle.load(pfad);
      final codec = await ui.instantiateImageCodec(
        Uint8List.view(
          bundleDaten.buffer,
          bundleDaten.offsetInBytes,
          bundleDaten.lengthInBytes,
        ),
      );
      final frame = await codec.getNextFrame();
      final verhaeltnis = frame.image.width / frame.image.height;
      expect(frame.image.width, greaterThanOrEqualTo(600));
      expect(
        verhaeltnis,
        closeTo(EuroGeld.scheinVerhaeltnis, 0.08),
        reason: 'Gleiche Proportionen wie die übrigen Scheine (~1,81)',
      );
      frame.image.dispose();
    });

    test('Für 1000 € gibt es keine Grafik; die großen Scheine haben je eine '
        'eigene Grafik und Farbe', () {
      expect(EuroGeld.assetFuer(1000), isNull);
      expect(File('assets/ui/schein_1000.png').existsSync(), isFalse);
      const gross = <int>[50, 100, 200, 500];
      expect({for (final wert in gross) EuroGeld.assetFuer(wert)}, hasLength(4));
      expect({for (final wert in gross) EuroGeld.fallbackFarbe(wert)}, hasLength(4));
      expect(EuroGeld.bezeichnung(500), '500-Euro-Schein');
    });

    test('Kein Kunde zahlt mit einem 1000-€-Schein (1.000 Verkäufer-Aufgaben)', () {
      const generator = MatheGenerator();
      final scheine = <int>{
        for (var seed = 0; seed < 1000; seed++)
          generator
              .erzeuge(
                klasse: 4,
                familien: const {Aufgabenfamilie.wechselgeld},
                rng: math.Random(seed),
              )
              .zahlen
              .first,
      };
      expect(scheine, {200, 500});
    });

    for (final (name, groesse) in const <(String, Size)>[
      ('600x960', Size(600, 960)),
      ('800x1280', Size(800, 1280)),
    ]) {
      testWidgets(
        'MarktScreen (Klasse 4): 1000 € und 2000 € aus 500ern legbar, kein '
        '1000-€-Schein, kein Überlauf ($name dp)',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          final controller = ProgressController(
            initialState: const ProgressState(lernstand: Lernstand(klasse: 4)),
          );
          addTearDown(controller.dispose);

          // Feste Kunden-Aufgabe mit Ziel 1000 € und einer Ware zu 1800 €
          // (prüft zugleich 1000-€-Bezahlung und vierstelliges Preisschild).
          final runde = MarktRunde(
            klasse: 4,
            rng: math.Random(7),
            antwortMelder: controller.erfasseMatheAntwort,
          );
          addTearDown(runde.dispose);
          runde.auftrag = MarktAuftrag(
            art: MarktAuftragArt.kunde,
            aufgabe: MatheAufgabe(
              klasse: 4,
              familie: Aufgabenfamilie.geldSumme,
              zauberspruch: '600 € + 400 €',
              antwort: 1000,
              optionen: const <int>[900, 1000, 1200, 1500],
              zahlen: const <int>[600, 400],
            ),
            waren: const <MarktWare>[
              MarktWare(motiv: 'ball', name: 'Ball', preis: 600),
              MarktWare(motiv: 'buch', name: 'Buch', artikel: 'das', preis: 400),
            ],
            dekoWare: const MarktWare(motiv: 'apfel', name: 'Apfel', preis: 1800),
          );

          await tester.pumpWidget(
            ProgressScope(
              controller: controller,
              child: MaterialApp(
                theme: AppTheme.bilderbuch,
                home: MarktScreen(runde: runde),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);

          // Der größte Schein ist der 500er: sichtbar, als PNG gerendert (kein
          // CustomPaint), ein großes Touch-Ziel ≥ 72 × 72 dp im Bildschirm.
          expect(find.byKey(const ValueKey<String>('markt-schein-1000')), findsNothing);
          final schein500 = find.byKey(const ValueKey<String>('markt-schein-500'));
          expect(schein500.hitTestable(), findsOneWidget);
          final rect = tester.getRect(schein500);
          expect(rect.width, greaterThanOrEqualTo(72));
          expect(rect.height, greaterThanOrEqualTo(72));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(groesse.width + 0.5));
          expect(rect.bottom, lessThanOrEqualTo(groesse.height + 0.5));
          expect(
            find.descendant(
              of: find.byType(MarktScreen),
              matching: find.byType(CustomPaint),
            ),
            findsNothing,
          );

          final scheinBild = find.descendant(
            of: schein500,
            matching: find.byType(Image),
          );
          expect(scheinBild, findsOneWidget);
          expect(
            assetVon(tester.widget<Image>(scheinBild)),
            BilderbuchAssets.schein500,
          );
          expect(tester.widget<Image>(scheinBild).fit, BoxFit.contain);

          // Vierstelliges Preisschild „1800 €“ steht vollständig im Regal.
          expect(find.text('1800 €'), findsOneWidget);

          Future<void> lege500er(int anzahl) async {
            for (var i = 0; i < anzahl; i++) {
              await tester.tap(schein500);
              await tester.pump(const Duration(milliseconds: 80));
            }
          }

          // 2× tippen → 1000 € auf dem Tisch, zwei 500er sichtbar.
          await lege500er(2);
          expect(
            tester.widget<Text>(find.byKey(MarktKeys.summe)).data,
            '1000 €',
          );
          final tischBilder = find.descendant(
            of: find.byKey(MarktKeys.tisch),
            matching: find.byType(Image),
          );
          expect(tischBilder, findsNWidgets(2));
          expect(
            assetVon(tester.widget<Image>(tischBilder.first)),
            BilderbuchAssets.schein500,
          );

          // 4× tippen → 2000 € auf dem Tisch + falscher Betrag (Hinweis) –
          // kein Überlauf.
          await lege500er(2);
          expect(
            tester.widget<Text>(find.byKey(MarktKeys.summe)).data,
            '2000 €',
          );
          expect(tischBilder, findsNWidgets(4));
          await tester.tap(find.byKey(MarktKeys.bezahlen));
          await tester.pump(const Duration(milliseconds: 120));
          expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Zurücklegen → 2× 500 € → Bezahlen → Auftrag gelöst!
          await tester.tap(find.byKey(MarktKeys.zuruecklegen));
          await tester.pump(const Duration(milliseconds: 80));
          expect(
            tester.widget<Text>(find.byKey(MarktKeys.summe)).data,
            '0 €',
          );
          await lege500er(2);
          await tester.tap(find.byKey(MarktKeys.bezahlen));
          await tester.pump(const Duration(milliseconds: 120));
          expect(find.byKey(MarktKeys.lob), findsOneWidget);
          expect(find.text(MarktTexte.lob), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'Echte App (Klasse 4): Home → Mathe-Markt → 5 Aufträge inkl. '
        'Betrag ab 1000 € und Vielfach-Kauf, jeder in ≤ 6 Tipps → Rundenende → '
        'Fertig ($name dp)',
        (tester) async {
          stelleGroesseEin(tester, groesse);
          final controller = ProgressController(
            initialState: const ProgressState(lernstand: Lernstand(klasse: 4)),
          );
          addTearDown(controller.dispose);

          // Seed 1 liefert im Kunden-Auftrag eine Summe ≥ 1000 € und im
          // Vielfach-Kauf einen regulären Klasse-4-Auftrag.
          const seedAbTausend = 1;
          final vorab = MarktRunde(klasse: 4, rng: math.Random(seedAbTausend));
          expect(vorab.auftrag!.zielBetrag, greaterThanOrEqualTo(1000));
          vorab.dispose();

          await tester.pumpWidget(
            LernolinoApp(
              key: UniqueKey(),
              soundBackend: RecordingSoundBackend(),
              progressController: controller,
              marktSeed: seedAbTausend,
            ),
          );
          await tester.pump(const Duration(milliseconds: 400));

          await tester.tap(find.byKey(const ValueKey<String>('home-markt')));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(MarktScreen), findsOneWidget);

          var betraegeAbTausend = 0;
          final kundenMuster = RegExp(
            r'^Ich nehme (\S+) (.+?) und (\S+) (.+?)\. Wie viel kostet das\?$',
          );
          final wechselMuster = RegExp(
            r'^Ich nehme (\S+) (.+?) und zahle mit (\d+) €\. Wie viel Wechselgeld bekomme ich\?$',
          );
          final vielfachMuster = RegExp(
            r'^Ich nehme (\d+) (.+?) für je (\d+) €\. Wie viel kostet das\?$',
          );
          final teilMuster = RegExp(
            r'^(\d+) Äpfel gerecht auf (\d+) Tüten\. Wie viele in jede Tüte\?$',
          );
          final preisMuster = RegExp(r'^(\d+) €$');
          const warenNamen = <String, String>{
            'apfel': 'Apfel',
            'ball': 'Ball',
            'buch': 'Buch',
          };

          String liesSatz() {
            final t = tester.widget<Text>(
              find.descendant(
                of: find.byKey(MarktKeys.spruch),
                matching: find.byType(Text),
              ),
            );
            return t.data ?? t.textSpan!.toPlainText();
          }

          int liesSchild(Key id) {
            final schild = find.descendant(
              of: find.byKey(id),
              matching: find.byType(PreisSchild),
            );
            final text = tester
                .widget<Text>(
                  find.descendant(of: schild, matching: find.byType(Text)),
                )
                .data!;
            return int.parse(text);
          }

          int preisFuerName(String wareName) {
            final wareKeyMuster = RegExp(r'^markt-ware-(\d+)-(.+)$');
            for (final element in find.byWidgetPredicate((w) {
              final k = w.key;
              return k is ValueKey<String> && wareKeyMuster.hasMatch(k.value);
            }).evaluate()) {
              final keyVal = (element.widget.key as ValueKey<String>).value;
              final motiv = wareKeyMuster.firstMatch(keyVal)!.group(2)!;
              if (warenNamen[motiv] != wareName) continue;
              final schild = find.descendant(
                of: find.byKey(element.widget.key!),
                matching: find.byType(PreisSchild),
              );
              final text = tester
                  .widget<Text>(
                    find.descendant(of: schild, matching: find.byType(Text)),
                  )
                  .data!;
              return int.parse(preisMuster.firstMatch(text)!.group(1)!);
            }
            fail('Ware „$wareName“ nicht im Regal gefunden.');
          }

          for (var auftragNr = 0; auftragNr < 5; auftragNr++) {
            var satz = liesSatz();
            // Issue #7: Der Stapel-Vergleich startet in Schritt 1 (nur die
            // Frage nach dem Stapel, noch keine Blasen) – wie ein Kind erst
            // den größeren Stapel antippen, dann steht die Zahl-Frage.
            if (satz == 'Welcher Stapel hat mehr Äpfel?') {
              final a = liesSchild(MarktKeys.stapelA);
              final b = liesSchild(MarktKeys.stapelB);
              expect(find.byKey(MarktKeys.antwort(0)), findsNothing);
              await tester.tap(
                find.byKey(a > b ? MarktKeys.stapelA : MarktKeys.stapelB).hitTestable(),
              );
              await tester.pump(const Duration(milliseconds: 120));
              satz = liesSatz();
              expect(satz, 'Wie viele mehr?');
            }
            if (find.byKey(MarktKeys.antwort(0)).evaluate().isNotEmpty) {
              // Vergleich oder Teilen: 1 Tipp auf die richtige Blase.
              final ergebnis = teilMuster.hasMatch(satz)
                  ? liesSchild(MarktKeys.teilenAepfel) ~/
                      liesSchild(MarktKeys.teilenTueten)
                  : liesSchild(MarktKeys.stapelA) -
                      liesSchild(MarktKeys.stapelB);
              var getippt = false;
              for (var i = 0; i < 4; i++) {
                final blase = find.byKey(MarktKeys.antwort(i));
                final zahl = tester
                    .widget<Text>(
                      find.descendant(of: blase, matching: find.byType(Text)),
                    )
                    .data;
                if (zahl == '$ergebnis') {
                  await tester.tap(blase.hitTestable());
                  getippt = true;
                  break;
                }
              }
              expect(getippt, isTrue, reason: 'Richtige Blase für „$satz“');
            } else {
              final int ziel;
              if (kundenMuster.hasMatch(satz)) {
                final m = kundenMuster.firstMatch(satz)!;
                ziel = preisFuerName(m.group(2)!) + preisFuerName(m.group(4)!);
              } else if (wechselMuster.hasMatch(satz)) {
                final m = wechselMuster.firstMatch(satz)!;
                ziel = int.parse(m.group(3)!) - preisFuerName(m.group(2)!);
              } else if (vielfachMuster.hasMatch(satz)) {
                final m = vielfachMuster.firstMatch(satz)!;
                ziel = int.parse(m.group(1)!) * int.parse(m.group(3)!);
              } else {
                fail('Unerwarteter Satz: „$satz“');
              }
              expect(ziel, lessThanOrEqualTo(2000), reason: satz);
              if (ziel >= 1000) betraegeAbTausend++;

              // Gierig über den sichtbaren Geld-Schlitten legen.
              final stueckMuster = RegExp(r'^markt-(muenze|schein)-(\d+)$');
              final stuecke = <(int, Key)>[];
              for (final w in tester.widgetList<InkWell>(find.byType(InkWell))) {
                final k = w.key;
                if (k is! ValueKey<String>) continue;
                final m = stueckMuster.firstMatch(k.value);
                if (m != null) stuecke.add((int.parse(m.group(2)!), k));
              }
              stuecke.sort((a, b) => b.$1.compareTo(a.$1));
              expect(
                stuecke.map((s) => s.$1),
                [500, 200, 100, 50, 20, 10, 5, 2, 1],
                reason: 'Der größte Schein im Schlitten ist der 500er',
              );

              var rest = ziel;
              var tipps = 0;
              while (rest > 0) {
                final passt = stuecke.firstWhere((s) => s.$1 <= rest);
                await tester.tap(find.byKey(passt.$2).hitTestable());
                await tester.pump(const Duration(milliseconds: 60));
                rest -= passt.$1;
                tipps++;
              }
              expect(
                tipps,
                lessThanOrEqualTo(6),
                reason: 'Auftrag „$satz“ ($ziel €) braucht ≤ 6 Geld-Tipps',
              );
              await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
            }

            await tester.pump(const Duration(milliseconds: 120));
            expect(
              find.byKey(MarktKeys.lob).hitTestable(),
              findsOneWidget,
              reason: 'Auftrag $auftragNr („$satz“) gelöst',
            );
            await tester.pump(const Duration(milliseconds: 1900));
            expect(tester.takeException(), isNull);
          }

          expect(
            betraegeAbTausend,
            greaterThanOrEqualTo(1),
            reason: 'Ein Betrag ab 1000 € wurde in der Runde wirklich gelegt',
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(RundenEndeScreen), findsOneWidget);
          expect(find.text('Runde geschafft!'), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey<String>('markt-fertig')).hitTestable());
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 300));
          }
          expect(find.byType(MarktScreen), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
