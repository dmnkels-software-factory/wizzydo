/// Die beiden Sticker-Sammelwelten (Issue #38, AP1): Prinzessinnen (Mädchen)
/// oder Fahrzeuge (Jungen).
///
/// Gespeichert wird ausschließlich die gewählte Welt – nie das Geschlecht
/// (Datenschutz, Anforderung 4).
enum StickerWelt {
  prinzessinnen('prinzessinnen', 'Prinzessinnen'),
  fahrzeuge('fahrzeuge', 'Fahrzeuge');

  const StickerWelt(this.schluessel, this.titel);

  /// Stabiler Schlüssel in der lokalen Datenbank (`welt_wahl.welt`) und Keys.
  final String schluessel;

  /// Anzeigename für den Eltern-Bereich (Kinderscreens zeigen keinen Lesetext).
  final String titel;

  /// Welt aus dem gespeicherten Schlüssel; `null` bei unbekanntem oder leerem
  /// Wert.
  static StickerWelt? ausSchluessel(String? schluessel) {
    for (final welt in StickerWelt.values) {
      if (welt.schluessel == schluessel) return welt;
    }
    return null;
  }
}

/// Lokale Ablage der gewählten Sticker-Welt.
///
/// Produktiv liegt dahinter die lokale drift/SQLite-Datenbank
/// (`DriftStickerWeltStore` in `lib/data/welt_wahl.dart`); Tests können
/// [InMemoryStickerWeltStore] injizieren.
abstract class StickerWeltStore {
  /// Schon bekannte Welt ohne Warten auf die Ablage; `null` = noch nicht
  /// geladen oder noch nicht gewählt.
  StickerWelt? get sofort;

  /// Zuletzt gespeicherte Welt; `null` = noch nicht gewählt (erster Start oder
  /// bestehender Spielstand ohne Wahl).
  Future<StickerWelt?> read();

  /// Speichert [welt] dauerhaft lokal auf dem Gerät.
  Future<void> write(StickerWelt welt);
}

/// Reine In-Memory-Ablage für Unit- und Widget-Tests.
///
/// [initial] `null` entspricht einem ersten Start ohne gespeicherte Wahl.
class InMemoryStickerWeltStore implements StickerWeltStore {
  InMemoryStickerWeltStore({StickerWelt? initial}) : _welt = initial;

  StickerWelt? _welt;

  @override
  StickerWelt? get sofort => _welt;

  @override
  Future<StickerWelt?> read() async => _welt;

  @override
  Future<void> write(StickerWelt welt) async => _welt = welt;
}
