import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';
import 'package:lernolino/vorlesen/vorlese_texte.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Bildet den Android-Sprachkanal des Plugins `flutter_tts` nach (kein Netz,
/// kein echter Plattformkanal): Jeder Aufruf wird aufgezeichnet; die
/// Sprachprüfung (`isLanguageAvailable`) und die Bindung an die Engine
/// (`setLanguage`) können hängen – ihre Antwort kommt nie von selbst. Alles
/// andere antwortet wie eine gesunde Engine.
class Sprachkanal {
  Sprachkanal(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      kanal,
      (call) async {
        aufrufe.add(call.method);
        switch (call.method) {
          case 'isLanguageAvailable':
            return sprachpruefungHaengt ? _sprachpruefung.future : true;
          case 'setLanguage':
            return bindungHaengt ? _bindung.future : 1;
          case 'getVoices':
            return null;
          default:
            return 1;
        }
      },
    );
    addTearDown(() {
      _komplettiere(_sprachpruefung, true);
      _komplettiere(_bindung, 1);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        kanal,
        null,
      );
    });
  }

  static const MethodChannel kanal = MethodChannel('flutter_tts');

  /// Methoden der Aufrufe am Kanal, in Reihenfolge.
  final List<String> aufrufe = <String>[];
  final Completer<Object?> _sprachpruefung = Completer<Object?>();
  final Completer<Object?> _bindung = Completer<Object?>();

  /// Die Sprachprüfung antwortet nie von selbst.
  bool sprachpruefungHaengt = false;

  /// Die Bindung an die Engine antwortet nie von selbst.
  bool bindungHaengt = false;

  int anzahl(String methode) => aufrufe.where((m) => m == methode).length;
}

void _komplettiere(Completer<Object?> completer, Object? wert) {
  if (!completer.isCompleted) completer.complete(wert);
}

/// Abnahme AP4 (Issue #88 „Sprachausgabe mit Zeitgrenze, Antwort-Timer laufen
/// weiter“).
///
/// Akzeptanzkriterium der Spezifikation:
/// 8. „Hängt das Einrichten der Sprachausgabe über die Zeitgrenze, laufen die
///    Antwort-Timer im Duell trotzdem weiter und das Spiel bleibt bedienbar
///    (Fallback ohne Stimme).“
///
/// Die Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`) in
/// den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus: 800×1280
/// dp) mit dem echten Geräte-Vorleser ([GeraeteVorleser]) hinter der Seam
/// `vorleser:` – nur der Android-Sprachkanal des Plugins ist nachgebildet und
/// lässt das Einrichten hängen: einmal die Sprachprüfung, einmal die Bindung
/// an die Engine (beide gehören laut Spezifikation zum Einrichten). Das Kind
/// öffnet das Rechen-Duell über die Home-Karte, tippt die Antwort-Blasen und
/// spielt bis zum Rundenende.
///
/// Geprüft wird nur am Sichtbaren und daran, was die Sprachausgabe erhält:
/// der Hinweis „Vorlesen geht auf diesem Tablet nicht.“ (SnackBar der
/// App-Wurzel, erscheint mit der Zeitgrenze), das Lob-Band und die Sterne
/// (das Spiel ist bedienbar), Funkis Antwort-Blase (sein Antwort-Timer ist
/// gelaufen) und das Protokoll des Sprachkanals (kein `speak` – Fallback ohne
/// Stimme). Die Zeit wird in feinen 100-ms-Schritten verstreichen lassen
/// (ein Sprung über 2 s gilt im Duell als Zeitsprung und tickt nicht).
///
/// Die Zeitgrenze beträgt 3 s (Annahme der Spezifikation); Funkis Antwortzeit
/// in Klasse 1, Holz-Liga, wird aus `DuellRunde.drachenVerzoegerung` abgelesen
/// (seit Issue #9 AP1 `max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)`, also
/// 12 s – vorher 8 s) und nicht fest eingeschrieben. Stünden die Antwort-Timer
/// dauerhaft still, käme Funkis Antwort nie und das kurze Feiern liefe nie
/// ab – beides hat in den Tests eine harte Obergrenze.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den gespeicherten Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  const geraete = <(String, Size)>[
    ('600x960', kleinGeraet),
    ('800x1280', grossGeraet),
  ];

  /// Zeitgrenze des gesamten Einrichtens (Annahme der Spezifikation: 3 s).
  const zeitgrenze = GeraeteVorleser.standardZeitgrenze;

  /// Funkis Antwortzeit in Klasse 1, Holz-Liga – aus der Formel des Duells
  /// abgeleitet (Issue #9 AP1: 12 s), damit der Test die Zeit nicht festschreibt
  /// und mit einer erneuten Änderung der Formel nicht veraltet.
  final funkiAntwortzeit = Duration(
    milliseconds: (DuellRunde.drachenVerzoegerung(
      klasse: 1,
      ligaIndex: 0,
    ) * 1000).round(),
  );
  test(
    'Funkis Antwortzeit in Klasse 1, Holz-Liga kommt aus der Formel des '
    'Duell-Timers und liegt nie unter 8 s (Issue #9 AP1)',
    () {
      expect(
        funkiAntwortzeit,
        greaterThanOrEqualTo(const Duration(seconds: 8)),
        reason: 'Drachen-Bedenkzeit nie unter 8 s – gelesen: $funkiAntwortzeit',
      );
    },
  );

  /// Feiner Frame-Schritt für alle Wartezeiten (unter der 2-s-Schwelle).
  const schritt = Duration(milliseconds: 100);

  /// Matcht eine Dauer im geschlossenen Bereich [min, max].
  Matcher dauerZwischen(Duration min, Duration max) => predicate<Duration>(
    (dauer) => dauer >= min && dauer <= max,
    'liegt zwischen $min und $max',
  );

  /// Lässt [dauer] in feinen Frame-Schritten verstreichen.
  Future<void> lasseZeitVergehen(WidgetTester tester, Duration dauer) async {
    var restMs = dauer.inMilliseconds;
    while (restMs > 0) {
      final jetzt = restMs < schritt.inMilliseconds
          ? restMs
          : schritt.inMilliseconds;
      await tester.pump(Duration(milliseconds: jetzt));
      restMs -= jetzt;
    }
  }

  /// Pumpt in 100-ms-Schritten, bis [bedingung] erfüllt ist, und gibt die
  /// verstrichene Dauer zurück; nach [hoechstens] schlägt der Test fehl.
  Future<Duration> warteBis(
    WidgetTester tester,
    bool Function() bedingung,
    String grund, {
    Duration hoechstens = const Duration(seconds: 15),
  }) async {
    var verstrichenMs = 0;
    while (!bedingung()) {
      if (verstrichenMs >= hoechstens.inMilliseconds) {
        fail(
          '$grund – auch nach ${hoechstens.inSeconds} s nicht eingetreten '
          '(Zeitgrenze ${zeitgrenze.inSeconds} s, Funkis Antwortzeit '
          '${funkiAntwortzeit.inSeconds} s).',
        );
      }
      await tester.pump(schritt);
      verstrichenMs += schritt.inMilliseconds;
    }
    return Duration(milliseconds: verstrichenMs);
  }

  /// Dekodiert alle angezeigten Grafiken, ohne die Uhr vorzudrehen, und
  /// speichert ein Bildschirmfoto nach `build/abnahme-bilder/`.
  Future<void> foto(WidgetTester tester, String name) async {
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

  /// Startet die echte App-Wurzel in der Zielgröße [groesse] mit dem echten
  /// Geräte-Vorleser (Fehler des Vorlesers nach [gemeldet]) und festen Seeds;
  /// der Home-Screen ist sichtbar.
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse,
    List<Object> gemeldet,
  ) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        vorleser: GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        ),
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  bool hinweisSichtbar() =>
      find.text(vorleseHinweisNichtMoeglich).evaluate().isNotEmpty;
  bool funkiHatGeantwortet() =>
      imDuell(find.byKey(DuellKeys.dracheWahl)).evaluate().isNotEmpty;
  bool spruchBandSteht() => duellSpruch().evaluate().isNotEmpty;

  /// Liest Funkis Blase nach Ablauf seines Antwort-Timers wie ein Kind: Er
  /// jubelt über einen Treffer („Ich hab’s! N“, N = richtige Antwort, er
  /// bekommt den Stern) oder murmelt eine falsche Zahl („Hmm … vielleicht
  /// X?“, die Frage bleibt stehen, das Kind tippt in Ruhe weiter). Gibt
  /// zurück, ob er getroffen hat.
  bool liesFunkiWahl(WidgetTester tester, {required int richtige}) {
    final blase = funkiBlase(tester);
    expect(
      RegExp(r'^(Ich hab’s!|Hmm … vielleicht)\s\d+[?!]?$').hasMatch(blase),
      isTrue,
      reason: 'Funkis Blase nennt nach Ablauf seines Antwort-Timers seine '
          'Wahl – gelesen: „$blase“ (richtig: $richtige)',
    );
    final zahl = int.parse(RegExp(r'\d+').firstMatch(blase)!.group(0)!);
    final trifft = blase.startsWith('Ich hab’s!');
    expect(
      trifft,
      zahl == richtige,
      reason: 'Trifft Funki, nennt seine Blase die richtige Antwort; sonst '
          'murmelt er eine falsche Zahl – gelesen: „$blase“ (richtig: '
          '$richtige)',
    );
    return trifft;
  }

  /// Löst die Aufgabe wie ein Kind: die Blase mit dem Ergebnis antippen und
  /// das Lob stehen sehen – die Duell-Uhr wird dabei nicht weitergedreht.
  Future<void> tippeRichtigeBlase(WidgetTester tester, String aufgabe) async {
    final antwort = rechneDuell(aufgabe);
    final blasenMit = blasen(tester).where((b) => b.$2 == antwort).toList();
    expect(
      blasenMit,
      hasLength(1),
      reason: 'Die Antwort $antwort steht genau einmal auf einer Blase – '
          'Blasen: ${blasen(tester).map((b) => b.$2).toList()}',
    );
    await tester.tap(blaseTouch(blasenMit.single.$1).hitTestable());
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      imDuell(find.byKey(DuellKeys.lob)),
      findsOneWidget,
      reason: 'Das Kind hat die Aufgabe „$aufgabe“ gelöst – Lob-Band.',
    );
  }

  group(
    'AP4-1 (Issue 88) Hängt das Einrichten der Sprachausgabe über die '
    'Zeitgrenze, laufen die Antwort-Timer im Duell trotzdem weiter und das '
    'Spiel bleibt bedienbar (Fallback ohne Stimme)',
    () {
      for (final (name, groesse) in geraete) {
        final suffix = name == '800x1280' ? '' : '-$name';
        final grossesGeraet = name == '800x1280';
        final buchstabe = grossesGeraet ? 'b' : 'a';
        testWidgets(
          'AP4-1$buchstabe ($name dp): Die Sprachprüfung der Engine hängt → '
          'Kind öffnet das Duell und löst die erste Aufgabe (Stern zählt '
          'sofort) → nach der Zeitgrenze erscheint „Vorlesen geht auf diesem '
          'Tablet nicht.“, nichts wird gesprochen → Feiern endet, nächste '
          'Aufgabe → Funki antwortet nach seiner Antwortzeit '
          '(${funkiAntwortzeit.inSeconds} s) → Kind '
          'gewinnt das Duell → Fertig → Home',
          (tester) async {
            final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
            final gemeldet = <Object>[];
            await starteApp(tester, groesse, gemeldet);

            // Das Kind öffnet das Duell wie immer – die Stimme hängt.
            await oeffneDuell(tester);
            final aufgabe1 = duellSpruchVon(tester);
            expect(
              kanal.anzahl('isLanguageAvailable'),
              greaterThanOrEqualTo(1),
              reason: 'Das Einrichten der Stimme wurde angestoßen (und hängt)',
            );
            expect(hinweisSichtbar(), isFalse);

            // Noch innerhalb der Zeitgrenze: Das Spiel ist bedienbar – der
            // Stern zählt sofort, das Lob-Band steht.
            await tippeRichtigeBlase(tester, aufgabe1);
            expect(
              duellSterne(tester, DuellKeys.kindSterne),
              1,
              reason: 'Der Stern zählt sofort – das Duell ist bedienbar, '
                  'während das Einrichten hängt',
            );
            expect(kanal.anzahl('speak'), 0);

            // Zeitgrenze überschritten: Der Hinweis erscheint, kein speak.
            await warteBis(
              tester,
              hinweisSichtbar,
              'Der Hinweis „$vorleseHinweisNichtMoeglich“ erscheint nach der '
                  'Zeitgrenze',
              hoechstens: zeitgrenze + const Duration(seconds: 1),
            );
            expect(
              find.text(vorleseHinweisNichtMoeglich),
              findsOneWidget,
              reason: 'Der Hinweis der App (Fallback ohne Stimme) steht '
                  'genau einmal da',
            );
            expect(
              kanal.anzahl('speak'),
              0,
              reason: 'Ohne Stimme wird nichts gesprochen',
            );

            // Das kurze Feiern (1,4 s) lief nach dem Tipp noch nicht zu Ende
            // (die Uhr stand während des Hängers still) – jetzt läuft es
            // weiter: Die nächste Aufgabe steht ohne lange Wartezeit.
            String aufgabe2 = '';
            final zeitBisAufgabe2 = await warteBis(
              tester,
              () {
                if (!spruchBandSteht()) return false;
                final text = duellSpruchVon(tester);
                if (text == aufgabe1) return false;
                aufgabe2 = text;
                return true;
              },
              'Das kurze Feiern endet nach der Zeitgrenze, die nächste '
                  'Aufgabe steht',
              hoechstens: const Duration(seconds: 4),
            );
            expect(
              zeitBisAufgabe2,
              lessThanOrEqualTo(const Duration(seconds: 3)),
              reason: 'Der Feiern-Timer läuft nach der Zeitgrenze weiter '
                  '(nicht dauerhaft still)',
            );
            // Der Hinweis (SnackBar, 4 s) steht noch: Bildschirmfoto des
            // Duells mit Hinweis und Stern für das Kind.
            expect(hinweisSichtbar(), isTrue);
            await foto(
              tester,
              'ap88-ap4-01-duell-hinweis-vorlesen-geht-nicht$suffix',
            );

            // Antwort-Timer: Funki antwortet nach seiner Antwortzeit (aus der
            // Formel, Klasse 1, Holz-Liga) – gemessen vom Erscheinen der
            // Aufgabe.
            expect(funkiHatGeantwortet(), isFalse);
            final zeitBisFunki = await warteBis(
              tester,
              funkiHatGeantwortet,
              'Funki antwortet – sein Antwort-Timer läuft nach der Zeitgrenze',
              hoechstens: funkiAntwortzeit + const Duration(seconds: 3),
            );
            expect(
              zeitBisFunki,
              dauerZwischen(
                funkiAntwortzeit - const Duration(milliseconds: 500),
                funkiAntwortzeit + const Duration(seconds: 1),
              ),
              reason: 'Funki antwortet genau nach seiner Antwortzeit: Der '
                  'Antwort-Timer lief nach der Zeitgrenze normal weiter',
            );
            final richtige2 = rechneDuell(aufgabe2);
            final funkiTrifft = liesFunkiWahl(tester, richtige: richtige2);
            if (grossesGeraet) {
              await foto(
                tester,
                'ap88-ap4-02-funki-antwortet-trotz-zeitgrenze',
              );
            }

            // Das Duell läuft ganz normal weiter: Nach einem Treffer endet
            // die kurze Darstellung (Antwort-Timer!) und die nächste Aufgabe
            // steht; nach dem Murmeln bleibt die Frage stehen. Dann gewinnt
            // das Kind die Runde über die Antwort-Blasen.
            await warteBis(
              tester,
              spruchBandSteht,
              'Nach Funkis Antwort steht eine Aufgabe auf dem Band',
              hoechstens: const Duration(seconds: 4),
            );
            if (!funkiTrifft) {
              expect(
                duellSpruchVon(tester),
                aufgabe2,
                reason: 'Nach Funkis Murmeln bleibt die Frage für das Kind '
                    'stehen',
              );
            }
            expect(
              duellSterne(tester, DuellKeys.dracheSterne),
              funkiTrifft ? 1 : 0,
              reason: 'Funkis Sternstand nach seiner ersten Antwort',
            );
            await gewinneDuell(tester);
            expect(
              duellSterne(tester, DuellKeys.kindSterne),
              5,
              reason: 'Das Kind hat das Duell ohne Stimme zu Ende gespielt',
            );
            await foto(tester, 'ap88-ap4-03-duell-gewonnen-ohne-stimme$suffix');

            // Fallback ohne Stimme während der ganzen Sitzung: kein speak,
            // ein Einrichtungs-Versuch, eine Meldung an die Fehlerberichte.
            expect(
              kanal.anzahl('speak'),
              0,
              reason: 'In der ganzen Sitzung wurde nichts gesprochen',
            );
            expect(
              kanal.anzahl('isLanguageAvailable'),
              1,
              reason: 'Kein automatisches Wiederholen in derselben Sitzung',
            );
            expect(
              gemeldet.whereType<TimeoutException>().length,
              1,
              reason: 'Die überschrittene Zeitgrenze ist genau einmal gemeldet',
            );
            expect(gemeldet, hasLength(1));

            await duellFertig(tester);
            expect(hinweisSichtbar(), isFalse);
            expect(tester.takeException(), isNull);
          },
          timeout: const Timeout(Duration(minutes: 5)),
        );
      }

      testWidgets(
        'AP4-1c (800x1280 dp): Die Bindung an die Engine hängt (Sprachprüfung '
        'antwortet) → Kind öffnet das Duell und wartet → nach der Zeitgrenze '
        'der Hinweis, kein speak → Funki antwortet genau seine Antwortzeit '
        '(${funkiAntwortzeit.inSeconds} s) nach der Zeitgrenze → Kind tippt '
        'die richtige Blase → Stern → '
        'nächste Aufgabe steht → zurück zum Home',
        (tester) async {
          final kanal = Sprachkanal(tester)..bindungHaengt = true;
          final gemeldet = <Object>[];
          await starteApp(tester, grossGeraet, gemeldet);

          await oeffneDuell(tester);
          final aufgabe1 = duellSpruchVon(tester);
          expect(funkiHatGeantwortet(), isFalse);

          // Zeitgrenze: Der Hinweis erscheint, nichts wird gesprochen.
          await warteBis(
            tester,
            hinweisSichtbar,
            'Der Hinweis „$vorleseHinweisNichtMoeglich“ erscheint nach der '
                'Zeitgrenze (Bindung hängt)',
            hoechstens: zeitgrenze + const Duration(seconds: 1),
          );
          expect(find.text(vorleseHinweisNichtMoeglich), findsOneWidget);
          expect(
            kanal.anzahl('setLanguage'),
            1,
            reason: 'Die Sprachprüfung war erfolgreich, die Bindung an die '
                'Engine hing – ein Einrichtungs-Versuch',
          );
          expect(kanal.anzahl('speak'), 0);
          await lasseZeitVergehen(tester, const Duration(milliseconds: 200));
          await foto(tester, 'ap88-ap4-04-bindung-haengt-hinweis');

          // Antwort-Timer: Funkis Uhr stand während des Hängers still und
          // läuft ab der Zeitgrenze – er antwortet genau seine Antwortzeit
          // nach dem Hinweis.
          final zeitBisFunki = await warteBis(
            tester,
            funkiHatGeantwortet,
            'Funki antwortet – sein Antwort-Timer läuft nach der Zeitgrenze',
            hoechstens: funkiAntwortzeit + const Duration(seconds: 3),
          );
          expect(
            zeitBisFunki,
            dauerZwischen(
              funkiAntwortzeit - const Duration(milliseconds: 500),
              funkiAntwortzeit + const Duration(seconds: 1),
            ),
            reason: 'Funki antwortet seine Antwortzeit '
                '(${funkiAntwortzeit.inSeconds} s) nach der '
                'Zeitgrenze: Der Timer stand während des Hängers still und '
                'lief danach normal weiter',
          );
          final funkiTrifft = liesFunkiWahl(
            tester,
            richtige: rechneDuell(aufgabe1),
          );

          // Bedienbar: Nach einem Treffer endet die kurze Darstellung und
          // die nächste Aufgabe steht; nach dem Murmeln bleibt die Frage
          // stehen. Das Kind tippt die richtige Blase.
          if (!funkiTrifft) {
            expect(
              duellSpruchVon(tester),
              aufgabe1,
              reason: 'Nach Funkis Murmeln bleibt die Frage für das Kind '
                  'stehen',
            );
          }
          await warteBis(
            tester,
            spruchBandSteht,
            'Nach Funkis Antwort steht eine Aufgabe auf dem Band',
            hoechstens: const Duration(seconds: 4),
          );
          final aufgabe2 = duellSpruchVon(tester);
          expect(aufgabe2, funkiTrifft ? isNot(aufgabe1) : aufgabe1);
          expect(
            duellSterne(tester, DuellKeys.dracheSterne),
            funkiTrifft ? 1 : 0,
          );
          await tippeRichtigeBlase(tester, aufgabe2);
          expect(
            duellSterne(tester, DuellKeys.kindSterne),
            1,
            reason: 'Der Stern geht an das Kind – das Duell ist bedienbar',
          );
          await warteBis(
            tester,
            () => spruchBandSteht() && duellSpruchVon(tester) != aufgabe2,
            'Nach dem Lob steht die nächste Aufgabe (Feiern-Timer läuft)',
            hoechstens: const Duration(seconds: 4),
          );

          expect(kanal.anzahl('speak'), 0);
          expect(gemeldet.whereType<TimeoutException>().length, 1);
          await duellZurueckLaufend(tester);
          expect(tester.takeException(), isNull);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );
    },
  );
}
