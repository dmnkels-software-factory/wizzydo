import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/app_theme.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/games/schatzsuche/welt.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/screens/puzzle/confetti.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_karte.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_keys.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatz_slots.dart';
import 'package:lernolino/ui/screens/treasure_hunt/schatzsuche_screen.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/ui/widgets/skala.dart';

import '../golden/golden_helfer.dart';

/// Issue #11 AP1 – Truhe wackelt und klappt bei richtiger Antwort sichtbar auf
/// (Entwurf „Truhe-Öffnung und Edelsteinflug“, Variante B). Die Logik der
/// Platzierung ([SchatzSlots.truhe]), die Phasen der Truhe im Karten-Widget
/// (Wackeln, Aufklappen aus vier Ebenen, Wachsen mit fester Unterkante,
/// Offenbleiben beim Weiterrücken), der Zeitverlauf im Spiel-Loop der Welt
/// (800 ms linear, Konfetti erst beim Aufklappen) und die Abkürzung bei
/// abgeschalteten Animationen (`MediaQuery.disableAnimations`). Die
/// Abnahmetests der sieben Fälle aus dem Issue schreibt die Rolle Test in
/// `test/abnahme/truhe_oeffnen_abnahme_test.dart`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Asset-Pfad eines Bild-Widgets (Image.asset ggf. in einer ResizeImage).
  String? assetVon(Image image) {
    final provider = image.image;
    if (provider is AssetImage) return provider.assetName;
    if (provider is ResizeImage && provider.imageProvider is AssetImage) {
      return (provider.imageProvider as AssetImage).assetName;
    }
    return null;
  }

  Finder bild(String asset) =>
      find.byWidgetPredicate((w) => w is Image && assetVon(w) == asset);

  /// Asset-Pfade aller Bilder unter [von] in Baum-Reihenfolge.
  List<String> bilderIn(Finder von) => find
      .descendant(of: von, matching: find.byType(Image))
      .evaluate()
      .map((e) => assetVon(e.widget as Image)!)
      .toList();

  /// Ob über dem Bild ein `ColorFiltered` liegt (Glühen-Silhouette der Truhe).
  bool farbFilter(WidgetTester tester, Finder einBild) => find
      .ancestor(of: einBild, matching: find.byType(ColorFiltered))
      .evaluate()
      .isNotEmpty;

  /// Die dem Bild nächste `Opacity`.
  double deckkraftVon(WidgetTester tester, Finder einBild) => tester
      .widget<Opacity>(
        find.ancestor(of: einBild, matching: find.byType(Opacity)).first,
      )
      .opacity;

  /// Der dem Bild nächste `Transform` (Skalierung, Versatz, Drehung).
  Transform transformUeber(WidgetTester tester, Finder einBild) => tester
      .widget<Transform>(
        find.ancestor(of: einBild, matching: find.byType(Transform)).first,
      );

  /// Drehwinkel eines Transform in Grad (0 bei Versatz/Skalierung).
  double gradVon(Matrix4 m) => math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;

  /// `Transform`s unter [von], die drehen (Drehwinkel ≠ 0) – das Wackeln der
  /// Truhe (`Transform.rotate`); Versatz und Skalierung drehen nicht.
  Finder drehungen(Finder von) => find.descendant(
    of: von,
    matching: find.byWidgetPredicate(
      (w) =>
          w is Transform &&
          (w.transform.entry(1, 0).abs() > 1e-9 || w.transform.entry(0, 1).abs() > 1e-9),
    ),
  );

  /// Sicht-Ansicht mit Öffnungs-Fortschritten [offen] (Station 0, eingerastet).
  SchatzKarteAnsicht ansichtMit(
    List<double> offen, {
    int station = 0,
    double anschluss = 1,
  }) {
    final a = SchatzKarteAnsicht();
    a.offen.addAll(offen);
    a.aktualisieren(
      station: station,
      anschluss: anschluss,
      laufFortschritt: 0,
      fackelAnteil: 1,
      phase: SchatzRundenPhase.frage,
    );
    return a;
  }

  Future<void> pumpeKarte(WidgetTester tester, SchatzKarteAnsicht ansicht) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BilderbuchSkala(faktor: 1, child: SchatzKarte(ansicht: ansicht)),
        ),
      ),
    );
    await tester.pump();
  }

  /// Unterkante der Truhe (Rahmen von `truhe.png`) in Entwurfs-Koordinaten.
  double unterkante(TruhePlatz t) => t.mitte.dy + t.breite * SchatzSlots.truheVerhaeltnis / 2;

  const wackelnBis = BilderbuchMasse.truheWackelnBis;
  const gross = BilderbuchMasse.truheOffenGross;

  /// Home-Karte „Schatzsuche“ (Key wie in der Abnahme).
  const Key homeSchatzsuche = ValueKey<String>('home-schatzsuche');

  group('SchatzSlots – Öffnen: Wackeln, Aufklappen, Wachsen mit fester Unterkante', () {
    test('Anteil des Aufklappens: vor dem Wackeln-Ende 0, dann linear bis 1', () {
      expect(SchatzSlots.oeffnenQ(0), 0);
      expect(SchatzSlots.oeffnenQ(0.2), 0);
      expect(SchatzSlots.oeffnenQ(wackelnBis), 0);
      expect(SchatzSlots.oeffnenQ(0.7), closeTo(0.5, 1e-9));
      expect(SchatzSlots.oeffnenQ(1), 1);
    });

    test('Maße im Theme: 800 ms Öffnen, Wackeln bis 40 %, 255 direkt nach dem Öffnen', () {
      expect(BilderbuchMasse.truheOeffnenDauer, const Duration(milliseconds: 800));
      expect(BilderbuchMasse.truheWackelnBis, 0.4);
      expect(BilderbuchMasse.truheOffenGross, 255);
      expect(BilderbuchMasse.truheOffen, 200, reason: 'Platz oben bleibt 200');
      expect(BilderbuchMasse.truheAktuell, 180);
    });

    test('Breite: an Platz 0 von 180 mit easeOut auf 255, weiter oben weich auf 200', () {
      expect(SchatzSlots.breite(0, 0), 180);
      expect(SchatzSlots.breite(0, wackelnBis), 180, reason: 'Wackeln ändert die Größe nicht');
      expect(SchatzSlots.breite(0, 0.7),
          closeTo(180 + (gross - 180) * Curves.easeOut.transform(0.5), 1e-9));
      expect(SchatzSlots.breite(0, 1), gross);
      expect(SchatzSlots.breite(-0.5, 1), closeTo(227.5, 1e-9), reason: 'auf dem Weg nach oben halb auf 200');
      expect(SchatzSlots.breite(-1, 1), 200);
      expect(SchatzSlots.breite(-2, 1), 200, reason: 'offene Truhe weiter oben bleibt 200');
      // Geschlossene Truhen: Platz-Breite unverändert.
      expect(SchatzSlots.breite(0.5, 0), 165);
      expect(SchatzSlots.breite(1, 0), 150);
    });

    test('Unterkante bleibt beim Wachsen stehen – die Truhe wächst nach oben', () {
      final zu = SchatzSlots.truhe(0, 0);
      expect(zu.mitte, const Offset(310, 525));
      for (final offen in const <double>[0.2, wackelnBis, 0.6, 0.7, 0.9, 1]) {
        final t = SchatzSlots.truhe(0, offen);
        expect(unterkante(t), closeTo(unterkante(zu), 1e-9), reason: 'offen $offen');
        expect(t.deckkraft, 1);
      }
      final offen = SchatzSlots.truhe(0, 1);
      expect(offen.breite, gross);
      expect(offen.mitte.dx, 310, reason: 'waagerecht bleibt die Truhe stehen');
      expect(offen.mitte.dy, lessThan(zu.mitte.dy), reason: 'die Mitte wandert nach oben');
    });

    test('Weiterrücken: Mitte gleitet zum oberen Platz, Breite schrumpft weich', () {
      final oben = SchatzSlots.platz(-1);
      final halb = SchatzSlots.truhe(-0.5, 1);
      expect(halb.mitte.dx, closeTo((310 + oben.mitte.dx) / 2, 1e-9));
      expect(halb.mitte.dy, closeTo((SchatzSlots.truhe(0, 1).mitte.dy + oben.mitte.dy) / 2, 1e-9));
      expect(SchatzSlots.truhe(-1, 1).mitte, oben.mitte);
      // Weiter oben: Platz der offenen Truhe (inkl. Deckkraft 0 hinter der Kopfleiste).
      expect(SchatzSlots.truhe(-1.5, 1).deckkraft, 0);
    });

    test('Oberer Platz unter der Kopfleiste: auf dem Entwurf unverändert, auf kleinen Bildschirmen Deckel frei', () {
      // Deckel-Oberkante der offenen Truhe am oberen Platz (200 breit): Rahmen
      // 205,7 minus 34/140 · 200 = 157,1 über dem Screen-Ursprung.
      final deckelOben = 300 - 200 * SchatzSlots.truheVerhaeltnis / 2 + 200 * SchatzSlots.truheEbeneOben;
      expect(deckelOben, closeTo(157.1, 0.1));
      // Ohne Vorgabe und auf dem Entwurf (Kopfleiste bis 100): Entwurfsposition.
      expect(SchatzSlots.platz(-1).mitte, const Offset(400, 300));
      expect(SchatzSlots.platz(-1, kopfUnten: 100).mitte, const Offset(400, 300));
      expect(SchatzSlots.truhe(-1, 1, kopfUnten: 100).mitte, const Offset(400, 300));
      // 411 × 891 (Maßstab 0,514): Kopfleiste 86,4 dp = 168 Entwurfs-Einheiten –
      // die Truhe rückt so weit, dass der Deckel 8 Einheiten unter der Leiste steht.
      const kopfUnten = 86.4 / (411 / 800);
      final unten = SchatzSlots.platz(-1, kopfUnten: kopfUnten).mitte;
      expect(unten.dx, 400, reason: 'waagerecht unverändert');
      expect(
        unten.dy - 200 * SchatzSlots.truheVerhaeltnis / 2 + 200 * SchatzSlots.truheEbeneOben,
        closeTo(kopfUnten + BilderbuchMasse.truheKopfAbstand, 1e-9),
        reason: 'Deckel-Oberkante = Unterkante der Kopfleiste + Abstand',
      );
      expect(unten.dy, greaterThan(300), reason: 'nur nach unten');
      expect(unten.dy, lessThan(330), reason: 'um weniger als 30 Einheiten');
      // Die Plätze darüber und das Weiterrücken gehen vom verschobenen Platz aus.
      expect(SchatzSlots.truhe(-1, 1, kopfUnten: kopfUnten).mitte, unten);
      expect(
        SchatzSlots.platz(-2, kopfUnten: kopfUnten).mitte.dy,
        closeTo(unten.dy - 225, 1e-9),
      );
      final halb = SchatzSlots.truhe(-0.5, 1, kopfUnten: kopfUnten);
      expect(halb.mitte.dx, closeTo(355, 1e-9));
      expect(halb.mitte.dy, closeTo((SchatzSlots.truhe(0, 1).mitte.dy + unten.dy) / 2, 1e-9));
      expect(halb.breite, closeTo(227.5, 1e-9));
      // Geschlossene Truhen und die Plätze unten/unten sind nicht betroffen.
      expect(SchatzSlots.truhe(0, 0, kopfUnten: kopfUnten).mitte, const Offset(310, 525));
      expect(SchatzSlots.platz(1, kopfUnten: kopfUnten).mitte, const Offset(365, 720));
    });

    test('Glühen nur der vollständig geschlossenen Truhe – ab dem Wackeln keins mehr', () {
      expect(SchatzSlots.gluehen(0, 0, 1), 1);
      expect(SchatzSlots.gluehen(0, 0.01, 1), 0, reason: 'Wackeln: Glühen aus');
      expect(SchatzSlots.gluehen(0, 0.2, 1), 0);
      expect(SchatzSlots.gluehen(0, 1, 1), 0);
      expect(SchatzSlots.gluehen(1, 0, 1), 0, reason: 'nächste Truhe glüht nicht');
      expect(SchatzSlots.gluehen(0, 0, 0), BilderbuchMasse.truheGlowMinDeckkraft);
    });

    test('Wizzy: an der rechten Kante der geschlossenen Truhe, bei der offenen an ihrer Bildfläche; Lauf ohne Sprung', () {
      final wZu = SchatzSlots.wizzy(0, 0);
      expect(wZu.obenLinks.dx, closeTo(400, 1e-9));
      expect(wZu.obenLinks.dy, closeTo(470, 0.5));
      final tOffen = SchatzSlots.truhe(0, 1);
      final ueberhang = SchatzSlots.truheBildUeberhang(1);
      expect(ueberhang, closeTo(255 * 10 / 140, 1e-9));
      expect(SchatzSlots.truheBildUeberhang(0), 0);
      final wOffen = SchatzSlots.wizzy(0, 1, ueberhang: ueberhang);
      expect(
        wOffen.obenLinks.dx,
        closeTo(tOffen.mitte.dx + tOffen.breite / 2 + 255 * 10 / 140, 1e-9),
        reason: 'linke Kante an der rechten Kante der Bildfläche der offenen Truhe',
      );
      expect(
        wOffen.obenLinks.dy,
        closeTo(tOffen.mitte.dy - tOffen.breite * SchatzSlots.truheVerhaeltnis / 2 + 30, 1e-9),
        reason: 'Oberkante 30 unter der Oberkante der gewachsenen Truhe',
      );
      // Lauf (0 → 1): Mitte und Breite auf derselben Strecke vom Rand der
      // offenen Truhe zum Rand der nächsten – der linke Rand bleibt während
      // des ganzen Laufs rechts der offenen Truhe (r = 0).
      final ziel = SchatzSlots.platz(1);
      for (final t in const <double>[0.25, 0.5, 0.75, 1]) {
        final w = SchatzSlots.wizzy(t, 1, ueberhang: ueberhang);
        expect(w.obenLinks.dx, greaterThanOrEqualTo(wOffen.obenLinks.dx - 1e-9), reason: 'Lauf $t');
        expect(
          w.obenLinks.dx,
          closeTo(SchatzSlots.truhe(0, 1).mitte.dx + 127.5 + (ziel.mitte.dx + 75 - tOffen.mitte.dx - 127.5) * t + ueberhang, 1e-9),
        );
      }
      final wEnde = SchatzSlots.wizzy(1, 1, ueberhang: ueberhang);
      expect(wEnde.obenLinks.dy, closeTo(ziel.mitte.dy - 75 * SchatzSlots.truheVerhaeltnis + 30, 1e-9), reason: 'Oberkante an der nächsten Truhe');
      // Nachrücken (r 1 → 0) an der geschlossenen neuen Truhe: Überhang klingt mit r ab, bei 0 steht Wizzy an ihrer Kante (400).
      final wGleit = SchatzSlots.wizzy(0.5, 0, ueberhang: 0.5 * ueberhang);
      expect(SchatzSlots.wizzy(0, 0).obenLinks.dx, closeTo(400, 1e-9));
      expect(wGleit.obenLinks.dx, greaterThan(400));
    });

    test('Ebenen der offenen Truhe: Bildverhältnisse aus den Quellen (160 × 168 auf 140)', () {
      expect(SchatzSlots.truheEbeneBreite, closeTo(160 / 140, 1e-12));
      expect(SchatzSlots.truheEbeneHoehe, closeTo(168 / 140, 1e-12));
      expect(SchatzSlots.truheEbeneLinks, closeTo(-10 / 140, 1e-12));
      expect(SchatzSlots.truheEbeneOben, closeTo(-34 / 140, 1e-12));
      // Boden der Kiste = Boden der geschlossenen Truhe: Ebenen-Oberkante + Höhe.
      expect(
        SchatzSlots.truheEbeneOben + SchatzSlots.truheEbeneHoehe,
        closeTo(SchatzSlots.truheVerhaeltnis, 0.02),
        reason: 'Boden der Ebenen höchstens 2 % der Breite unter dem Rahmen',
      );
      expect(SchatzSlots.truheDeckelDrehpunkt, const Alignment(0, 0.167));
    });
  });

  group('Truhe im Karten-Widget – Phasen', () {
    testWidgets('geschlossen (offen 0): nur truhe.png mit Glühen-Silhouette, keine Drehung, keine Ebenen',
        (tester) async {
      await pumpeKarte(tester, ansichtMit([0, 0, 0]));
      final karte = find.byType(SchatzKarte);
      final truhen = bilderIn(karte)..removeWhere((a) => a == BilderbuchAssets.wizzy);
      expect(truhen, everyElement(BilderbuchAssets.truhe), reason: 'je Truhe Silhouette + Truhe');
      expect(truhen, hasLength(6));
      expect(bilderIn(karte).where((a) => a == BilderbuchAssets.wizzy), isNotEmpty);
      for (final asset in const <String>[
        BilderbuchAssets.truheDeckelOffen,
        BilderbuchAssets.truheSchatz,
        BilderbuchAssets.truheKoerper,
        BilderbuchAssets.truheStrahlen,
        BilderbuchAssets.truheOffen,
      ]) {
        expect(bild(asset), findsNothing, reason: '$asset nicht im Baum');
      }
      // Geschlossene Truhe 0 (nicht unter dem Farbfilter) ist nicht gedreht.
      final geschlossen = find
          .descendant(of: karte, matching: bild(BilderbuchAssets.truhe))
          .evaluate()
          .where((e) => farbFilter(tester, find.byWidget(e.widget)) == false)
          .map((e) => find.byWidget(e.widget))
          .first;
      expect(gradVon(transformUeber(tester, geschlossen).transform), closeTo(0, 1e-9));
      final rect = tester.getRect(geschlossen);
      expect(rect.width, closeTo(BilderbuchMasse.truheAktuell, 0.5));
      expect(rect.center, offsetMoreOrLessEquals(const Offset(310, 525), epsilon: 0.5));
      expect(rect.top, closeTo(440, 0.5));
      expect(tester.takeException(), isNull);
    });

    for (final (offen, grad) in const <(double, double)>[(0.05, 5), (0.15, -5)]) {
      testWidgets('Wackeln (offen $offen): nur truhe.png, um $grad° um die Mitte gedreht, ohne Glühen',
          (tester) async {
        await pumpeKarte(tester, ansichtMit([offen]));
        final karte = find.byType(SchatzKarte);
        final bilder = bilderIn(karte)..removeWhere((a) => a == BilderbuchAssets.wizzy);
        expect(bilder, [BilderbuchAssets.truhe, BilderbuchAssets.truhe], reason: 'nur Silhouette (aus) und Truhe');
        final truhe = find.descendant(of: karte, matching: bild(BilderbuchAssets.truhe)).at(1);
        final transform = transformUeber(tester, truhe);
        expect(gradVon(transform.transform), closeTo(grad, 1e-6));
        expect(transform.alignment, Alignment.center, reason: 'Drehung um die Mitte');
        // Größe, Mitte und Unterkante wie geschlossen (nur gedreht): der
        // äußere Skalierungs-Transform skaliert auf 180 von 255.
        final rect = tester.getRect(truhe);
        expect(rect.center, offsetMoreOrLessEquals(const Offset(310, 525), epsilon: 0.5));
        final skala = tester.widget<Transform>(
          find.ancestor(of: truhe, matching: find.byType(Transform)).at(1),
        );
        expect(skala.transform.entry(0, 0), closeTo(180 / 255, 1e-9));
        // Glühen aus (die Silhouette hat Deckkraft 0).
        final silhouette = find.descendant(of: karte, matching: bild(BilderbuchAssets.truhe)).at(0);
        expect(deckkraftVon(tester, silhouette), 0);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Aufklappen (offen 0,7, q = 0,5): vier Ebenen in der Reihenfolge Strahlen, Deckel, Schatz, Kiste; kein truhe.png mehr sichtbar',
        (tester) async {
      await pumpeKarte(tester, ansichtMit([0.7]));
      const q = 0.5;
      final karte = find.byType(SchatzKarte);
      final bilder = bilderIn(karte)..removeWhere((a) => a == BilderbuchAssets.wizzy);
      expect(bilder, const <String>[
        BilderbuchAssets.truhe, // Glühen-Silhouette (Deckkraft 0)
        BilderbuchAssets.truheStrahlen,
        BilderbuchAssets.truheDeckelOffen,
        BilderbuchAssets.truheSchatz,
        BilderbuchAssets.truheKoerper,
      ], reason: 'von hinten nach vorne: Strahlen, Deckel, Schatz, Kiste');
      expect(drehungen(karte), findsNothing);

      // Strahlen: 1,7 × Truhenbreite, Mitte auf der Truhe, Deckkraft 0,75 · q.
      final strahlen = bild(BilderbuchAssets.truheStrahlen);
      expect(deckkraftVon(tester, strahlen), closeTo(0.75 * q, 1e-9));
      final s = tester.getRect(strahlen);
      final b = SchatzSlots.truhe(0, 0.7).breite;
      expect(s.width, closeTo(1.7 * b, 0.5));
      expect(s.center.dx, closeTo(310, 0.5));
      expect(s.center.dy, closeTo(SchatzSlots.truhe(0, 0.7).mitte.dy, 0.5));

      // Deckel: scaleY easeOutBack(q), Drehpunkt die Scharnierlinie.
      final deckel = bild(BilderbuchAssets.truheDeckelOffen);
      final deckelTransform = transformUeber(tester, deckel);
      expect(deckelTransform.transform.entry(1, 1), closeTo(Curves.easeOutBack.transform(q), 1e-9));
      expect(deckelTransform.transform.entry(0, 0), closeTo(1, 1e-9), reason: 'nur in der Höhe skaliert');
      expect(deckelTransform.alignment, SchatzSlots.truheDeckelDrehpunkt);

      // Schatz: Deckkraft min(1, q · 2) = 1, kommt aus der Kiste von unten.
      final schatz = bild(BilderbuchAssets.truheSchatz);
      expect(deckkraftVon(tester, schatz), closeTo(1, 1e-9));
      final versatz = transformUeber(tester, schatz).transform.getTranslation();
      expect(versatz.x, closeTo(0, 1e-9));
      expect(
        versatz.y,
        closeTo(BilderbuchMasse.truheSchatzVersatz * gross * (1 - Curves.easeOut.transform(q)), 1e-6),
      );

      // Kiste: Bildfläche 160/140 × 168/140 der Truhenbreite, gegenüber der
      // linken oberen Ecke von truhe.png 10/140 nach links und 34/140 nach oben.
      final koerper = tester.getRect(bild(BilderbuchAssets.truheKoerper));
      final t = SchatzSlots.truhe(0, 0.7);
      expect(koerper.width, closeTo(t.breite * 160 / 140, 0.5));
      expect(koerper.height, closeTo(t.breite * 168 / 140, 0.5));
      expect(koerper.left, closeTo(t.mitte.dx - t.breite / 2 - t.breite * 10 / 140, 0.5));
      expect(
        koerper.top,
        closeTo(t.mitte.dy - t.breite * SchatzSlots.truheVerhaeltnis / 2 - t.breite * 34 / 140, 0.5),
      );
      // Boden der Kiste steht dort, wo der Boden der geschlossenen Truhe steht
      // (Unterkante des Rahmens von truhe.png: 525 + 90 · 483/512; die
      // Bildfläche der Ebenen reicht 1,4 % der Breite darunter hinaus).
      const ebeneUnterRahmen = 168 / 140 - 34 / 140 - 483 / 512;
      expect(ebeneUnterRahmen, closeTo(0.014, 0.001));
      expect(
        koerper.bottom - t.breite * ebeneUnterRahmen,
        closeTo(525 + BilderbuchMasse.truheAktuell * SchatzSlots.truheVerhaeltnis / 2, 0.5),
        reason: 'Unterkante des Truhengrafik beim Öffnen unverändert',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('offen (offen 1): Deckel voll aufgeklappt, Schatz vollständig, Truhe 255 breit', (tester) async {
      await pumpeKarte(tester, ansichtMit([1]));
      final deckel = bild(BilderbuchAssets.truheDeckelOffen);
      expect(transformUeber(tester, deckel).transform.entry(1, 1), closeTo(1, 1e-9));
      expect(deckkraftVon(tester, bild(BilderbuchAssets.truheSchatz)), 1);
      expect(transformUeber(tester, bild(BilderbuchAssets.truheSchatz)).transform.getTranslation().y, closeTo(0, 1e-9));
      expect(deckkraftVon(tester, bild(BilderbuchAssets.truheStrahlen)), closeTo(0.75, 1e-9));
      final koerper = tester.getRect(bild(BilderbuchAssets.truheKoerper));
      expect(koerper.width, closeTo(gross * 160 / 140, 0.5));
      expect(koerper.left + koerper.width, closeTo(310 + gross / 2 + gross * 10 / 140, 0.5));
      // Unterkante des Rahmens wie geschlossen; Oberkante des Deckels höher als zuvor.
      const ebeneUnterRahmen = 168 / 140 - 34 / 140 - 483 / 512;
      expect(
        koerper.bottom - gross * ebeneUnterRahmen,
        closeTo(525 + 180 * SchatzSlots.truheVerhaeltnis / 2, 0.5),
        reason: 'beim Wachsen bleibt die Unterkante stehen',
      );
      expect(koerper.top, lessThan(440 - 1), reason: 'die Truhe ist nach oben gewachsen');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Weiterrücken (r = −1): Truhe bleibt offen und voll, 200 breit am oberen Platz', (tester) async {
      await pumpeKarte(tester, ansichtMit([1, 0, 0], station: 1));
      final koerper = tester.getRect(bild(BilderbuchAssets.truheKoerper));
      expect(koerper.width, closeTo(BilderbuchMasse.truheOffen * 160 / 140, 0.5));
      expect(koerper.center.dx, closeTo(400, 0.5));
      expect(deckkraftVon(tester, bild(BilderbuchAssets.truheSchatz)), 1);
      expect(transformUeber(tester, bild(BilderbuchAssets.truheDeckelOffen)).transform.entry(1, 1), closeTo(1, 1e-9));
      expect(bild(BilderbuchAssets.truheOffen), findsNothing, reason: 'truhe_offen.png nur noch auf der Startseite');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Keys je Truhe (SchatzKeys): geschlossen nur Grafik und Glühen, offen die vier Ebenen – Rahmen wie die Bild-Finder',
        (tester) async {
      // Truhe 0 offen am oberen Platz, Truhe 1 aktuell und geschlossen, Truhe 2 nächste.
      await pumpeKarte(tester, ansichtMit([1, 0, 0], station: 1));
      Finder key(Key k) => find.byKey(k);
      String assetUnter(Finder ebene) => bilderIn(ebene).single;

      // Offene Truhe 0: Glühen mit Deckkraft 0, vier Ebenen, keine geschlossene Grafik.
      expect(key(SchatzKeys.truheGeschlossen(0)), findsNothing);
      expect(tester.widget<Opacity>(key(SchatzKeys.truheGluehen(0))).opacity, 0);
      expect(assetUnter(key(SchatzKeys.truheStrahlen(0))), BilderbuchAssets.truheStrahlen);
      expect(assetUnter(key(SchatzKeys.truheDeckel(0))), BilderbuchAssets.truheDeckelOffen);
      expect(assetUnter(key(SchatzKeys.truheSchatz(0))), BilderbuchAssets.truheSchatz);
      expect(assetUnter(key(SchatzKeys.truheKoerper(0))), BilderbuchAssets.truheKoerper);
      for (final ebene in <Key>[
        SchatzKeys.truheDeckel(1),
        SchatzKeys.truheSchatz(1),
        SchatzKeys.truheKoerper(1),
        SchatzKeys.truheDeckel(2),
      ]) {
        expect(key(ebene), findsNothing, reason: 'Ebenen nur der offenen Truhe');
      }

      // Geschlossene Truhe 1: Grafik unter dem Wackel-Transform (hier 0°), Glühen an.
      final geschlossen = key(SchatzKeys.truheGeschlossen(1));
      expect(bilderIn(geschlossen), [BilderbuchAssets.truhe]);
      expect(gradVon(tester.widget<Transform>(geschlossen).transform), closeTo(0, 1e-9));
      expect(tester.widget<Opacity>(key(SchatzKeys.truheGluehen(1))).opacity, greaterThan(0));
      final rahmen = tester.getRect(geschlossen);
      expect(rahmen.width, closeTo(BilderbuchMasse.truheAktuell, 0.5));
      expect(rahmen.center, offsetMoreOrLessEquals(const Offset(310, 525), epsilon: 0.5));

      // Die Keys führen zu denselben Widgets und Rahmen wie die Bild-Finder.
      final koerper = tester.getRect(key(SchatzKeys.truheKoerper(0)));
      final bildRect = tester.getRect(bild(BilderbuchAssets.truheKoerper));
      expect(koerper.left, closeTo(bildRect.left, 1e-6));
      expect(koerper.top, closeTo(bildRect.top, 1e-6));
      expect(koerper.width, closeTo(BilderbuchMasse.truheOffen * 160 / 140, 0.5));
      expect(koerper.center.dx, closeTo(400, 0.5));
      expect(tester.widget<Transform>(key(SchatzKeys.truheDeckel(0))).transform.entry(1, 1), closeTo(1, 1e-9));
      expect(deckkraftVon(tester, find.descendant(of: key(SchatzKeys.truheSchatz(0)), matching: bild(BilderbuchAssets.truheSchatz))), 1);
      expect(tester.widget<Opacity>(key(SchatzKeys.truheStrahlen(0))).opacity, closeTo(0.75, 1e-9));
      expect(tester.takeException(), isNull);
    });
  });

  group('Welt – Zeitverlauf im Spiel-Loop', () {
    Future<SchatzWelt> pumpeWelt(WidgetTester tester) async {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      final welt = SchatzWelt(runde: runde);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: GameWidget(game: welt))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(welt.ansicht.offen.length, runde.truhenZahl, reason: 'Welt geladen');
      return welt;
    }

    ConfettiBurst konfettiVon(SchatzWelt welt) =>
        welt.children.whereType<ConfettiBurst>().single;

    test('aktualisieren meldet auch den Öffnungs-Fortschritt allein – die Karte zeichnet jeden Schritt neu', () {
      final a = SchatzKarteAnsicht()..offen.addAll(<double>[0, 0, 0]);
      var aufrufe = 0;
      a.addListener(() => aufrufe++);
      void melden() => a.aktualisieren(
        station: 0,
        anschluss: 1,
        laufFortschritt: 0.5,
        fackelAnteil: 1,
        phase: SchatzRundenPhase.wechsel,
      );
      melden();
      expect(aufrufe, 1, reason: 'erster Zustand');
      melden();
      expect(aufrufe, 1, reason: 'ohne Änderung keine Meldung');
      a.offen[0] = 0.3;
      melden();
      expect(aufrufe, 2, reason: 'Wackeln allein löst eine Meldung aus');
      a.offen[0] = 0.6;
      melden();
      expect(aufrufe, 3, reason: 'Aufklappen allein löst eine Meldung aus');
      melden();
      expect(aufrufe, 3, reason: 'gleicher Wert: keine Meldung');
      a.offen.add(0);
      melden();
      expect(aufrufe, 4, reason: 'Truhen kommen dazu (onLoad): Meldung');
    });

    testWidgets('offen läuft in 800 ms linear von 0 nach 1; Konfetti erst beim Aufklappen (0,4), nicht beim Tippen',
        (tester) async {
      final welt = await pumpeWelt(tester);
      final runde = welt.runde;
      expect(welt.animationenAus, isFalse);
      expect(SchatzWelt.oeffneDauer, 0.8);
      runde.debugLoeseTruhe();
      await tester.pump();
      expect(welt.ansicht.offen[0], 0, reason: 'beim Tippen passiert noch nichts');
      expect(konfettiVon(welt).activeParticleCount, 0, reason: 'kein Konfetti beim Tippen');

      await tester.pump(const Duration(milliseconds: 200));
      expect(welt.ansicht.offen[0], closeTo(0.25, 0.01));
      expect(konfettiVon(welt).activeParticleCount, 0, reason: 'Wackeln: noch kein Konfetti');

      await tester.pump(const Duration(milliseconds: 200));
      expect(welt.ansicht.offen[0], closeTo(0.5, 0.01), reason: '0,4 nach 320 ms überschritten');
      expect(konfettiVon(welt).activeParticleCount, greaterThan(0), reason: 'Konfetti bricht mit dem Aufklappen heraus');

      await tester.pump(const Duration(milliseconds: 300));
      expect(welt.ansicht.offen[0], closeTo(0.875, 0.01));
      await tester.pump(const Duration(milliseconds: 100));
      expect(welt.ansicht.offen[0], 1, reason: 'nach 800 ms vollständig offen');
      expect(welt.ansicht.offen[1], 0, reason: 'andere Truhen bleiben zu');
    });

    testWidgets('Konfetti genau einmal je Truhe', (tester) async {
      final welt = await pumpeWelt(tester);
      final konfetti = konfettiVon(welt);
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 400));
      expect(konfetti.activeParticleCount, greaterThan(0));
      final nachBurst = konfetti.activeParticleCount;
      // Mehrere Frames während des Öffnens und danach: kein zweiter Burst.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(konfetti.activeParticleCount, lessThanOrEqualTo(nachBurst));
      expect(welt.ansicht.offen[0], 1);
    });

    testWidgets('abgeschaltete Animationen: Truhe sofort offen, kein Konfetti', (tester) async {
      final welt = await pumpeWelt(tester);
      welt.animationenAus = true;
      welt.runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 16));
      expect(welt.ansicht.offen[0], 1, reason: 'sofort offen, ohne Wackeln und Aufklappen');
      expect(konfettiVon(welt).activeParticleCount, 0);
    });
  });

  group('Schatzsuche-Screen – abgeschaltete Animationen und Ablauf in der App', () {
    void stelleGroesseEin(WidgetTester tester, Size groesse) {
      tester.view.physicalSize = groesse * 2;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    Future<void> ladeBilder(WidgetTester tester) async {
      await tester.pump();
      for (final element in find.byType(Image).evaluate().toList()) {
        final provider = (element.widget as Image).image;
        await tester.runAsync(
          () => precacheImage(provider, element, onError: (_, _) {}),
        );
      }
      await tester.pump(const Duration(milliseconds: 100));
    }

    Finder inScreen(Finder matching) =>
        find.descendant(of: find.byType(SchatzsucheScreen), matching: matching);

    ConfettiBurst konfettiVon(SchatzWelt welt) =>
        welt.children.whereType<ConfettiBurst>().single;

    testWidgets('MediaQuery.disableAnimations: nach richtiger Antwort sofort alle Ebenen offen, keine Drehung',
        (tester) async {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: SchatzsucheScreen(runde: runde),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(inScreen(bild(BilderbuchAssets.truheDeckelOffen)), findsNothing);
      runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 16));
      expect(inScreen(bild(BilderbuchAssets.truheDeckelOffen)), findsOneWidget);
      expect(inScreen(bild(BilderbuchAssets.truheSchatz)), findsOneWidget);
      expect(inScreen(bild(BilderbuchAssets.truheKoerper)), findsOneWidget);
      expect(drehungen(find.byType(SchatzKarte)), findsNothing);
      final deckel = transformUeber(tester, inScreen(bild(BilderbuchAssets.truheDeckelOffen)));
      expect(deckel.transform.entry(1, 1), closeTo(1, 1e-9), reason: 'Deckel voll aufgeklappt');
      expect(deckkraftVon(tester, inScreen(bild(BilderbuchAssets.truheSchatz))), 1);
      expect(find.text('Super! Die Truhe ist offen!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ohne disableAnimations wackelt die Truhe nach der Antwort erst (kein sofortiger Zustand)', (tester) async {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      await tester.pumpWidget(MaterialApp(home: SchatzsucheScreen(runde: runde)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      runde.debugLoeseTruhe();
      await tester.pump(const Duration(milliseconds: 100));
      expect(inScreen(bild(BilderbuchAssets.truheDeckelOffen)), findsNothing, reason: 'Wackeln bis 320 ms');
      expect(drehungen(find.byType(SchatzKarte)), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(inScreen(bild(BilderbuchAssets.truheDeckelOffen)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('falsche Antwort: Truhe bleibt zu – nach 2 s kein Deckel, kein Schatz, keine Drehung, kein Konfetti, Glühen bleibt',
        (tester) async {
      final runde = SchatzRunde(klasse: 1, rng: math.Random(42));
      await tester.pumpWidget(MaterialApp(home: SchatzsucheScreen(runde: runde)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      final welt = tester
          .widget<GameWidget>(
            inScreen(find.byWidgetPredicate((w) => w is GameWidget)),
          )
          .game! as SchatzWelt;
      expect(welt.ansicht.offen.length, runde.truhenZahl, reason: 'Welt geladen');
      final falsch = runde.aufgabe!.optionen.firstWhere((o) => o != runde.aufgabe!.antwort);
      await tester.tap(inScreen(find.text('$falsch')).hitTestable());
      // Zwei Sekunden – länger als Wackeln (320 ms) und Aufklappen (800 ms)
      // zusammen: nichts davon beginnt.
      await tester.pump(const Duration(milliseconds: 2000));
      expect(runde.versuche, 1, reason: 'die falsche Antwort wurde gezählt');
      expect(welt.ansicht.offen[0], 0, reason: 'Truhe bleibt zu');
      for (final asset in const <String>[
        BilderbuchAssets.truheDeckelOffen,
        BilderbuchAssets.truheSchatz,
        BilderbuchAssets.truheKoerper,
        BilderbuchAssets.truheStrahlen,
        BilderbuchAssets.truheOffen,
      ]) {
        expect(inScreen(bild(asset)), findsNothing, reason: '$asset nach einer falschen Antwort nicht im Baum');
      }
      expect(drehungen(find.byType(SchatzKarte)), findsNothing, reason: 'kein Wackeln der Truhe');
      expect(konfettiVon(welt).activeParticleCount, 0, reason: 'kein Konfetti');
      // Die aktuelle Truhe glüht weiter (zeitlich etwas abgeklungen) und zeigt
      // die geschlossene Grafik; der Hinweis steht in der Badge-Zeile.
      final geschlossen = inScreen(bild(BilderbuchAssets.truhe)).first;
      expect(farbFilter(tester, geschlossen), isTrue, reason: 'erstes truhe.png ist die Glühen-Silhouette');
      expect(deckkraftVon(tester, geschlossen), greaterThanOrEqualTo(BilderbuchMasse.truheGlowMinDeckkraft));
      expect(deckkraftVon(tester, inScreen(bild(BilderbuchAssets.truhe)).at(1)), 1, reason: 'geschlossene Grafik sichtbar');
      expect(find.text(SchatzTexte.hinweis), findsOneWidget);
      expect(find.text(SchatzTexte.lob), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final (name, groesse) in const <(String, Size)>[
      ('800x1280', Size(800, 1280)),
      ('600x960', Size(600, 960)),
      ('411x891', Size(411, 891)),
    ]) {
      testWidgets('App bei $name dp: Truhe klappt auf, kein Überlauf, überdeckt weder Kopfleiste noch Wizzy – Bildschirmfotos',
          (tester) async {
        await ladeBilderbuchSchriften();
        stelleGroesseEin(tester, groesse);
        await tester.pumpWidget(const LernolinoApp(schatzSeed: 42));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(homeSchatzsuche).hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SchatzsucheScreen).hitTestable(), findsOneWidget);
        // Die Welt füllt die Zahl der Truhen erst nach dem Laden (onLoad): bis
        // je Truhe Glühen-Silhouette und geschlossene Grafik im Baum stehen.
        final truhen = find.descendant(
          of: find.byType(SchatzKarte),
          matching: bild(BilderbuchAssets.truhe),
        );
        for (var i = 0; i < 30 && truhen.evaluate().length < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(truhen, findsNWidgets(12));
        await ladeBilder(tester);
        final welt = tester
            .widget<GameWidget>(
              inScreen(find.byWidgetPredicate((w) => w is GameWidget)),
            )
            .game! as SchatzWelt;
        final runde = welt.runde;
        Directory('build/abnahme-bilder').createSync(recursive: true);
        Future<void> foto(String name) async {
          final vorher = autoUpdateGoldenFiles;
          autoUpdateGoldenFiles = true;
          try {
            await expectLater(
              find.byType(LernolinoApp),
              matchesGoldenFile('../../build/abnahme-bilder/issue11-ap1-truhe-$name.png'),
            );
          } finally {
            autoUpdateGoldenFiles = vorher;
          }
        }

        await tester.tap(inScreen(find.text('${runde.aufgabe!.antwort}')).hitTestable());
        await tester.pump(const Duration(milliseconds: 200));
        expect(welt.ansicht.offen[0], closeTo(0.25, 0.01), reason: 'Wackeln');
        await foto('wackeln-$name');

        // Mitten im Aufklappen (560 ms, q = 0,4): Deckel halb oben, Schatz
        // kommt aus der Kiste, Strahlen blenden ein.
        await tester.pump(const Duration(milliseconds: 360));
        expect(welt.ansicht.offen[0], closeTo(0.7, 0.01), reason: 'Aufklappen');
        await ladeBilder(tester);
        await foto('klappauf-$name');

        await tester.pump(const Duration(milliseconds: 440));
        expect(welt.ansicht.offen[0], 1, reason: 'nach 1000 ms vollständig offen');
        await tester.pump(const Duration(milliseconds: 100));
        await ladeBilder(tester);
        await foto('offen-$name');

        // Kein Überlauf; die offene Truhe überdeckt weder Kopfleiste noch Wizzy.
        expect(tester.takeException(), isNull, reason: 'kein Überlauf bei $name');
        final kopf = tester.getRect(find.byType(Kopfleiste));
        final wizzy = tester.getRect(inScreen(bild(BilderbuchAssets.wizzy)));
        for (final asset in const <String>[
          BilderbuchAssets.truheDeckelOffen,
          BilderbuchAssets.truheSchatz,
          BilderbuchAssets.truheKoerper,
        ]) {
          final rect = tester.getRect(inScreen(bild(asset)));
          expect(rect.top, greaterThanOrEqualTo(kopf.bottom - 0.5), reason: '$asset unter der Kopfleiste bei $name');
          expect(rect.overlaps(wizzy), isFalse, reason: '$asset überdeckt Wizzy nicht bei $name ($rect vs $wizzy)');
          expect(rect.left, greaterThanOrEqualTo(-0.5));
          expect(rect.right, lessThanOrEqualTo(groesse.width + 0.5));
        }
        expect(wizzy.right, lessThanOrEqualTo(groesse.width + 0.5), reason: 'Wizzy ganz im Bild');

        // Weiterrücken (5 s Lauf, 0,3 s Nachrücken): Die Truhe steht oben am
        // Platz der offenen Truhe (200 breit, Mitte (400, 300)) – offen und
        // voll; Wizzy steht an der neuen, geschlossenen Truhe. Kein Überlauf,
        // die Ebenen überdecken Wizzy nicht und reichen nicht unter die
        // Kopfleiste.
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 1400));
        }
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(runde.station, 1, reason: 'nach dem Lauf die nächste Aufgabe');
        expect(welt.ansicht.offen[0], 1, reason: 'die Truhe bleibt offen');
        expect(welt.ansicht.offen[1], 0, reason: 'die nächste Truhe ist zu');
        await ladeBilder(tester);
        await foto('nachgerueckt-$name');
        expect(tester.takeException(), isNull, reason: 'kein Überlauf beim Weiterrücken bei $name');
        final skala = BilderbuchSkala.fuer(groesse);
        final koerperOben = tester.getRect(inScreen(bild(BilderbuchAssets.truheKoerper)));
        expect(
          koerperOben.width,
          closeTo(BilderbuchMasse.truheOffen * 160 / 140 * skala, 0.5),
          reason: 'Breite am oberen Platz',
        );
        expect(koerperOben.center.dx, closeTo(BilderbuchMasse.truhePlatzOben.dx * skala, 0.5));
        // Rahmen (Silhouette von truhe.png) der Truhe oben: Entwurfsposition,
        // auf kleinen Bildschirmen (Kopfleiste relativ höher) so weit unter
        // der Leiste, dass der Deckel frei bleibt – so rechnet es der Screen
        // (Kopfleiste = Außenabstand + Touch-Ziel) und so zeigt er sie.
        final rahmenOben = tester.getRect(inScreen(bild(BilderbuchAssets.truhe)).first);
        final kopfImEntwurf =
            BilderbuchMasse.kopfPadding +
            BilderbuchSkala.touchMit(skala, BilderbuchMasse.rund) / skala;
        final erwartet = SchatzSlots.truhe(-1, 1, kopfUnten: kopfImEntwurf).mitte * skala;
        expect(rahmenOben.center, offsetMoreOrLessEquals(erwartet, epsilon: 0.5));
        expect(kopf.bottom, closeTo(kopfImEntwurf * skala, 0.5), reason: 'Kopfleiste so hoch wie gerechnet');
        expect(deckkraftVon(tester, inScreen(bild(BilderbuchAssets.truheSchatz))), 1, reason: 'Schatz vollständig sichtbar');
        expect(
          transformUeber(tester, inScreen(bild(BilderbuchAssets.truheDeckelOffen))).transform.entry(1, 1),
          closeTo(1, 1e-9),
          reason: 'Deckel voll aufgeklappt',
        );
        final wizzyNeu = tester.getRect(inScreen(bild(BilderbuchAssets.wizzy)));
        for (final asset in const <String>[
          BilderbuchAssets.truheDeckelOffen,
          BilderbuchAssets.truheSchatz,
          BilderbuchAssets.truheKoerper,
        ]) {
          final rect = tester.getRect(inScreen(bild(asset)));
          expect(rect.overlaps(wizzyNeu), isFalse, reason: '$asset überdeckt Wizzy nach dem Weiterrücken nicht bei $name ($rect vs $wizzyNeu)');
          expect(rect.top, greaterThanOrEqualTo(kopf.bottom - 0.5), reason: '$asset unter der Kopfleiste nach dem Weiterrücken bei $name ($rect vs $kopf)');
        }
      });
    }
  });
}
