import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/audio/tone_settings.dart';
import 'package:lernolino/main.dart';
import 'package:lernolino/mathe/lernstand.dart';
import 'package:lernolino/sperre/sperre_dialog.dart';
import 'package:lernolino/ui/screens/home/home_screen.dart';
import 'package:lernolino/ui/screens/parents/eltern_keys.dart';
import 'package:lernolino/ui/screens/parents/eltern_sheet.dart';
import 'package:lernolino/ui/widgets/kopfleiste.dart';
import 'package:lernolino/welten/sticker_welt.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import '../golden/golden_helfer.dart';
import '../helfer/sperre_helfer.dart';

/// Eltern-Bereich (AP10, Entwurf 11_eltern) über die echte App-Wurzel: langes
/// Drücken auf den Lautsprecher-Knopf öffnet seit Issue #85 AP2 zuerst die
/// Erwachsenen-Sperre, nach bestandener Aufgabe das Sheet mit den Presets,
/// den getrennten Reglern für Musik und Effekte und der Sticker-Welt; die
/// Regler wirken sofort, werden dauerhaft gespeichert und überleben einen
/// Neustart.
void main() {
  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore store;

  const Key tonKnopf = ValueKey<String>('touch-ton');
  const Key musikTouch = ValueKey<String>('touch-eltern-musik');
  const Key effekteTouch = ValueKey<String>('touch-eltern-effekte');

  /// Startet die App in [groesse] (dpr 2) und öffnet den Eltern-Bereich wie
  /// ein Elternteil: langer Druck, Sperre lösen, Sheet.
  Future<AudioService> oeffneElternbereich(
    WidgetTester tester, {
    Size groesse = const Size(600, 960),
    Key? schluessel,
  }) async {
    tester.view.physicalSize = groesse * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      LernolinoApp(key: schluessel, soundBackend: backend, presetStore: store),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.longPress(find.byKey(tonKnopf).hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byKey(SperreKeys.dialog),
      findsOneWidget,
      reason: 'Der lange Druck öffnet zuerst die Sperre (Issue #85 AP2).',
    );
    expect(find.byType(ElternBereichSheet), findsNothing);
    await loeseSperre(tester);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ElternBereichSheet), findsOneWidget);
    expect(find.text(ElternTexte.titel), findsOneWidget);
    return tester.widget<AudioScope>(find.byType(AudioScope)).notifier!;
  }

  setUpAll(ladeBilderbuchSchriften);

  setUp(() {
    backend = RecordingSoundBackend();
    store = InMemoryAudioPresetStore();
  });

  testWidgets('AP10-1: Langes Drücken auf den Lautsprecher öffnet über die '
      'Erwachsenen-Sperre den Eltern-Bereich gemäß Entwurf 11_eltern', (
    tester,
  ) async {
    await oeffneElternbereich(tester);
    for (final text in <String>[
      ElternTexte.titel,
      ElternTexte.zugang,
      ElternTexte.lautstaerke,
      AudioPreset.standard.titel,
      AudioPreset.standard.hinweis,
      AudioPreset.kindergarten.titel,
      AudioPreset.kindergarten.hinweis,
      ElternTexte.musik,
      ElternTexte.effekte,
      ElternTexte.stickerWelt,
      'Prinzessinnen',
      'Fahrzeuge',
      ElternTexte.stickerBleibenErhalten,
      ElternTexte.rechenStart,
      'Vorschule',
      'Grundschule',
    ]) {
      expect(find.text(text), findsOneWidget, reason: '„$text“ fehlt im Sheet');
    }
    // Abgedunkelter Home-Screen dahinter.
    expect(find.byType(HomeScreen), findsOneWidget);
    // Kein Überlauf.
    expect(tester.takeException(), isNull);
  });

  testWidgets('AP10-2: Der Effekt-Regler wirkt sofort, ist gespeichert und '
      'überlebt den Neustart; die Presets setzen beide Regler', (tester) async {
    final dienst = await oeffneElternbereich(tester);
    expect(dienst.ton, ToneSettings.standard);

    // Regler „Effekte“ von 100 % auf etwa 40 % ziehen: wirkt sofort am
    // nächsten Klang, die Musik bleibt unberührt.
    final flaeche = tester.getRect(find.byKey(effekteTouch));
    await tester.drag(
      find.byKey(effekteTouch),
      Offset(-0.1 * flaeche.width, 0),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(dienst.ton.effekte, closeTo(0.4, 0.03));
    expect(dienst.ton.musik, closeTo(0.8, 1e-9));
    expect(
      dienst.preset,
      isNull,
      reason: 'Eigenes Wertepaar: kein Preset aktiv',
    );
    expect(
      await store.readSettings(),
      dienst.ton,
      reason: 'dauerhaft gespeichert',
    );
    expect(backend.callsOf('startLoop'), hasLength(1));
    expect(backend.callsOf('stopLoop'), isEmpty);
    dienst.snap();
    expect(backend.plays.last.volume, closeTo(dienst.ton.effekte, 1e-9));

    // Musik-Regler: nur der Musik-Kanal ändert sich.
    final musik = tester.getRect(find.byKey(musikTouch));
    await tester.drag(find.byKey(musikTouch), Offset(0.2 * musik.width, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(dienst.ton.musik, closeTo(0.7, 0.03));
    expect(dienst.ton.effekte, closeTo(0.4, 0.03));

    // Preset „Kindergarten“ setzt beide Regler und ist wieder ein Preset.
    await tester.tap(
      find.byKey(ElternKeys.presetTouch(AudioPreset.kindergarten)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(dienst.ton, ToneSettings.kindergarten);
    expect(dienst.preset, AudioPreset.kindergarten);
    expect(
      find.ancestor(
        of: find.text(AudioPreset.kindergarten.titel),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        ),
      ),
      findsOneWidget,
    );
    dienst.snap();
    expect(backend.plays.last.volume, closeTo(0.45, 1e-9));

    // Schließen (Tipp neben das Sheet) und Neustart mit demselben Store.
    await tester.tapAt(const Offset(30, 60));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ElternBereichSheet), findsNothing);
    await oeffneElternbereich(
      tester,
      schluessel: const ValueKey<String>('app-neustart'),
    );
    expect(dienst.ton, ToneSettings.kindergarten);
    expect(dienst.preset, AudioPreset.kindergarten);
  });

  testWidgets('AP10-4: Touch-Ziele im Sheet sind mindestens 72 dp groß und '
      'überlappen nicht (600×960 und 800×1280)', (tester) async {
    for (final groesse in const <Size>[Size(600, 960), Size(800, 1280)]) {
      await oeffneElternbereich(tester, groesse: groesse);
      expect(tester.takeException(), isNull);
      final sheet = tester.getRect(find.byKey(ElternKeys.sheet));
      expect(sheet.top, greaterThanOrEqualTo(0));
      expect(sheet.bottom, lessThanOrEqualTo(groesse.height));
      // Seit AP5b trägt das Sheet einen dritten Abschnitt („Rechen-Start“
      // mit den Karten Vorschule/Grundschule) und ist dafür höher als im
      // Entwurf 11_eltern (~55 %); seit Issue #8 AP2 kommt bei „Grundschule“
      // die 72-dp-Zeile „Stufe“ mit den vier Stufen-Knöpfen dazu (85 dp
      // mehr). Oben bleibt die Kopfleiste des Home sichtbar (Stufe, Sterne,
      // Münzen, Lautsprecher); das Sheet wird nie ein Vollbild-Sheet.
      final kopfleiste = tester.getRect(find.byType(Kopfleiste));
      expect(
        sheet.top,
        greaterThanOrEqualTo(kopfleiste.bottom),
        reason: 'Das Sheet lässt die Kopfleiste des Home-Screens sichtbar',
      );
      expect(
        sheet.height,
        lessThan(groesse.height * 0.85),
        reason: 'Das Sheet lässt den Home-Screen sichtbar',
      );

      final flaechen = <String, Rect>{
        'Standard': tester.getRect(
          find.byKey(ElternKeys.presetTouch(AudioPreset.standard)),
        ),
        'Kindergarten': tester.getRect(
          find.byKey(ElternKeys.presetTouch(AudioPreset.kindergarten)),
        ),
        'Musik': tester.getRect(find.byKey(musikTouch)),
        'Effekte': tester.getRect(find.byKey(effekteTouch)),
        'Prinzessinnen': tester.getRect(
          find.byKey(ElternKeys.weltTouch(StickerWelt.prinzessinnen)),
        ),
        'Fahrzeuge': tester.getRect(
          find.byKey(ElternKeys.weltTouch(StickerWelt.fahrzeuge)),
        ),
        'Vorschule': tester.getRect(
          find.byKey(ElternKeys.rechenStartTouch(RechenStart.vorschule)),
        ),
        'Grundschule': tester.getRect(
          find.byKey(ElternKeys.rechenStartTouch(RechenStart.grundschule)),
        ),
        // Stufen-Knöpfe „Stufe 1“ bis „Stufe 4“ (Issue #8 AP2, bei
        // „Grundschule“): die ganze 72-dp-Zeile ist das Touch-Ziel.
        for (var stufe = 1; stufe <= Lernstand.maxKlasse; stufe++)
          'Stufe $stufe': tester.getRect(find.byKey(ElternStufeKeys.touch(stufe))),
      };
      for (final eintrag in flaechen.entries) {
        expect(
          eintrag.value.height,
          greaterThanOrEqualTo(72),
          reason: '${eintrag.key} bei $groesse: ${eintrag.value.height}',
        );
        expect(
          eintrag.value.width,
          greaterThanOrEqualTo(72),
          reason: '${eintrag.key} bei $groesse: ${eintrag.value.width}',
        );
      }
      final liste = flaechen.values.toList();
      for (var i = 0; i < liste.length; i++) {
        for (var j = i + 1; j < liste.length; j++) {
          expect(
            liste[i].overlaps(liste[j]),
            isFalse,
            reason:
                '${flaechen.keys.elementAt(i)} überlappt '
                '${flaechen.keys.elementAt(j)} bei $groesse',
          );
        }
      }
      // Tipp auf den Musik-Regler (links außen) trifft genau ihn.
      await tester.tapAt(Offset(liste[2].left + 10, liste[2].center.dy));
      await tester.pump(const Duration(milliseconds: 100));
      final dienst = tester
          .widget<AudioScope>(find.byType(AudioScope))
          .notifier!;
      expect(dienst.ton.musik, lessThan(0.1));
      expect(dienst.ton.effekte, closeTo(1.0, 1e-9));
      await tester.tapAt(const Offset(30, 60));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ElternBereichSheet), findsNothing);
    }
  });

  testWidgets('ElternRegler schneidet den Daumen an den Bahn-Enden nicht ab', (
    tester,
  ) async {
    await oeffneElternbereich(tester, groesse: const Size(800, 1280));
    for (final key in const <Key>[musikTouch, effekteTouch]) {
      final stack = tester.widget<Stack>(
        find.descendant(of: find.byKey(key), matching: find.byType(Stack)),
      );
      expect(
        stack.clipBehavior,
        Clip.none,
        reason: 'Daumen bei 0 % und 100 % darf nicht am Bahn-Rand abgeschnitten werden',
      );
    }
  });
}
