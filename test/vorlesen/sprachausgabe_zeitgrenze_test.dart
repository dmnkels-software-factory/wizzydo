import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lernolino/games/duell/runde.dart' as duell;
import 'package:lernolino/main.dart';
import 'package:lernolino/ui/screens/duel/duell_keys.dart';
import 'package:lernolino/vorlesen/geraete_vorleser.dart';
import 'package:lernolino/vorlesen/vorlese_steuerung.dart';
import 'package:lernolino/vorlesen/vorlese_texte.dart';
import 'package:lernolino/vorlesen/vorleser.dart';

import '../abnahme/abnahme_helfer.dart' as abnahme;
import '../abnahme/spiel_ablauf_helfer.dart' as spiel;
import '../golden/golden_helfer.dart';

/// Bildet den Android-Sprachkanal des Plugins `flutter_tts` nach (kein Netz,
/// kein Plattformkanal): alle Aufrufe werden aufgezeichnet; die Sprachprüfung
/// und die Bindung (`setLanguage`) können hängen – ihre Antwort kommt nie von
/// selbst und kann später doch geliefert werden (Spätantwort).
class Sprachkanal {
  Sprachkanal(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      kanal,
      (call) async {
        aufrufe.add(call.method);
        switch (call.method) {
          case 'isLanguageAvailable':
            return sprachpruefungHaengt
                ? _sprachpruefung.future
                : spracheVerfuegbar;
          case 'setLanguage':
            return bindungHaengt ? _bindung.future : 1;
          case 'getVoices':
            return stimmen;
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

  final List<String> aufrufe = <String>[];
  final Completer<Object?> _sprachpruefung = Completer<Object?>();
  final Completer<Object?> _bindung = Completer<Object?>();

  /// Die Sprachprüfung antwortet nie von selbst.
  bool sprachpruefungHaengt = false;

  /// Die Bindung an die Engine (`setLanguage`) antwortet nie von selbst.
  bool bindungHaengt = false;

  /// Antwort der Sprachprüfung, wenn sie nicht hängt.
  bool spracheVerfuegbar = true;

  /// Stimmliste der Engine (Format `FlutterTtsPlugin.kt`); hier ohne Liste.
  List<Object?>? stimmen;

  int anzahl(String methode) => aufrufe.where((m) => m == methode).length;

  /// Liefert die hängende Sprachprüfung doch noch (Spätantwort).
  void beantworteSprachpruefung(Object? antwort) =>
      _komplettiere(_sprachpruefung, antwort);

  /// Liefert die hängende Bindung doch noch (Spätantwort).
  void beantworteBindung() => _komplettiere(_bindung, 1);
}

/// Schließt [completer] mit [wert], wenn er nicht schon geschlossen ist.
void _komplettiere(Completer<Object?> completer, Object? wert) {
  if (!completer.isCompleted) completer.complete(wert);
}

/// Lässt [dauer] in feinen Frame-Schritten verstreichen (kein Zeitsprung
/// über die 2-s-Schwelle des Duells).
Future<void> lasseZeitVergehen(
  WidgetTester tester,
  Duration dauer, {
  Duration schritt = const Duration(milliseconds: 250),
}) async {
  var restMs = dauer.inMilliseconds;
  while (restMs > 0) {
    final jetzt = restMs < schritt.inMilliseconds
        ? restMs
        : schritt.inMilliseconds;
    await tester.pump(Duration(milliseconds: jetzt));
    restMs -= jetzt;
  }
}

/// [SprachAusgabe]-Doppel: zählt Sitzungsbeginne, Initialisierungen und deren
/// Ende (die Initialisierung endet eine Mikrotask später).
class _ZaehlendeSprachAusgabe implements SprachAusgabe {
  int sitzungsBeginne = 0;
  int initialisierungen = 0;
  int beendet = 0;

  @override
  Duration get einrichtenZeitgrenze => const Duration(seconds: 3);

  @override
  VorleserStatus get status => VorleserStatus.bereit;

  @override
  int get versuchNr => 1;

  @override
  Future<void> initialisieren() async {
    initialisierungen++;
    await Future<void>.delayed(Duration.zero);
    beendet++;
  }

  @override
  void sitzungBeginn() => sitzungsBeginne++;

  @override
  bool get verfuegbar => true;

  @override
  Future<void> sprechen(String text) async {}

  @override
  Future<void> stoppen() async {}
}

class _StummerVorleser implements Vorleser {
  final List<String> aufrufe = <String>[];

  @override
  bool get verfuegbar => true;

  @override
  Future<void> sprechen(String text) async => aufrufe.add('sprechen');

  @override
  Future<void> stoppen() async => aufrufe.add('stoppen');
}

/// Issue #88 AP4 „Sprachausgabe mit Zeitgrenze, Antwort-Timer laufen weiter“.
///
/// Hängt das Einrichten der Sprachausgabe (Sprachprüfung `isLanguageAvailable`
/// oder die Bindung an die Engine), gilt es nach der Zeitgrenze (3 s) als
/// gescheitert: Der Vorleser spricht nicht, die Steuerung zeigt ihren Hinweis,
/// und die Antwort-Timer von Duell und Schatzsuche laufen weiter – das Spiel
/// bleibt ohne Stimme bedienbar. Eine Spätantwort der Engine ändert nichts
/// mehr, in derselben Sitzung gibt es keinen weiteren Versuch, der nächste
/// Spielstart erlaubt ihn.
void main() {
  setUpAll(ladeBilderbuchSchriften);

  group('GeraeteVorleser: Zeitgrenze beim Einrichten', () {
    testWidgets(
      'Hängt die Sprachprüfung, gilt das Einrichten nach der Zeitgrenze als '
      'gescheitert: sprechen endet ohne speak, die Störung ist gemeldet',
      (tester) async {
        final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
        final gemeldet = <Object>[];
        final vorleser = GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        );

        final sprechen = vorleser.sprechen('Hallo');
        await tester.pump(
          GeraeteVorleser.standardZeitgrenze - const Duration(seconds: 1),
        );
        expect(
          vorleser.status,
          VorleserStatus.ungeprueft,
          reason: 'Innerhalb der Zeitgrenze läuft der Versuch noch',
        );
        expect(vorleser.verfuegbar, isTrue);

        await tester.pump(const Duration(seconds: 1));
        await sprechen;
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
        expect(vorleser.verfuegbar, isFalse);
        expect(gemeldet.single, isA<TimeoutException>());
        expect(kanal.anzahl('speak'), 0);
        expect(
          kanal.anzahl('setLanguage'),
          0,
          reason: 'Nach der Sprachprüfung wird nichts mehr gebunden',
        );
      },
    );

    testWidgets(
      'Spätantwort der Engine nach der Zeitgrenze: kein setLanguage, kein '
      'speak, Status bleibt fehlgeschlagen, keine zweite Meldung',
      (tester) async {
        final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
        final gemeldet = <Object>[];
        final vorleser = GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        );
        final sprechen = vorleser.sprechen('Hallo');
        await tester.pump(GeraeteVorleser.standardZeitgrenze);
        await sprechen;

        kanal.beantworteSprachpruefung(true);
        await tester.pump(const Duration(seconds: 1));

        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
        expect(kanal.anzahl('setLanguage'), 0);
        expect(kanal.anzahl('speak'), 0);
        expect(gemeldet, hasLength(1), reason: 'Die Spätantwort ist kein Fehler');
      },
    );

    testWidgets(
      'Kein Wiederholen in derselben Sitzung: Jedes weitere sprechen und '
      'initialisieren endet sofort – ohne neuen Versuch, ohne speak',
      (tester) async {
        final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
        final vorleser = GeraeteVorleser(fehlerMelder: (_, _) {});
        final sprechen = vorleser.sprechen('Eins');
        await tester.pump(GeraeteVorleser.standardZeitgrenze);
        await sprechen;
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);

        for (final text in <String>['Zwei', 'Drei']) {
          await vorleser.sprechen(text);
          await vorleser.initialisieren();
        }
        expect(kanal.anzahl('isLanguageAvailable'), 1);
        expect(kanal.anzahl('speak'), 0);
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
      },
    );

    testWidgets(
      'sitzungBeginn erlaubt den nächsten Versuch: Die nun antwortende Engine '
      'wird eingerichtet, und der Vorleser spricht wieder',
      (tester) async {
        final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
        final vorleser = GeraeteVorleser(fehlerMelder: (_, _) {});
        final sprechen = vorleser.sprechen('Alt');
        await tester.pump(GeraeteVorleser.standardZeitgrenze);
        await sprechen;
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);

        vorleser.sitzungBeginn();
        expect(vorleser.status, VorleserStatus.ungeprueft);
        expect(vorleser.verfuegbar, isTrue);

        kanal.beantworteSprachpruefung(true);
        kanal.sprachpruefungHaengt = false;
        await vorleser.sprechen('Neu');
        expect(kanal.anzahl('isLanguageAvailable'), 2, reason: 'Der nächste Versuch');
        expect(vorleser.status, VorleserStatus.bereit);
        expect(vorleser.verfuegbar, isTrue);
        expect(kanal.aufrufe.where((m) => m == 'speak'), ['speak']);
      },
    );

    testWidgets(
      'Hängt die Bindung an die Engine (setLanguage), gilt dieselbe Zeitgrenze '
      'für das gesamte Einrichten',
      (tester) async {
        final kanal = Sprachkanal(tester)..bindungHaengt = true;
        final gemeldet = <Object>[];
        final vorleser = GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        );
        final sprechen = vorleser.sprechen('Hallo');
        await tester.pump(GeraeteVorleser.standardZeitgrenze);
        await sprechen;

        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
        expect(gemeldet.single, isA<TimeoutException>());
        expect(kanal.anzahl('setLanguage'), 1);
        expect(
          kanal.anzahl('setSpeechRate'),
          0,
          reason: 'Nach dem Hänger kein weiterer Schritt',
        );
        expect(kanal.anzahl('speak'), 0);

        kanal.beantworteBindung();
        await tester.pump(const Duration(seconds: 1));
        expect(kanal.anzahl('setSpeechRate'), 0, reason: 'Spätantwort zählt nicht');
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
      },
    );

    testWidgets(
      'initialisieren startet das Einrichten entkoppelt: Ein Versuch, danach '
      'spricht das erste sprechen ohne zweiten; ein zweiter Aufruf wiederholt nichts',
      (tester) async {
        final kanal = Sprachkanal(tester);
        final vorleser = GeraeteVorleser(fehlerMelder: (_, _) {});
        final initialisieren = vorleser.initialisieren();
        expect(vorleser.status, VorleserStatus.ungeprueft);
        await tester.pump();
        await initialisieren;
        expect(vorleser.status, VorleserStatus.bereit);
        expect(kanal.anzahl('isLanguageAvailable'), 1);
        expect(kanal.anzahl('speak'), 0, reason: 'Einrichten spricht nicht');

        await vorleser.sprechen('Hallo');
        expect(kanal.anzahl('isLanguageAvailable'), 1, reason: 'Kein zweiter Versuch');
        expect(kanal.anzahl('speak'), 1);

        await vorleser.initialisieren();
        expect(kanal.anzahl('isLanguageAvailable'), 1);
        expect(vorleser.status, VorleserStatus.bereit);
      },
    );

    testWidgets(
      'Wird während des Einrichtens gestoppt (Screenwechsel), spricht der alte '
      'Text nicht los',
      (tester) async {
        final kanal = Sprachkanal(tester)..bindungHaengt = true;
        final vorleser = GeraeteVorleser(fehlerMelder: (_, _) {});
        final sprechen = vorleser.sprechen('Alte Aufgabe');
        await tester.pump(const Duration(seconds: 1));
        await vorleser.stoppen();
        kanal.beantworteBindung();
        await tester.pump();
        await sprechen;

        expect(vorleser.status, VorleserStatus.bereit, reason: 'Die Engine ist eingerichtet');
        expect(kanal.anzahl('speak'), 0, reason: '… aber der alte Text spricht nicht');
      },
    );

    testWidgets(
      'Die Zeitgrenze ist ein Konstruktorparameter (hier 1 s)',
      (tester) async {
        final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
        final vorleser = GeraeteVorleser(
          fehlerMelder: (_, _) {},
          einrichtenZeitgrenze: const Duration(seconds: 1),
        );
        final sprechen = vorleser.sprechen('Hallo');
        await tester.pump(const Duration(milliseconds: 500));
        expect(vorleser.status, VorleserStatus.ungeprueft);
        await tester.pump(const Duration(milliseconds: 500));
        await sprechen;
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
        expect(vorleser.einrichtenZeitgrenze, const Duration(seconds: 1));
        expect(kanal.anzahl('speak'), 0);
      },
    );

    testWidgets(
      'Scheitert die Engine mit einem Fehler, gilt derselbe Fehlschlag; '
      'wiederholte Versuche melden höchstens dreimal',
      (tester) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          Sprachkanal.kanal,
          (call) async {
            if (call.method == 'isLanguageAvailable') {
              throw PlatformException(code: 'Fehler', message: 'Engine versagt');
            }
            return 1;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            Sprachkanal.kanal,
            null,
          );
        });
        final gemeldet = <Object>[];
        final vorleser = GeraeteVorleser(
          fehlerMelder: (fehler, _) => gemeldet.add(fehler),
        );
        await vorleser.sprechen('Eins');
        expect(vorleser.status, VorleserStatus.fehlgeschlagen);
        expect(gemeldet.single, isA<PlatformException>());

        for (var i = 0; i < GeraeteVorleser.hoechstFehlerMeldungen; i++) {
          vorleser.sitzungBeginn();
          await vorleser.sprechen('Nochmal $i');
          expect(vorleser.status, VorleserStatus.fehlgeschlagen);
        }
        expect(
          gemeldet,
          hasLength(GeraeteVorleser.hoechstFehlerMeldungen),
          reason: 'Die Fehlerberichte werden nicht geflutet',
        );
      },
    );
  });

  group('VorleseSteuerung.spielStart', () {
    test('Mit SprachAusgabe: sitzungBeginn und initialisieren, entkoppelt', () async {
      final sprachausgabe = _ZaehlendeSprachAusgabe();
      final steuerung = VorleseSteuerung(vorleser: sprachausgabe);
      addTearDown(steuerung.dispose);

      steuerung.spielStart();
      expect(sprachausgabe.sitzungsBeginne, 1);
      expect(sprachausgabe.initialisierungen, 1, reason: 'Der Aufruf erfolgt sofort, unawaited');
      expect(steuerung.spricht, isFalse, reason: 'Das Einrichten gilt nicht als Wiedergabe');

      await Future<void>.delayed(Duration.zero);
      expect(sprachausgabe.beendet, 1);
    });

    test('Mit einem anderen Vorleser geschieht nichts', () async {
      final vorleser = _StummerVorleser();
      final steuerung = VorleseSteuerung(vorleser: vorleser);
      addTearDown(steuerung.dispose);
      steuerung.spielStart();
      expect(vorleser.aufrufe, isEmpty);
      expect(steuerung.spricht, isFalse);
    });
  });

  group('Rechen-Duell mit hängender Sprachausgabe (Kriterium 8)', () {
    testWidgets(
      'Hängt das Einrichten über die Zeitgrenze, laufen die Antwort-Timer '
      'weiter und das Spiel bleibt bedienbar (Fallback ohne Stimme)',
      (tester) async {
        final kanal = Sprachkanal(tester)..sprachpruefungHaengt = true;
        final gemeldet = <Object>[];
        // Klasse 1 (frischer Fortschritt): Funki tippt nach 12 s (Issue 9
        // AP1: max(8 s, [12, 12, 14, 18][Stufe − 1] − Liga)) – aus der Formel
        // abgelesen, nicht fest eingeschrieben.
        final funkiZeit = duell.DuellRunde.drachenVerzoegerung(
          klasse: 1,
          ligaIndex: 0,
        );
        spiel.stelleGroesseEin(tester, spiel.grossGeraet);
        await tester.pumpWidget(
          LernolinoApp(
            vorleser: GeraeteVorleser(fehlerMelder: (f, _) => gemeldet.add(f)),
            schatzSeed: spiel.spielSeed,
            marktSeed: spiel.spielSeed,
            duellSeed: spiel.spielSeed,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        abnahme.erwarteHomeScreen(tester);

        await spiel.oeffneDuell(tester);
        final ersteAufgabe = spiel.duellSpruchVon(tester);
        // Die Zeitgrenze (3 s) und etwas mehr verstreichen: Die Begrüßung
        // des Home und die erste Aufgabe hingen am Einrichten.
        await lasseZeitVergehen(tester, const Duration(seconds: 4));
        expect(
          gemeldet.single,
          isA<TimeoutException>(),
          reason: 'Das Einrichten ist an der Zeitgrenze gescheitert',
        );
        expect(kanal.anzahl('speak'), 0, reason: 'Ohne Stimme wird nichts gesprochen');
        expect(
          find.text(vorleseHinweisNichtMoeglich),
          findsOneWidget,
          reason: 'Der Hinweis der Steuerung erscheint (Fallback ohne Stimme)',
        );

        // Bedienbar: Das Kind löst die Aufgabe; das kurze Feiern läuft ab
        // (Antwort-Timer!) und die nächste Aufgabe steht.
        await spiel.loeseDuellFrage(tester);
        expect(spiel.duellSterne(tester, DuellKeys.kindSterne), 1);
        expect(spiel.duellSpruch(), findsOneWidget, reason: 'Die nächste Aufgabe steht');
        expect(spiel.duellSpruchVon(tester), isNot(ersteAufgabe));
        expect(spiel.imDuell(find.byKey(DuellKeys.dracheWahl)), findsNothing);

        // Antwort-Timer laufen weiter: Funki tippt nach seiner Restzeit
        // (volle Bedenkzeit der neuen Aufgabe plus einer halben Sekunde).
        await lasseZeitVergehen(
          tester,
          Duration(milliseconds: (funkiZeit * 1000).round()) +
              const Duration(milliseconds: 500),
        );
        expect(
          spiel.imDuell(find.byKey(DuellKeys.dracheWahl)),
          findsOneWidget,
          reason: 'Funkis Uhr ist nach der Zeitgrenze gelaufen',
        );

        // In derselben Sitzung kein zweiter Versuch; weiter kein speak.
        expect(kanal.anzahl('isLanguageAvailable'), 1);
        expect(kanal.anzahl('speak'), 0);
        expect(gemeldet, hasLength(1));
      },
    );
  });
}
