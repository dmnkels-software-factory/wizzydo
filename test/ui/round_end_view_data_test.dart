import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/games/duell/liga.dart';
import 'package:lernolino/games/duell/runde.dart';
import 'package:lernolino/games/markt/runde.dart';
import 'package:lernolino/games/schatzsuche/runde.dart';
import 'package:lernolino/ui/round_end/round_end_view_data.dart';

/// Anzeige-Modell des gemeinsamen Rundenendes (AP9, Design Abschnitt 3):
/// Die drei Spiele füllen dasselbe Modell, die Keys der Abnahme bleiben
/// stabil, Texte und Abweichungen des Duells (Sieg, Niederlage, Aufstieg)
/// sind festgenagelt.
void main() {
  RundenErgebnis schatzErgebnis({int sterne = 3, int xp = 8}) =>
      RundenErgebnis(
        klasse: 1,
        truhenZahl: 6,
        geoeffneteTruhen: 6,
        versuche: 6,
        xp: xp,
        sterne: sterne,
        dauerSekunden: 30,
      );

  MarktErgebnis marktErgebnis({int sterne = 2, int xp = 5, int muenzen = 7}) =>
      MarktErgebnis(
        klasse: 1,
        auftraegeZahl: 5,
        erledigteAuftraege: 5,
        versuche: 6,
        xp: xp,
        muenzBonus: muenzen,
        sterne: sterne,
      );

  DuellErgebnis duellErgebnis({
    bool sieg = true,
    int punkte = 90,
    int level = 5,
    int besteSerie = 5,
  }) => DuellErgebnis(
    klasse: 1,
    liga: DuellLiga.holz,
    sieg: sieg,
    kindSterne: sieg ? 5 : 3,
    dracheSterne: sieg ? 2 : 5,
    punkte: punkte,
    richtige: sieg ? 5 : 3,
    versuche: 5,
    level: level,
    besteSerie: besteSerie,
  );

  group('Schatzsuche', () {
    test('Titel „Runde geschafft!“, Sterne, XP-Badge, Schatz-Sticker, Keys',
        () {
      final daten = RundenEndeViewData.schatzsuche(
        ergebnis: schatzErgebnis(),
        stickerIndex: 0,
      );
      expect(daten.id, 'schatz');
      expect(daten.titel, 'Runde geschafft!');
      expect(daten.zeile, isNull);
      expect(daten.sterne, 3);
      expect(daten.xpText, '+8 XP');
      expect(daten.muenzen, isNull, reason: 'Die Schatzsuche vergibt keine Münzen');
      expect(daten.muenzenText, isNull);
      expect(daten.sticker?.art, RundenEndeStickerArt.schatz);
      expect(daten.sticker?.index, 0);
      expect(daten.sticker?.name, 'Funkel-Juwel');
      expect(daten.aufstieg, isNull);
      expect(daten.details, isEmpty);

      expect(daten.key, const ValueKey<String>('schatz-rundenende'));
      expect(daten.nochmalKey, const ValueKey<String>('schatz-nochmal'));
      expect(daten.fertigKey, const ValueKey<String>('schatz-fertig'));
      expect(daten.xpKey, const ValueKey<String>('schatz-xp'));
      expect(daten.stickerNameKey, const ValueKey<String>('schatz-sticker-name'));
    });

    test('Sterne und Sticker folgen dem Ergebnis und dem Katalog', () {
      final daten = RundenEndeViewData.schatzsuche(
        ergebnis: schatzErgebnis(sterne: 1, xp: 6),
        stickerIndex: 3,
      );
      expect(daten.sterne, 1);
      expect(daten.xpText, '+6 XP');
      expect(daten.sticker?.name, 'Zauberschlüssel');
      expect(daten.sticker?.index, 3);
    });

    test('Issue #89 AP2 – kein neuer Sticker: keine Karte, Vorlese-Text ohne '
        'Hinweis, Rest gleich', () {
      final ohne = RundenEndeViewData.schatzsuche(
        ergebnis: schatzErgebnis(),
        stickerIndex: 3,
        neuerSticker: false,
      );
      final mit = RundenEndeViewData.schatzsuche(
        ergebnis: schatzErgebnis(),
        stickerIndex: 3,
      );
      expect(ohne.sticker, isNull, reason: 'Ab der 5. Runde keine Sticker-Karte');
      expect(ohne.titel, 'Runde geschafft!');
      expect(ohne.sterne, 3);
      expect(ohne.xpText, '+8 XP');
      expect(
        ohne.vorleseText,
        'Runde geschafft! 3 von 3 Sternen. 8 XP.',
        reason: '„Neuer Sticker: …“ wird weder gezeigt noch vorgelesen',
      );
      expect(mit.sticker?.name, 'Zauberschlüssel', reason: 'Voreinstellung: Hinweis wie bisher');
      expect(mit.vorleseText, endsWith('Neuer Sticker: Zauberschlüssel.'));
      // Die Keys der Abnahme bleiben stabil (nicht im Baum, wenn kein Sticker).
      expect(ohne.stickerNameKey, mit.stickerNameKey);
      expect(ohne, isNot(mit));
    });
  });

  group('Mathe-Markt', () {
    test('Titel, Sterne, XP- und Münz-Badge, Markt-Sticker, Keys', () {
      final daten = RundenEndeViewData.markt(
        ergebnis: marktErgebnis(),
        stickerIndex: 1,
      );
      expect(daten.id, 'markt');
      expect(daten.titel, 'Runde geschafft!');
      expect(daten.sterne, 2);
      expect(daten.xpText, '+5 XP');
      expect(daten.muenzenText, '+7');
      expect(daten.sticker?.art, RundenEndeStickerArt.markt);
      expect(daten.sticker?.name, 'Karotten-Bund');

      expect(daten.key, const ValueKey<String>('markt-rundenende'));
      expect(daten.muenzenKey, const ValueKey<String>('markt-muenzen'));
      expect(daten.stickerNameKey, const ValueKey<String>('markt-sticker-name'));
      expect(daten.nochmalKey, const ValueKey<String>('markt-nochmal'));
      expect(daten.fertigKey, const ValueKey<String>('markt-fertig'));
    });

    test('Ein Index außerhalb des Katalogs wird geklemmt', () {
      final daten = RundenEndeViewData.markt(
        ergebnis: marktErgebnis(),
        stickerIndex: 9,
      );
      expect(daten.sticker?.name, 'Bonbon-Blume');
    });

    test('Issue #89 AP2 – kein neuer Sticker: keine Karte, Vorlese-Text ohne '
        'Hinweis, Rest gleich', () {
      final ohne = RundenEndeViewData.markt(
        ergebnis: marktErgebnis(),
        stickerIndex: 3,
        neuerSticker: false,
      );
      final mit = RundenEndeViewData.markt(
        ergebnis: marktErgebnis(),
        stickerIndex: 3,
      );
      expect(ohne.sticker, isNull, reason: 'Ab der 5. Runde keine Sticker-Karte');
      expect(ohne.titel, 'Runde geschafft!');
      expect(ohne.sterne, 2);
      expect(ohne.xpText, '+5 XP');
      expect(ohne.muenzenText, '+7', reason: 'Münz-Badge bleibt');
      expect(
        ohne.vorleseText,
        'Runde geschafft! 2 von 3 Sternen. 5 XP. 7 Münzen.',
        reason: '„Neuer Sticker: …“ wird weder gezeigt noch vorgelesen',
      );
      expect(mit.sticker?.name, 'Bonbon-Blume', reason: 'Voreinstellung: Hinweis wie bisher');
      expect(mit.vorleseText, endsWith('Neuer Sticker: Bonbon-Blume.'));
      expect(ohne.stickerNameKey, mit.stickerNameKey);
      expect(ohne, isNot(mit));
    });
  });

  group('Rechen-Duell', () {
    test('Sieg: Titel, Spielstand, XP, Detail-Zeile mit den bekannten Keys',
        () {
      final daten = RundenEndeViewData.duell(ergebnis: duellErgebnis());
      expect(daten.id, 'duell');
      expect(daten.titel, 'Duell gewonnen!');
      expect(daten.zeile, '5 : 2 gegen den Drachen');
      expect(daten.sterne, isNull, reason: 'Das Duell zeigt den Spielstand, keine Sternen-Reihe');
      expect(daten.xpText, '+3 XP');
      expect(daten.sticker, isNull);
      expect(daten.aufstieg, isNull);
      expect(
        daten.details.map((d) => (d.key, d.text)).toList(),
        const <(Key, String)>[
          (ValueKey<String>('duell-punkte-endergebnis'), '90 Punkte'),
          (ValueKey<String>('duell-beste-serie'), 'Beste Serie 5'),
          (ValueKey<String>('duell-level-endergebnis'), 'Level 5'),
        ],
      );
      expect(daten.key, const ValueKey<String>('duell-rundenende'));
      expect(daten.xpKey, const ValueKey<String>('duell-xp'));
    });

    test('Niederlage: freundlich, ohne XP-Badge, ohne Sticker', () {
      final daten = RundenEndeViewData.duell(ergebnis: duellErgebnis(sieg: false));
      expect(daten.titel, 'Knapp!');
      expect(daten.zeile, RundenEndeTexte.duellNiederlageZeile);
      expect(daten.xpText, isNull);
      expect(daten.sticker, isNull);
      expect(daten.aufstieg, isNull);
      expect(daten.details[0].text, '90 Punkte');
    });

    test('Aufstieg: Liga-Name, Urkunde des Katalogs und ihre Keys', () {
      final daten = RundenEndeViewData.duell(
        ergebnis: duellErgebnis(),
        aufstieg: true,
        neueLiga: DuellLiga.bronze,
        urkundenIndex: 0,
      );
      expect(daten.aufstieg, isNotNull);
      expect(daten.aufstieg?.text, 'Aufstieg zur Bronze-Liga!');
      expect(daten.aufstieg?.urkundenText, 'Neue Urkunde: Holz-Urkunde');
      expect(daten.aufstieg?.urkunde.art, RundenEndeStickerArt.urkunde);
      expect(daten.aufstiegKey, const ValueKey<String>('duell-aufstieg'));
      expect(daten.urkundeKey, const ValueKey<String>('duell-urkunde'));
      expect(daten.urkundenNameKey, const ValueKey<String>('duell-urkunde-name'));
    });

    test('Gleichheit und Text (reines Modell)', () {
      const a = RundenEndeViewData(id: 'x', titel: 'T', sterne: 2, xp: 4);
      const b = RundenEndeViewData(id: 'x', titel: 'T', sterne: 2, xp: 4);
      const c = RundenEndeViewData(id: 'x', titel: 'T', sterne: 3, xp: 4);
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.xpText, '+4 XP');
      expect(
        const RundenEndeViewData(id: 'x', titel: 'T').xpText,
        isNull,
      );
      expect(a.toString(), contains('T'));
    });

    test('Sterne außerhalb 0..3 sind ausgeschlossen', () {
      expect(
        () => RundenEndeViewData(id: 'x', titel: 'T', sterne: 4),
        throwsAssertionError,
      );
      expect(
        () => RundenEndeAufstieg(
          ligaName: 'Bronze-Liga',
          urkunde: const RundenEndeSticker(
            art: RundenEndeStickerArt.schatz,
            index: 0,
            name: 'Funkel-Juwel',
          ),
        ),
        throwsAssertionError,
      );
    });
  });
}
