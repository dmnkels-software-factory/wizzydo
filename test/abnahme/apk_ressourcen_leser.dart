/// Minimaler Leser für die Android-Ressourcen eines APK, so wie der Launcher
/// das Adaptive Icon auflöst: kompiliertes AndroidXML (ResXMLTree) und die
/// Ressourcentabelle `resources.arsc` (ResTable).
///
/// Reiner Dart-Code ohne SDK (wie `tool/apk_zip.dart`), damit der Abnahmetest
/// am echten Artefakt prüfen kann, welches **Hintergrund-Drawable** das
/// Adaptive Icon tatsächlich trägt – seit Issue #44 ist das eine
/// Farbressource (`@color/ic_launcher_background`), die nur in
/// `resources.arsc` lebt und keine eigene Datei unter `res/` mehr hat.
library;

import 'dart:typed_data';

int _u16(Uint8List b, int o) => b[o] | (b[o + 1] << 8);
int _u32(Uint8List b, int o) =>
    b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);

// Chunk-Typen (ResChunk_header::type).
const int _stringPool = 0x0001;
const int _tabelle = 0x0002;
const int _paket = 0x0200;
const int _typChunk = 0x0201;
const int _xmlStartElement = 0x0102;

// ResTable_type::flags.
const int _flagSparse = 0x01;
const int _flagOffset16 = 0x02;

// ResTable_entry::flags.
const int _flagKomplex = 0x0001;

// Res_value::dataType.
const int _typReference = 0x01;
const int _typString = 0x03;
const int _typColorArgb8 = 0x1c;
const int _typColorRgb8 = 0x1d;
const int _typColorArgb4 = 0x1e;
const int _typColorRgb4 = 0x1f;

const int _keinEintrag = 0xFFFFFFFF;

/// Ein Eintrag der Ressourcentabelle (eine Resource-ID).
class RessourcenEintrag {
  const RessourcenEintrag({
    required this.id,
    required this.typ,
    required this.schluessel,
    this.dataType,
    this.data,
    this.komplex = false,
  });

  /// Resource-ID, z. B. `0x7f0b0001`.
  final int id;

  /// Ressourcentyp, z. B. `color`, `mipmap`, `drawable`.
  final String typ;

  /// Schlüssel (Name) der Ressource, z. B. `ic_launcher_background`.
  final String schluessel;

  /// Datentyp des einfachen Werts (`Res_value::dataType`); `null` bei
  /// zusammengesetzten Einträgen (Bags).
  final int? dataType;

  /// Rohwert des einfachen Werts (`Res_value::data`); `null` bei Bags.
  final int? data;

  /// Wahr für zusammen-gesetzte Einträge (z. B. `@mipmap/ic_launcher_foreground`
  /// mit seinen Dichte-Varianten).
  final bool komplex;

  /// RGB-Wert (0xRRGGBB) eines Farb-Eintrags, sonst `null`.
  int? get rgb {
    if (dataType == null || data == null) return null;
    switch (dataType) {
      case _typColorArgb8:
      case _typColorRgb8:
        return data! & 0xFFFFFF;
      case _typColorArgb4:
      case _typColorRgb4:
        // 4-Bit-Kanäle auf 8 Bit strecken.
        int strecke(int nibble) => (nibble << 4) | nibble;
        return (strecke((data! >> 8) & 0xF) << 16) |
            (strecke((data! >> 4) & 0xF) << 8) |
            strecke(data! & 0xF);
      default:
        return null;
    }
  }

  @override
  String toString() =>
      '0x${id.toRadixString(16)} $typ/$schluessel'
      '${dataType == null ? '' : ' (Typ 0x${dataType!.toRadixString(16)}, Wert 0x${data!.toRadixString(16)})'}'
      '${komplex ? ' [Bag]' : ''}';
}

/// String-Pool (ResStringPool) an [start] in [b].
class StringPool {
  StringPool._(this.strings);

  final List<String> strings;

  factory StringPool.an(Uint8List b, int start) {
    if (start + 28 > b.length) {
      throw FormatException('String-Pool außerhalb der Datei (Offset $start).');
    }
    final typ = _u16(b, start);
    if (typ != _stringPool) {
      throw FormatException(
        'Kein String-Pool an Offset $start (Typ 0x${typ.toRadixString(16)}).',
      );
    }
    final anzahl = _u32(b, start + 8);
    final flags = _u32(b, start + 16);
    final datenStart = _u32(b, start + 20);
    final utf8 = (flags & 0x100) != 0;
    final ergebnis = <String>[];
    for (var i = 0; i < anzahl; i++) {
      final offset = _u32(b, start + 28 + i * 4);
      var q = start + datenStart + offset;
      if (utf8) {
        int laenge8() {
          final erste = b[q];
          if (erste & 0x80 != 0) {
            final wert = ((erste & 0x7f) << 8) | b[q + 1];
            q += 2;
            return wert;
          }
          q += 1;
          return erste;
        }

        laenge8(); // Zeichenzahl (unbenutzt).
        final byteLaenge = laenge8();
        if (q + byteLaenge > b.length) break;
        ergebnis.add(String.fromCharCodes(b.sublist(q, q + byteLaenge)));
      } else {
        var n = _u16(b, q);
        if (n & 0x8000 != 0) {
          n = ((n & 0x7fff) << 16) | _u16(b, q + 2);
          q += 4;
        } else {
          q += 2;
        }
        final units = <int>[
          for (var k = 0; k < n && q + k * 2 + 2 <= b.length; k++)
            _u16(b, q + k * 2),
        ];
        ergebnis.add(String.fromCharCodes(units));
      }
    }
    return StringPool._(ergebnis);
  }
}

/// Liest alle Einträge der Ressourcentabelle (`resources.arsc`) –
/// Resource-ID → Eintrag. Farb-Einträge tragen ihren RGB-Wert in
/// [RessourcenEintrag.rgb].
///
/// Wirft bei Sparse-Tabellen (ResTable_type mit FLAG_SPARSE), die hier nicht
/// vorkommen (`android.enableResourceOptimizations=false` im Bau).
Map<int, RessourcenEintrag> leseRessourcenTabelle(Uint8List arsc) {
  if (arsc.length < 12 || _u16(arsc, 0) != _tabelle) {
    throw const FormatException('Keine Ressourcentabelle (ResTable).');
  }
  final headerGroesse = _u16(arsc, 2);
  final gesamt = _u32(arsc, 4);
  final ergebnis = <int, RessourcenEintrag>{};

  var pos = headerGroesse;
  while (pos + 8 <= gesamt && pos + 8 <= arsc.length) {
    final typ = _u16(arsc, pos);
    final chunkGroesse = _u32(arsc, pos + 4);
    if (chunkGroesse < 8 || pos + chunkGroesse > arsc.length) break;
    if (typ == _paket) {
      final paketHeader = _u16(arsc, pos + 2);
      final paketId = _u32(arsc, pos + 8);
      final typStrings = _u32(arsc, pos + 268);
      final schluesselStrings = _u32(arsc, pos + 276);
      final typPool = StringPool.an(arsc, pos + typStrings);
      final schluesselPool = StringPool.an(arsc, pos + schluesselStrings);

      var p = pos + paketHeader;
      while (p + 8 <= pos + chunkGroesse) {
        final t = _u16(arsc, p);
        final cg = _u32(arsc, p + 4);
        if (cg < 8 || p + cg > pos + chunkGroesse) break;
        if (t == _typChunk) {
          final typeHeader = _u16(arsc, p + 2);
          final typeId = arsc[p + 8];
          final flags = arsc[p + 9];
          final anzahl = _u32(arsc, p + 12);
          final eintraegeStart = _u32(arsc, p + 16);
          final typeName = typeId >= 1 && typeId - 1 < typPool.strings.length
              ? typPool.strings[typeId - 1]
              : '?';
          if (flags & _flagSparse != 0) {
            throw FormatException(
              'ResTable_type $typeName ist sparse (FLAG_SPARSE) – wird nicht '
              'unterstützt.',
            );
          }
          final offset16 = flags & _flagOffset16 != 0;
          for (var e = 0; e < anzahl; e++) {
            final eintragOffset = offset16
                ? _u16(arsc, p + typeHeader + e * 2) * 4
                : _u32(arsc, p + typeHeader + e * 4);
            if (eintragOffset == _keinEintrag) continue;
            final ep = p + eintraegeStart + eintragOffset;
            if (ep + 8 > arsc.length) break;
            final eintragGroesse = _u16(arsc, ep);
            final eintragFlags = _u16(arsc, ep + 2);
            final schluesselIdx = _u32(arsc, ep + 4);
            final komplex = eintragFlags & _flagKomplex != 0;
            int? dataType;
            int? data;
            if (!komplex) {
              final vp = ep + eintragGroesse;
              dataType = arsc[vp + 3];
              data = _u32(arsc, vp + 4);
            }
            final id = (paketId << 24) | (typeId << 16) | e;
            ergebnis[id] = RessourcenEintrag(
              id: id,
              typ: typeName,
              schluessel: schluesselIdx < schluesselPool.strings.length
                  ? schluesselPool.strings[schluesselIdx]
                  : '?',
              dataType: dataType,
              data: data,
              komplex: komplex,
            );
          }
        }
        p += cg;
      }
    }
    pos += chunkGroesse;
  }
  return ergebnis;
}

/// Resource-Verweis eines Attributs in einem kompilierten AndroidXML.
class XmlAttribut {
  const XmlAttribut({
    required this.element,
    required this.name,
    this.resource,
    this.text,
  });

  final String element;
  final String name;

  /// Resource-ID bei `@…`-Verweisen (TYPE_REFERENCE), sonst `null`.
  final int? resource;

  /// Roher Textwert, wenn die Ressource ein String ist, sonst `null`.
  final String? text;
}

/// Liest das Attribut [attribut] (z. B. `drawable`) des Elements [element]
/// (z. B. `background` oder `inset`) aus dem **kompilierten** XML eines APK –
/// so wie der Launcher es liest. Liefert `null`, wenn Element oder Attribut
/// fehlen.
XmlAttribut? leseXmlAttribut(Uint8List xml, String element, String attribut) {
  if (xml.length < 8 || _u16(xml, 0) != 0x0003) {
    throw const FormatException('Kein kompiliertes AndroidXML (ResXMLTree).');
  }
  final headerGroesse = _u16(xml, 2);
  final gesamt = _u32(xml, 4);
  final pool = StringPool.an(xml, headerGroesse);

  var pos = headerGroesse;
  while (pos + 8 <= gesamt && pos + 8 <= xml.length) {
    final t = _u16(xml, pos);
    final hs = _u16(xml, pos + 2);
    final cs = _u32(xml, pos + 4);
    if (cs < 8 || pos + cs > xml.length) break;
    if (t == _xmlStartElement) {
      final ext = pos + hs;
      final nameIdx = _u32(xml, ext + 4);
      final name = nameIdx < pool.strings.length ? pool.strings[nameIdx] : '';
      if (name == element) {
        final attrStart = _u16(xml, ext + 8);
        final attrSize = _u16(xml, ext + 10);
        final attrCount = _u16(xml, ext + 12);
        for (var i = 0; i < attrCount; i++) {
          final a = ext + attrStart + i * attrSize;
          if (a + 20 > xml.length) break;
          final nameAttrIdx = _u32(xml, a + 4);
          final roh = _u32(xml, a + 8);
          final dataType = xml[a + 15];
          final data = _u32(xml, a + 16);
          final attrName = nameAttrIdx < pool.strings.length
              ? pool.strings[nameAttrIdx]
              : '';
          if (attrName != attribut) continue;
          return XmlAttribut(
            element: element,
            name: attribut,
            resource: dataType == _typReference ? data : null,
            text:
                dataType == _typString &&
                    roh != _keinEintrag &&
                    roh < pool.strings.length
                ? pool.strings[roh]
                : null,
          );
        }
        return null;
      }
    }
    pos += cs;
  }
  return null;
}

/// Löst einen Resource-Verweis aus dem kompilierten XML über die
/// Ressourcentabelle auf – der Weg des Launchers von
/// `<background android:drawable="@color/…"/>` bis zum Farbwert.
RessourcenEintrag? loeseXmlRessource(
  Uint8List xml,
  String element,
  String attribut,
  Map<int, RessourcenEintrag> tabelle,
) {
  final attributWert = leseXmlAttribut(xml, element, attribut);
  final id = attributWert?.resource;
  if (id == null) return null;
  return tabelle[id];
}

/// Farbwert als Hex-Text `#RRGGBB`.
String rgbAlsHex(int rgb) =>
    '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
