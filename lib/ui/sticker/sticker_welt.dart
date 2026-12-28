import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File, FileSystemException;

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart'
    show getApplicationSupportDirectory;

import '../../fehlerberichte/fehler_melder.dart';
import '../../fehlerberichte/sentry_optionen.dart'
    show bereinigeWeltUndGeschlechtsText;
import '../../welten/sticker_welt.dart';
import '../../welten/welt_zustand.dart';

export '../../welten/sticker_welt.dart'
    show InMemoryStickerWeltStore, StickerWelt, StickerWeltStore;
export '../../welten/welt_zustand.dart' show WeltFehlerMelder, WeltZustand;

/// Kompatibilitäts-Alias für bestehende Aufrufer: der Zustand der gewählten
/// Sticker-Welt liegt zentral in [WeltZustand].
typedef StickerWeltController = WeltZustand;

/// Datei-Ablage (Alt-Store aus v1.5.0): `sticker_welt.json` mit dem Feld `welt`
/// im App-Support-Verzeichnis. Produktiv speichert die App die Welt seit
/// Issue #38 AP1 in der drift/SQLite-Datenbank (`DriftStickerWeltStore` in
/// `lib/data/welt_wahl.dart`).
///
/// Abgefangene Datei- und Lesefehler werden an [fehlerMelder] gemeldet (AP3)
/// und laufen weiter – ohne Welt-/Geschlechtsangabe: Ein Lesefehler kann den
/// Dateiinhalt enthalten, deshalb wird er vor der Meldung bereinigt.
class FileStickerWeltStore implements StickerWeltStore {
  FileStickerWeltStore({
    Future<Directory> Function()? verzeichnis,
    WeltFehlerMelder? fehlerMelder,
  }) : _verzeichnis = verzeichnis ?? getApplicationSupportDirectory,
       _fehlerMelder = fehlerMelder ?? meldeGefangenenFehler;

  static const String dateiName = 'sticker_welt.json';

  final Future<Directory> Function() _verzeichnis;
  final WeltFehlerMelder _fehlerMelder;

  StickerWelt? _gelesen;

  @override
  StickerWelt? get sofort => _gelesen;

  Future<File?> _datei() async {
    try {
      final ordner = await _verzeichnis();
      return File('${ordner.path}/$dateiName');
    } on Object catch (fehler, stackTrace) {
      _fehlerMelder(_bereinigeFehler(fehler), stackTrace);
      return null;
    }
  }

  @override
  Future<StickerWelt?> read() async {
    final datei = await _datei();
    if (datei == null) return null;
    try {
      if (!await datei.exists()) return _gelesen = null;
      final roh = jsonDecode(await datei.readAsString());
      final schluessel = roh is Map<String, Object?> ? roh['welt'] : null;
      return _gelesen = StickerWelt.ausSchluessel(
        schluessel is String ? schluessel : null,
      );
    } on Exception catch (fehler, stackTrace) {
      _fehlerMelder(_bereinigeFehler(fehler), stackTrace);
      return _gelesen = null;
    }
  }

  @override
  Future<void> write(StickerWelt welt) async {
    _gelesen = welt;
    final datei = await _datei();
    if (datei == null) return;
    try {
      await datei.writeAsString(
        jsonEncode(<String, Object?>{'welt': welt.schluessel}),
        flush: true,
      );
    } on FileSystemException catch (fehler, stackTrace) {
      // Schreibfehler: Wahl gilt für diese Sitzung, überlebt nur nicht.
      _fehlerMelder(_bereinigeFehler(fehler), stackTrace);
    }
  }

  /// Entfernt Welt-/Geschlechtsbegriffe aus dem Fehlertext (wie
  /// `WeltZustand`): Der bereinigte Text ersetzt den Fehler, wenn er sich
  /// unterscheidet; der Stacktrace bleibt der des Ursprungs.
  Object _bereinigeFehler(Object fehler) {
    final text = '$fehler';
    final bereinigt = bereinigeWeltUndGeschlechtsText(text);
    return bereinigt == text ? fehler : StateError(bereinigt);
  }
}

/// Stellt [WeltZustand] (`StickerWeltController`) über dem Navigator bereit;
/// Screens und Eltern-Bereich lesen ihn über [StickerWeltScope.maybeOf] bzw.
/// [StickerWeltScope.weltVon].
class StickerWeltScope extends InheritedNotifier<WeltZustand> {
  const StickerWeltScope({
    super.key,
    required WeltZustand controller,
    required super.child,
  }) : super(notifier: controller);

  static WeltZustand? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<StickerWeltScope>()
      ?.notifier;

  /// Gewählte Welt an dieser Stelle des Baums; `null` = noch keine gewählt
  /// oder kein Scope.
  static StickerWelt? weltVon(BuildContext context) => maybeOf(context)?.wert;
}
