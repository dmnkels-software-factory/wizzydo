import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/markt/stand_screen.dart';
import 'package:lernolino/games/markt/szenarien.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/runde.dart' as duell;
import 'package:lernolino/games/schatzsuche/runde.dart' as schatz;
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_scope.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/screens/puzzle/puzzle_game.dart';
import 'package:lernolino/screens/puzzle/puzzle_screen.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';
import 'package:lernolino/ui/round_end/runden_ende_screen.dart';
import 'package:lernolino/ui/screens/book_complete/buch_voll_feier.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/market/markt_keys.dart';
import 'package:lernolino/ui/screens/puzzle_done/puzzle_belohnung.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';
import 'package:lernolino/ui/sticker/sticker_welt.dart';
import 'package:lernolino/ui/weltwahl/weltwahl_screen.dart';
import 'package:lernolino/ui/widgets/spruch_band.dart';
import 'package:lernolino/ui/widgets/wizzy_sprechblase.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';
import 'package:lernolino/vorlesen/vorlese_meldung.dart';
import 'package:lernolino/vorlesen/vorlese_scope.dart';
import 'package:lernolino/vorlesen/vorlese_steuerung.dart';
import 'package:lernolino/vorlesen/vorlese_texte.dart';
import 'package:lernolino/vorlesen/vorleser.dart';
import 'package:lernolino/widgets/hinweis_banner.dart';

import '../abnahme/abnahme_helfer.dart' as abnahme;
import '../abnahme/spiel_ablauf_helfer.dart' as spiel;
import '../golden/golden_helfer.dart';

/// Zeichnet die Aufrufe des Vorlesers auf (kein Plattformkanal, kein Netz).
class AufzeichnenderVorleser implements Vorleser {
  AufzeichnenderVorleser({this.verfuegbar = true});

  @override
  bool verfuegbar;

  final gesprochen = <String>[];
  int gestoppt = 0;

  /// Belibt die Wiedergabe offen, bis [beenden] gerufen wird.
  Completer<void>? offen;

  @override
  Future<void> sprechen(String text) async {
    gesprochen.add(text);
    final completer = offen;
    if (completer != null) await completer.future;
  }

  @override
  Future<void> stoppen() async => gestoppt++;
}

void main() {
  // Die Schriften der App (Fredoka, Nunito): Die Markt-Runde legt ihr Layout
  // auf die Zielgröße aus; mit der Ersatzschrift des Test-Laufs liefe die
  // Blase über.
  setUpAll(ladeBilderbuchSchriften);

  group('VorleseTexte', () {
    test('Rechenzeichen, Euro und à werden ausgesprochen', () {
      expect(aufgabeGesprochen('7 + 5 ='), 'Wie viel ist 7 plus 5?');
      expect(aufgabeGesprochen('10 − 3 ='), 'Wie viel ist 10 minus 3?');
      expect(aufgabeGesprochen('6 × 4 ='), 'Wie viel ist 6 mal 4?');
      expect(aufgabeGesprochen('24 ÷ 6 ='), 'Wie viel ist 24 geteilt durch 6?');
      expect(
        aufgabeGesprochen('3 € + 4 € ='),
        'Wie viel ist 3 Euro plus 4 Euro?',
      );
      expect(
        aufgabeGesprochen('3 Tüten à 5 ='),
        '3 Tüten je 5. Wie viel ist das?',
      );
      expect(
        aufgabeGesprochen(
          'Anna hat 2 Tüten mit je 3 Äpfeln. Wie viele Äpfel sind das?',
        ),
        'Anna hat 2 Tüten mit je 3 Äpfeln. Wie viele Äpfel sind das?',
      );
    });
  });

  group('VorleseSteuerung', () {
    test('Melden spricht den Text; gleicher Text nicht erneut', () async {
      final vorleser = AufzeichnenderVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      steuerung.melden('Hallo!');
      await Future<void>.delayed(Duration.zero);
      expect(vorleser.gesprochen, ['Hallo!']);
      expect(steuerung.aktuell, 'Hallo!');
      expect(steuerung.spricht, isFalse);

      steuerung.melden('Hallo!');
      await Future<void>.delayed(Duration.zero);
      expect(vorleser.gesprochen, ['Hallo!'], reason: 'Duplikat');
    });

    test(
      'Textwechsel stoppt die laufende Wiedergabe und spricht neu',
      () async {
        final vorleser = AufzeichnenderVorleser();
        final steuerung = VorleseSteuerung(vorleser: vorleser);
        addTearDown(steuerung.dispose);
        vorleser.offen = Completer<void>();
        steuerung.melden('Eins');
        await Future<void>.delayed(Duration.zero);
        expect(steuerung.spricht, isTrue);

        steuerung.melden('Zwei');
        await Future<void>.delayed(Duration.zero);
        expect(vorleser.gestoppt, 1);
        expect(vorleser.gesprochen, ['Eins', 'Zwei']);
        vorleser.offen!.complete();
        await Future<void>.delayed(Duration.zero);
        expect(steuerung.spricht, isFalse);
      },
    );

    test('Wiederholen: erst stoppen, dann denselben Text erneut', () async {
      final vorleser = AufzeichnenderVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      steuerung.melden('Nochmal');
      await Future<void>.delayed(Duration.zero);
      steuerung.melden('Nochmal', erzwingen: true);
      await Future<void>.delayed(Duration.zero);
      expect(vorleser.gestoppt, 1);
      expect(vorleser.gesprochen, ['Nochmal', 'Nochmal']);
    });

    test('Aufgabe gewinnt gegen Blase und Hinweis im selben Frame', () async {
      final vorleser = AufzeichnenderVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      steuerung.melden('Hmm … 6 mal 4 …', art: VorleseArt.sprechblase);
      steuerung.melden('Fast!', art: VorleseArt.hinweis);
      steuerung.melden('Wie viel ist 6 mal 4?', art: VorleseArt.aufgabe);
      await Future<void>.delayed(Duration.zero);
      expect(vorleser.gesprochen, ['Wie viel ist 6 mal 4?']);
    });

    test(
      'Ohne Stimme: Hinweis einmal pro Sitzung, nichts gesprochen',
      () async {
        final vorleser = AufzeichnenderVorleser(verfuegbar: false);
        final steuerung = VorleseSteuerung(vorleser: vorleser);
        addTearDown(steuerung.dispose);
        final hinweise = <String>[];
        steuerung.hinweisZeigen = hinweise.add;
        steuerung.melden('Eins');
        steuerung.melden('Zwei');
        await Future<void>.delayed(Duration.zero);
        steuerung.melden('Drei');
        await Future<void>.delayed(Duration.zero);
        expect(vorleser.gesprochen, isEmpty);
        expect(hinweise, [vorleseHinweisNichtMoeglich]);
        expect(steuerung.spricht, isFalse);
      },
    );

    test('Stoppen vergisst den Text und meldet das Ende', () async {
      final vorleser = AufzeichnenderVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      vorleser.offen = Completer<void>();
      steuerung.melden('Eins');
      await Future<void>.delayed(Duration.zero);
      await steuerung.stoppen();
      expect(steuerung.aktuell, isNull);
      expect(steuerung.spricht, isFalse);
      expect(vorleser.gestoppt, 1);
    });

    test(
      'Vergessen: Ein verschwundener Text gilt nicht mehr als aktuell – kommt '
      'er wieder, wird er erneut vorgelesen; andere Texte bleiben',
      () async {
        final vorleser = AufzeichnenderVorleser();
        final steuerung = VorleseSteuerung(vorleser: vorleser);
        addTearDown(steuerung.dispose);
        steuerung.melden('Fast! Zähl die Münzen nochmal.');
        await Future<void>.delayed(Duration.zero);
        expect(steuerung.aktuell, 'Fast! Zähl die Münzen nochmal.');

        // Derselbe Text ohne Vergessen ist ein Duplikat (kein Flackern).
        steuerung.melden('Fast! Zähl die Münzen nochmal.');
        await Future<void>.delayed(Duration.zero);
        expect(vorleser.gesprochen, hasLength(1));

        // Der Hinweis verschwindet vom Bildschirm und kommt wieder: Er ist
        // ein neuer Hinweis und wird erneut vorgelesen – ohne Stopp davor.
        steuerung.vergessen('Fast! Zähl die Münzen nochmal.');
        expect(steuerung.aktuell, isNull);
        steuerung.melden('Fast! Zähl die Münzen nochmal.');
        await Future<void>.delayed(Duration.zero);
        expect(vorleser.gesprochen, <String>[
          'Fast! Zähl die Münzen nochmal.',
          'Fast! Zähl die Münzen nochmal.',
        ]);
        expect(vorleser.gestoppt, 0, reason: 'Vergessen stoppt nichts');

        // Ein Text, der nicht der aktuelle ist, ändert nichts.
        steuerung.vergessen('Auf dem Tisch');
        expect(steuerung.aktuell, 'Fast! Zähl die Münzen nochmal.');
      },
    );

    test('Vergessen schneidet die laufende Wiedergabe nicht ab', () async {
      final vorleser = AufzeichnenderVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      vorleser.offen = Completer<void>();
      steuerung.melden('Fast! Zähl die Münzen nochmal.');
      await Future<void>.delayed(Duration.zero);
      expect(steuerung.spricht, isTrue);

      // Das Kind handelt schon, der Hinweis verschwindet – Wizzy spricht weiter.
      steuerung.vergessen('Fast! Zähl die Münzen nochmal.');
      expect(steuerung.aktuell, isNull);
      expect(steuerung.spricht, isTrue);
      expect(vorleser.gestoppt, 0);

      vorleser.offen!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(steuerung.spricht, isFalse);
    });
  });

  group('Vorlesen in der Oberfläche', () {
    Widget wurzel(Vorleser vorleser, Widget kind) => VorleseScope(
      steuerung: VorleseSteuerung(vorleser: vorleser),
      child: MaterialApp(home: Scaffold(body: kind)),
    );

    testWidgets('Sprechblase wird beim Anzeigen vorgelesen, Tipp wiederholt', (
      tester,
    ) async {
      final vorleser = AufzeichnenderVorleser();
      var gesprochen = 0;
      await tester.pumpWidget(
        wurzel(
          vorleser,
          WizzySprechblase(
            text: 'Was spielen wir heute?',
            onSprechen: () => gesprochen++,
          ),
        ),
      );
      await tester.pump();
      expect(vorleser.gesprochen, ['Was spielen wir heute?']);
      expect(vorleser.gestoppt, 0);

      await tester.tap(find.byKey(const ValueKey<String>('touch-sprechblase')));
      await tester.pump();
      expect(gesprochen, 1);
      expect(vorleser.gestoppt, 1);
      expect(vorleser.gesprochen, [
        'Was spielen wir heute?',
        'Was spielen wir heute?',
      ]);
    });

    testWidgets('Spruch-Band liest die Aufgabe als Frage, Tipp wiederholt', (
      tester,
    ) async {
      final vorleser = AufzeichnenderVorleser();
      await tester.pumpWidget(
        wurzel(vorleser, const SpruchBand(text: '7 + 5 =')),
      );
      await tester.pump();
      expect(vorleser.gesprochen, ['Wie viel ist 7 plus 5?']);

      await tester.tap(find.text('7 + 5 ='));
      await tester.pump();
      expect(vorleser.gestoppt, 1);
      expect(vorleser.gesprochen.last, 'Wie viel ist 7 plus 5?');
    });

    testWidgets('Ohne Stimme erscheint der Hinweis als SnackBar', (
      tester,
    ) async {
      final vorleser = AufzeichnenderVorleser(verfuegbar: false);
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      final messenger = GlobalKey<ScaffoldMessengerState>();
      steuerung.hinweisZeigen = (text) =>
          messenger.currentState!.showSnackBar(SnackBar(content: Text(text)));
      await tester.pumpWidget(
        VorleseScope(
          steuerung: steuerung,
          child: MaterialApp(
            scaffoldMessengerKey: messenger,
            home: const Scaffold(body: WizzySprechblase(text: 'Hallo')),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(vorleseHinweisNichtMoeglich), findsOneWidget);
      expect(vorleser.gesprochen, isEmpty);
    });
  });

  /// Stimmen im Format des Android-Plugins (`FlutterTtsPlugin.kt`):
  /// `network_required` ist dort `0`/`1`, `features` Tab-getrennt.
  Map<String, String> stimme(
    String name,
    String locale, {
    String netzwerk = '0',
    String merkmale = 'embeddedTts',
  }) => <String, String>{
    'name': name,
    'locale': locale,
    'network_required': netzwerk,
    'features': merkmale,
  };

  group('GeraeteVorleser: deutsche Offline-Stimme', () {
    test('Netzwerk-Stimmen werden nie gewählt – die lokale de-DE gewinnt', () {
      final liste = <Object>[
        stimme('en-us-x-sfg-local', 'en-US'),
        stimme('de-de-x-deb-local', 'de-DE'),
        stimme('de-de-x-deb-network', 'de-DE', netzwerk: '1'),
      ];
      expect(
        GeraeteVorleser.deutscheOfflineStimme(liste)?['name'],
        'de-de-x-deb-local',
        reason: 'Offline-Vorlesen: lokale Stimme statt Netzwerk-Stimme',
      );
      // Reihenfolge in der Liste spielt keine Rolle.
      expect(
        GeraeteVorleser.deutscheOfflineStimme(liste.reversed.toList())?['name'],
        'de-de-x-deb-local',
      );
    });

    test(
      'Genaues de-DE vor anderer deutscher Locale; unter gleichen die erste',
      () {
        final liste = <Object>[
          stimme('de-at-a', 'de-AT'),
          stimme('de-ch-b', 'de-CH'),
        ];
        expect(
          GeraeteVorleser.deutscheOfflineStimme(liste)?['name'],
          'de-at-a',
        );
        final mitDeutsch = <Object>[
          ...liste,
          stimme('de-de-x-ccc-local', 'de-DE'),
        ];
        expect(
          GeraeteVorleser.deutscheOfflineStimme(mitDeutsch)?['name'],
          'de-de-x-ccc-local',
        );
      },
    );

    test(
      'Nicht installierte Stimmen (notInstalled) gelten nicht als offline',
      () {
        final liste = <Object>[
          stimme(
            'de-de-x-deb-local',
            'de-DE',
            merkmale: 'embeddedTts\tnotInstalled',
          ),
          stimme('de-de-x-ccc-local', 'de-DE'),
        ];
        expect(
          GeraeteVorleser.deutscheOfflineStimme(liste)?['name'],
          'de-de-x-ccc-local',
        );
      },
    );

    test('Nur Netzwerk-Stimmen oder kein Deutsch: keine Wahl (null)', () {
      expect(
        GeraeteVorleser.deutscheOfflineStimme(<Object>[
          stimme('de-de-x-deb-network', 'de-DE', netzwerk: '1'),
        ]),
        isNull,
        reason: 'Ohne Offline-Stimme bleibt die Standardstimme der Sprache',
      );
      expect(
        GeraeteVorleser.deutscheOfflineStimme(<Object>[
          stimme('en-us-x-sfg-local', 'en-US'),
          stimme('fr-fr-x-local', 'fr-FR'),
        ]),
        isNull,
      );
      expect(GeraeteVorleser.deutscheOfflineStimme(<Object>[]), isNull);
      expect(
        GeraeteVorleser.deutscheOfflineStimme(<Object>['kein Map', 42]),
        isNull,
        reason: 'Andere Einträge werden übersprungen',
      );
    });

    test('istOfflineStimme: „true“ gilt wie „1“ als Netzwerk-Stimme', () {
      expect(
        GeraeteVorleser.istOfflineStimme(stimme('a', 'de-DE', netzwerk: '0')),
        isTrue,
      );
      expect(
        GeraeteVorleser.istOfflineStimme(stimme('a', 'de-DE', netzwerk: '1 ')),
        isFalse,
      );
      expect(
        GeraeteVorleser.istOfflineStimme(<String, String>{
          'name': 'a',
          'locale': 'de-DE',
          'network_required': 'true',
        }),
        isFalse,
      );
    });
  });

  group('GeraeteVorleser über den Sprachkanal (flutter_tts)', () {
    /// Bildet den Android-Sprachkanal des Plugins nach: die lokale und eine
    /// Netzwerk-Stimme (Format `FlutterTtsPlugin.kt`), ohne jedes Netz.
    List<MethodCall> nachgebildet(WidgetTester tester, {Object? stimmen}) {
      const kanal = MethodChannel('flutter_tts');
      final aufrufe = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
        call,
      ) async {
        aufrufe.add(call);
        switch (call.method) {
          case 'isLanguageAvailable':
          case 'isLanguageInstalled':
            return true;
          case 'getVoices':
            return stimmen;
          default:
            return 1;
        }
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          kanal,
          null,
        );
      });
      return aufrufe;
    }

    final List<Map<String, String>> stimmen = <Map<String, String>>[
      stimme('en-us-x-sfg-local', 'en-US'),
      stimme('de-de-x-deb-local', 'de-DE'),
      stimme('de-de-x-deb-network', 'de-DE', netzwerk: '1'),
    ];

    testWidgets('setzt die lokale deutsche Stimme und spricht', (tester) async {
      final aufrufe = nachgebildet(tester, stimmen: stimmen);
      final vorleser = GeraeteVorleser(fehlerMelder: (_, _) {});
      await vorleser.sprechen('Hallo');
      expect(vorleser.verfuegbar, isTrue);
      expect(
        aufrufe.firstWhere((c) => c.method == 'setVoice').arguments,
        <String, String>{'name': 'de-de-x-deb-local', 'locale': 'de-DE'},
      );
      expect(
        aufrufe.where((c) => c.method == 'speak').single.arguments,
        'Hallo',
      );
    });

    testWidgets(
      'Ohne Stimmliste (null) spricht die Standardstimme der Sprache',
      (tester) async {
        final aufrufe = nachgebildet(tester, stimmen: null);
        final vorleser = GeraeteVorleser(fehlerMelder: (_, _) {});
        await vorleser.sprechen('Hallo');
        expect(
          aufrufe.where((c) => c.method == 'setVoice'),
          isEmpty,
          reason: 'Die Stimmenwahl ist Kür – ohne Liste kein setVoice',
        );
        expect(vorleser.verfuegbar, isTrue);
        expect(aufrufe.any((c) => c.method == 'speak'), isTrue);
      },
    );

    testWidgets('Scheitert die Stimmliste, wird trotzdem gesprochen', (
      tester,
    ) async {
      const kanal = MethodChannel('flutter_tts');
      final gemeldet = <Object>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
        call,
      ) async {
        if (call.method == 'getVoices') throw PlatformException(code: 'Fehler');
        if (call.method == 'isLanguageAvailable') return true;
        return 1;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          kanal,
          null,
        );
      });
      final vorleser = GeraeteVorleser(
        fehlerMelder: (fehler, _) => gemeldet.add(fehler),
      );
      await vorleser.sprechen('Hallo');
      expect(gemeldet, hasLength(1), reason: 'Der Fehler wird gemeldet');
      expect(
        vorleser.verfuegbar,
        isTrue,
        reason: '… gilt aber nicht als Ausfall',
      );
    });

    testWidgets(
      'Scheitert das Sprechen bei jedem Text, werden die Fehler höchstens '
      'dreimal gemeldet – versucht wird weiter, die Stimme gilt nicht als fehlend',
      (tester) async {
        const kanal = MethodChannel('flutter_tts');
        var sprechVersuche = 0;
        final gemeldet = <Object>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
          call,
        ) async {
          switch (call.method) {
            case 'isLanguageAvailable':
              return true;
            case 'getVoices':
              return null;
            case 'speak':
              sprechVersuche++;
              throw PlatformException(
                code: 'Fehler',
                message: 'Engine versagt',
              );
            default:
              return 1;
          }
        });
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            kanal,
            null,
          );
        });
        final vorleser = GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        );

        for (var i = 0; i < 5; i++) {
          await vorleser.sprechen('Hallo $i');
        }
        expect(sprechVersuche, 5, reason: 'Der Vorleser versucht es weiter');
        expect(
          gemeldet,
          hasLength(GeraeteVorleser.hoechstFehlerMeldungen),
          reason: 'Die Fehlerberichte werden nicht geflutet',
        );
        expect(
          vorleser.verfuegbar,
          isTrue,
          reason: 'Ein Sprech-Fehler ist kein fehlendes Deutsch',
        );
      },
    );

    testWidgets(
      'Wachhund: Meldet die Engine kein Ende, endet die Wiedergabe nach der '
      'Höchstdauer, stoppt und meldet die Störung',
      (tester) async {
        const kanal = MethodChannel('flutter_tts');
        final aufrufe = <String>[];
        final gemeldet = <Object>[];
        final nieFertig = Completer<Object?>();
        addTearDown(() => nieFertig.complete(1));
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (
          call,
        ) async {
          aufrufe.add(call.method);
          switch (call.method) {
            case 'isLanguageAvailable':
              return true;
            case 'getVoices':
              return null;
            case 'speak':
              return nieFertig.future;
            default:
              return 1;
          }
        });
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            kanal,
            null,
          );
        });
        final vorleser = GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        );

        // Die Wiedergabe bleibt offen; die Höchstdauer des Wachhunds vergeht.
        final wiedergabe = vorleser.sprechen('Hallo');
        await tester.pump(
          GeraeteVorleser.hoehstDauer('Hallo') + const Duration(seconds: 1),
        );
        await wiedergabe;

        expect(gemeldet.single, isA<TimeoutException>());
        expect(
          aufrufe.lastIndexOf('stop'),
          greaterThan(aufrufe.indexOf('speak')),
        );
        expect(vorleser.verfuegbar, isTrue);
      },
    );
  });

  group('VorleseMeldung: nur melden, was zu sehen ist', () {
    testWidgets('Unter ausgeschaltetem TickerMode wird nichts gelesen – auch ein Textwechsel '
        'nicht; beim Sichtbarwerden der aktuelle Text', (tester) async {
      final vorleser = AufzeichnenderVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      Widget wurzel({required bool sichtbar, required String text}) =>
          VorleseScope(
            steuerung: steuerung,
            child: MaterialApp(
              home: Scaffold(
                body: TickerMode(
                  enabled: sichtbar,
                  child: VorleseMeldung(text: text, child: Text(text)),
                ),
              ),
            ),
          );
      await tester.pumpWidget(wurzel(sichtbar: false, text: 'Eins'));
      await tester.pump();
      expect(vorleser.gesprochen, isEmpty, reason: 'Verdeckt: nichts');

      await tester.pumpWidget(wurzel(sichtbar: false, text: 'Zwei'));
      await tester.pump();
      expect(
        vorleser.gesprochen,
        isEmpty,
        reason: 'Textwechsel im Verborgenen wird nicht gelesen',
      );

      await tester.pumpWidget(wurzel(sichtbar: true, text: 'Zwei'));
      await tester.pump();
      expect(vorleser.gesprochen, ['Zwei'], reason: 'Sichtbar: aktueller Text');
    });

    testWidgets(
      'Verschwindet ein Hinweis vom Bildschirm und kommt er wieder, wird er '
      'erneut vorgelesen – ein bloßer Neuaufbau nicht',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        final steuerung = VorleseSteuerung(vorleser: vorleser);
        addTearDown(steuerung.dispose);
        Widget wurzel(Widget kind) => VorleseScope(
          steuerung: steuerung,
          child: MaterialApp(home: Scaffold(body: kind)),
        );
        const hinweis = VorleseMeldung(text: 'Fast!', child: Text('Fast!'));

        await tester.pumpWidget(wurzel(hinweis));
        await tester.pump();
        expect(vorleser.gesprochen, ['Fast!']);

        // Neuaufbau desselben Widgets: kein Duplikat.
        await tester.pumpWidget(wurzel(hinweis));
        await tester.pump();
        expect(vorleser.gesprochen, hasLength(1));

        // Der Hinweis verschwindet (statt seiner steht eine stille Zeile) …
        await tester.pumpWidget(wurzel(const Text('Auf dem Tisch')));
        await tester.pump();
        expect(steuerung.aktuell, isNull);

        // … und kommt wieder: Er wird erneut vorgelesen.
        await tester.pumpWidget(wurzel(hinweis));
        await tester.pump();
        expect(vorleser.gesprochen, <String>['Fast!', 'Fast!']);
      },
    );

    testWidgets(
      'IndexedStack der Shell (Bereiche im TickerMode): der verdeckte Bereich '
      'liest seinen Wechsel nicht nach',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        final steuerung = VorleseSteuerung(vorleser: vorleser);
        addTearDown(steuerung.dispose);
        // Aufbau wie die HomeShell: jeder Bereich des IndexedStack in einem
        // TickerMode, der nur für den gewählten Bereich an ist.
        Widget wurzel({required int index, required String hinten}) =>
            VorleseScope(
              steuerung: steuerung,
              child: MaterialApp(
                home: Scaffold(
                  body: IndexedStack(
                    index: index,
                    children: <Widget>[
                      TickerMode(
                        enabled: index == 0,
                        child: const VorleseMeldung(
                          text: 'Vorne',
                          child: Text('Vorne'),
                        ),
                      ),
                      TickerMode(
                        enabled: index == 1,
                        child: VorleseMeldung(
                          text: hinten,
                          child: Text(hinten),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
        await tester.pumpWidget(wurzel(index: 0, hinten: 'Hinten 1'));
        await tester.pump();
        expect(vorleser.gesprochen, ['Vorne']);

        await tester.pumpWidget(wurzel(index: 0, hinten: 'Hinten 2'));
        await tester.pump();
        expect(vorleser.gesprochen, [
          'Vorne',
        ], reason: 'Der hintere Bereich ist verdeckt');

        await tester.pumpWidget(wurzel(index: 1, hinten: 'Hinten 2'));
        await tester.pump();
        expect(vorleser.gesprochen, ['Vorne', 'Hinten 2']);
      },
    );
  });

  group('Vorlesen in der App-Shell', () {
    const Key homePuzzle = ValueKey<String>('home-puzzle');

    void stellePortraitEin(WidgetTester tester) {
      tester.view.physicalSize = const Size(800, 1280);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    /// Startet die echte App-Wurzel mit dem aufzeichnenden Vorleser (und
    /// wahlweise vorbelegtem Fortschritt bzw. frischer Sticker-Welt-Ablage).
    Future<void> starteApp(
      WidgetTester tester,
      AufzeichnenderVorleser vorleser, {
      ProgressController? controller,
      StickerWeltStore? stickerWeltStore,
    }) async {
      stellePortraitEin(tester);
      await tester.pumpWidget(
        LernolinoApp(
          vorleser: vorleser,
          progressController: controller,
          stickerWeltStore: stickerWeltStore,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// Ob der Bereich an [finder] fürs Vorlesen als sichtbar gilt.
    bool sichtbar(WidgetTester tester, Finder finder) =>
        TickerMode.valuesOf(tester.element(finder)).enabled;

    testWidgets('Erster Start: Unter der Welt-Auswahl liest der Home nichts – nach der Wahl '
        'liest er seine Begrüßung', (tester) async {
      final vorleser = AufzeichnenderVorleser();
      await starteApp(
        tester,
        vorleser,
        stickerWeltStore: InMemoryStickerWeltStore(),
      );
      expect(find.byKey(WeltwahlKeys.screen), findsOneWidget);
      expect(vorleser.gesprochen, [
        WeltwahlTexte.frage,
      ], reason: 'Nur die Frage der Weltwahl – der Home darunter ist verdeckt');
      expect(
        sichtbar(tester, find.byType(HomeScreen, skipOffstage: false)),
        isFalse,
      );

      await tester.tap(
        find
            .byKey(WeltwahlKeys.karteTouch(StickerWelt.fahrzeuge))
            .hitTestable(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.byKey(WeltwahlKeys.screen), findsNothing);
      expect(sichtbar(tester, find.byType(HomeScreen)), isTrue);
      expect(
        vorleser.gesprochen,
        contains(WeltwahlTexte.bestaetigung(StickerWelt.fahrzeuge)),
      );
      expect(
        vorleser.gesprochen.last,
        HomeTexte.begruessung,
        reason: 'Der Home erscheint erstmals – Begrüßung wie beim Anzeigen',
      );
      expect(
        vorleser.gesprochen.where((t) => t == WeltwahlTexte.frage).length,
        1,
      );
    });

    testWidgets('Abschluss-Feier: Unter der Feier gilt kein Bereich als sichtbar; '
        '„Stickerbuch ansehen“ liest den Satz des Buchs', (tester) async {
      final vorleser = AufzeichnenderVorleser();
      // 14 von 15 Welt-Slots frei (Puzzle-Slots 0..3 + Schatz 5..8 + Markt
      // 9..12 + Duell 13..14); das 15. Puzzle füllt Slot 4 → 15/15 → Feier.
      final controller = ProgressController(
        initialState: const ProgressState(
          solvedPuzzles: 14,
          schatzSticker: ProgressState.schatzStickerCount,
          marktSticker: ProgressState.marktStickerCount,
          duellUrkunden: 2,
        ),
      );
      addTearDown(controller.dispose);
      await starteApp(
        tester,
        vorleser,
        controller: controller,
        stickerWeltStore: InMemoryStickerWeltStore(
          initial: StickerWelt.fahrzeuge,
        ),
      );
      expect(vorleser.gesprochen, [HomeTexte.begruessung]);

      // 15. Puzzle lösen, „Weiter“ → Vollbild-Feier über der Shell.
      await tester.tap(find.byKey(homePuzzle));
      await tester.pump(const Duration(milliseconds: 800));
      final game =
          tester
                  .widget<GameWidget>(
                    find.byWidgetPredicate(
                      (w) => w is GameWidget,
                      skipOffstage: false,
                    ),
                  )
                  .game!
              as PuzzleGame;
      game.debugCompletePuzzle();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.tap(find.text('Weiter'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CelebrationScreen), findsOneWidget);
      expect(find.byKey(CelebrationScreen.fahrzeugeKey), findsOneWidget);
      for (final bereich in <Finder>[
        find.byType(PuzzleScreen, skipOffstage: false),
        find.byType(HomeScreen, skipOffstage: false),
        find.byType(StickerbuchScreen, skipOffstage: false),
      ]) {
        expect(
          sichtbar(tester, bereich),
          isFalse,
          reason: 'Unter der Feier ist kein Bereich der Shell sichtbar',
        );
      }
      // Unter der Feier liest kein Bereich der Shell (die Begrüßung des
      // Home erklingt genau einmal); die Feier selbst liest ihren Satz.
      expect(vorleser.gesprochen, <String>[
        HomeTexte.begruessung,
        'Sticker 5, Teil 2 von 3',
        'Super gemacht! Alle Sticker gesammelt!',
        BuchVollTexte.weltVorleseText(15),
      ], reason: 'Nur die Feier liest – die Bereiche darunter schweigen');

      // „Stickerbuch ansehen“: Feier zu, das Welt-Buch kommt zum Vorschein und
      // liest seinen Satz wie beim Anzeigen (15/15 Sticker komplett).
      await tester.tap(find.text('Stickerbuch ansehen'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.byType(CelebrationScreen), findsNothing);
      expect(sichtbar(tester, find.byType(StickerbuchScreen)), isTrue);
      expect(vorleser.gesprochen.last, StickerbuchTexte.weltAnsage(15, 15));
    });
  });

  group('Mathe-Markt: Rundenende', () {
    testWidgets(
      'Am Rundenende wird der gelöste letzte Auftrag nicht erneut vorgelesen – '
      'unter der Abdeckung steht das Lob',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        final steuerung = VorleseSteuerung(vorleser: vorleser);
        addTearDown(steuerung.dispose);
        final controller = ProgressController();
        addTearDown(controller.dispose);
        final runde = MarktRunde(
          klasse: 1,
          rng: math.Random(42),
          antwortMelder: controller.erfasseMatheAntwort,
        );
        // Zielgröße Fire HD 10 (600 × 960 dp, 2 Bildpunkte je dp).
        tester.view.physicalSize = const Size(600, 960) * 2;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          VorleseScope(
            steuerung: steuerung,
            child: ProgressScope(
              controller: controller,
              child: MaterialApp(
                theme: AppTheme.bilderbuch,
                home: MarktScreen(runde: runde),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        var auftraege = 0;
        var ansagenNachLob = 0;
        while (runde.phase != MarktRundenPhase.abgeschlossen && auftraege < 8) {
          // Issue #7: Der Stapel-Vergleich startet mit der Frage nach dem
          // Stapel (Schritt 1) – die Zahl-Frage liest Wizzy erst nach der Wahl.
          final auftrag = runde.auftrag!;
          expect(
            vorleser.gesprochen.last,
            auftrag.art == MarktAuftragArt.vergleich
                ? auftrag.frageStapelwahl
                : MarktSatz.fuer(auftrag).text,
            reason: 'Auftrag ${auftraege + 1} wird beim Anzeigen vorgelesen',
          );
          runde.debugLoeseAuftrag();
          await tester.pump();
          expect(vorleser.gesprochen.last, MarktTexte.lob);
          ansagenNachLob = vorleser.gesprochen.length;
          // Das Lob verstreichen lassen (injizierbare Zeit der Runde).
          runde.tick(MarktRunde.lobDauer + 0.1);
          await tester.pump();
          await tester.pump();
          auftraege++;
        }
        expect(auftraege, 5);
        expect(find.byType(RundenEndeScreen), findsOneWidget);
        // AP2, Teil 2: Das Rundenende liest seine Karte (Titel, Sterne, XP,
        // Münzen, neuer Sticker) – und nur das: Die Blase unter der Abdeckung
        // springt auf den Satz des gelösten Auftrags zurück, das ist kein
        // neuer Text zum Vorlesen.
        expect(
          vorleser.gesprochen.length,
          ansagenNachLob + 1,
          reason:
              'Nach dem letzten Lob steht nur noch der Satz des Rundenendes '
              '(Ansagen: ${vorleser.gesprochen.reversed.take(3).toList()})',
        );
        expect(
          vorleser.gesprochen.last,
          RundenEndeViewData.markt(
            ergebnis: runde.ergebnis!,
            stickerIndex: controller.state.marktSticker - 1,
          ).vorleseText,
        );
      },
    );
  });

  group('AP2, Teil 2: Rundenende, Belohnung, Funkis Blase, Tisch-Karte, Antwort-Timer', () {
    /// Startet die echte App-Wurzel (Zielgröße 800 × 1280, feste Seeds) mit dem
    /// aufzeichnenden Vorleser; der Home ist sichtbar und hat begrüßt.
    Future<void> starteApp(
      WidgetTester tester,
      AufzeichnenderVorleser vorleser, {
      ProgressController? controller,
    }) async {
      final fortschritt = controller ?? ProgressController();
      if (controller == null) addTearDown(fortschritt.dispose);
      spiel.stelleGroesseEin(tester, spiel.grossGeraet);
      await tester.pumpWidget(
        LernolinoApp(
          vorleser: vorleser,
          progressController: fortschritt,
          schatzSeed: spiel.spielSeed,
          marktSeed: spiel.spielSeed,
          duellSeed: spiel.spielSeed,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      abnahme.erwarteHomeScreen(tester);
      await tester.pump();
    }

    test('Sätze verbinden: „!“ bleibt, Blöcke bekommen einen Punkt', () {
      expect(
        saetzeVerbinden(<String>[
          'Runde geschafft!',
          '3 von 3 Sternen',
          '6 XP',
        ]),
        'Runde geschafft! 3 von 3 Sternen. 6 XP.',
      );
      expect(saetzeVerbinden(<String>['Super gemacht!', '']), 'Super gemacht!');
      expect(saetzeVerbinden(<String>['', ' ', 'Knapp!']), 'Knapp!');
      expect(saetzeVerbinden(const <String>[]), '');
    });

    test('Rundenende als gesprochener Satz – nur die Teile, die dastehen', () {
      final schatzEnde = RundenEndeViewData.schatzsuche(
        ergebnis: const schatz.RundenErgebnis(
          klasse: 1,
          truhenZahl: 6,
          geoeffneteTruhen: 4,
          versuche: 5,
          xp: 6,
          sterne: 3,
          dauerSekunden: 90,
        ),
        stickerIndex: 0,
      );
      expect(
        schatzEnde.vorleseText,
        startsWith('Runde geschafft! 3 von 3 Sternen. 6 XP. Neuer Sticker: '),
      );
      expect(schatzEnde.vorleseText, endsWith('.'));

      final marktEnde = RundenEndeViewData.markt(
        ergebnis: const MarktErgebnis(
          klasse: 2,
          auftraegeZahl: 5,
          erledigteAuftraege: 4,
          versuche: 6,
          xp: 4,
          muenzBonus: 3,
          sterne: 2,
        ),
        stickerIndex: 0,
      );
      expect(
        marktEnde.vorleseText,
        startsWith(
          'Runde geschafft! 2 von 3 Sternen. 4 XP. 3 Münzen. Neuer Sticker: ',
        ),
      );

      final duellSieg = RundenEndeViewData.duell(
        ergebnis: const duell.DuellErgebnis(
          klasse: 4,
          liga: DuellLiga.holz,
          sieg: true,
          kindSterne: 5,
          dracheSterne: 2,
          punkte: 90,
          richtige: 5,
          versuche: 6,
          level: 5,
          besteSerie: 5,
        ),
        aufstieg: true,
        neueLiga: DuellLiga.bronze,
        urkundenIndex: 0,
      );
      expect(
        duellSieg.vorleseText,
        startsWith(
          'Duell gewonnen! 5 zu 2 gegen den Drachen. 3 XP. 90 Punkte. Beste Serie 5. Level 5. Aufstieg zur Bronze-Liga!',
        ),
      );
      expect(duellSieg.vorleseText, endsWith('.'));
      final duellNiederlage = RundenEndeViewData.duell(
        ergebnis: const duell.DuellErgebnis(
          klasse: 1,
          liga: DuellLiga.holz,
          sieg: false,
          kindSterne: 2,
          dracheSterne: 5,
          punkte: 20,
          richtige: 2,
          versuche: 3,
          level: 1,
          besteSerie: 2,
        ),
      );
      expect(
        duellNiederlage.vorleseText,
        'Knapp! ${RundenEndeTexte.duellNiederlageZeile} 20 Punkte. Beste Serie 2. Level 1.',
      );
    });

    testWidgets(
      'Puzzeln: Die Fortschritts-Karte liest ihre Zeile, die Belohnung ihr Lob',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        await starteApp(tester, vorleser);
        expect(vorleser.gesprochen, [HomeTexte.begruessung]);

        await abnahme.oeffnePuzzle(tester);
        await tester.pump();
        expect(
          vorleser.gesprochen.last,
          'Sticker 1, Teil 0 von 3',
          reason: 'Die Fortschritts-Karte des Puzzels wird vorgelesen',
        );

        abnahme.spielVon(tester).debugCompletePuzzle();
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(find.text(PuzzleBelohnungTexte.titel), findsOneWidget);
        expect(
          vorleser.gesprochen.last,
          'Super gemacht! Noch 2 Puzzles bis zum Sticker!',
          reason: 'Die Belohnung liest Titel und Zeile und gewinnt gegen die Fortschritts-Karte',
        );
        expect(
          vorleser.gesprochen,
          isNot(contains('Sticker 1, Teil 1 von 3')),
          reason: 'Die Fortschritts-Karte neben der Belohnung ist nur Auskunft',
        );
      },
    );

    testWidgets(
      'Rechen-Duell: Funki tippt erst, nachdem die Aufgabe vorgelesen ist; seine Blase wird vorgelesen',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        // Klasse 4: Funki tippt nach 18 s (Issue 9 AP1:
        // max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)) – aus der Formel
        // abgelesen, nicht fest eingeschrieben.
        final funkiZeit = duell.DuellRunde.drachenVerzoegerung(
          klasse: 4,
          ligaIndex: 0,
        ).ceil();
        final controller = ProgressController(
          initialState: const ProgressState(lernstand: Lernstand(klasse: 4)),
        );
        addTearDown(controller.dispose);
        await starteApp(tester, vorleser, controller: controller);

        vorleser.offen = Completer<void>();
        await spiel.oeffneDuell(tester);
        await tester.pump();
        final frage = vorleser.gesprochen.last;
        expect(frage, isNotEmpty);

        // 8 s vergehen, während die Aufgabe noch vorgelesen wird: Funki
        // hat nicht getippt, nichts Neues wurde gelesen.
        await tester.pump(const Duration(seconds: 8));
        expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget);
        expect(
          find.byKey(DuellKeys.dracheWahl),
          findsNothing,
          reason: 'Die Antwortzeit des Drachen läuft erst nach dem Vorlesen',
        );
        expect(vorleser.gesprochen.last, frage);

        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();
        for (var i = 0; i < funkiZeit; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(
          find.byKey(DuellKeys.dracheWahl),
          findsOneWidget,
          reason: 'Nach dem Vorlesen tippt Funki nach $funkiZeit s',
        );
        expect(
          vorleser.gesprochen.last,
          matches(RegExp(r'^(Hmm … vielleicht \d+\?|Ich hab’s! \d+)$')),
          reason: 'Funkis Blase wird beim Textwechsel vorgelesen',
        );
      },
    );

    testWidgets(
      'Schatzsuche: Das Zeitfenster der Frage beginnt erst nach dem Vorlesen',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        await starteApp(tester, vorleser);
        vorleser.offen = Completer<void>();
        await spiel.oeffneSchatzsuche(tester);
        final runde = spiel.schatzRundeVon(tester);
        expect(vorleser.gesprochen.last, startsWith('Wie viel ist'));
        final fenster = runde.restZeit;

        await tester.pump(const Duration(seconds: 30));
        expect(
          runde.versuche,
          0,
          reason: 'Während das Vorlesen läuft, läuft das Zeitfenster nicht',
        );
        expect(runde.restZeit, fenster);

        vorleser.offen!.complete();
        vorleser.offen = null;
        await tester.pump();
        await tester.pump(const Duration(seconds: 27));
        expect(
          runde.restZeit,
          closeTo(fenster, 0.001),
          reason: 'Nach dem Vorlesen läuft das Zeitfenster (26 s) ab und '
              'startet neu',
        );
        expect(
          runde.versuche,
          0,
          reason: 'Der Zeitablauf zählt nicht als Versuch (Issue #2)',
        );
      },
    );

    testWidgets(
      'Mathe-Markt: „Bezahlen“ mit leerem Tisch liest den Hinweis des Banners '
      'vor (Issue 86); der Hinweis der Tisch-Karte nach einem falschen Betrag '
      'wird vorgelesen',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        await starteApp(tester, vorleser);
        await spiel.oeffneMarkt(tester);
        // Blasen-Aufträge (Vergleich/Teilen) lösen, bis ein Auftrag mit
        // Kasse dran ist – nur der hat eine Tisch-Karte.
        var schutz = 0;
        while (find.byKey(MarktKeys.bezahlen).evaluate().isEmpty) {
          await spiel.loeseMarktAuftrag(tester);
          if (++schutz > 5) fail('Die Runde hat keinen Auftrag mit Kasse.');
        }
        await tester.pump();
        var start = vorleser.gesprochen.length;

        // Mit leerem Tisch bezahlen (Issue 86): kein Fehler, die Tisch-Karte
        // schweigt – der Hinweis des Banners über dem Knopf wird vorgelesen.
        await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byKey(MarktKeys.hinweis), findsNothing);
        expect(find.byType(HinweisBanner), findsOneWidget);
        expect(vorleser.gesprochen.sublist(start), <String>[
          MarktTexte.hinweisLeererTisch,
        ]);

        // Falscher Betrag (der 50-€-Schein liegt immer daneben, Klasse 1):
        // Der Hinweis erscheint auf der Tisch-Karte und wird vorgelesen.
        start = vorleser.gesprochen.length;
        await spiel.tippeStueck(tester, 50);
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.byType(HinweisBanner),
          findsNothing,
          reason: 'Geld hinlegen beendet den Hinweis',
        );
        await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
        expect(vorleser.gesprochen.sublist(start), [MarktTexte.hinweis]);
      },
    );

    testWidgets(
      'Mathe-Markt: Nach dem Hinweis der Tisch-Karte liest das Hinlegen eines '
      'Stücks nichts vor (die Zeile „Auf dem Tisch“ schweigt) – der nächste '
      'falsche Betrag liest den Hinweis erneut',
      (tester) async {
        final vorleser = AufzeichnenderVorleser();
        await starteApp(tester, vorleser);
        await spiel.oeffneMarkt(tester);
        var schutz = 0;
        while (find.byKey(MarktKeys.bezahlen).evaluate().isEmpty) {
          await spiel.loeseMarktAuftrag(tester);
          if (++schutz > 5) fail('Die Runde hat keinen Auftrag mit Kasse.');
        }
        await tester.pump();
        var start = vorleser.gesprochen.length;

        // Falscher Betrag (der 50-€-Schein liegt immer daneben, Klasse 1):
        // Der Hinweis erscheint auf der Tisch-Karte und wird vorgelesen.
        await spiel.tippeStueck(tester, 50);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
        expect(vorleser.gesprochen.sublist(start), <String>[
          MarktTexte.hinweis,
        ]);

        // Das Kind handelt nach dem Hinweis und legt das kleinste Stück hin:
        // Der Hinweis weicht der Zeile „Auf dem Tisch“ – nichts wird gelesen.
        final klein = spiel.geldStuecke(tester).last.$1;
        start = vorleser.gesprochen.length;
        await spiel.tippeStueck(tester, klein);
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byKey(MarktKeys.hinweis), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('markt-tisch-zeile')),
          findsOneWidget,
        );
        expect(
          vorleser.gesprochen.sublist(start),
          isEmpty,
          reason: 'Die Beschriftung „Auf dem Tisch“ wird nicht vorgelesen',
        );

        // Der Hinweis ist weg – sein Text gilt nicht mehr als vorgelesen.
        // „Zurück“ räumt ab (schweigt ebenfalls) …
        await tester.tap(find.byKey(MarktKeys.zuruecklegen).hitTestable());
        await tester.pump(const Duration(milliseconds: 150));
        expect(vorleser.gesprochen.sublist(start), isEmpty);

        // … der nächste falsche Betrag bringt den Hinweis zurück: Er wird
        // erneut vorgelesen (ein anderer falscher Betrag – derselbe zählt
        // seit Issue 86 nicht erneut und zeigte nur das Banner).
        await spiel.tippeStueck(tester, 20);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.byKey(MarktKeys.bezahlen).hitTestable());
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.byKey(MarktKeys.hinweis), findsOneWidget);
        expect(vorleser.gesprochen.sublist(start), <String>[
          MarktTexte.hinweis,
        ]);
      },
    );

    testWidgets(
      'Stopp bei Screenwechsel: Öffnen eines Spiels stoppt die laufende Ansage, '
      'ebenso Zurück und Reiterwechsel – der nun sichtbare Screen liest',
      (tester) async {
        final vorleser = AufzeichnenderVorleser()..offen = Completer<void>();
        await starteApp(tester, vorleser);
        expect(vorleser.gesprochen, [HomeTexte.begruessung]);
        expect(vorleser.gestoppt, 0, reason: 'Beim Start läuft nichts');

        await spiel.oeffneDuell(tester);
        expect(
          vorleser.gestoppt,
          1,
          reason: 'Der Screenwechsel (Öffnen des Duells) stoppt die Begrüßung',
        );
        expect(vorleser.gesprochen.last, isNot(HomeTexte.begruessung));
        expect(find.byKey(DuellKeys.dracheDenkt), findsOneWidget);

        await abnahme.zurueck(tester);
        abnahme.erwarteHomeScreen(tester);
        await tester.pump();
        expect(vorleser.gestoppt, 2, reason: 'Zurück ist ein Screenwechsel');
        expect(
          vorleser.gesprochen.last,
          HomeTexte.begruessung,
          reason: 'Der freigelegte Home liest seine Begrüßung erneut',
        );

        final stopps = vorleser.gestoppt;
        await tester.tap(find.byKey(abnahme.navBuch).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          vorleser.gestoppt,
          stopps + 1,
          reason: 'Der Reiterwechsel stoppt',
        );
        expect(vorleser.gesprochen.last, StickerbuchTexte.weltAnsage(0, 15));
      },
    );
  });
}
