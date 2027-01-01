import 'dart:typed_data' show Uint8List;

import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/market/antwort_blase.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP3 (Issue 37 „Duell nicht durch Durchtippen gewinnbar“): Eine
/// falsche Antwort im Duell kostet die laufende Aufgabe (Rundenverlust),
/// dargestellt wie der bestehende Rundenverlust durch Time-out.
///
/// Akzeptanzkriterien der Spezifikation:
///
/// 7. „Im Duell hat eine falsche Antwort eine Folge (Rundenverlust); alle
///    Knöpfe durchtippen gewinnt nicht sicher.“
/// 8. „Die Strafe ist wie der bestehende Rundenverlust durch Time-out
///    dargestellt.“
///
/// Gespielt wird wie ein Kind es erlebt: die echte App-Wurzel aus `main.dart`
/// (Start auf dem Home, feste Seeds), Karte „Rechen-Duell“ antippen, den
/// Zauberspruch auf dem Band **lesen und selbst ausrechnen**, Blasen
/// antippen. Geprüft wird allein am Sichtbaren: Funkis Grafik und seine
/// Sprechblase, Lob- und Spruch-Band, die Sterne der Spielerkarten, die
/// Antwort-Blasen (Zahl, Farbe, gesperrt, ruhig), Punkte- und Serie-Badge –
/// und für Kriterium 8 das gerenderte Bild selbst (Pixel des Bildschirms
/// aus zwei App-Starts mit derselben Aufgabe: einmal verliert das Kind sie
/// durch Funkis Treffer nach Time-out, einmal durch eine falsche Antwort).
///
/// Zeit ist fake: Funkis Timer und die kurzen Darstellungen nach einem Stern
/// (1,4 s) laufen über den Ticker des Screens und werden allein über
/// `tester.pump(<Dauer>)` angetrieben. In Klasse 1 (Holz-Liga) tippt Funki
/// nach 12 s (`DuellRunde.drachenVerzoegerung`, Issue #9 AP1); das Kind tippt
/// in den Abläufen immer vorher, der Time-out-Ablauf wartet in Halbsekunden-
/// Schritten, bis Funki von selbst tippt.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern
/// auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// festen Seeds und dem aufzeichnenden Ton-Backend [ton] – ein frischer
  /// App-Start mit leerem Fortschritt; der Home-Screen ist sichtbar.
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse,
    RecordingSoundBackend ton,
  ) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: ton,
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Bildschirmfoto nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  /// Alles, was unter [finder] an Text dasteht (in Reihenfolge, mit „ | “).
  String textUnter(WidgetTester tester, Finder finder) => tester
      .widgetList<Text>(
        find.descendant(of: finder, matching: find.byType(Text)),
      )
      .map((t) => t.data ?? '')
      .join(' | ');

  /// Antwort-Blase [index] (das Widget unter `duell-antwort-<index>`).
  AntwortBlase blaseWidget(WidgetTester tester, int index) => tester
      .widget<AntwortBlase>(
        find.descendant(of: blase(index), matching: find.byType(AntwortBlase)),
      );

  /// Flächenfarbe der Antwort-Blase [index], wie sie dasteht: Weiß im
  /// Frage-Zustand, Lila-Hell gesperrt (nach einem Stern für „Du“ oder Funki),
  /// Orange beim Wackeln einer falsch getippten Blase.
  Color blasenFarbe(WidgetTester tester, int index) =>
      (tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: blaseTouch(index),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration)
          .color!;

  /// Seitlicher Versatz der Antwort-Blase [index] (das Wackeln verschiebt
  /// ihr Touch-Ziel gegen seine Fläche); 0 im Ruhezustand.
  double wobbleVersatz(WidgetTester tester, int index) =>
      tester.getRect(blaseTouch(index)).left - tester.getRect(blase(index)).left;

  /// Punkte-Zahl des Punkte-Badges („10 Punkte“).
  int punkteStand(WidgetTester tester) => int.parse(
    RegExp(r'^(\d+) Punkte$')
        .firstMatch(
          textUnter(tester, imDuell(find.byKey(DuellKeys.punkte))),
        )!
        .group(1)!,
  );

  /// Richtige in Folge des Serie-Badges („1 richtig · ×1“).
  int serieRichtige(WidgetTester tester) => int.parse(
    RegExp(r'^(\d+) richtig · ×[123]$')
        .firstMatch(
          textUnter(tester, imDuell(find.byKey(DuellKeys.streak))),
        )!
        .group(1)!,
  );

  /// Der sichtbare Zustand des Duells nach einem Stern für Funki – gelesen,
  /// wie ein Kind ihn sieht: Funkis Grafik und Blase, Bänder, Sterne, Badges
  /// und jede Antwort-Blase (Zahl, gesperrt, nicht wackelnd, Farbe, Lage).
  /// Nach einer falschen Antwort muss er dem nach Funkis Treffer durch
  /// Time-out entsprechen.
  Map<String, Object?> verlustAnsicht(WidgetTester tester) {
    final reihe = blasen(tester);
    return <String, Object?>{
      'funki': funkiGrafik(tester),
      'denktBlase': imDuell(find.byKey(DuellKeys.dracheDenkt)).evaluate().length,
      'wahlBlase': imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().length,
      'blaseText': funkiBlase(tester),
      'spruchBand': duellSpruch().evaluate().length,
      'lobBand': imDuell(find.byKey(DuellKeys.lob)).evaluate().length,
      'bandText': textUnter(tester, imDuell(find.byKey(DuellKeys.lob))),
      'bandRechteck': tester.getRect(imDuell(find.byKey(DuellKeys.lob))),
      'hinweis': imDuell(find.byKey(DuellKeys.hinweis)).evaluate().length,
      'hinweisText': find.text(DuellTexte.hinweis).evaluate().length,
      'rotesX': imDuell(find.byIcon(Icons.close)).evaluate().length,
      'sterneKind': duellSterne(tester, DuellKeys.kindSterne),
      'sterneFunki': duellSterne(tester, DuellKeys.dracheSterne),
      'punkte': textUnter(tester, imDuell(find.byKey(DuellKeys.punkte))),
      'serie': textUnter(tester, imDuell(find.byKey(DuellKeys.streak))),
      'blasen': <Object?>[
        for (final (index, zahl) in reihe)
          (
            zahl,
            blaseWidget(tester, index).enabled,
            blaseWidget(tester, index).falschGetippt,
            blasenFarbe(tester, index),
            wobbleVersatz(tester, index),
            tester.getRect(blaseTouch(index)),
          ),
      ],
      'rundenEnde': duellRundenEnde().evaluate().length,
    };
  }

  /// Die rohen Pixel des Bildschirms (Rgba8) – das Muster `captureImage` der
  /// Abnahmen: Ebene der RenderView, Bild über `runAsync`.
  Future<Uint8List> bildschirmPixels(WidgetTester tester) async {
    final wurzel = tester.binding.renderViews.first;
    final ebene = wurzel.debugLayer! as OffsetLayer;
    final pixels = await tester.runAsync(() async {
      final image = await ebene.toImage(wurzel.paintBounds);
      try {
        return (await image.toByteData())!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    });
    return pixels!;
  }

  /// Zahl der Bytes, in denen sich zwei Bildschirm-Aufnahmen unterscheiden.
  int abweichendeBytes(Uint8List a, Uint8List b) {
    expect(
      a.length,
      b.length,
      reason: 'Beide Aufnahmen haben dasselbe Bildformat',
    );
    var abweichend = 0;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) abweichend++;
    }
    return abweichend;
  }

  /// Wartet die kurze Darstellung nach einem Stern ab, bis die nächste
  /// Aufgabe auf dem Band steht (oder das Duell zu Ende ist).
  Future<void> warteAufNaechsteAufgabe(WidgetTester tester) async {
    for (
      var i = 0;
      i < 12 &&
          duellSpruch().evaluate().isEmpty &&
          duellRundenEnde().evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(
      duellSpruch().evaluate().isNotEmpty ||
          duellRundenEnde().evaluate().isNotEmpty,
      isTrue,
      reason: 'Nach der kurzen Darstellung kommt die nächste Aufgabe (oder das '
          'Rundenende)',
    );
  }

  group('AP3-7 (Issue 37) Falsche Antwort kostet die Runde', () {
    for (final (name, groesse) in geraete) {
      final suffix = name == '800x1280' ? '' : '-$name';
      testWidgets(
        'AP3-7a ($name dp): App starten → Rechen-Duell → Aufgabe richtig → '
        'nächste Aufgabe falsch: Funki holt den Stern der Aufgabe („Ich hab’s! '
        'N“), die übrigen Knöpfe sind gesperrt, kein Punktabzug → nächste '
        'Aufgabe → richtig: Stern für das Kind → zurück zum Home',
        (tester) async {
          await starteApp(tester, groesse, RecordingSoundBackend());
          await oeffneDuell(tester);

          // Erste Aufgabe richtig: ein Stern für „Du“, 10 Punkte, Serie 1.
          await loeseDuellFrage(tester);
          expect(duellSterne(tester, DuellKeys.kindSterne), 1);
          expect(duellSterne(tester, DuellKeys.dracheSterne), 0);
          expect(punkteStand(tester), 10);
          expect(serieRichtige(tester), 1);

          // Zweite Aufgabe: Das Kind tippt daneben.
          final aufgabe = duellSpruchVon(tester);
          final ergebnis = rechneDuell(aufgabe);
          final reihe = blasen(tester);
          final falschIndex = reihe.firstWhere((b) => b.$2 != ergebnis).$1;
          await tester.tap(blaseTouch(falschIndex).hitTestable());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 60));

          // Die Folge ist sofort da: Die Aufgabe ist an Funki gegangen – er
          // freut sich, seine Blase nennt die richtige Antwort, statt des
          // Spruch-Bands steht das Band (seit dem Trost-Auftrag mit dem Trost
          // „Funki war schneller! Gleich klappt’s.“ statt des Lobs), der Stern
          // liegt bei ihm.
          expect(
            funkiGrafik(tester),
            BilderbuchAssets.dracheFreut,
            reason: 'Funki freut sich über den Stern der Aufgabe',
          );
          expect(
            imDuell(find.byKey(DuellKeys.dracheDenkt)),
            findsNothing,
            reason: 'Funki überlegt nicht mehr',
          );
          expect(
            imDuell(find.byKey(DuellKeys.dracheWahl)).hitTestable(),
            findsOneWidget,
            reason: 'Funkis Sprechblase steht neben ihm',
          );
          expect(
            funkiBlase(tester),
            'Ich hab’s! $ergebnis',
            reason: 'Funkis Blase nennt die richtige Antwort von „$aufgabe“',
          );
          expect(
            imDuell(find.byKey(DuellKeys.lob)).hitTestable(),
            findsOneWidget,
            reason: 'Das Band steht statt des Spruch-Bands',
          );
          expect(
            imDuell(find.byKey(DuellKeys.funkiSchneller)),
            findsOneWidget,
            reason: 'Der Trost-Zustand des Bands trägt seinen eigenen Key',
          );
          expect(
            find.text(DuellTexte.funkiSchneller).hitTestable(),
            findsOneWidget,
            reason: 'Holt Funki den Punkt, steht der Trost im Band',
          );
          expect(
            find.text(DuellTexte.lob),
            findsNothing,
            reason: 'Kein Lob „Super! Weiter geht’s!“, wenn Funki den Punkt holt',
          );
          expect(
            duellSpruch(),
            findsNothing,
            reason: 'Die verlorene Aufgabe „$aufgabe“ steht nicht mehr',
          );
          expect(
            duellSterne(tester, DuellKeys.dracheSterne),
            1,
            reason: 'Der Stern der Aufgabe liegt bei Funki',
          );
          expect(
            duellSterne(tester, DuellKeys.kindSterne),
            1,
            reason: 'Die Sterne des Kindes bleiben (kein Abzug)',
          );
          expect(punkteStand(tester), 10, reason: 'Kein Punktabzug');
          expect(
            serieRichtige(tester),
            0,
            reason: 'Die Serie beginnt nach der falschen Antwort von vorn',
          );

          // Kein eigener Hinweis, kein Wackeln, kein rotes X: Die Blasen der
          // verlorenen Aufgabe stehen noch – gesperrt und ruhig.
          expect(
            imDuell(find.byKey(DuellKeys.hinweis)),
            findsNothing,
            reason: 'Kein Hinweis-Badge (Darstellung wie nach Time-out)',
          );
          expect(
            find.text(DuellTexte.hinweis),
            findsNothing,
            reason: 'Der frühere Hinweis „Fast! Tipp noch einmal.“ ist weg',
          );
          expect(
            imDuell(find.byIcon(Icons.close)),
            findsNothing,
            reason: 'Kein rotes X',
          );
          expect(
            blasen(tester),
            reihe,
            reason: 'Die Antwort-Blasen der verlorenen Aufgabe bleiben stehen',
          );
          for (final (index, _) in reihe) {
            expect(
              blaseWidget(tester, index).enabled,
              isFalse,
              reason: 'Blase $index ist gesperrt',
            );
            expect(
              blaseWidget(tester, index).falschGetippt,
              isFalse,
              reason: 'Blase $index ist nicht als falsch markiert',
            );
            expect(
              blasenFarbe(tester, index),
              BilderbuchFarben.lilaHell,
              reason: 'Blase $index ist gesperrt (Lila-Hell), nicht orange',
            );
            expect(
              wobbleVersatz(tester, index),
              0,
              reason: 'Blase $index wackelt nicht',
            );
          }
          expect(
            duellRundenEnde(),
            findsNothing,
            reason: 'Das Duell läuft weiter (wie nach Time-out)',
          );
          expect(tester.takeException(), isNull);
          await foto(tester, 'ap37-ap3-falsche-antwort-rundenverlust$suffix');

          // Alle Knöpfe durchtippen bringt nichts mehr: Auch ein Tipp auf die
          // richtige Blase ist gesperrt – die Aufgabe ist entschieden.
          for (final (index, _) in reihe) {
            await tester.tap(blaseTouch(index).hitTestable());
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(
            duellSterne(tester, DuellKeys.kindSterne),
            1,
            reason: 'Kein Stern für das Kind: die Aufgabe ist an Funki gegangen',
          );
          expect(duellSterne(tester, DuellKeys.dracheSterne), 1);
          expect(
            duellSpruch(),
            findsNothing,
            reason: 'Noch steht die Verlust-Darstellung',
          );
          expect(imDuell(find.byKey(DuellKeys.lob)), findsOneWidget);
          expect(punkteStand(tester), 10, reason: 'Kein Punktabzug');
          expect(
            duellRundenEnde(),
            findsNothing,
            reason: 'Das Duell läuft weiter',
          );

          // Nach der kurzen Verlust-Darstellung steht die nächste Aufgabe;
          // Funki rechnet wieder, der Punktestand steht 1 : 1.
          await warteAufNaechsteAufgabe(tester);
          final naechste = duellSpruchVon(tester);
          expect(
            naechste,
            isNot(aufgabe),
            reason: 'Die verlorene Aufgabe kommt nicht wieder',
          );
          expect(funkiGrafik(tester), BilderbuchAssets.dracheDenkt);
          expect(duellSterne(tester, DuellKeys.kindSterne), 1);
          expect(duellSterne(tester, DuellKeys.dracheSterne), 1);
          expect(punkteStand(tester), 10);
          if (suffix.isEmpty) {
            await foto(tester, 'ap37-ap3-naechste-aufgabe-nach-verlust');
          }

          // Die Blasen sind wieder frei: Die richtige Antwort gibt dem Kind
          // den Stern (2 : 1), 20 Punkte.
          await loeseDuellFrage(tester);
          expect(
            duellSterne(tester, DuellKeys.kindSterne),
            2,
            reason: 'Die richtige Antwort der nächsten Aufgabe zählt für das Kind',
          );
          expect(duellSterne(tester, DuellKeys.dracheSterne), 1);
          expect(punkteStand(tester), 20);

          // Zurück zum Home-Screen.
          await duellZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    }

    for (final (name, groesse) in geraete) {
      final suffix = name == '800x1280' ? '' : '-$name';
      testWidgets(
        'AP3-7b ($name dp): Alle Knöpfe durchtippen: Das Kind tippt bei jeder '
        'Aufgabe der Reihe nach auf jede Blase – im ersten Duell von links, '
        'nach „Nochmal“ von rechts – und gewinnt nie: Jeder erste Fehltipp '
        'gibt Funki den Stern, Funki holt fünf Sterne, am Ende steht „Knapp!“ '
        '→ „Fertig“ → Home',
        (tester) async {
          await starteApp(tester, groesse, RecordingSoundBackend());
          await oeffneDuell(tester);

          const reihenfolgen = <(int, List<int>)>[
            (1, <int>[0, 1, 2]),
            (2, <int>[2, 1, 0]),
          ];
          for (final (duellNr, reihenfolge) in reihenfolgen) {
            if (duellNr > 1) await duellNochmal(tester);
            expect(duellSterne(tester, DuellKeys.kindSterne), 0);
            expect(duellSterne(tester, DuellKeys.dracheSterne), 0);

            var aufgaben = 0;
            var ersteTippsRichtig = 0;
            while (duellRundenEnde().evaluate().isEmpty) {
              if (++aufgaben > 30) {
                fail('Duell $duellNr endet nach 30 Aufgaben nicht.');
              }
              final aufgabe = duellSpruchVon(tester);
              final ergebnis = rechneDuell(aufgabe);
              final reihe = blasen(tester);
              final sterneKindVor = duellSterne(tester, DuellKeys.kindSterne);
              final sterneFunkiVor = duellSterne(
                tester,
                DuellKeys.dracheSterne,
              );

              // Das Kind tippt alle Knöpfe der Reihe nach – ohne zu rechnen.
              for (final index in reihenfolge) {
                if (!reihe.any((b) => b.$1 == index)) continue;
                await tester.tap(blaseTouch(index).hitTestable());
                await tester.pump(const Duration(milliseconds: 100));
              }

              // Der erste Tipp entscheidet die Aufgabe: Lie er richtig, hat
              // das Kind den Stern schon – die folgenden Tipps sind gesperrt.
              // Lie er falsch, ist die Aufgabe an Funki gegangen – auch die
              // richtige Blase bringt dem Kind dann nichts mehr.
              final ersterTippRichtig =
                  reihe.firstWhere((b) => b.$1 == reihenfolge.first).$2 ==
                  ergebnis;
              if (ersterTippRichtig) ersteTippsRichtig++;
              expect(
                duellSterne(tester, DuellKeys.kindSterne),
                sterneKindVor + (ersterTippRichtig ? 1 : 0),
                reason: 'Duell $duellNr, Aufgabe „$aufgabe“ (richtig: '
                    '$ergebnis, getippt der Reihe nach $reihenfolge): Das Kind '
                    'bekommt nur dann den Stern, wenn sein erster Tipp richtig '
                    'war',
              );
              expect(
                duellSterne(tester, DuellKeys.dracheSterne),
                sterneFunkiVor + (ersterTippRichtig ? 0 : 1),
                reason: 'Duell $duellNr, Aufgabe „$aufgabe“: Jeder erste '
                    'Fehltipp gibt Funki den Stern',
              );
              expect(
                duellSpruch(),
                findsNothing,
                reason: 'Duell $duellNr, Aufgabe „$aufgabe“: Sie ist '
                    'entschieden, kein weiterer Tipp zählt',
              );
              expect(
                find.text('Duell gewonnen!'),
                findsNothing,
                reason: 'Duell $duellNr: kein Sieg vor fünf eigenen Sternen',
              );

              // Kurze Darstellung abwarten: nächste Aufgabe oder Rundenende.
              await warteAufNaechsteAufgabe(tester);
            }
            await tester.pump(const Duration(milliseconds: 200));

            // Das Ende des durchgetippten Duells: keine Sieg-Anzeige,
            // „Knapp!“ mit der freundlichen Zeile, ohne XP-Badge; Funki hat
            // fünf Sterne, das Kind keine fünf.
            expect(
              duellRundenEnde().hitTestable(),
              findsOneWidget,
              reason: 'Duell $duellNr ist zu Ende',
            );
            expect(
              find.text('Duell gewonnen!'),
              findsNothing,
              reason: 'Duell $duellNr: Alle Knöpfe durchtippen gewinnt nicht',
            );
            expect(
              find.text('Knapp!').hitTestable(),
              findsOneWidget,
              reason: 'Duell $duellNr endet als Niederlage',
            );
            expect(
              find.text(RundenEndeTexte.duellNiederlageZeile),
              findsOneWidget,
              reason: 'Die freundliche Niederlagen-Zeile des Rundenendes',
            );
            expect(
              find.byKey(DuellKeys.xp),
              findsNothing,
              reason: 'Duell $duellNr: Ohne Sieg gibt es kein XP-Badge',
            );
            expect(
              duellSterne(tester, DuellKeys.dracheSterne),
              5,
              reason: 'Duell $duellNr: Funki hat fünf Sterne',
            );
            expect(
              duellSterne(tester, DuellKeys.kindSterne),
              lessThan(5),
              reason: 'Duell $duellNr: Das Kind hat keine fünf Sterne',
            );
            expect(
              ersteTippsRichtig,
              lessThan(5),
              reason: 'Duell $duellNr: Das Kind hat weniger als fünf Aufgaben '
                  'mit dem ersten Tipp richtig',
            );
            if (duellNr == 1) {
              await foto(tester, 'ap37-ap3-durchtippen-knapp$suffix');
            }
          }

          // „Fertig“: zurück zum Home-Screen.
          await duellFertig(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    }

    testWidgets(
      'AP3-7c (800x1280 dp): Zwei Finger auf einmal – einer auf einer falschen, '
      'einer auf der richtigen Blase, beide heben gleichzeitig ab: Es zählt nur '
      'der erste Tipp, der zweite hat keine Wirkung (kein Doppel-Stern, kein '
      'Rückweg) → nächste Aufgabe → zurück zum Home',
      (tester) async {
        await starteApp(tester, grossGeraet, RecordingSoundBackend());
        await oeffneDuell(tester);

        // Zwei Finger liegen auf einer falschen und auf der richtigen Blase,
        // beide heben gleichzeitig ab: Der Fehltipp kommt zuerst.
        var reihe = blasen(tester);
        var ergebnis = rechneDuell(duellSpruchVon(tester));
        var falschIndex = reihe.firstWhere((b) => b.$2 != ergebnis).$1;
        var richtigIndex = reihe.firstWhere((b) => b.$2 == ergebnis).$1;
        final fingerFalsch = await tester.startGesture(
          tester.getCenter(blaseTouch(falschIndex).hitTestable()),
        );
        final fingerRichtig = await tester.startGesture(
          tester.getCenter(blaseTouch(richtigIndex).hitTestable()),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await fingerFalsch.up();
        await fingerRichtig.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          duellSterne(tester, DuellKeys.dracheSterne),
          1,
          reason: 'Der zuerst losgelassene Fehltipp gibt Funki den Stern',
        );
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          0,
          reason:
              'Der zweite Finger auf der richtigen Blase wirkt nicht mehr: '
              'Die Aufgabe ist entschieden',
        );
        expect(duellSpruch(), findsNothing);
        expect(imDuell(find.byKey(DuellKeys.lob)), findsOneWidget);
        expect(punkteStand(tester), 0);

        // Nächste Aufgabe: Wieder zwei Finger, jetzt kommt der richtige Tipp
        // zuerst – der zweite hat keine Wirkung (kein Doppel-Stern, kein
        // Rückweg).
        await warteAufNaechsteAufgabe(tester);
        reihe = blasen(tester);
        ergebnis = rechneDuell(duellSpruchVon(tester));
        falschIndex = reihe.firstWhere((b) => b.$2 != ergebnis).$1;
        richtigIndex = reihe.firstWhere((b) => b.$2 == ergebnis).$1;
        final fingerRichtig2 = await tester.startGesture(
          tester.getCenter(blaseTouch(richtigIndex).hitTestable()),
        );
        final fingerFalsch2 = await tester.startGesture(
          tester.getCenter(blaseTouch(falschIndex).hitTestable()),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await fingerRichtig2.up();
        await fingerFalsch2.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          1,
          reason: 'Der zuerst losgelassene richtige Tipp gibt dem Kind den Stern',
        );
        expect(
          duellSterne(tester, DuellKeys.kindSterne),
          1,
          reason:
              'Der zweite Finger auf der falschen Blase nimmt dem Kind den '
              'Stern nicht wieder',
        );
        expect(
          duellSterne(tester, DuellKeys.dracheSterne),
          1,
          reason: 'Und gibt Funki keinen weiteren Stern',
        );
        expect(punkteStand(tester), 10);
        expect(tester.takeException(), isNull);
        await duellZurueckLaufend(tester);
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  });

  group('AP3-8 (Issue 37) Darstellung wie nach Time-out', () {
    for (final (name, groesse) in geraete) {
      testWidgets(
        'AP3-8 ($name dp): Dieselbe Aufgabe, zweimal verloren – im ersten '
        'App-Start durch Funkis Treffer nach Time-out, im zweiten durch eine '
        'falsche Antwort: Funkis Freudendarstellung, Blase, Lob-Band, Sterne, '
        'Badges und gesperrte Blasen sind gleich, der Bildschirm ist '
        'pixelgleich, der Ton derselbe; danach läuft das Duell weiter',
        (tester) async {
          // ---- 1) Time-out: Das Kind tippt nicht, Funki trifft ------------
          final tonZeit = RecordingSoundBackend();
          await starteApp(tester, groesse, tonZeit);
          await oeffneDuell(tester);
          final aufgabe = duellSpruchVon(tester);
          final ergebnis = rechneDuell(aufgabe);
          final reihe = blasen(tester);
          final pixelsFrage = await bildschirmPixels(tester);
          if (name == '800x1280') {
            await foto(tester, 'ap37-ap3-duell-aufgabe');
          }
          final tonAbZeit = tonZeit.plays.length;

          // Funki tippt nach seiner Antwortzeit von selbst.
          var halbeSekunden = 0;
          while (
              imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().isEmpty) {
            await tester.pump(const Duration(milliseconds: 500));
            if (++halbeSekunden > 26) {
              fail('Funki tippt auch nach 13 s nicht selbst an.');
            }
          }
          expect(
            funkiBlase(tester),
            'Ich hab’s! $ergebnis',
            reason: 'Voraussetzung des Vergleichs: Funki trifft nach Time-out '
                '(Seed $spielSeed)',
          );
          // 1,1 s in der Darstellung (1,4 s): Die Grafik `drache_freut` ist
          // dekodiert, kein Tipp-Effekt mehr unterwegs.
          await tester.pump(const Duration(milliseconds: 1000));
          await ladeBilder(tester);
          final ansichtZeit = verlustAnsicht(tester);
          final pixelsZeit = await bildschirmPixels(tester);
          final toneZeit = <(String, String?, double?)>[
            for (final c in tonZeit.plays.sublist(tonAbZeit))
              (c.method, c.asset, c.volume),
          ];
          if (name == '800x1280') {
            await foto(tester, 'ap37-ap3-timeout-rundenverlust');
          }

          // Nach Time-out läuft das Duell weiter: nächste Aufgabe.
          await warteAufNaechsteAufgabe(tester);
          expect(
            duellSpruchVon(tester),
            isNot(aufgabe),
            reason: 'Nach Funkis Treffer kommt die nächste Aufgabe',
          );
          await duellZurueckLaufend(tester);

          // ---- 2) Falsche Antwort: frischer App-Start, dieselbe Aufgabe ----
          final tonFehler = RecordingSoundBackend();
          await starteApp(tester, groesse, tonFehler);
          await oeffneDuell(tester);
          expect(
            duellSpruchVon(tester),
            aufgabe,
            reason: 'Voraussetzung des Vergleichs: derselbe App-Start mit '
                'Seed $spielSeed stellt dieselbe erste Aufgabe',
          );
          expect(
            blasen(tester),
            reihe,
            reason: 'Voraussetzung des Vergleichs: dieselben Antwort-Blasen',
          );
          final tonAbFehler = tonFehler.plays.length;
          await tester.tap(
            blaseTouch(reihe.firstWhere((b) => b.$2 != ergebnis).$1)
                .hitTestable(),
          );
          await tester.pump();
          // 1,1 s in der Darstellung (1,4 s) – derselbe Zeitpunkt wie oben.
          await tester.pump(const Duration(milliseconds: 1000));
          await ladeBilder(tester);
          final ansichtFehler = verlustAnsicht(tester);
          final pixelsFehler = await bildschirmPixels(tester);
          final toneFehler = <(String, String?, double?)>[
            for (final c in tonFehler.plays.sublist(tonAbFehler))
              (c.method, c.asset, c.volume),
          ];

          // ---- Gleich: alles Sichtbare und das Bild selbst -----------------
          expect(
            ansichtFehler,
            ansichtZeit,
            reason: 'Nach einer falschen Antwort sieht das Duell genauso aus '
                'wie nach Funkis Treffer durch Time-out',
          );
          expect(
            ansichtZeit,
            containsPair('wahlBlase', 1),
            reason: 'Gegenprobe der Lesung: Funkis Blase steht (Time-out)',
          );
          expect(
            abweichendeBytes(pixelsFehler, pixelsZeit),
            0,
            reason: 'Der Bildschirm nach einer falschen Antwort ist pixelgleich '
                'mit dem nach Funkis Treffer durch Time-out',
          );
          expect(
            toneFehler,
            toneZeit,
            reason: 'Die falsche Antwort spielt denselben Ton wie das Time-out',
          );

          // Gegenprobe: Der Vergleich ist nicht leer – die Verlust-Darstellung
          // unterscheidet sich vom Frage-Zustand davor.
          expect(
            abweichendeBytes(pixelsFehler, pixelsFrage),
            greaterThan(0),
            reason: 'Gegenprobe: Die Verlust-Darstellung sieht anders aus als '
                'die gestellte Aufgabe',
          );
          expect(
            ansichtFehler['sterneFunki'],
            1,
            reason: 'Gegenprobe der Lesung: Ein Stern für Funki',
          );
          expect(tester.takeException(), isNull);

          // Auch nach der falschen Antwort läuft das Duell weiter: nächste
          // Aufgabe, richtig beantwortet – der Stern geht an das Kind.
          await warteAufNaechsteAufgabe(tester);
          expect(duellSpruchVon(tester), isNot(aufgabe));
          expect(duellSterne(tester, DuellKeys.kindSterne), 0);
          expect(duellSterne(tester, DuellKeys.dracheSterne), 1);
          await loeseDuellFrage(tester);
          expect(duellSterne(tester, DuellKeys.kindSterne), 1);
          expect(duellSterne(tester, DuellKeys.dracheSterne), 1);
          await duellZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 6)),
      );
    }
  });
}
