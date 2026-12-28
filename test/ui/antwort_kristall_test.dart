import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/mathe/aufgabe.dart';
import 'package:lernolino/ui/screens/treasure_hunt/antwort_kristall.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_frage_block.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';

/// Antwort-Kristalle der Schatzsuche – Review zu AP4 (Issue 37, PR #56):
/// Sechsstellige Antworten (Klasse 4, Plus/Minus) brachen je nach Ziffernbreite
/// mitten in der Zahl um („16300“ / „0“); im Foto war die richtige 165000 die
/// einzige einzeilige Zahl – am Aussehen erkennbar.
///
/// Jetzt steht jede Zahl einzeilig und vollständig auf dem Kristall: Passt
/// die breiteste Zahl einer Aufgabe nicht, werden alle vier Kristalle der
/// Aufgabe um denselben Faktor verkleinert (`AntwortKristall.zahlSkala`,
/// gerechnet in `SchatzFrageBlock` über
/// `AntwortKristall.gemeinsameZahlSkala`) – keine Zahl sticht durch ihre
/// Größe hervor. Den Rest deckt eine `FittedBox` ab. Kurze Zahlen (Klassen
/// 1–3, bis „1000“) passen unverändert in Entwurfsgröße Fredoka 700/52.
///
/// Die Schriften Fredoka und Nunito sind geladen, damit die Breiten und
/// Höhen der Zahlen denen auf dem Gerät entsprechen („165000“ ist in Fredoka
/// rund 161 breit, „1000“ rund 108, die Kristallfläche bei 800 × 1280 ist
/// 162 breit).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Logische Portrait-Größen der Zielgeräte (Fire HD 10, Lenovo M10 Plus).
  const geraete = <(String, Size)>[
    ('600x960', Size(600, 960)),
    ('800x1280', Size(800, 1280)),
  ];

  /// Klasse-4-Aufgabe aus dem Review-Foto: Die richtige Antwort (165000) ist
  /// die schmalste Zahl – vorher die einzige, die einzeilig blieb.
  final klasse4Aufgabe = MatheAufgabe(
    klasse: 4,
    familie: Aufgabenfamilie.add,
    zauberspruch: '126000 + 39000',
    antwort: 165000,
    optionen: <int>[163000, 870000, 164000, 165000],
  );

  /// Entwurfs-Aufgabe (05_schatzsuche): 7 + 5 = ?, Kristalle 11, 12, 13, 10.
  final klasse1Aufgabe = MatheAufgabe(
    klasse: 1,
    familie: Aufgabenfamilie.add,
    zauberspruch: '7 + 5',
    antwort: 12,
    optionen: <int>[11, 12, 13, 10],
  );

  /// Vierstellige Antworten am oberen Rand des Zahlenraums der Klassen 1–3:
  /// „1000“ ist die breiteste Zahl, die dort auf einem Kristall steht.
  final klasse3Aufgabe = MatheAufgabe(
    klasse: 3,
    familie: Aufgabenfamilie.add,
    zauberspruch: '998 + 2',
    antwort: 1000,
    optionen: <int>[1000, 990, 1001, 1010],
  );

  void stelleGroesseEin(WidgetTester tester, Size groesse) {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Pumpt den Fragen-Block der Schatzsuche wie im Screen: volle Breite,
  /// unten, im Bilderbuch-Maßstab der Zielgröße, mit der Aufgabe [aufgabe].
  Future<void> pumpFrageBlock(
    WidgetTester tester,
    Size groesse,
    MatheAufgabe aufgabe,
  ) async {
    final runde = SchatzRunde(klasse: aufgabe.klasse);
    addTearDown(runde.dispose);
    runde.aufgabe = aufgabe;
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      MaterialApp(
        home: BilderbuchSkala(
          faktor: BilderbuchSkala.fuer(groesse),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SchatzFrageBlock(
                runde: runde,
                falsch: false,
                fehlZaehler: 0,
                letzteFalsche: null,
                onAntwort: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Der Kristall [i] (Zelle `touch-antwort-<i>`).
  Finder kristall(int i) => find.byKey(ValueKey<String>('touch-antwort-$i'));

  /// Die Zahl auf Kristall [i] – genau ein `Text`.
  Finder zahlAuf(int i) => find.descendant(
    of: kristall(i),
    matching: find.byType(Text),
  );

  AntwortKristall kristallWidget(WidgetTester tester, int i) => tester
      .widget<AntwortKristall>(
        find.ancestor(of: kristall(i), matching: find.byType(AntwortKristall)),
      );

  /// Höhe einer einzelnen Zeile der Zahl (Schriftgröße × Zeilenhöhe 1,3).
  double zeilenHoehe(Text text) => text.style!.fontSize! * text.style!.height!;

  /// Breite eines einzeiligen Texts im Stil der Zahl, mit Schriftgröße
  /// [groesse] – so misst auch `gemeinsameZahlSkala`.
  double gemessen(BuildContext context, String text, double groesse) {
    final messer = TextPainter(
      text: TextSpan(
        text: text,
        style: AntwortKristall.zahlStil(context).copyWith(fontSize: groesse),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final breite = messer.width;
    messer.dispose();
    return breite;
  }

  group(
    'Antwort-Kristall in der Schatzsuche: Zahl einzeilig, vollständig auf dem Kristall',
    () {
      for (final (name, groesse) in geraete) {
        final skala = BilderbuchSkala.fuer(groesse);

        testWidgets(
          'Klasse 4, sechsstellige Zahlen ($name dp): alle vier einzeilig, '
          'gleich groß und innerhalb des Kristalls – auch die richtige Antwort '
          'hebt sich nicht ab',
          (tester) async {
            await pumpFrageBlock(tester, groesse, klasse4Aufgabe);
            final rand = BilderbuchMasse.antwortZahlRand * skala;
            final entwurfsGroesse = BilderbuchSchrift.antwort.fontSize! * skala;

            final hoehen = <double>[];
            final faktoren = <double>{};
            for (var i = 0; i < klasse4Aufgabe.optionen.length; i++) {
              final text = tester.widget<Text>(zahlAuf(i));
              expect(text.data, '${klasse4Aufgabe.optionen[i]}');
              expect(text.maxLines, 1, reason: 'Zahl $i ist einzeilig');

              // Einzeilig: genau eine Zeile hoch (ein Umbruch wäre die
              // doppelte Höhe) – und zwar bei allen vier Zahlen gleich.
              final layout = tester.getSize(zahlAuf(i));
              hoehen.add(layout.height);
              expect(layout.height, closeTo(zeilenHoehe(text), 0.5));

              // Vollständig auf dem Kristall, so wie gemalt: innerhalb der
              // Zelle, links und rechts mit dem Rand der Kristallfläche,
              // mittig – und die FittedBox muss nichts mehr verkleinern.
              final rect = tester.getRect(zahlAuf(i));
              final zelle = tester.getRect(kristall(i));
              expect(rect.size, closeToSize(layout, 0.5));
              expect(rect.left, greaterThanOrEqualTo(zelle.left + rand - 0.5));
              expect(rect.right, lessThanOrEqualTo(zelle.right - rand + 0.5));
              expect(rect.center.dx, closeTo(zelle.center.dx, 1));

              faktoren.add(kristallWidget(tester, i).zahlSkala);
            }

            // Keine Zahl sticht hervor: alle vier gleich hoch ...
            for (final hoehe in hoehen) {
              expect(hoehe, closeTo(hoehen.first, 0.01));
            }
            // ... denn alle Kristalle der Aufgabe tragen denselben Faktor.
            expect(faktoren, hasLength(1), reason: 'gemeinsamer Faktor');
            final faktor = faktoren.single;
            expect(faktor, lessThan(1.0), reason: 'sechsstellig passt nicht');
            expect(faktor, greaterThan(0.5), reason: 'keine winzige Zahl');
            expect(
              tester.widget<Text>(zahlAuf(0)).style!.fontSize,
              closeTo(entwurfsGroesse * faktor, 0.01),
            );
            expect(tester.takeException(), isNull);
          },
        );

        testWidgets(
          'Klassen 1–3, kurze Zahlen ($name dp): unverändert – Fredoka 700/52 '
          'in Entwurfsgröße, mittig, 6 nach unten, nicht verkleinert',
          (tester) async {
            for (final aufgabe in <MatheAufgabe>[
              klasse1Aufgabe,
              klasse3Aufgabe,
            ]) {
              await pumpFrageBlock(tester, groesse, aufgabe);
              for (var i = 0; i < aufgabe.optionen.length; i++) {
                final text = tester.widget<Text>(zahlAuf(i));
                final layout = tester.getSize(zahlAuf(i));
                final rect = tester.getRect(zahlAuf(i));
                final zelle = tester.getRect(kristall(i));
                expect(
                  kristallWidget(tester, i).zahlSkala,
                  1.0,
                  reason: '${aufgabe.optionen[i]} passt ohne Verkleinerung',
                );
                expect(
                  text.style!.fontSize,
                  closeTo(BilderbuchSchrift.antwort.fontSize! * skala, 0.6),
                );
                expect(text.style!.fontWeight, FontWeight.w700);
                expect(text.style!.color, BilderbuchFarben.karte);
                expect(layout.height, closeTo(zeilenHoehe(text), 0.5),
                    reason: 'eine Zeile');

                // Nicht skaliert: Die FittedBox ist so groß wie die Zahl,
                // und die Zahl erscheint genau in ihrer Layout-Größe.
                final box = tester.getSize(
                  find.ancestor(
                    of: zahlAuf(i),
                    matching: find.byType(FittedBox),
                  ),
                );
                expect(box.width, closeTo(layout.width, 0.01));
                expect(box.height, closeTo(layout.height, 0.01));
                expect(rect.size, closeToSize(layout, 0.01));

                // Platz wie im Entwurf: mittig, 6 nach unten versetzt.
                expect(rect.center.dx, closeTo(zelle.center.dx, 1));
                expect(
                  rect.center.dy,
                  closeTo(
                    zelle.center.dy +
                        BilderbuchMasse.antwortZahlVersatz / 2 * skala,
                    1.5,
                  ),
                );
              }
            }
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        'Sicherheitsnetz: Ein zu breiter Kristall ohne gemeinsamen Faktor '
        'bricht die Zahl nicht um, die FittedBox verkleinert sie auf die Fläche',
        (tester) async {
          stelleGroesseEin(tester, const Size(800, 1280));
          const breite = 162.0; // Zelle bei 800 × 1280
          await tester.pumpWidget(
            MaterialApp(
              home: BilderbuchSkala(
                faktor: 1,
                child: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: breite,
                      height: BilderbuchMasse.antwortHoehe,
                      child: AntwortKristall(
                        id: '0',
                        zahl: 9876543210,
                        farbe: KristallFarbe.lila,
                        fehlZaehler: 0,
                        falschGetippt: false,
                        onTap: _noop,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          final text = tester.widget<Text>(find.text('9876543210'));
          expect(text.maxLines, 1);
          final layout = tester.getSize(find.text('9876543210'));
          expect(
            layout.height,
            closeTo(zeilenHoehe(text), 0.5),
            reason: 'trotz Überbreite genau eine Zeile',
          );
          final verfuegbar = breite - 2 * BilderbuchMasse.antwortZahlRand;
          expect(layout.width, greaterThan(verfuegbar));

          // Gemalt: einzeilig, gleichmäßig auf die Kristallfläche verkleinert.
          final rect = tester.getRect(find.text('9876543210'));
          expect(rect.width, lessThanOrEqualTo(verfuegbar + 0.01));
          expect(rect.height, closeTo(layout.height * rect.width / layout.width, 0.5));
          final zelle = tester.getRect(kristall(0));
          expect(rect.center.dx, closeTo(zelle.center.dx, 1));
          expect(tester.takeException(), isNull);
        },
      );
    },
  );

  group('AntwortKristall.gemeinsameZahlSkala', () {
    testWidgets(
      '1,0, wenn die breiteste Zahl neben dem Rand passt; sonst der Faktor, '
      'mit dem sie genau passt; ohne Breite oder ohne Zahlen 1,0',
      (tester) async {
        await pumpFrageBlock(tester, const Size(800, 1280), klasse1Aufgabe);
        final context = tester.element(find.byType(AntwortKristall).first);
        const zellBreite = 162.0; // Zelle bei 800 × 1280
        final verfuegbar = AntwortKristall.zahlBreite(zellBreite, 1);

        // Passt: Faktor 1,0 – auch „1000“, die breiteste Zahl der Klassen 1–3.
        expect(
          AntwortKristall.gemeinsameZahlSkala(
            context,
            klasse1Aufgabe.optionen,
            zellBreite: zellBreite,
          ),
          1.0,
        );
        expect(
          AntwortKristall.gemeinsameZahlSkala(
            context,
            klasse3Aufgabe.optionen,
            zellBreite: zellBreite,
          ),
          1.0,
          reason: 'vierstellige Antworten der Klassen 1–3 passen',
        );

        // Passt nicht: Die breiteste Zahl füllt die Fläche mit dem Faktor
        // genau aus – keine ist breiter, die breiteste wird nicht unterschritten.
        final faktor = AntwortKristall.gemeinsameZahlSkala(
          context,
          klasse4Aufgabe.optionen,
          zellBreite: zellBreite,
        );
        expect(faktor, lessThan(1.0));
        expect(faktor, greaterThan(0.5));
        final groesse = BilderbuchSchrift.antwort.fontSize! * faktor;
        var breiteste = 0.0;
        for (final option in klasse4Aufgabe.optionen) {
          final breite = gemessen(context, '$option', groesse);
          expect(breite, lessThanOrEqualTo(verfuegbar + 0.5));
          if (breite > breiteste) breiteste = breite;
        }
        expect(breiteste, greaterThanOrEqualTo(verfuegbar - 1));

        // Der Faktor hängt nur an der breitesten Zahl: Die schmalste allein
        // (hier die richtige Antwort) dürfte größer bleiben.
        final nurSchmalste = AntwortKristall.gemeinsameZahlSkala(
          context,
          const <int>[165000],
          zellBreite: zellBreite,
        );
        expect(nurSchmalste, greaterThan(faktor));

        // Ohne Breite (unbeschränkt) oder ohne Zahlen: nichts zu verkleinern.
        expect(
          AntwortKristall.gemeinsameZahlSkala(
            context,
            klasse4Aufgabe.optionen,
            zellBreite: double.infinity,
          ),
          1.0,
        );
        expect(
          AntwortKristall.gemeinsameZahlSkala(
            context,
            const <int>[],
            zellBreite: zellBreite,
          ),
          1.0,
        );
      },
    );
  });
}

void _noop() {}

/// Matcher für zwei Größen (Breite und Höhe) mit Toleranz [toleranz].
Matcher closeToSize(Size expected, double toleranz) => predicate<Size>(
  (Size actual) =>
      (actual.width - expected.width).abs() <= toleranz &&
      (actual.height - expected.height).abs() <= toleranz,
  'eine Größe nahe $expected (± $toleranz)',
);
