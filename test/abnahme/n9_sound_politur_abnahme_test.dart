import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/main.dart';
import 'package:material_ui/material_ui.dart';

import '../audio_test_doubles.dart';
import 'abnahme_helfer.dart';

/// Abnahmetests N9 – Sound-Politur + Lautstärke-Presets (PR #18).
///
/// Die Tests starten die echte App-Wurzel aus `main.dart` und spielen den
/// Ablauf durch, wie ein Nutzer ihn erlebt: App öffnen (seit AP1 auf dem
/// Home-Screen 01_home; Musik startet leise und blendet hoch), das Puzzle
/// über die Karte „Puzzeln“ öffnen, Teile per Touch ziehen (Klänge), langes
/// Drücken auf den Lautsprecher-Knopf der Kopfleiste öffnet die
/// Ton-Einstellungen, Preset „Kindergarten-Modus“ wählen, weiterspielen, App
/// schließen und erneut öffnen. Geprüft wird am injizierten aufzeichnenden
/// Backend (RecordingSoundBackend) und am injizierten In-Memory-Preset-Store
/// – so ist jede Auslösung headless deterministisch nachweisbar, ohne
/// Audiogerät.
///
/// N9-3 „alle bestehenden Sounds und Szenen funktionieren unverändert
/// weiter“ wird zusätzlich durch die N6/N7-Abnahme (sound_abnahme_test.dart)
/// als Regression gesichert; hier fließen Einrast- und Fehl-Klang sowie der
/// Reiterwechsel als Spot-Checks in den Ablauf ein.
void main() {
  late RecordingSoundBackend backend;
  late InMemoryAudioPresetStore store;

  /// Musik-Zielpegel im Standard-Preset (0,30 × 0,8 = 0,24).
  final double zielMusikPegel =
      (AudioService.bgmVolume * AudioPreset.standard.musikGain)
          .clamp(0.0, 1.0)
          .toDouble();

  Future<void> starteAppMitTon(
    WidgetTester tester, {
    Key? schluessel,
    RecordingSoundBackend? ton,
  }) async {
    stellePixelDarstellungEin(tester);
    await tester.pumpWidget(
      LernolinoApp(
        key: schluessel,
        soundBackend: ton ?? backend,
        presetStore: store,
      ),
    );
    // Home-Screen einschwingen lassen, Musik-Blende laufen lassen.
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Schließt das Panel als Nutzer: Tipp neben das Sheet auf die Fläche –
  /// das Panel blendet dabei selbst aus (Ausblend-Animation über mehrere
  /// Frames abwarten).
  Future<void> schliesseTonEinstellungen(WidgetTester tester) async {
    await tester.tapAt(const Offset(30, 60));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Lautstärke'), findsNothing);
  }

  /// Ob das Preset-Segment [preset] im Panel als ausgewählt markiert ist
  /// (sichtbare Auswahl: Markierung/Häkchen des Segments).
  bool presetAusgewaehlt(WidgetTester tester, AudioPreset preset) {
    final semantik = find.ancestor(
      of: find.text(preset.titel),
      matching: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.selected != null,
      ),
    );
    expect(
      semantik,
      findsOneWidget,
      reason: 'Preset-Segment ${preset.titel} muss im Panel liegen',
    );
    return tester.widget<Semantics>(semantik).properties.selected!;
  }

  setUp(() {
    backend = RecordingSoundBackend();
    store = InMemoryAudioPresetStore();
  });

  testWidgets(
    'N9-1: Einstellungen bieten „Standard“ und „Kindergarten-Modus“ – der '
    'Wechsel wirkt sofort ohne App-Neustart und bleibt gespeichert',
    (tester) async {
      await starteAppMitTon(tester);
      expect(
        backend.callsOf('startLoop'),
        hasLength(1),
        reason: 'Musik läuft ab App-Start (Vorbedingung)',
      );

      // Panel öffnen: beide Presets werden angeboten, „Standard“ ist aktiv.
      await oeffneTonEinstellungen(tester);
      expect(find.text(AudioPreset.standard.titel), findsOneWidget);
      expect(find.text(AudioPreset.kindergarten.titel), findsOneWidget);
      expect(presetAusgewaehlt(tester, AudioPreset.standard), isTrue);
      expect(presetAusgewaehlt(tester, AudioPreset.kindergarten), isFalse);

      // Wechsel zu „Kindergarten-Modus“: Auswahl springt sofort um …
      await tester.tap(find.text(AudioPreset.kindergarten.titel));
      await tester.pump(const Duration(milliseconds: 150));
      expect(presetAusgewaehlt(tester, AudioPreset.kindergarten), isTrue);
      expect(presetAusgewaehlt(tester, AudioPreset.standard), isFalse);

      // … und die Musik läuft ununterbrochen weiter (kein Neustart der App,
      // kein Stopp/Neustart der Schleife).
      expect(backend.callsOf('startLoop'), hasLength(1));
      expect(backend.callsOf('stopLoop'), isEmpty);
      expect(backend.callsOf('pauseLoop'), isEmpty);

      // Sofort wirksam: der nächste Klang im selben App-Lauf kommt bereits
      // mit dem Effekt-Pegel des Kindergarten-Modus (Puzzle-Teil einrasten).
      await schliesseTonEinstellungen(tester);
      // Das Puzzle öffnen wie ein Kind: Karte „Puzzeln“ auf dem Home-Screen.
      await oeffnePuzzle(tester);
      final game = spielVon(tester);
      await zieheTeilZuSlot(tester, game, 0, 0);
      final klang = backend.plays.single;
      expect(klang.asset, AudioService.snapAsset);
      expect(
        klang.volume,
        closeTo(
          AudioPreset.kindergarten.effektGain * AudioService.effectVolume,
          0.001,
        ),
        reason:
            'Nach dem Preset-Wechsel muss der nächste Effekt sofort gedämpft '
            'kommen – ohne App-Neustart',
      );

      // App schließen und erneut öffnen (neue App-Instanz, gleicher
      // Preset-Speicher wie auf dem Gerät): das Preset bleibt gespeichert.
      final nachNeustart = RecordingSoundBackend();
      await tester.pumpWidget(
        LernolinoApp(
          key: const ValueKey<String>('app-neustart'),
          soundBackend: nachNeustart,
          presetStore: store,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      erwarteHomeScreen(tester);
      expect(
        nachNeustart.callsOf('startLoop'),
        hasLength(1),
        reason: 'Nach dem Neustart startet die Musik wieder',
      );
      await oeffnePuzzle(tester);
      await zieheTeilZuSlot(tester, spielVon(tester), 0, 0);
      expect(
        nachNeustart.plays.single.volume,
        closeTo(
          AudioPreset.kindergarten.effektGain * AudioService.effectVolume,
          0.001,
        ),
        reason:
            'Das gewählte Preset muss den App-Neustart überdauern – der '
            'erste Effekt nach dem Öffnen ist weiter gedämpft',
      );
    },
  );

  testWidgets(
    'N9-2: Der Kindergarten-Modus senkt nur die Effektlautstärke – die Musik '
    'bleibt unberührt hörbar (getrennte Kanäle)',
    (tester) async {
      await starteAppMitTon(tester);

      // Musik vollständig eingeblendet: hörbar leise im Hintergrund.
      final musikPegelVorher = backend.loopVolume;
      expect(
        musikPegelVorher,
        closeTo(zielMusikPegel, 0.001),
        reason: 'Vorbedingung: Musik ist auf ihrem Zielpegel',
      );

      // Referenzklang im Standard-Preset: Puzzle öffnen, Teil einrasten.
      await oeffnePuzzle(tester);
      final game = spielVon(tester);
      await zieheTeilZuSlot(tester, game, 0, 0);
      final effektVorher = backend.plays
          .singleWhere((call) => call.asset == AudioService.snapAsset)
          .volume!;

      // Preset wechseln – nur Effekte dürfen gedämpft werden.
      await oeffneTonEinstellungen(tester);
      await tester.tap(find.text(AudioPreset.kindergarten.titel));
      await tester.pump(const Duration(milliseconds: 150));
      await schliesseTonEinstellungen(tester);
      await tester.pump(const Duration(milliseconds: 500));

      // Musik-Kanal: unverändert – läuft weiter, kein Stopp/Neustart, Pegel
      // bleibt auf demselben Ziel (nichts wurde weggeblendet).
      expect(backend.callsOf('startLoop'), hasLength(1));
      expect(backend.callsOf('stopLoop'), isEmpty);
      expect(
        backend.loopVolume,
        closeTo(musikPegelVorher, 0.005),
        reason:
            'Der Musik-Pegel darf sich im Kindergarten-Modus nicht ändern '
            '(getrennte Kanalgruppen)',
      );

      // Effekt-Kanal: derselbe Klang ist jetzt deutlich leiser – gesenkt,
      // aber nicht stummgeschaltet.
      await zieheTeilZuSlot(tester, game, 1, 1);
      final effektNachher = backend.plays
          .lastWhere((call) => call.asset == AudioService.snapAsset)
          .volume!;
      expect(
        effektNachher,
        lessThan(0.8 * effektVorher),
        reason:
            'Effekte müssen im Kindergarten-Modus deutlich leiser sein '
            '(vorher $effektVorher, nachher $effektNachher)',
      );
      expect(
        effektNachher,
        greaterThan(0.0),
        reason:
            'Der Kindergarten-Modus senkt die Effekte – er schaltet sie '
            'nicht ab',
      );
    },
  );

  testWidgets(
    'N9-3: Sound-Übergänge blenden sanft ein und aus statt hart zu '
    'schalten – Start, Stopp und Szenenwechsel; die bestehenden Klänge '
    'funktionieren unverändert weiter',
    (tester) async {
      await starteAppMitTon(tester);

      // Start: leise beginnen und stufenweise hochblenden (kein harter
      // Volle-Pegel-Einsatz).
      final start = backend.callsOf('startLoop').single;
      expect(
        start.volume,
        0.0,
        reason: 'Die Musik muss leise starten und einblenden',
      );
      final blendeHoch = backend.callsOf('setLoopVolume')
          .map((call) => call.volume!)
          .toList();
      expect(
        blendeHoch.length,
        greaterThanOrEqualTo(4),
        reason: 'Einblenden muss über Zwischenschritte laufen',
      );
      expect(blendeHoch.first, lessThan(0.5 * zielMusikPegel));
      for (var i = 1; i < blendeHoch.length; i++) {
        expect(blendeHoch[i], greaterThan(blendeHoch[i - 1]));
      }
      expect(blendeHoch.last, closeTo(zielMusikPegel, 0.001));

      // Szenenwechsel (Reiter wechseln): die Musik läuft durch, ohne neuen
      // Schleifen-Start und ohne Stopp.
      await wechsleReiter(tester, 'Stickerbuch');
      await wechsleReiter(tester, 'Puzzeln');
      expect(backend.callsOf('startLoop'), hasLength(1));
      expect(backend.callsOf('stopLoop'), isEmpty);

      // Bestehende Klänge kommen unverändert durch den Bus: Einrast-Ton bei
      // richtiger Ablage, weicher Klang bei Fehlablage.
      final game = spielVon(tester);
      await zieheTeilZuSlot(tester, game, 0, 0);
      await zieheTeilZuSlot(tester, game, 1, 8);
      expect(
        backend.plays
            .where((call) => call.asset == AudioService.snapAsset)
            .single
            .volume,
        closeTo(AudioPreset.standard.effektGain * AudioService.effectVolume,
            0.001),
      );
      expect(
        backend.plays.singleWhere((call) => call.asset == AudioService.wrongAsset),
        isNotNull,
        reason: 'Der Fehl-Klang muss weiterhin ertönen',
      );

      // Stopp (Schalter „aus“): erst abblenden, dann stoppen – kein harter
      // Schnitt im selben Moment.
      await tester.tap(lautstaerkeKnopf());
      await tester.pump(const Duration(milliseconds: 80));
      expect(
        backend.callsOf('stopLoop'),
        isEmpty,
        reason: 'Direkt nach dem Tipp darf die Musik noch nicht hart gestoppt sein',
      );
      final blendeRunter = backend.callsOf('setLoopVolume')
          .map((call) => call.volume!)
          .toList();
      expect(
        blendeRunter.last,
        lessThan(blendeHoch.last),
        reason: 'Beim Ausschalten muss der Pegel bereits sinken',
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(backend.callsOf('stopLoop'), hasLength(1));
      expect(
        backend.callsOf('setLoopVolume').last.volume,
        closeTo(0.0, 0.001),
        reason: 'Gestoppt wird erst, wenn die Musik heruntergeblendet ist',
      );

      // Wieder einschalten: leise starten und neu einblenden (kein Schnitt).
      await tester.tap(lautstaerkeKnopf());
      await tester.pump(const Duration(milliseconds: 500));
      expect(backend.callsOf('startLoop'), hasLength(2));
      expect(
        backend.callsOf('startLoop').last.volume,
        0.0,
        reason: 'Auch der Wiederstart muss leise beginnen',
      );
      expect(backend.loopVolume, closeTo(zielMusikPegel, 0.001));
      // Und der nächste Klang läuft wieder ganz normal.
      await zieheTeilZuSlot(tester, spielVon(tester), 2, 2);
      expect(
        backend.plays
            .lastWhere((call) => call.asset == AudioService.snapAsset)
            .asset,
        AudioService.snapAsset,
      );
    },
  );
}
