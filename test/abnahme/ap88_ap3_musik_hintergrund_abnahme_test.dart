import 'dart:async' show Completer;

import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/audio/audio_preset_store.dart';
import 'package:lernolino/audio/audio_scope.dart';
import 'package:lernolino/audio/audio_service.dart';
import 'package:lernolino/audio/audioplayers_backend.dart';
import 'package:lernolino/audio/musik_player.dart';
import 'package:lernolino/audio/presets.dart';
import 'package:lernolino/audio/sound_backend.dart';
import 'package:lernolino/audio/tone_settings.dart';
import 'package:lernolino/main.dart';
import 'package:material_ui/material_ui.dart';

import '../golden/golden_helfer.dart';
import 'abnahme_helfer.dart';
import 'spiel_ablauf_helfer.dart';

/// Abnahme AP3 (Issue #88 „Musik stoppt im Hintergrund, Musikstart wird
/// abgebrochen“).
///
/// Akzeptanzkriterien der Spezifikation:
/// 6. „Wechselt die App bei laufender Musik in den Hintergrund, ist die Musik
///    danach pausiert und spielt nicht weiter.“
/// 7. „Wechselt die App, während der Musikstart läuft, in den Hintergrund, wird
///    der Start abgebrochen: Das Aufrufprotokoll zeigt die tatsächliche
///    Reihenfolge startLoop dann pauseLoop, danach ist die Musik pausiert
///    (Reihenfolge wird geprüft, nicht nur die Anzahl der Aufrufe).“
///
/// Alle Tests starten die echte App-Wurzel (`LernolinoApp` aus `main.dart`) in
/// den Tablet-Zielgrößen (Fire HD 10: 600×960 dp, Lenovo M10 Plus: 800×1280
/// dp). Einen Lautsprecher gibt es in der Testumgebung nicht – „hören“ kann
/// der Test nur, was der Audio-Dienst dem Gerät befiehlt. Deshalb läuft die
/// echte Kette der App (AudioService → AudioBus → Produktiv-Backend
/// `AudioplayersBackend`); nur der rohe Spieler des Plugins ist ein Fake, der
/// jeden Spieler-Aufruf aufzeichnet. Geprüft wird das Aufrufprotokoll am
/// Backend (startLoop, pauseLoop, setLoopVolume, stopLoop, resumeLoop) in
/// Reihenfolge, das Protokoll am Spieler (setSource, resume, pause) und ob die
/// Schleife am Ende läuft (`istAktiv`). Der Hintergrundwechsel läuft wie auf
/// Android über die Lifecycle-Kette (`inactive` → `hidden` → `paused`) mit
/// 120 s ohne einen einzigen Frame; die Rückkehr über `hidden` → `inactive` →
/// `resumed`.
///
/// Die Schriften Fredoka und Nunito werden geladen, damit Text und Ziffern auf
/// den gespeicherten Bildschirmfotos lesbar sind.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(ladeBilderbuchSchriften);

  /// Musik-Zielpegel im Standard-Preset (0,30 × 0,8 = 0,24) – so laut steht
  /// die Musik, wenn sie „läuft“.
  final double zielMusikPegel =
      (AudioService.bgmVolume * AudioPreset.standard.musikGain)
          .clamp(0.0, 1.0)
          .toDouble();

  /// Setzt den App-Lifecycle nach dem Test zuverlässig zurück auf `resumed`,
  /// damit nachfolgende Tests nie in `paused` starten.
  void resetLifecycle(WidgetTester tester) {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
  }

  /// Schickt die App wie auf Android in den Hintergrund (Home-Taste):
  /// `inactive` → `hidden` → `paused`.
  Future<void> inHintergrund(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
  }

  /// Kehrt wie auf Android zurück: `hidden` → `inactive` → `resumed`; die
  /// Einblende-Zeit der Musik ist vorbei.
  Future<void> inVordergrund(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// 120 s im Hintergrund, ohne einen einzigen Frame.
  Future<void> langeImHintergrund(WidgetTester tester) =>
      tester.binding.delayed(const Duration(seconds: 120));

  /// Der Audio-Dienst der laufenden App.
  AudioService musikDienst(WidgetTester tester) =>
      tester.widget<AudioScope>(find.byType(AudioScope)).notifier!;

  /// Startet die echte App-Wurzel in der Zielgröße [groesse] mit dem
  /// aufzeichnenden Backend; der Home-Screen ist sichtbar, die Musik hat
  /// nach dem ersten Frame begonnen.
  Future<void> starteApp(
    WidgetTester tester,
    Size groesse,
    SoundBackend backend, {
    AudioPresetStore? store,
  }) async {
    stelleGroesseEin(tester, groesse);
    await tester.pumpWidget(
      LernolinoApp(
        key: UniqueKey(),
        soundBackend: backend,
        presetStore: store,
        schatzSeed: spielSeed,
        marktSeed: spielSeed,
        duellSeed: spielSeed,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    erwarteHomeScreen(tester);
  }

  /// Das Protokoll der Musik-Schleife ohne die Blenden-Schritte
  /// (`setLoopVolume`): das Einblenden nach einem Start gehört zum laufenden
  /// Start dazu – geprüft wird die Reihenfolge von startLoop, pauseLoop,
  /// stopLoop und resumeLoop.
  List<String> ohneBlende(_AufzeichnendesBackend backend) =>
      backend.protokoll.where((aufruf) => aufruf != 'setLoopVolume').toList();

  /// Die Musik läuft hörbar: der Spieler hat die Schleife gestartet (`resume`
  /// nach dem letzten `pause`), der Pegel steht auf dem Zielwert, das Backend
  /// meldet die Schleife als aktiv.
  void erwarteMusikLaeuft(
    _AufzeichnendesBackend backend,
    _FakeMusikPlayer player, {
    required String zeitpunkt,
  }) {
    expect(
      player.protokoll.lastIndexOf('resume'),
      greaterThan(player.protokoll.lastIndexOf('pause')),
      reason: '$zeitpunkt: Der Spieler spielt die Schleife.',
    );
    expect(
      player.pegel.last,
      closeTo(zielMusikPegel, 0.001),
      reason: '$zeitpunkt: Die Musik ist auf ihrem Zielpegel eingeblendet.',
    );
    expect(backend.istAktiv, isTrue, reason: '$zeitpunkt: Die Musik läuft.');
  }

  /// Die Musik ist pausiert und spielt nicht weiter: `pause` ist der letzte
  /// Spieler-Aufruf, die Schleife ist nicht aktiv, kein `resume` nach dem
  /// `pause`.
  void erwarteMusikPausiert(
    _AufzeichnendesBackend backend,
    _FakeMusikPlayer player, {
    required String zeitpunkt,
  }) {
    expect(
      player.protokoll.last,
      'pause',
      reason: '$zeitpunkt: Der Spieler ist pausiert.',
    );
    expect(
      player.protokoll.lastIndexOf('resume'),
      lessThan(player.protokoll.lastIndexOf('pause')),
      reason: '$zeitpunkt: Nach der Pause spielt der Spieler nicht weiter.',
    );
    expect(
      backend.istAktiv,
      isFalse,
      reason: '$zeitpunkt: Die Musik läuft nicht weiter.',
    );
  }

  /// Dekodiert alle angezeigten Grafiken und speichert ein Bildschirmfoto
  /// nach `build/abnahme-bilder/` (kein Prüfkriterium).
  Future<void> foto(WidgetTester tester, String name) async {
    await ladeBilder(tester);
    await bildschirmfoto(tester, name);
  }

  testWidgets(
    'AP3-1: Musik läuft auf dem Home → Hintergrund (120 s ohne Frame): '
    'pausiert, kein Aufruf mehr an der Musik; Rückkehr startet sie neu '
    '(Kriterium 6, 800x1280)',
    (tester) async {
      resetLifecycle(tester);
      final player = _FakeMusikPlayer();
      final backend = _AufzeichnendesBackend(
        AudioplayersBackend(musikPlayer: player),
      );
      await starteApp(tester, grossGeraet, backend);

      // Vorbedingung: Die App ist offen, die Musik läuft – eingeblendet auf
      // dem Zielpegel.
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach dem App-Start');
      expect(ohneBlende(backend), ['startLoop']);
      final vorHintergrund = List<String>.of(backend.protokoll);
      expect(musikDienst(tester).musikPausiert, isFalse);
      await foto(tester, 'ap3-home-musik-laeuft-800x1280');

      // Der Nutzer drückt die Home-Taste.
      await inHintergrund(tester);
      expect(ohneBlende(backend), [
        'startLoop',
        'pauseLoop',
      ], reason: 'Der Hintergrundwechsel pausiert die laufende Musik.');
      expect(backend.protokoll.last, 'pauseLoop');
      erwarteMusikPausiert(backend, player, zeitpunkt: 'Direkt im Hintergrund');
      expect(musikDienst(tester).musikPausiert, isTrue);

      // Beliebig lange im Hintergrund (120 s, kein Frame): nichts spielt
      // weiter, kein Aufruf kommt an der Musik-Schleife.
      await langeImHintergrund(tester);
      await tester.pump();
      expect(backend.protokoll, [
        ...vorHintergrund,
        'pauseLoop',
      ], reason: 'Im Hintergrund kommt kein weiterer Aufruf an der Musik.');
      erwarteMusikPausiert(
        backend,
        player,
        zeitpunkt: 'Nach 120 s im Hintergrund',
      );
      expect(musikDienst(tester).musikPausiert, isTrue);

      // Rückkehr in den Vordergrund: Die Musik startet erneut (Anforderung 6)
      // – über einen neuen startLoop, hörbar auf dem Zielpegel.
      await inVordergrund(tester);
      expect(ohneBlende(backend), [
        'startLoop',
        'pauseLoop',
        'startLoop',
      ], reason: 'Nach der Rückkehr startet die Musik erneut (startLoop).');
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach der Rückkehr');
      expect(musikDienst(tester).musikPausiert, isFalse);
      expect(
        find.text('Was spielen wir heute?'),
        findsOneWidget,
        reason: 'Der Home-Screen steht nach der Rückkehr unverändert.',
      );
      await foto(tester, 'ap3-home-musik-nach-rueckkehr-800x1280');
    },
  );

  testWidgets(
    'AP3-1b: Kind spielt das Rechen-Duell mit laufender Musik → Hintergrund: '
    'pausiert; Rückkehr: Musik wieder an, Duell steht (Kriterium 6, 600x960)',
    (tester) async {
      resetLifecycle(tester);
      final player = _FakeMusikPlayer();
      final backend = _AufzeichnendesBackend(
        AudioplayersBackend(musikPlayer: player),
      );
      await starteApp(tester, kleinGeraet, backend);
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach dem App-Start');

      // Das Kind öffnet das Rechen-Duell über die Home-Karte; die Musik
      // läuft weiter (ein startLoop, kein Stopp).
      await oeffneDuell(tester);
      expect(ohneBlende(backend), ['startLoop']);
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Im Duell');
      final vorHintergrund = List<String>.of(backend.protokoll);
      await foto(tester, 'ap3-duell-musik-laeuft-600x960');

      // Home-Taste: Die Musik ist auch unter dem offenem Spiel pausiert.
      await inHintergrund(tester);
      expect(ohneBlende(backend), [
        'startLoop',
        'pauseLoop',
      ], reason: 'Der Hintergrundwechsel pausiert die Musik auch im Duell.');
      expect(backend.protokoll.last, 'pauseLoop');
      erwarteMusikPausiert(backend, player, zeitpunkt: 'Im Hintergrund');
      await langeImHintergrund(tester);
      await tester.pump();
      expect(backend.protokoll, [...vorHintergrund, 'pauseLoop']);
      erwarteMusikPausiert(
        backend,
        player,
        zeitpunkt: 'Nach 120 s im Hintergrund',
      );

      // Rückkehr: Musik wieder da, das Duell steht weiter im Bild.
      await inVordergrund(tester);
      expect(ohneBlende(backend), [
        'startLoop',
        'pauseLoop',
        'startLoop',
      ], reason: 'Nach der Rückkehr startet die Musik erneut.');
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach der Rückkehr');
      expect(duell().hitTestable(), findsOneWidget);
      expect(duellSpruch(), findsOneWidget);
    },
  );

  testWidgets(
    'AP3-1c: Die Musik blendet gerade ein (App gerade geöffnet) → Home-Taste: '
    'pausiert, kein Ton (auch nach 120 s); Rückkehr blendet neu ein '
    '(Kriterium 6, 600x960)',
    (tester) async {
      resetLifecycle(tester);
      final player = _FakeMusikPlayer();
      final backend = _AufzeichnendesBackend(
        AudioplayersBackend(musikPlayer: player),
      );
      stelleGroesseEin(tester, kleinGeraet);
      await tester.pumpWidget(
        LernolinoApp(
          key: UniqueKey(),
          soundBackend: backend,
          schatzSeed: spielSeed,
          marktSeed: spielSeed,
          duellSeed: spielSeed,
        ),
      );
      // Erster Frame: Der Home-Screen steht, die Musik hat begonnen
      // (startLoop ist beim Spieler angekommen, sie spielt leise) und blendet
      // über 320 ms ein. Der Nutzer drückt gleich die Home-Taste – mitten in
      // der Blende, drei Einblend-Schritte (120 ms) nach dem Start.
      await tester.pump();
      erwarteHomeScreen(tester);
      expect(backend.protokoll.first, 'startLoop');
      expect(player.protokoll, contains('resume'));
      expect(backend.istAktiv, isTrue, reason: 'Die Musik spielt (leise)');
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        backend.protokoll.where((aufruf) => aufruf == 'setLoopVolume'),
        hasLength(3),
        reason: 'Die Musik blendet gerade ein (drei Blenden-Schritte)',
      );
      expect(
        player.pegel.last,
        lessThan(zielMusikPegel),
        reason: 'Der Zielpegel ist noch nicht erreicht – die Blende läuft',
      );
      expect(musikDienst(tester).musikPausiert, isFalse);

      // Home-Taste mitten in der Einblende: Die Musik pausiert sofort.
      await inHintergrund(tester);
      expect(
        ohneBlende(backend),
        ['startLoop', 'pauseLoop'],
        reason: 'Der Hintergrundwechsel pausiert auch die einblendende Musik.',
      );
      expect(backend.istAktiv, isFalse, reason: 'Die Musik läuft nicht weiter');
      expect(musikDienst(tester).musikPausiert, isTrue);
      expect(
        player.protokoll.lastIndexOf('resume'),
        lessThan(player.protokoll.lastIndexOf('pause')),
        reason: 'Der Spieler ist pausiert und spielt nicht weiter.',
      );

      // Beliebig lange im Hintergrund (120 s, kein Frame): Die Blende läuft
      // am pausierten Spieler wirkungslos aus – aber nichts spielt weiter, kein
      // Start, kein resumeLoop, kein resume am Spieler.
      await langeImHintergrund(tester);
      await tester.pump();
      expect(
        ohneBlende(backend),
        ['startLoop', 'pauseLoop'],
        reason: 'Im Hintergrund kommt kein weiterer Start oder resumeLoop.',
      );
      expect(backend.istAktiv, isFalse, reason: 'Nach 120 s läuft nichts');
      expect(
        player.protokoll.lastIndexOf('resume'),
        lessThan(player.protokoll.lastIndexOf('pause')),
        reason: 'Nach 120 s hat der Spieler nicht wieder gespielt.',
      );
      expect(musikDienst(tester).musikPausiert, isTrue);

      // Rückkehr: Die Musik startet neu und ist auf dem Zielpegel hörbar.
      await inVordergrund(tester);
      expect(
        ohneBlende(backend),
        ['startLoop', 'pauseLoop', 'startLoop'],
        reason: 'Nach der Rückkehr startet die Musik erneut.',
      );
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach der Rückkehr');
      expect(musikDienst(tester).musikPausiert, isFalse);
      erwarteHomeScreen(tester);
      await foto(tester, 'ap3-home-musik-einblende-rueckkehr-600x960');
    },
  );

  testWidgets(
    'AP3-2: Der Musikstart lädt noch die Quelle → Hintergrund: Protokoll '
    '[startLoop, pauseLoop] in dieser Reihenfolge, nach dem Laden kein resume, '
    'pausiert; Rückkehr startet neu (Kriterium 7, 800x1280)',
    (tester) async {
      resetLifecycle(tester);
      final player = _FakeMusikPlayer()..ladenHaengt = true;
      final backend = _AufzeichnendesBackend(
        AudioplayersBackend(musikPlayer: player),
      );
      await starteApp(tester, grossGeraet, backend);

      // Der Start ist beim Spieler angekommen und lädt dort die Quelle –
      // gespielt wird noch nichts.
      expect(backend.protokoll, ['startLoop']);
      expect(player.protokoll.last, 'setSource');
      expect(player.haengendeQuellen, 1, reason: 'Die Quelle lädt noch');
      expect(player.protokoll, isNot(contains('resume')));
      expect(backend.istAktiv, isTrue, reason: 'Der Start der Schleife läuft');
      expect(musikDienst(tester).musikPausiert, isFalse);
      // (Kein eigenes Bild: Der Home-Screen sieht beim ladenden Start genau
      // so aus wie mit laufender Musik – „ap3-home-musik-laeuft“.)

      // Jetzt wechselt die App in den Hintergrund, während der Start läuft.
      await inHintergrund(tester);
      expect(
        backend.protokoll,
        ['startLoop', 'pauseLoop'],
        reason: 'Die tatsächliche Reihenfolge: erst startLoop, dann pauseLoop.',
      );
      expect(player.protokoll.last, 'pause');
      expect(
        backend.istAktiv,
        isFalse,
        reason: 'Der Start gilt als abgebrochen',
      );
      expect(musikDienst(tester).musikPausiert, isTrue);

      // Das Laden der Quelle kommt erst jetzt (im Hintergrund) zurück: Der
      // abgebrochene Start spielt nicht los – kein resume am Spieler, keine
      // Blende (setLoopVolume), kein resumeLoop.
      player.quelleFreigeben();
      player.ladenHaengt = false;
      await tester.pump(const Duration(seconds: 1));
      expect(backend.protokoll, [
        'startLoop',
        'pauseLoop',
      ], reason: 'Nach dem Laden folgt weder ein Blenden noch ein resumeLoop.');
      expect(player.protokoll, [
        'setReleaseModeLoop',
        'setVolume',
        'setSource',
        'pause',
      ], reason: 'Nach dem Laden wird der Spieler nicht gestartet.');
      erwarteMusikPausiert(
        backend,
        player,
        zeitpunkt: 'Nach dem Laden im Hintergrund',
      );
      expect(musikDienst(tester).musikPausiert, isTrue);

      // Auch nach beliebig langer Zeit bleibt alles pausiert.
      await langeImHintergrund(tester);
      await tester.pump();
      expect(backend.protokoll, ['startLoop', 'pauseLoop']);
      erwarteMusikPausiert(
        backend,
        player,
        zeitpunkt: 'Nach 120 s im Hintergrund',
      );

      // Rückkehr: Die Musik kommt über einen neuen startLoop in Gang.
      await inVordergrund(tester);
      expect(ohneBlende(backend), [
        'startLoop',
        'pauseLoop',
        'startLoop',
      ], reason: 'Die Rückkehr startet die Musik erneut.');
      erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach der Rückkehr');
      expect(musikDienst(tester).musikPausiert, isFalse);
    },
  );

  testWidgets('AP3-2b: Der Musikstart lädt noch den gespeicherten Ton-Stand → '
      'Hintergrund: Im Hintergrund kommt kein startLoop, pausiert; Rückkehr '
      'startet die Musik (Kriterium 7, 600x960)', (tester) async {
    resetLifecycle(tester);
    final player = _FakeMusikPlayer();
    final backend = _AufzeichnendesBackend(
      AudioplayersBackend(musikPlayer: player),
    );
    final store = _HaengenderStore();
    await starteApp(tester, kleinGeraet, backend, store: store);

    // Der Musikstart hat begonnen, hängt aber noch beim Laden des
    // gespeicherten Ton-Stands – der Spieler wurde noch nicht gestartet.
    expect(backend.protokoll, isEmpty, reason: 'Der Ton-Stand lädt noch');
    expect(player.protokoll, isEmpty);
    expect(musikDienst(tester).musikPausiert, isFalse);

    // Hintergrundwechsel, während der Start läuft.
    await inHintergrund(tester);
    expect(backend.protokoll, [
      'pauseLoop',
    ], reason: 'Der Hintergrundwechsel pausiert den Spieler in jedem Fall.');
    expect(backend.istAktiv, isFalse);
    expect(musikDienst(tester).musikPausiert, isTrue);

    // Das Laden kommt erst im Hintergrund zurück: kein startLoop – der
    // abgebrochene Start spielt nicht im Hintergrund los.
    store.ladenFreigeben();
    await tester.pump(const Duration(seconds: 1));
    expect(backend.protokoll, [
      'pauseLoop',
    ], reason: 'Der abgebrochene Start spielt im Hintergrund nicht los.');
    expect(player.protokoll, isNot(contains('resume')));
    expect(backend.istAktiv, isFalse);
    expect(musikDienst(tester).musikPausiert, isTrue);

    await langeImHintergrund(tester);
    await tester.pump();
    expect(backend.protokoll, ['pauseLoop']);
    expect(backend.istAktiv, isFalse);

    // Rückkehr: Jetzt erst startet die Musik – hörbar auf dem Zielpegel.
    await inVordergrund(tester);
    expect(ohneBlende(backend), [
      'pauseLoop',
      'startLoop',
    ], reason: 'Die Rückkehr startet die Musik (Ton-Stand ist geladen).');
    erwarteMusikLaeuft(backend, player, zeitpunkt: 'Nach der Rückkehr');
    expect(musikDienst(tester).musikPausiert, isFalse);
  });
}

/// Das Produktiv-Backend der App (`AudioplayersBackend`) mit aufzeichnender
/// Schnittstelle: Das Aufrufprotokoll der Musik-Schleife (startLoop,
/// setLoopVolume, stopLoop, pauseLoop, resumeLoop) entsteht hier in
/// Reihenfolge – so, wie der Audio-Dienst der App dem Gerät befiehlt. Die
/// Effekt-Spieler (`play`, `preload`) brauchen das Plugin und sind hier ohne
/// Wirkung; die Musik-Schleife läuft durch die echte Abbruchlogik des
/// Produktiv-Backends.
class _AufzeichnendesBackend implements SoundBackend {
  _AufzeichnendesBackend(this._innen);

  final AudioplayersBackend _innen;

  /// Aufrufprotokoll der Musik-Schleife in Reihenfolge.
  final List<String> protokoll = <String>[];

  @override
  Future<void> startLoop(String asset, {required double volume}) {
    protokoll.add('startLoop');
    return _innen.startLoop(asset, volume: volume);
  }

  @override
  Future<void> setLoopVolume(double volume) {
    protokoll.add('setLoopVolume');
    return _innen.setLoopVolume(volume);
  }

  @override
  Future<void> stopLoop() {
    protokoll.add('stopLoop');
    return _innen.stopLoop();
  }

  @override
  Future<void> pauseLoop() {
    protokoll.add('pauseLoop');
    return _innen.pauseLoop();
  }

  @override
  Future<void> resumeLoop() {
    protokoll.add('resumeLoop');
    return _innen.resumeLoop();
  }

  @override
  bool get istAktiv => _innen.istAktiv;

  @override
  Future<void> play(String asset, {required double volume}) async {}

  @override
  Future<void> preload(List<String> assets) async {}
}

/// Fake des rohen Schleifen-Spielers (statt `AudioPlayer` des Plugins): zeichnet
/// jeden Aufruf auf. Mit [ladenHaengt] lässt `setSource` hängen, bis
/// [quelleFreigeben] – der Geräte-Fall „die Quelle lädt noch, als die App in
/// den Hintergrund geht“.
class _FakeMusikPlayer implements MusikPlayer {
  /// Spieler-Aufrufe in Reihenfolge.
  final List<String> protokoll = <String>[];

  /// Jeder am Spieler gesetzte Pegel, in Reihenfolge.
  final List<double> pegel = <double>[];

  final List<Completer<void>> _quellen = <Completer<void>>[];

  /// `setSource` hängt (bis [quelleFreigeben]).
  bool ladenHaengt = false;

  int get haengendeQuellen => _quellen.length;

  @override
  Future<void> setReleaseModeLoop() async =>
      protokoll.add('setReleaseModeLoop');

  @override
  Future<void> setVolume(double volume) async {
    protokoll.add('setVolume');
    pegel.add(volume);
  }

  @override
  Future<void> setSource(String asset) {
    protokoll.add('setSource');
    if (!ladenHaengt) return Future<void>.value();
    final completer = Completer<void>();
    _quellen.add(completer);
    return completer.future;
  }

  @override
  Future<void> resume() async => protokoll.add('resume');

  @override
  Future<void> pause() async => protokoll.add('pause');

  @override
  Future<void> stop() async => protokoll.add('stop');

  /// Lässt alle hängenden Quellen fertig laden.
  void quelleFreigeben() {
    for (final completer in _quellen) {
      completer.complete();
    }
    _quellen.clear();
  }
}

/// Ton-Speicher, dessen `readSettings` hängt, bis [ladenFreigeben] – der
/// Musikstart der App wartet auf den gespeicherten Ton-Stand.
class _HaengenderStore extends InMemoryAudioPresetStore {
  final Completer<void> _laden = Completer<void>();
  bool _haengt = true;

  @override
  Future<ToneSettings> readSettings() async {
    if (_haengt) await _laden.future;
    return super.readSettings();
  }

  /// Lässt das Laden fertig werden.
  void ladenFreigeben() {
    _haengt = false;
    _laden.complete();
  }
}
