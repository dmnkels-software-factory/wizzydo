import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/progress/progress_controller.dart';
import 'package:lernolino/progress/progress_state.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/sperre/sperre_logik.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/screens/sticker_book/stickerbuch_screen.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP2 (Issue #85 – Eltern-Bereich hinter Erwachsenen-Sperre).
///
/// Akzeptenzkriterien der Spezifikation (AP2):
///
/// 4. Ein langer Druck von etwa 0,5 s auf den Lautsprecher öffnet den
///    Eltern-Bereich nicht – stattdessen erscheint der Sperren-Dialog.
/// 5. Nach bestandener Erwachsenen-Sperre ist der Eltern-Bereich erreichbar.
/// 6. Eine falsche Antwort oder das Schließen des Sperren-Dialogs lässt den
///    Eltern-Bereich geschlossen.
///
/// Erlebt wie ein Elternteil: die echte App-Wurzel aus `main.dart` mit dem
/// Fortschritt wie auf dem Gerät vorbelegt, auf dem Tablet-Format. Der lange
/// Druck auf den Lautsprecher-Knopf der Kopfleiste (0,5 s = `kLongPressTimeout`,
/// `tester.longPress`) bringt den Sperren-Dialog „Nur für Erwachsene“ mit
/// Rechenaufgabe; die Faktoren sind zufällig – der Test liest sie vom
/// Bildschirm (Text mit Key `sperre_aufgabe`, Format „a × b“) und tippt das
/// Produkt über den Ziffernblock, wie ein Erwachsener es rechnet. Erst danach
/// fährt das Eltern-Sheet hoch; falsche Antworten, Schließen (X), die
/// Zurück-Taste und drei falsche Antworten lassen es geschlossen, und der
/// Fortschritt (den „Rechen-Start“ im Eltern-Bereich verändern könnte) bleibt
/// unverändert. Die Schriften Fredoka und Nunito werden geladen, damit Text
/// und Ziffern auf den Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Fortschritt wie im Eltern-Entwurf (Home dahinter: Stufe 3, 24 Sterne,
  /// 38 Münzen) – damit das Sheet den Abschnitt „Rechen-Start“ zeigt, dessen
  /// Wahl den Lernstand umstellt, und „unverändert“ sichtbar wird.
  const stand = ProgressState(
    solvedPuzzles: 7,
    xp: 24,
    schatzSticker: 2,
    marktSticker: 1,
    muenzen: 38,
    lernstand: Lernstand(klasse: 3, fenster: <bool>[true, true, false]),
  );

  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore store;

  setUp(() {
    backend = RecordingSoundBackend();
    store = InMemoryAudioPresetStore();
  });

  Finder sperre() => find.byKey(SperreKeys.dialog);
  Finder sheet() => find.byType(ElternBereichSheet);
  Finder elternTitel() => find.text(ElternTexte.titel);

  /// Startet die echte App-Wurzel (entspricht `runApp`) in der Zielgröße mit
  /// dem Fortschritt [stand] (Test-Seam `progressController`); der
  /// Home-Screen ist sichtbar. Der Controller gehört dem Aufrufer.
  Future<ProgressController> starteApp(WidgetTester tester, Size groesse) async {
    final controller = ProgressController(initialState: stand);
    addTearDown(controller.dispose);
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        soundBackend: backend,
        presetStore: store,
        progressController: controller,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
    return controller;
  }

  /// Langer Druck wie ein Elternteil (etwa 0,5 s) auf den Lautsprecher-Knopf
  /// und den Dialog einblenden lassen.
  Future<void> langerDruck(WidgetTester tester) async {
    expect(
      find.byKey(tonKnopf).hitTestable(),
      findsOneWidget,
      reason: 'Der Lautsprecher-Knopf der Kopfleiste ist sichtbar.',
    );
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Prüft, dass der Sperren-Dialog mit einer Rechenaufgabe „a × b“
  /// (Faktoren 12–19, verschieden) und allen Bedienelementen über dem
  /// Bildschirm steht, und liest die Aufgabe.
  SperreAufgabeGelesen erwarteSperreMitAufgabe(WidgetTester tester) {
    expect(sperre().hitTestable(), findsOneWidget,
        reason: 'Der Sperren-Dialog steht über dem Bildschirm.');
    expect(find.text(SperreTexte.titel), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    for (final key in <Key>[
      SperreKeys.aufgabe,
      SperreKeys.antwort,
      SperreKeys.zurueck,
      SperreKeys.bestatigen,
      SperreKeys.schliessen,
      for (var z = 0; z <= 9; z++) SperreKeys.ziffer(z),
    ]) {
      expect(find.byKey(key), findsOneWidget,
          reason: 'Bedienelement $key des Sperren-Dialogs fehlt.');
    }
    final aufgabe = liesSperreAufgabe(tester);
    expect(find.text('${aufgabe.a} \u00D7 ${aufgabe.b}'), findsOneWidget,
        reason: 'Die Aufgabe steht als „a × b“ (U+00D7) im Dialog.');
    for (final faktor in <int>[aufgabe.a, aufgabe.b]) {
      expect(faktor, inInclusiveRange(12, 19),
          reason: 'Faktoren liegen zwischen 12 und 19');
    }
    expect(aufgabe.b, isNot(aufgabe.a), reason: 'Die Faktoren sind verschieden.');
    return aufgabe;
  }

  /// Der Eltern-Bereich ist zu: kein Sheet, keiner seiner Texte.
  void erwarteElternbereichZu(WidgetTester tester, String wo) {
    expect(sheet(), findsNothing, reason: '$wo: kein Eltern-Sheet.');
    expect(elternTitel(), findsNothing, reason: '$wo: kein „Für Eltern“.');
    expect(find.text(ElternTexte.lautstaerke), findsNothing,
        reason: '$wo: keine „Lautstärke“-Einstellungen.');
    expect(find.text(ElternTexte.rechenStart), findsNothing,
        reason: '$wo: kein „Rechen-Start“.');
  }

  testWidgets(
    'AP2-4 (Issue 85) Ein langer Druck von etwa 0,5 s auf den Lautsprecher '
    'öffnet den Eltern-Bereich nicht – stattdessen erscheint der Sperren-Dialog '
    'mit Rechenaufgabe (Home und Stickerbuch, beide Zielgeräte)',
    (tester) async {
      expect(kLongPressTimeout, const Duration(milliseconds: 500),
          reason: 'Der lange Druck dauert etwa 0,5 s.');
      // Bildschirmfotos nur auf dem großen Gerät (Höchstzahl je Paket).
      var foto = 0;
      for (final groesse in const <Size>[grossGeraet, kleinGeraet]) {
        await starteApp(tester, groesse);
        final groesseText = '${groesse.width.toInt()}x${groesse.height.toInt()}';
        final fotografiere = foto++ == 0;

        // Der Lautsprecher-Knopf trägt den dezenten Schloss-Hinweis für Eltern
        // (Entwurf: 16 dp, Ecke oben rechts) – kein Eltern-Bereich, keine Sperre.
        expect(
          find.descendant(
            of: find.byKey(tonKnopf),
            matching: find.byIcon(Icons.lock_outline_rounded),
          ),
          findsOneWidget,
          reason: '$groesseText: Schloss-Hinweis am Lautsprecher.',
        );
        erwarteElternbereichZu(tester, '$groesseText: Start');
        expect(sperre(), findsNothing);
        if (fotografiere) {
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap85-ap2-01-home');
        }

        // Langer Druck: der Eltern-Bereich bleibt zu, die Sperre erscheint.
        await langerDruck(tester);
        erwarteElternbereichZu(tester, '$groesseText: nach dem langen Druck');
        expect(sperre().hitTestable(), findsOneWidget,
            reason: '$groesseText: Der Sperren-Dialog erscheint.');
        expect(find.text(SperreTexte.hinweisElternBereich), findsOneWidget,
            reason: 'Der Hinweis nennt den Eltern-Bereich.');
        expect(find.text(SperreTexte.hinweisNochmalVonVorn), findsNothing,
            reason: 'Nicht der Hinweis der Feier.');
        erwarteSperreMitAufgabe(tester);
        expect(sperreAntwort(tester), SperreLogik.platzhalter);
        expect(
          tester.widget<FilledButton>(find.byKey(SperreKeys.bestatigen)).onPressed,
          isNull,
          reason: '„Bestätigen“ ist ohne Eingabe ausgegraut.',
        );
        // Der Home-Screen steht unverändert hinter dem modalen Dialog; ein
        // Tipp daneben schließt nichts und öffnet nichts.
        expect(find.byType(HomeScreen), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pump(const Duration(milliseconds: 300));
        expect(sperre().hitTestable(), findsOneWidget,
            reason: '$groesseText: Der Dialog ist modal.');
        erwarteElternbereichZu(tester, '$groesseText: Tipp neben den Dialog');
        if (fotografiere) {
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap85-ap2-02-sperre-dialog-home');
        }

        // Schließen (X) und noch einmal, diesmal im Stickerbuch (zweite
        // Kopfleiste mit Lautsprecher): derselbe Sperren-Dialog, kein Sheet.
        await tester.tap(find.byKey(SperreKeys.schliessen).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(sperre(), findsNothing);
        erwarteElternbereichZu(tester, '$groesseText: nach Schließen (X)');
        await tester.tap(find.byKey(navBuch).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(StickerbuchScreen), findsOneWidget);
        await langerDruck(tester);
        erwarteElternbereichZu(tester, '$groesseText: langer Druck im Stickerbuch');
        expect(sperre().hitTestable(), findsOneWidget);
        expect(find.text(SperreTexte.hinweisElternBereich), findsOneWidget);
        erwarteSperreMitAufgabe(tester);
        if (fotografiere) {
          await ladeBilder(tester);
          await bildschirmfoto(tester, 'ap85-ap2-03-sperre-dialog-stickerbuch');
        }
        await tester.tap(find.byKey(SperreKeys.schliessen).hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(sperre(), findsNothing);
        erwarteElternbereichZu(tester, '$groesseText: nach Schließen im Stickerbuch');
        expect(find.byType(StickerbuchScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Kein Überlauf.');

        // Nächste Größe: frischer Widget-Baum.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP2-5 (Issue 85) Erst nach bestandener Erwachsenen-Sperre ist der '
    'Eltern-Bereich erreichbar – das Sheet öffnet sich, lässt sich bedienen '
    'und schließen; der nächste Zugriff verlangt eine neue Aufgabe',
    (tester) async {
      final controller = await starteApp(tester, grossGeraet);
      erwarteElternbereichZu(tester, 'Start');

      // Langer Druck → Sperre. Der Erwachsener rechnet: Aufgabe vom Bildschirm
      // lesen, Produkt über den Ziffernblock eintippen.
      await langerDruck(tester);
      final aufgabe = erwarteSperreMitAufgabe(tester);
      erwarteElternbereichZu(tester, 'Sperre offen');
      await tippeSperreZahl(tester, aufgabe.produkt);
      expect(sperreAntwort(tester), '${aufgabe.produkt}',
          reason: 'Das Antwortfeld zeigt die getippte Zahl.');
      expect(
        tester
            .widget<FilledButton>(find.byKey(SperreKeys.bestatigen))
            .onPressed,
        isNotNull,
        reason: '„Bestätigen“ ist mit Eingabe aktiv.',
      );
      erwarteElternbereichZu(tester, 'Eingabe getippt');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap2-04-sperre-eingetippt');

      // Bestätigen → Dialog schließt, das Eltern-Sheet fährt hoch.
      await tester.tap(find.byKey(SperreKeys.bestatigen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sperre(), findsNothing, reason: 'Die bestandene Sperre schließt.');
      expect(sheet(), findsOneWidget, reason: 'Der Eltern-Bereich ist offen.');
      expect(elternTitel().hitTestable(), findsOneWidget);
      expect(find.text(ElternTexte.lautstaerke), findsOneWidget);
      expect(find.text(ElternTexte.stickerWelt), findsOneWidget);
      expect(find.text(ElternTexte.rechenStart), findsOneWidget,
          reason: 'Mit Fortschritt zeigt das Sheet den Rechen-Start.');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap2-05-elternbereich-offen');

      // Der Eltern-Bereich lässt sich bedienen: Preset „Kindergarten“ wählen
      // – die Auswahl springt sichtbar um.
      expect(presetAusgewaehlt(tester, AudioPreset.standard), isTrue);
      await tester.tap(find.text(AudioPreset.kindergarten.titel).hitTestable());
      await tester.pump(const Duration(milliseconds: 300));
      expect(presetAusgewaehlt(tester, AudioPreset.kindergarten), isTrue,
          reason: 'Die Wahl im Eltern-Bereich wirkt.');
      expect(presetAusgewaehlt(tester, AudioPreset.standard), isFalse);

      // Schließen (Tipp neben das Sheet): Home unverändert, Fortschritt
      // unverändert – das bloße Öffnen des Eltern-Bereichts ändert nichts.
      await tester.tapAt(const Offset(30, 40));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sheet(), findsNothing);
      expect(find.text(ElternTexte.lautstaerke), findsNothing);
      erwarteHomeScreen(tester);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach dem Eltern-Bereich',
        erwartet: FortschrittsAnzeige.vonStand(stand),
      );
      expect(controller.state, stand);

      // Die bestandene Sperre wird nicht gespeichert: Erneuter langer Druck
      // bringt wieder die Sperre mit leerer Eingabe, kein Sheet.
      await langerDruck(tester);
      erwarteElternbereichZu(tester, 'Erneuter langer Druck');
      erwarteSperreMitAufgabe(tester);
      expect(sperreAntwort(tester), SperreLogik.platzhalter);
      expect(find.text(SperreTexte.feedback(2)), findsNothing);
      await tester.tap(find.byKey(SperreKeys.schliessen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sperre(), findsNothing);
      erwarteElternbereichZu(tester, 'Nach Schließen der zweiten Sperre');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf.');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'AP2-6 (Issue 85) Eine falsche Antwort oder das Schließen des '
    'Sperren-Dialogs lässt den Eltern-Bereich geschlossen – auch die '
    'Zurück-Taste und drei falsche Antworten; der Fortschritt bleibt; danach '
    'lässt sich die Sperre erneut bestehen',
    (tester) async {
      final controller = await starteApp(tester, grossGeraet);

      // (a) Falsche Antwort: Feedback, neue Aufgabe, die Sperre bleibt –
      //     kein Eltern-Bereich.
      await langerDruck(tester);
      expect(sperre().hitTestable(), findsOneWidget);
      await tippeFalscheSperreAntwort(tester);
      expect(sperre().hitTestable(), findsOneWidget,
          reason: 'Nach einer falschen Antwort bleibt die Sperre offen.');
      expect(find.text(SperreTexte.feedback(2)), findsOneWidget,
          reason: 'Feedback „noch 2 Versuche“.');
      expect(sperreAntwort(tester), SperreLogik.platzhalter,
          reason: 'Die Eingabe ist geleert.');
      erwarteSperreMitAufgabe(tester);
      erwarteElternbereichZu(tester, 'Nach falscher Antwort');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap2-06-sperre-falsche-antwort');

      // (b) Schließen (X): Sperre zu, kein Sheet, Home und Fortschritt wie zuvor.
      await tester.tap(find.byKey(SperreKeys.schliessen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sperre(), findsNothing);
      erwarteElternbereichZu(tester, 'Nach Schließen (X)');
      erwarteHomeScreen(tester);
      expect(controller.state, stand, reason: 'Der Lernstand ist unverändert.');
      await ladeBilder(tester);
      await bildschirmfoto(tester, 'ap85-ap2-07-nach-schliessen-home');

      // (c) Erneut öffnen und dreimal falsch antworten: nach dem dritten
      //     Fehler schließt der Dialog ohne Aktion.
      await langerDruck(tester);
      expect(sperre().hitTestable(), findsOneWidget,
          reason: 'Nach dem Abbruch ist der Lautsprecher erneut frei.');
      await tippeFalscheSperreAntwort(tester);
      expect(sperre().hitTestable(), findsOneWidget);
      expect(find.text(SperreTexte.feedback(2)), findsOneWidget);
      erwarteElternbereichZu(tester, '1. falsche Antwort');
      await tippeFalscheSperreAntwort(tester);
      expect(sperre().hitTestable(), findsOneWidget);
      expect(find.text(SperreTexte.feedback(1)), findsOneWidget,
          reason: 'Feedback „noch 1 Versuch“.');
      erwarteElternbereichZu(tester, '2. falsche Antwort');
      await tippeFalscheSperreAntwort(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sperre(), findsNothing,
          reason: 'Nach drei falschen Antworten schließt der Dialog.');
      erwarteElternbereichZu(tester, 'Nach drei falschen Antworten');
      erwarteHomeScreen(tester);
      expect(controller.state, stand);
      await erwarteGanzenFortschritt(
        tester,
        wo: 'Nach drei falschen Antworten',
        erwartet: FortschrittsAnzeige.vonStand(stand),
      );

      // (d) Die Zurück-Taste bricht ebenfalls ab – der Eltern-Bereich bleibt zu.
      await langerDruck(tester);
      expect(sperre().hitTestable(), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sperre(), findsNothing, reason: 'Zurück schließt den Dialog.');
      erwarteElternbereichZu(tester, 'Nach der Zurück-Taste');
      erwarteHomeScreen(tester);
      expect(controller.state, stand);

      // Danach lässt sich die Sperre weiterhin bestehen: Der Weg zum
      // Eltern-Bereich ist nicht verstellt.
      await langerDruck(tester);
      final aufgabe = erwarteSperreMitAufgabe(tester);
      await tippeSperreZahl(tester, aufgabe.produkt);
      await tester.tap(find.byKey(SperreKeys.bestatigen).hitTestable());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sperre(), findsNothing);
      expect(sheet(), findsOneWidget,
          reason: 'Nach bestandener Sperre ist der Eltern-Bereich offen.');
      expect(tester.takeException(), isNull, reason: 'Kein Überlauf.');
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}

/// Ob das Preset-Segment [preset] im Eltern-Bereich als gewählt markiert ist.
bool presetAusgewaehlt(WidgetTester tester, AudioPreset preset) {
  final semantik = find.ancestor(
    of: find.text(preset.titel),
    matching: find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.selected != null,
    ),
  );
  expect(semantik, findsOneWidget,
      reason: 'Preset-Segment ${preset.titel} muss im Eltern-Bereich liegen.');
  return tester.widget<Semantics>(semantik).properties.selected!;
}
