import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/games/duell/liga_screen.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/duel/liga_keys.dart';
import 'package:lernolino/vorlesen/vorleser.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Steuerbarer Offline-Vorleser für das Zusammenspiel von AP2 (Vorlesen) und
/// AP7 (Hintergrund/Rückkehr): hält eine laufende Ansage offen, bis der Test
/// sie beendet oder die App sie beim Wechsel in den Hintergrund stoppt.
class _SteuerbarerVorleser implements Vorleser {
  @override
  bool verfuegbar = true;

  final List<String> gesprochen = <String>[];
  int gestoppt = 0;

  Completer<void>? _laufend;

  /// Startet jede nächste Ansage offen, bis [beendeAnsage] oder [stoppen]
  /// aufgerufen wird.
  bool halteOffen = false;

  void beendeAnsage() {
    final c = _laufend;
    if (c != null && !c.isCompleted) c.complete();
    _laufend = null;
  }

  @override
  Future<void> sprechen(String text) async {
    gesprochen.add(text);
    if (!halteOffen) return;
    final c = Completer<void>();
    _laufend = c;
    await c.future;
  }

  @override
  Future<void> stoppen() async {
    gestoppt++;
    beendeAnsage();
  }
}

/// Abnahme AP7 (Issue 37 „Duell nach Rückkehr aus dem Hintergrund“):
///
/// Akzeptanzkriterium der Spezifikation (Kriterium 18):
/// „Nach Rückkehr aus dem Hintergrund antwortet der Drache nicht sofort,
/// sondern erst nach mindestens 2 Sekunden.“
///
/// Alle Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`) in
/// den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus: 800×1280 dp),
/// öffnen das Rechen-Duell über die Home-Karte und prüfen ausschließlich am
/// Sichtbaren (Funkis Grafik und Sprechblase, Spruch-/Lob-Band, Sterne,
/// bedienbare Antwort-Blasen, Rundenende, Home-Rückkehr). Interne Felder der
/// Duell-Logik werden nicht gelesen – die normale Antwortzeit ohne Pause wird
/// stattdessen im echten Kontrolllauf am Bildschirm gemessen. Nur Obergrenzen
/// von Warteschleifen und der Vorlauf in AP7-18e (dort hält das Vorlesen die
/// Duell-Uhr an, ein Kontrolllauf wäre nicht vergleichbar) leiten sich aus der
/// Bedenkzeit-Formel ab (`DuellRunde.drachenVerzoegerung`, Issue #9 AP1:
/// Klasse 1/Holz-Liga 12 s, Klasse 4/Gold-Liga 15 s – vorher 8 s bzw. 3,5 s).
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den gespeicherten Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Funkis Bedenkzeit aus der Formel (Issue #9 AP1) – für Obergrenzen von
  /// Warteschleifen und Vorläufe, nicht fest eingeschrieben.
  Duration funkiBedenkzeit({int klasse = 1, int ligaIndex = 0}) => Duration(
    milliseconds: (DuellRunde.drachenVerzoegerung(
      klasse: klasse,
      ligaIndex: ligaIndex,
    ) *
        Duration.millisecondsPerSecond)
        .round(),
  );

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Setzt den App-Lifecycle nach dem Test zuverlässig zurück auf `resumed`,
  /// damit nachfolgende Tests nie in `paused` starten.
  void resetLifecycle(WidgetTester tester) {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  /// Startet die echte App-Wurzel in der Zielgröße [groesse] mit festem
  /// Duell-Seed (deterministische Aufgaben und Drachen-Tipper).
  Future<void> starteAppFuerDuell(
    WidgetTester tester, {
    required Size groesse,
    ProgressController? controller,
    Vorleser? vorleser,
    int duellSeed = spielSeed,
  }) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        progressController: controller,
        vorleser: vorleser,
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: duellSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Dekodiert alle angezeigten Grafiken ohne die Fake-Clock vorzudrehen und
  /// speichert ein Bildschirmfoto nach `build/abnahme-bilder/`.
  Future<void> fotoOhneZeitsprung(WidgetTester tester, String name) async {
    await tester.pump();
    for (final element in find.byType(Image).evaluate().toList()) {
      final provider = (element.widget as Image).image;
      await tester.runAsync(
        () => precacheImage(provider, element, onError: (_, _) {}),
      );
    }
    await tester.pump();
    await bildschirmfoto(tester, name);
  }

  /// Lässt [gesamtdauer] in feinen, realistischen Frame-Schritten von 100 ms
  /// verstreichen (kein künstlicher Zeitsprung).
  Future<void> lasseZeitVergehen(
    WidgetTester tester,
    Duration gesamtdauer, {
    Duration schritt = const Duration(milliseconds: 100),
  }) async {
    var restMs = gesamtdauer.inMilliseconds;
    final schrittMs = schritt.inMilliseconds;
    while (restMs > 0) {
      final jetzt = restMs < schrittMs ? restMs : schrittMs;
      await tester.pump(Duration(milliseconds: jetzt));
      restMs -= jetzt;
    }
  }

  /// Prüft am Sichtbaren, dass Funki noch überlegt und noch nicht geantwortet
  /// hat: Denk-Grafik, Denk-Blase, keine Wahl-Blase, Aufgabe steht noch,
  /// unveränderter Sternestand.
  void erwarteFunkiDenktNoch(
    WidgetTester tester, {
    required String zeitpunkt,
    required String aufgabe,
    int sterneKind = 0,
    int sterneFunki = 0,
  }) {
    expect(
      imDuell(find.byKey(DuellKeys.dracheWahl)),
      findsNothing,
      reason: '$zeitpunkt: Funki darf noch nicht geantwortet haben',
    );
    expect(
      imDuell(find.byKey(DuellKeys.dracheDenkt)),
      findsOneWidget,
      reason: '$zeitpunkt: Funki überlegt noch',
    );
    expect(
      funkiGrafik(tester),
      BilderbuchAssets.dracheDenkt,
      reason: '$zeitpunkt: Funkis Grafik bleibt drache_denkt',
    );
    expect(
      duellSpruch(),
      findsOneWidget,
      reason: '$zeitpunkt: Der Zauberspruch steht weiter auf dem Band',
    );
    expect(
      duellSpruchVon(tester),
      aufgabe,
      reason: '$zeitpunkt: Es steht weiterhin dieselbe Aufgabe',
    );
    expect(
      duellSterne(tester, DuellKeys.kindSterne),
      sterneKind,
      reason: '$zeitpunkt: Sterne des Kindes unverändert',
    );
    expect(
      duellSterne(tester, DuellKeys.dracheSterne),
      sterneFunki,
      reason: '$zeitpunkt: Funki hat noch keinen Stern geholt',
    );
  }

  /// Wartet in 100-ms-Schritten, bis Funki antwortet (`duell-drache-wahl`
  /// sichtbar), und gibt die verstrichene Dauer zurück. Ohne [hoechstens]
  /// gilt die Bedenkzeit des langsamsten Drachen (Klasse 4, Holz-Liga, 18 s)
  /// plus 5 s Marge.
  Future<Duration> missZeitBisFunkiAntwortet(
    WidgetTester tester, {
    Duration? hoechstens,
  }) async {
    hoechstens ??= funkiBedenkzeit(klasse: 4) + const Duration(seconds: 5);
    var verstrichenMs = 0;
    const schrittMs = 100;
    while (imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().isEmpty) {
      if (verstrichenMs >= hoechstens.inMilliseconds) {
        fail(
          'Funki hat auch nach ${hoechstens.inSeconds} s nicht geantwortet.',
        );
      }
      await tester.pump(const Duration(milliseconds: schrittMs));
      verstrichenMs += schrittMs;
    }
    return Duration(milliseconds: verstrichenMs);
  }

  /// Wartet nach einem Treffer die kurze Darstellung ab, bis die nächste
  /// Aufgabe auf dem Band steht.
  Future<void> warteAufNaechsteAufgabe(WidgetTester tester) async {
    for (var i = 0; i < 20 && duellSpruch().evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      duellSpruch(),
      findsOneWidget,
      reason: 'Nach der kurzen Darstellung steht die nächste Aufgabe',
    );
  }

  /// Schickt die App in der realistischen Android-Reihenfolge in den
  /// Hintergrund (`inactive` → `hidden` → `paused`), wartet [dauer] ohne
  /// einen einzigen Frame (`binding.delayed`) und kehrt über
  /// `hidden` → `inactive` → `resumed` in den Vordergrund zurück.
  Future<void> androidHintergrundUndZurueck(
    WidgetTester tester,
    Duration dauer, {
    void Function()? waehrendHintergrundPruefen,
  }) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.binding.delayed(dauer);
    waehrendHintergrundPruefen?.call();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  }

  group(
    'AP7-18 (Issue 37) Nach Rückkehr aus dem Hintergrund antwortet der Drache '
    'nicht sofort, sondern erst nach mindestens 2 Sekunden',
    () {
      for (final (name, groesse) in geraete) {
        final suffix = name == '800x1280' ? '' : '-$name';
        testWidgets(
          'AP7-18a ($name dp): App starten → Rechen-Duell → kurz vor Funkis '
          'Antwort 30 s in den Hintergrund (Android-Kette ohne Frames) → '
          'Rückkehr: Funki antwortet weder im Hintergrund noch vor 2 s, erst '
          'danach → nächste Aufgabe selbst lösen → zurück zum Home',
          (tester) async {
            resetLifecycle(tester);

            // 1) Kontrolllauf: Ohne Pause messen, wann Funki auf Aufgabe 1
            //    antwortet – rein über das Sichtbare.
            await starteAppFuerDuell(tester, groesse: groesse);
            await oeffneDuell(tester);
            final aufgabeKontrolle = duellSpruchVon(tester);
            final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);
            expect(
              zeitOhnePause,
              greaterThanOrEqualTo(const Duration(seconds: 6)),
              reason:
                  'Kontrolle (Klasse 1, Holz-Liga): Funki antwortet regulär '
                  'erst nach mehreren Sekunden',
            );

            // 2) Echter Ablauf mit 30 s Hintergrund bei nur 0,5 s Restzeit.
            await starteAppFuerDuell(tester, groesse: groesse);
            await oeffneDuell(tester);
            final aufgabe = duellSpruchVon(tester);
            expect(
              aufgabe,
              aufgabeKontrolle,
              reason: 'Gleicher Start-Seed stellt dieselbe erste Aufgabe',
            );

            final vorlauf = zeitOhnePause - const Duration(milliseconds: 500);
            await lasseZeitVergehen(tester, vorlauf);
            erwarteFunkiDenktNoch(
              tester,
              zeitpunkt: 'Kurz vor dem Hintergrund (0,5 s Restzeit)',
              aufgabe: aufgabe,
            );

            // 30 s Hintergrund in realistischer Android-Lifecycle-Kette.
            await androidHintergrundUndZurueck(
              tester,
              const Duration(seconds: 30),
              waehrendHintergrundPruefen: () {
                erwarteFunkiDenktNoch(
                  tester,
                  zeitpunkt: 'Während 30 s im Hintergrund',
                  aufgabe: aufgabe,
                );
              },
            );

            // Unmittelbar nach Rückkehr: Funki denkt weiter, Aufgabe offen.
            erwarteFunkiDenktNoch(
              tester,
              zeitpunkt: 'Unmittelbar nach Rückkehr aus 30 s Hintergrund',
              aufgabe: aufgabe,
            );
            await fotoOhneZeitsprung(tester, 'ap37-ap7-nach-rueckkehr$suffix');

            // 1,9 s nach Rückkehr in feinen 100-ms-Schritten: Funki schweigt
            // weiterhin (ohne AP7 hätte er sofort bzw. nach 0,5 s geantwortet).
            await lasseZeitVergehen(tester, const Duration(milliseconds: 1900));
            erwarteFunkiDenktNoch(
              tester,
              zeitpunkt: '1,9 s nach Rückkehr aus dem Hintergrund',
              aufgabe: aufgabe,
            );

            // Erst ab mindestens 2,0 s antwortet Funki normal.
            final restBisAntwort = await missZeitBisFunkiAntwortet(
              tester,
              hoechstens: const Duration(seconds: 2),
            );
            expect(
              const Duration(milliseconds: 1900) + restBisAntwort,
              greaterThanOrEqualTo(const Duration(seconds: 2)),
              reason:
                  'Funki darf erst nach mindestens 2 Sekunden nach Rückkehr '
                  'antworten',
            );
            expect(
              imDuell(find.byKey(DuellKeys.dracheWahl)),
              findsOneWidget,
              reason: 'Nach der 2-s-Schonfrist zeigt Funki seine Antwort',
            );
            if (suffix.isEmpty) {
              await fotoOhneZeitsprung(
                tester,
                'ap37-ap7-drache-antwortet-nach-2s',
              );
            }

            // Das Duell läuft normal weiter: nächste Aufgabe, Kind löst sie
            // richtig und kehrt zum Home-Screen zurück.
            await warteAufNaechsteAufgabe(tester);
            final sterneKindVor = duellSterne(tester, DuellKeys.kindSterne);
            await loeseDuellFrage(tester);
            expect(
              duellSterne(tester, DuellKeys.kindSterne),
              sterneKindVor + 1,
              reason: 'Nach dem Hintergrund-Vorfall zählt das Spiel weiter',
            );
            await duellZurueckLaufend(tester);
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 4)),
        );
      }

      testWidgets(
        'AP7-18b (800x1280 dp): Kind nutzt die 2-Sekunden-Schonfrist nach '
        'Rückkehr (bei 0,5 s Restzeit → 30 s Pause → nach 1,4 s selbst richtig '
        'tippen) und holt den Stern statt Funki → nächste Aufgabe → Home',
        (tester) async {
          resetLifecycle(tester);

          // Kontrolllauf für den exakten Antwortzeitpunkt ohne Hintergrund.
          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);

          // Echter Ablauf: bis 0,5 s vor Funkis Antwort spielen, dann 30 s
          // Hintergrund mit gepumptem Pause-Zustand.
          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final aufgabe = duellSpruchVon(tester);
          final antwort = rechneDuell(aufgabe);
          await lasseZeitVergehen(
            tester,
            zeitOhnePause - const Duration(milliseconds: 500),
          );
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '0,5 s vor Funkis Antwort',
            aufgabe: aufgabe,
          );

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          await tester.pump(const Duration(seconds: 30));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Nach 30 s im pausierten Zustand',
            aufgabe: aufgabe,
          );

          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump();

          // 1,4 s nach Rückkehr: Ohne Schonfrist hätte Funki längst getroffen.
          await lasseZeitVergehen(tester, const Duration(milliseconds: 1400));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '1,4 s nach Rückkehr (innerhalb der 2-s-Schonfrist)',
            aufgabe: aufgabe,
          );

          // Das Kind rechnet die Aufgabe und tippt die richtige Blase.
          final richtigIndex = blasen(
            tester,
          ).singleWhere((b) => b.$2 == antwort).$1;
          await tester.tap(blaseTouch(richtigIndex).hitTestable());
          await tester.pump(const Duration(milliseconds: 100));

          expect(
            imDuell(find.byKey(DuellKeys.lob)),
            findsOneWidget,
            reason: 'Das Kind hat die Aufgabe in der Schonfrist gelöst',
          );
          expect(
            duellSterne(tester, DuellKeys.kindSterne),
            1,
            reason: 'Der Stern geht an das Kind',
          );
          expect(
            duellSterne(tester, DuellKeys.dracheSterne),
            0,
            reason: 'Funki bekommt keinen Stern',
          );
          await fotoOhneZeitsprung(
            tester,
            'ap37-ap7-kind-loest-in-schonfrist',
          );

          await warteAufNaechsteAufgabe(tester);
          expect(duellSpruchVon(tester), isNot(aufgabe));
          await duellZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP7-18c (800x1280 dp): Längere Restzeit bleibt nach Rückkehr erhalten '
        '(wird nicht auf 2 s verkürzt) UND stärkster Drache (Klasse 4, '
        'Gold-Liga) wartet bei knapper Restzeit dennoch mindestens 2 s',
        (tester) async {
          resetLifecycle(tester);

          // ---- Teil 1: Lange Restzeit (Klasse 1, Holz-Liga, 12 s) ----
          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final zeitLangOhnePause = await missZeitBisFunkiAntwortet(tester);

          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final aufgabe1 = duellSpruchVon(tester);
          await lasseZeitVergehen(tester, const Duration(seconds: 1));
          final erwarteteRestzeit =
              zeitLangOhnePause - const Duration(seconds: 1);
          expect(
            erwarteteRestzeit,
            greaterThanOrEqualTo(const Duration(seconds: 5)),
            reason: 'Voraussetzung: mehr als 5 s Restzeit vor dem Hintergrund',
          );

          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 30),
          );

          // Auch deutlich nach 2 s (hier 4,5 s) wartet Funki noch – seine
          // längere Restzeit wurde durch die Pause nicht auf 2 s gekürzt.
          await lasseZeitVergehen(tester, const Duration(milliseconds: 4500));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '4,5 s nach Rückkehr bei langer Restzeit',
            aufgabe: aufgabe1,
          );
          // Die Restzeit vor dem Hintergrund (rund 10,5 s bei 12 s Bedenkzeit)
          // ist die harte Obergrenze: Nach 4,5 s Warten bleiben Funki noch
          // die restlichen rund 6 s.
          final restLang = await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: erwarteteRestzeit,
          );
          expect(
            const Duration(milliseconds: 4500) + restLang,
            greaterThanOrEqualTo(
              erwarteteRestzeit - const Duration(milliseconds: 250),
            ),
            reason: 'Die ursprüngliche längere Restzeit bleibt erhalten',
          );
          await duellZurueckLaufend(tester);

          // ---- Teil 2: Stärkster Drache (Klasse 4, Gold-Liga, 15 s) ----
          // Seit Issue #9 AP1 denkt Funki auch hier 15 s (vorher 3,5 s); die
          // Restzeit vor dem Hintergrund ist mit 0,4 s trotzdem knapp.
          ProgressController erstelleGoldStand() {
            final c = ProgressController(
              initialState: const ProgressState(
                duellLiga: 3,
                duellUrkunden: 3,
                lernstand: Lernstand(klasse: 4),
              ),
            );
            addTearDown(c.dispose);
            return c;
          }

          await starteAppFuerDuell(
            tester,
            groesse: grossGeraet,
            controller: erstelleGoldStand(),
          );
          await oeffneDuell(tester);
          expect(
            find.descendant(
              of: duellLigaBand(),
              matching: find.text('Gold-Liga'),
            ),
            findsOneWidget,
            reason: 'Duell läuft in der Gold-Liga',
          );
          final zeitGoldOhnePause = await missZeitBisFunkiAntwortet(tester);
          expect(
            zeitGoldOhnePause,
            greaterThanOrEqualTo(
              funkiBedenkzeit(klasse: 4, ligaIndex: 3) -
                  const Duration(seconds: 2),
            ),
            reason: 'Kontrolle: Auch in Klasse 4 Gold-Liga denkt Funki lang '
                '(Issue #9 AP1: 15 s, vorher 3,5 s)',
          );

          await starteAppFuerDuell(
            tester,
            groesse: grossGeraet,
            controller: erstelleGoldStand(),
          );
          await oeffneDuell(tester);
          final aufgabeGold = duellSpruchVon(tester);
          final vorlaufGold =
              zeitGoldOhnePause - const Duration(milliseconds: 400);
          await lasseZeitVergehen(tester, vorlaufGold);
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Klasse 4 Gold-Liga, 0,4 s vor Funkis Antwort',
            aufgabe: aufgabeGold,
          );

          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 30),
          );
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Klasse 4 Gold-Liga unmittelbar nach Rückkehr',
            aufgabe: aufgabeGold,
          );
          await fotoOhneZeitsprung(
            tester,
            'ap37-ap7-klasse4-gold-nach-rueckkehr',
          );

          await lasseZeitVergehen(tester, const Duration(milliseconds: 1900));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Klasse 4 Gold-Liga, 1,9 s nach Rückkehr',
            aufgabe: aufgabeGold,
          );

          final restGold = await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: const Duration(seconds: 2),
          );
          expect(
            const Duration(milliseconds: 1900) + restGold,
            greaterThanOrEqualTo(const Duration(seconds: 2)),
            reason:
                'Auch der schnellste Drache (Klasse 4, Gold-Liga) wartet nach '
                'Rückkehr mindestens 2 Sekunden',
          );
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP7-18d (800x1280 dp): Ungemeldeter Zeitsprung im Ticker (30 s ohne '
        'Lifecycle-Pause), wiederholtes Pausieren, kurze Unterbrechung '
        '(inactive) sowie 30 s in der Liga-Übersicht sichern je mindestens 2 s',
        (tester) async {
          resetLifecycle(tester);

          // Kontrolllauf für Aufgabe 1.
          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final zeitOhnePause = await missZeitBisFunkiAntwortet(tester);

          // ---- 1) Ungemeldeter 30-s-Zeitsprung im Ticker (ohne paused) ----
          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final aufgabe1 = duellSpruchVon(tester);
          await lasseZeitVergehen(
            tester,
            zeitOhnePause - const Duration(milliseconds: 500),
          );
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Vor ungemeldetem 30-s-Zeitsprung',
            aufgabe: aufgabe1,
          );

          // Ein einzelner 30-s-Frame (wie nach OS-Hänger ohne Lifecycle-Event).
          await tester.pump(const Duration(seconds: 30));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Unmittelbar nach ungemeldetem 30-s-Zeitsprung',
            aufgabe: aufgabe1,
          );

          await lasseZeitVergehen(tester, const Duration(milliseconds: 1900));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '1,9 s nach abgefangenen 30-s-Zeitsprung',
            aufgabe: aufgabe1,
          );

          // ---- 2) Wiederholtes Pausieren & kurze inactive-Unterbrechung ----
          // Kurz vor Ablauf der ersten Schonfrist (noch ~0,1 s übrig) geht die
          // App kurz auf inactive (z. B. System-Dialog / Benachrichtigung).
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          await tester.pump(const Duration(milliseconds: 500));
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump();

          await lasseZeitVergehen(tester, const Duration(milliseconds: 1500));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '1,5 s nach kurzer inactive-Unterbrechung',
            aufgabe: aufgabe1,
          );

          // Nochmals 20 s in den Hintergrund, bevor Funki tippt.
          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 20),
          );
          await lasseZeitVergehen(tester, const Duration(milliseconds: 1900));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '1,9 s nach dem zweiten Hintergrund-Ausflug',
            aufgabe: aufgabe1,
          );

          final restNachWiederholung = await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: const Duration(seconds: 2),
          );
          expect(
            const Duration(milliseconds: 1900) + restNachWiederholung,
            greaterThanOrEqualTo(const Duration(seconds: 2)),
            reason: 'Auch nach wiederholtem Pausieren mindestens 2 s Wartezeit',
          );
          await duellZurueckLaufend(tester);

          // ---- 3) 30 s in der Liga-Übersicht → zurück über „Spielen“ ----
          await starteAppFuerDuell(tester, groesse: grossGeraet);
          await oeffneDuell(tester);
          final aufgabeLiga = duellSpruchVon(tester);
          // Genug vorlaufen, damit nach dem Öffnen-Übergang (< 1 s) nur noch
          // knappe Restzeit (ca. 0,8 s) übrig ist.
          await lasseZeitVergehen(
            tester,
            zeitOhnePause - const Duration(milliseconds: 1400),
          );
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Vor Öffnen der Liga-Übersicht',
            aufgabe: aufgabeLiga,
          );

          await tester.tap(imDuell(find.byKey(DuellKeys.ligaInfo)));
          await lasseZeitVergehen(tester, const Duration(milliseconds: 800));
          expect(
            find.byType(LigaScreen).hitTestable(),
            findsOneWidget,
            reason: 'Die Liga-Übersicht ist über dem Duell geöffnet',
          );

          // 30 s in der Liga-Übersicht verweilen.
          await tester.pump(const Duration(seconds: 30));

          // Zurück ins Duell über den Knopf „Spielen“ der aktuellen Liga.
          await tester.tap(find.byKey(LigaKeys.spielen).hitTestable());
          await tester.pump();
          await lasseZeitVergehen(tester, const Duration(milliseconds: 700));
          expect(
            find.byType(LigaScreen),
            findsNothing,
            reason: 'Zurück im Rechen-Duell',
          );
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Nach Rückkehr aus 30 s Liga-Übersicht (0,7 s)',
            aufgabe: aufgabeLiga,
          );
          await fotoOhneZeitsprung(tester, 'ap37-ap7-nach-liga-rueckkehr');

          // Weitere 1,2 s (insgesamt 1,9 s ab Rückkehr-Start): Funki schweigt.
          await lasseZeitVergehen(tester, const Duration(milliseconds: 1200));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '1,9 s ab Rückkehr aus der Liga-Übersicht',
            aufgabe: aufgabeLiga,
          );

          await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: const Duration(seconds: 2),
          );
          await duellZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );

      testWidgets(
        'AP7-18e (800x1280 dp): Zusammenspiel mit Vorlesen (AP2), kurzer '
        'Feier-Phase und Rundenende: Hintergrund während oder nach dem '
        'Vorlesen sichert mindestens 2 s; Feier und Rundenende bleiben stabil',
        (tester) async {
          resetLifecycle(tester);

          // ---- 1) Vorlesen läuft → Hintergrund stoppt Vorlesen → Rückkehr ----
          final vorleser1 = _SteuerbarerVorleser()..halteOffen = true;
          await starteAppFuerDuell(
            tester,
            groesse: grossGeraet,
            vorleser: vorleser1,
          );
          // Home-Begrüßung abschließen, bevor das Duell geöffnet wird.
          vorleser1.beendeAnsage();
          await tester.pump();

          await oeffneDuell(tester);
          final aufgabe1 = duellSpruchVon(tester);
          expect(
            vorleser1.gesprochen,
            isNotEmpty,
            reason: 'Die Aufgabe wird beim Anzeigen vorgelesen (AP2)',
          );

          // App geht mitten im Vorlesen 30 s in den Hintergrund.
          final gestopptVor = vorleser1.gestoppt;
          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 30),
          );
          expect(
            vorleser1.gestoppt,
            greaterThan(gestopptVor),
            reason: 'Im Hintergrund wird das laufende Vorlesen gestoppt',
          );
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Nach Hintergrund während des Vorlesens',
            aufgabe: aufgabe1,
          );

          // Nach Rückkehr mindestens 2 s (hier sogar volle Antwortzeit) Ruhe.
          await lasseZeitVergehen(tester, const Duration(milliseconds: 2500));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '2,5 s nach Rückkehr (Hintergrund war beim Vorlesen)',
            aufgabe: aufgabe1,
          );

          // ---- 2) Nach abgeschlossenem Vorlesen kurz vor Funkis Antwort ----
          // Die Duell-Uhr läuft erst seit der Rückkehr (vorher stand sie während
          // des Vorlesens still): Nach 2,5 s + weitere 8,5 s (12 s Bedenkzeit
          // abzüglich 2,5 s und 1 s Rest) bleiben rund 1 s bis zu Funkis
          // Antwort. Dann nochmals 30 s Hintergrund.
          final bisKurzVorAntwort =
              funkiBedenkzeit(klasse: 1) -
              const Duration(milliseconds: 2500) -
              const Duration(seconds: 1);
          await lasseZeitVergehen(tester, bisKurzVorAntwort);
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Kurz vor Funkis Antwort nach Ende des Vorlesens '
                '(rund 1 s Rest)',
            aufgabe: aufgabe1,
          );

          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 30),
          );
          await lasseZeitVergehen(tester, const Duration(milliseconds: 1900));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: '1,9 s nach Rückkehr nach abgeschlossenem Vorlesen',
            aufgabe: aufgabe1,
          );
          await missZeitBisFunkiAntwortet(
            tester,
            hoechstens: const Duration(seconds: 2),
          );

          // ---- 3) Pause während der kurzen Lob-Darstellung (Kind richtig) ----
          // Funkis Treffer-Blase („Ich hab’s! …“) wird vorgelesen und pausiert
          // den Feier-Timer (AP2), bis die Ansage endet.
          vorleser1.halteOffen = false;
          vorleser1.beendeAnsage();
          await tester.pump();
          await warteAufNaechsteAufgabe(tester);
          final aufgabe2 = duellSpruchVon(tester);
          final antwort2 = rechneDuell(aufgabe2);
          final richtig2 = blasen(
            tester,
          ).singleWhere((b) => b.$2 == antwort2).$1;
          await tester.tap(blaseTouch(richtig2).hitTestable());
          await lasseZeitVergehen(tester, const Duration(milliseconds: 400));
          expect(
            imDuell(find.byKey(DuellKeys.lob)),
            findsOneWidget,
            reason: 'Kurze Lob-Darstellung läuft',
          );

          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 30),
          );
          expect(
            imDuell(find.byKey(DuellKeys.lob)),
            findsOneWidget,
            reason: 'Die Lob-Darstellung läuft im Hintergrund nicht ab',
          );
          await warteAufNaechsteAufgabe(tester);
          final aufgabe3 = duellSpruchVon(tester);
          expect(aufgabe3, isNot(aufgabe2));
          await lasseZeitVergehen(tester, const Duration(seconds: 2));
          erwarteFunkiDenktNoch(
            tester,
            zeitpunkt: 'Neue Aufgabe nach pausierter Feier: volle Bedenkzeit',
            aufgabe: aufgabe3,
            sterneKind: 1,
            sterneFunki: 1,
          );

          // ---- 4) Duell fertig spielen → Pause am Rundenende → Fertig ----
          await gewinneDuell(tester);
          await androidHintergrundUndZurueck(
            tester,
            const Duration(seconds: 30),
          );
          await lasseZeitVergehen(tester, const Duration(seconds: 1));
          expect(
            find.text('Duell gewonnen!').hitTestable(),
            findsOneWidget,
            reason: 'Rundenende bleibt nach 30 s Hintergrund stabil',
          );
          await duellFertig(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 4)),
      );
    },
  );
}
