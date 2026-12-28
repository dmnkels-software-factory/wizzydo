import 'dart:io';

/// Läuft der Code gerade unter `flutter test`?
///
/// `flutter test` setzt die Umgebungsvariable `FLUTTER_TEST` – der offizielle
/// Nachfolger des in Flutter 3.50 entfernten `kTestingMode`.
///
/// Im Test-Betrieb lädt [MotiveAssets] die Motiv-PNGs synchron in Dart statt
/// über die Engine: Asset-Decoding der Engine läuft unter der Fake-Async-
/// Umgebung von Widget-Tests nicht an. Die echten Assets (Existenz, Größe,
/// Dekodierung) prüft `test/assets_test.dart` in jedem Lauf.
bool get isRunningInTest => Platform.environment.containsKey('FLUTTER_TEST');
