import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lernolino/core/pause/app_bottom_sheet.dart';
import 'package:lernolino/core/pause/pausen_scope.dart';
import 'package:lernolino/core/pause/pausen_steuerung.dart';

/// Tests des Sheet-Einstiegs (Issue #88 AP1, Entwurf Abschnitt 2): Ein offenes
/// modales Bottom-Sheet meldet den Pausengrund Bottom-Sheet an der
/// Pausensteuerung – über [AppBottomSheet.zeigen] (Tiefenzähler, `finally`)
/// und über den [PausenNavigatorBeobachter] auch für fremde
/// `showModalBottomSheet`-Aufrufe. Geschlossen wird per Knopf, Tipp daneben
/// oder Zurück-Taste (`maybePop`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PausenSteuerung steuerung;

  setUp(() => steuerung = PausenSteuerung());
  tearDown(() => steuerung.dispose());

  /// Kleine App mit Scope und Beobachter: ein Knopf öffnet [oeffnen] als
  /// Sheet über dem Bildschirm.
  Future<void> pumpeApp(
    WidgetTester tester,
    Future<void> Function(BuildContext context) oeffnen, {
    bool mitScope = true,
    bool mitBeobachter = true,
  }) async {
    Widget home = Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            key: const ValueKey<String>('oeffnen'),
            onPressed: () => oeffnen(context),
            child: const Text('öffnen'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: <NavigatorObserver>[
          if (mitBeobachter) PausenNavigatorBeobachter(steuerung),
        ],
        builder: (context, child) => mitScope
            ? PausenScope(steuerung: steuerung, child: child ?? home)
            : child ?? home,
        home: home,
      ),
    );
    await tester.pump();
  }

  Future<void> oeffneSheet(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('oeffnen')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> schliesseTop(WidgetTester tester) async {
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('AppBottomSheet.zeigen: Grund Bottom-Sheet solange offen, '
      'weg nach dem Schließen', (tester) async {
    await pumpeApp(
      tester,
      (context) => AppBottomSheet.zeigen<void>(
        context,
        builder: (_) => const SizedBox(height: 200, child: Text('Sheet')),
      ),
    );
    expect(steuerung.pausiert, isFalse);

    await oeffneSheet(tester);
    expect(find.text('Sheet'), findsOneWidget);
    expect(steuerung.pausiert, isTrue);
    expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});

    await schliesseTop(tester);
    expect(find.text('Sheet'), findsNothing);
    expect(steuerung.pausiert, isFalse);
    expect(steuerung.aktiveGruende, isEmpty);
  });

  testWidgets('Fremdes showModalBottomSheet: der Navigator-Beobachter zählt es, '
      'Zurück-Taste (maybePop) hebt den Grund auf', (tester) async {
    await pumpeApp(
      tester,
      (context) => showModalBottomSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 200, child: Text('roh')),
      ),
    );
    await oeffneSheet(tester);
    expect(find.text('roh'), findsOneWidget);
    expect(steuerung.pausiert, isTrue,
        reason: 'Auch ein Sheet ohne AppBottomSheet.zeigen pausiert');
    expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('roh'), findsNothing);
    expect(steuerung.pausiert, isFalse);
  });

  testWidgets('Tipp neben das Sheet schließt es und hebt den Grund auf',
      (tester) async {
    await pumpeApp(
      tester,
      (context) => AppBottomSheet.zeigen<void>(
        context,
        builder: (_) => const SizedBox(height: 200, child: Text('Sheet')),
      ),
    );
    await oeffneSheet(tester);
    expect(steuerung.pausiert, isTrue);

    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sheet'), findsNothing);
    expect(steuerung.pausiert, isFalse);
  });

  testWidgets('Verschachtelte Sheets: erst das letzte Schließen hebt den Grund auf',
      (tester) async {
    await pumpeApp(
      tester,
      (context) => AppBottomSheet.zeigen<void>(
        context,
        builder: (sheetContext) => SizedBox(
          height: 300,
          child: Column(
            children: <Widget>[
              const Text('äußeres'),
              TextButton(
                key: const ValueKey<String>('inneres'),
                onPressed: () => AppBottomSheet.zeigen<void>(
                  sheetContext,
                  builder: (_) => const SizedBox(
                    height: 200,
                    child: Text('inneres'),
                  ),
                ),
                child: const Text('inneres öffnen'),
              ),
            ],
          ),
        ),
      ),
    );
    await oeffneSheet(tester);
    expect(steuerung.aktiveGruende, {PausenGrund.bottomSheet});

    await tester.tap(find.byKey(const ValueKey<String>('inneres')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('inneres'), findsOneWidget);
    expect(steuerung.pausiert, isTrue);

    await schliesseTop(tester);
    expect(find.text('inneres'), findsNothing);
    expect(find.text('äußeres'), findsOneWidget);
    expect(steuerung.pausiert, isTrue, reason: 'Das äußere Sheet ist noch offen');

    await schliesseTop(tester);
    expect(find.text('äußeres'), findsNothing);
    expect(steuerung.pausiert, isFalse);
    expect(steuerung.aktiveGruende, isEmpty);
  });

  testWidgets('Ohne PausenScope und Beobachter öffnet AppBottomSheet.zeigen das '
      'Sheet einfach (nichts zu pausieren, kein Fehler)', (tester) async {
    await pumpeApp(
      tester,
      (context) => AppBottomSheet.zeigen<void>(
        context,
        builder: (_) => const SizedBox(height: 200, child: Text('Sheet')),
      ),
      mitScope: false,
      mitBeobachter: false,
    );
    await oeffneSheet(tester);
    expect(find.text('Sheet'), findsOneWidget);
    expect(steuerung.pausiert, isFalse);
    await schliesseTop(tester);
    expect(find.text('Sheet'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Andere Routen (Dialog, Seite) zählt der Beobachter nicht',
      (tester) async {
    await pumpeApp(
      tester,
      (context) => showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('Dialog')),
      ),
    );
    await oeffneSheet(tester);
    expect(find.text('Dialog'), findsOneWidget);
    expect(steuerung.pausiert, isFalse,
        reason: 'Ein Dialog ist kein Bottom-Sheet');
    await schliesseTop(tester);

    await pumpeApp(
      tester,
      (context) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Seite')),
        ),
      ),
    );
    await oeffneSheet(tester);
    expect(find.text('Seite'), findsOneWidget);
    expect(steuerung.pausiert, isFalse);
  });

  testWidgets('PausenScope.maybeOf liefert die Steuerung unter dem Scope', (
    tester,
  ) async {
    await pumpeApp(tester, (_) async {});
    final steuerungImScope = PausenScope.maybeOf(
      tester.element(find.byKey(const ValueKey<String>('oeffnen'))),
    );
    expect(steuerungImScope, same(steuerung));
  });
}
