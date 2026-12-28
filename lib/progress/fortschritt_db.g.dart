// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fortschritt_db.dart';

// ignore_for_file: type=lint
class $MetaEintraegeTable extends MetaEintraege
    with TableInfo<$MetaEintraegeTable, MetaEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MetaEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gespeichertAtMeta = const VerificationMeta(
    'gespeichertAt',
  );
  @override
  late final GeneratedColumn<DateTime> gespeichertAt =
      GeneratedColumn<DateTime>(
        'gespeichert_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [id, schemaVersion, gespeichertAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<MetaEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_schemaVersionMeta);
    }
    if (data.containsKey('gespeichert_at')) {
      context.handle(
        _gespeichertAtMeta,
        gespeichertAt.isAcceptableOrUnknown(
          data['gespeichert_at']!,
          _gespeichertAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_gespeichertAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MetaEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MetaEintraegeData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      gespeichertAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}gespeichert_at'],
      )!,
    );
  }

  @override
  $MetaEintraegeTable createAlias(String alias) {
    return $MetaEintraegeTable(attachedDatabase, alias);
  }
}

class MetaEintraegeData extends DataClass
    implements Insertable<MetaEintraegeData> {
  final int id;
  final int schemaVersion;
  final DateTime gespeichertAt;
  const MetaEintraegeData({
    required this.id,
    required this.schemaVersion,
    required this.gespeichertAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['schema_version'] = Variable<int>(schemaVersion);
    map['gespeichert_at'] = Variable<DateTime>(gespeichertAt);
    return map;
  }

  MetaEintraegeCompanion toCompanion(bool nullToAbsent) {
    return MetaEintraegeCompanion(
      id: Value(id),
      schemaVersion: Value(schemaVersion),
      gespeichertAt: Value(gespeichertAt),
    );
  }

  factory MetaEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MetaEintraegeData(
      id: serializer.fromJson<int>(json['id']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      gespeichertAt: serializer.fromJson<DateTime>(json['gespeichertAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'gespeichertAt': serializer.toJson<DateTime>(gespeichertAt),
    };
  }

  MetaEintraegeData copyWith({
    int? id,
    int? schemaVersion,
    DateTime? gespeichertAt,
  }) => MetaEintraegeData(
    id: id ?? this.id,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    gespeichertAt: gespeichertAt ?? this.gespeichertAt,
  );
  MetaEintraegeData copyWithCompanion(MetaEintraegeCompanion data) {
    return MetaEintraegeData(
      id: data.id.present ? data.id.value : this.id,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      gespeichertAt: data.gespeichertAt.present
          ? data.gespeichertAt.value
          : this.gespeichertAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MetaEintraegeData(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('gespeichertAt: $gespeichertAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, schemaVersion, gespeichertAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MetaEintraegeData &&
          other.id == this.id &&
          other.schemaVersion == this.schemaVersion &&
          other.gespeichertAt == this.gespeichertAt);
}

class MetaEintraegeCompanion extends UpdateCompanion<MetaEintraegeData> {
  final Value<int> id;
  final Value<int> schemaVersion;
  final Value<DateTime> gespeichertAt;
  const MetaEintraegeCompanion({
    this.id = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.gespeichertAt = const Value.absent(),
  });
  MetaEintraegeCompanion.insert({
    this.id = const Value.absent(),
    required int schemaVersion,
    required DateTime gespeichertAt,
  }) : schemaVersion = Value(schemaVersion),
       gespeichertAt = Value(gespeichertAt);
  static Insertable<MetaEintraegeData> custom({
    Expression<int>? id,
    Expression<int>? schemaVersion,
    Expression<DateTime>? gespeichertAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (gespeichertAt != null) 'gespeichert_at': gespeichertAt,
    });
  }

  MetaEintraegeCompanion copyWith({
    Value<int>? id,
    Value<int>? schemaVersion,
    Value<DateTime>? gespeichertAt,
  }) {
    return MetaEintraegeCompanion(
      id: id ?? this.id,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      gespeichertAt: gespeichertAt ?? this.gespeichertAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (gespeichertAt.present) {
      map['gespeichert_at'] = Variable<DateTime>(gespeichertAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MetaEintraegeCompanion(')
          ..write('id: $id, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('gespeichertAt: $gespeichertAt')
          ..write(')'))
        .toString();
  }
}

class $KinderEintraegeTable extends KinderEintraege
    with TableInfo<$KinderEintraegeTable, KinderEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KinderEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _xpMeta = const VerificationMeta('xp');
  @override
  late final GeneratedColumn<int> xp = GeneratedColumn<int>(
    'xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _muenzenMeta = const VerificationMeta(
    'muenzen',
  );
  @override
  late final GeneratedColumn<int> muenzen = GeneratedColumn<int>(
    'muenzen',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, xp, muenzen];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kinder';
  @override
  VerificationContext validateIntegrity(
    Insertable<KinderEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('xp')) {
      context.handle(_xpMeta, xp.isAcceptableOrUnknown(data['xp']!, _xpMeta));
    } else if (isInserting) {
      context.missing(_xpMeta);
    }
    if (data.containsKey('muenzen')) {
      context.handle(
        _muenzenMeta,
        muenzen.isAcceptableOrUnknown(data['muenzen']!, _muenzenMeta),
      );
    } else if (isInserting) {
      context.missing(_muenzenMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KinderEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KinderEintraegeData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      xp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}xp'],
      )!,
      muenzen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}muenzen'],
      )!,
    );
  }

  @override
  $KinderEintraegeTable createAlias(String alias) {
    return $KinderEintraegeTable(attachedDatabase, alias);
  }
}

class KinderEintraegeData extends DataClass
    implements Insertable<KinderEintraegeData> {
  final int id;
  final int xp;
  final int muenzen;
  const KinderEintraegeData({
    required this.id,
    required this.xp,
    required this.muenzen,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['xp'] = Variable<int>(xp);
    map['muenzen'] = Variable<int>(muenzen);
    return map;
  }

  KinderEintraegeCompanion toCompanion(bool nullToAbsent) {
    return KinderEintraegeCompanion(
      id: Value(id),
      xp: Value(xp),
      muenzen: Value(muenzen),
    );
  }

  factory KinderEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KinderEintraegeData(
      id: serializer.fromJson<int>(json['id']),
      xp: serializer.fromJson<int>(json['xp']),
      muenzen: serializer.fromJson<int>(json['muenzen']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'xp': serializer.toJson<int>(xp),
      'muenzen': serializer.toJson<int>(muenzen),
    };
  }

  KinderEintraegeData copyWith({int? id, int? xp, int? muenzen}) =>
      KinderEintraegeData(
        id: id ?? this.id,
        xp: xp ?? this.xp,
        muenzen: muenzen ?? this.muenzen,
      );
  KinderEintraegeData copyWithCompanion(KinderEintraegeCompanion data) {
    return KinderEintraegeData(
      id: data.id.present ? data.id.value : this.id,
      xp: data.xp.present ? data.xp.value : this.xp,
      muenzen: data.muenzen.present ? data.muenzen.value : this.muenzen,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KinderEintraegeData(')
          ..write('id: $id, ')
          ..write('xp: $xp, ')
          ..write('muenzen: $muenzen')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, xp, muenzen);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KinderEintraegeData &&
          other.id == this.id &&
          other.xp == this.xp &&
          other.muenzen == this.muenzen);
}

class KinderEintraegeCompanion extends UpdateCompanion<KinderEintraegeData> {
  final Value<int> id;
  final Value<int> xp;
  final Value<int> muenzen;
  const KinderEintraegeCompanion({
    this.id = const Value.absent(),
    this.xp = const Value.absent(),
    this.muenzen = const Value.absent(),
  });
  KinderEintraegeCompanion.insert({
    this.id = const Value.absent(),
    required int xp,
    required int muenzen,
  }) : xp = Value(xp),
       muenzen = Value(muenzen);
  static Insertable<KinderEintraegeData> custom({
    Expression<int>? id,
    Expression<int>? xp,
    Expression<int>? muenzen,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (xp != null) 'xp': xp,
      if (muenzen != null) 'muenzen': muenzen,
    });
  }

  KinderEintraegeCompanion copyWith({
    Value<int>? id,
    Value<int>? xp,
    Value<int>? muenzen,
  }) {
    return KinderEintraegeCompanion(
      id: id ?? this.id,
      xp: xp ?? this.xp,
      muenzen: muenzen ?? this.muenzen,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (xp.present) {
      map['xp'] = Variable<int>(xp.value);
    }
    if (muenzen.present) {
      map['muenzen'] = Variable<int>(muenzen.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KinderEintraegeCompanion(')
          ..write('id: $id, ')
          ..write('xp: $xp, ')
          ..write('muenzen: $muenzen')
          ..write(')'))
        .toString();
  }
}

class $StickerEintraegeTable extends StickerEintraege
    with TableInfo<$StickerEintraegeTable, StickerEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StickerEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindIdMeta = const VerificationMeta('kindId');
  @override
  late final GeneratedColumn<int> kindId = GeneratedColumn<int>(
    'kind_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kinder (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bereichMeta = const VerificationMeta(
    'bereich',
  );
  @override
  late final GeneratedColumn<String> bereich = GeneratedColumn<String>(
    'bereich',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _anzahlMeta = const VerificationMeta('anzahl');
  @override
  late final GeneratedColumn<int> anzahl = GeneratedColumn<int>(
    'anzahl',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kindId, bereich, anzahl];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sticker';
  @override
  VerificationContext validateIntegrity(
    Insertable<StickerEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind_id')) {
      context.handle(
        _kindIdMeta,
        kindId.isAcceptableOrUnknown(data['kind_id']!, _kindIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kindIdMeta);
    }
    if (data.containsKey('bereich')) {
      context.handle(
        _bereichMeta,
        bereich.isAcceptableOrUnknown(data['bereich']!, _bereichMeta),
      );
    } else if (isInserting) {
      context.missing(_bereichMeta);
    }
    if (data.containsKey('anzahl')) {
      context.handle(
        _anzahlMeta,
        anzahl.isAcceptableOrUnknown(data['anzahl']!, _anzahlMeta),
      );
    } else if (isInserting) {
      context.missing(_anzahlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kindId, bereich};
  @override
  StickerEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StickerEintraegeData(
      kindId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind_id'],
      )!,
      bereich: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bereich'],
      )!,
      anzahl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}anzahl'],
      )!,
    );
  }

  @override
  $StickerEintraegeTable createAlias(String alias) {
    return $StickerEintraegeTable(attachedDatabase, alias);
  }
}

class StickerEintraegeData extends DataClass
    implements Insertable<StickerEintraegeData> {
  final int kindId;
  final String bereich;
  final int anzahl;
  const StickerEintraegeData({
    required this.kindId,
    required this.bereich,
    required this.anzahl,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind_id'] = Variable<int>(kindId);
    map['bereich'] = Variable<String>(bereich);
    map['anzahl'] = Variable<int>(anzahl);
    return map;
  }

  StickerEintraegeCompanion toCompanion(bool nullToAbsent) {
    return StickerEintraegeCompanion(
      kindId: Value(kindId),
      bereich: Value(bereich),
      anzahl: Value(anzahl),
    );
  }

  factory StickerEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StickerEintraegeData(
      kindId: serializer.fromJson<int>(json['kindId']),
      bereich: serializer.fromJson<String>(json['bereich']),
      anzahl: serializer.fromJson<int>(json['anzahl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kindId': serializer.toJson<int>(kindId),
      'bereich': serializer.toJson<String>(bereich),
      'anzahl': serializer.toJson<int>(anzahl),
    };
  }

  StickerEintraegeData copyWith({int? kindId, String? bereich, int? anzahl}) =>
      StickerEintraegeData(
        kindId: kindId ?? this.kindId,
        bereich: bereich ?? this.bereich,
        anzahl: anzahl ?? this.anzahl,
      );
  StickerEintraegeData copyWithCompanion(StickerEintraegeCompanion data) {
    return StickerEintraegeData(
      kindId: data.kindId.present ? data.kindId.value : this.kindId,
      bereich: data.bereich.present ? data.bereich.value : this.bereich,
      anzahl: data.anzahl.present ? data.anzahl.value : this.anzahl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StickerEintraegeData(')
          ..write('kindId: $kindId, ')
          ..write('bereich: $bereich, ')
          ..write('anzahl: $anzahl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kindId, bereich, anzahl);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StickerEintraegeData &&
          other.kindId == this.kindId &&
          other.bereich == this.bereich &&
          other.anzahl == this.anzahl);
}

class StickerEintraegeCompanion extends UpdateCompanion<StickerEintraegeData> {
  final Value<int> kindId;
  final Value<String> bereich;
  final Value<int> anzahl;
  final Value<int> rowid;
  const StickerEintraegeCompanion({
    this.kindId = const Value.absent(),
    this.bereich = const Value.absent(),
    this.anzahl = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StickerEintraegeCompanion.insert({
    required int kindId,
    required String bereich,
    required int anzahl,
    this.rowid = const Value.absent(),
  }) : kindId = Value(kindId),
       bereich = Value(bereich),
       anzahl = Value(anzahl);
  static Insertable<StickerEintraegeData> custom({
    Expression<int>? kindId,
    Expression<String>? bereich,
    Expression<int>? anzahl,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kindId != null) 'kind_id': kindId,
      if (bereich != null) 'bereich': bereich,
      if (anzahl != null) 'anzahl': anzahl,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StickerEintraegeCompanion copyWith({
    Value<int>? kindId,
    Value<String>? bereich,
    Value<int>? anzahl,
    Value<int>? rowid,
  }) {
    return StickerEintraegeCompanion(
      kindId: kindId ?? this.kindId,
      bereich: bereich ?? this.bereich,
      anzahl: anzahl ?? this.anzahl,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kindId.present) {
      map['kind_id'] = Variable<int>(kindId.value);
    }
    if (bereich.present) {
      map['bereich'] = Variable<String>(bereich.value);
    }
    if (anzahl.present) {
      map['anzahl'] = Variable<int>(anzahl.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StickerEintraegeCompanion(')
          ..write('kindId: $kindId, ')
          ..write('bereich: $bereich, ')
          ..write('anzahl: $anzahl, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LigenEintraegeTable extends LigenEintraege
    with TableInfo<$LigenEintraegeTable, LigenEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LigenEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindIdMeta = const VerificationMeta('kindId');
  @override
  late final GeneratedColumn<int> kindId = GeneratedColumn<int>(
    'kind_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kinder (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _ligaIndexMeta = const VerificationMeta(
    'ligaIndex',
  );
  @override
  late final GeneratedColumn<int> ligaIndex = GeneratedColumn<int>(
    'liga_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _siegeMeta = const VerificationMeta('siege');
  @override
  late final GeneratedColumn<int> siege = GeneratedColumn<int>(
    'siege',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kindId, ligaIndex, name, siege];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ligen';
  @override
  VerificationContext validateIntegrity(
    Insertable<LigenEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind_id')) {
      context.handle(
        _kindIdMeta,
        kindId.isAcceptableOrUnknown(data['kind_id']!, _kindIdMeta),
      );
    }
    if (data.containsKey('liga_index')) {
      context.handle(
        _ligaIndexMeta,
        ligaIndex.isAcceptableOrUnknown(data['liga_index']!, _ligaIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_ligaIndexMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('siege')) {
      context.handle(
        _siegeMeta,
        siege.isAcceptableOrUnknown(data['siege']!, _siegeMeta),
      );
    } else if (isInserting) {
      context.missing(_siegeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kindId};
  @override
  LigenEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LigenEintraegeData(
      kindId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind_id'],
      )!,
      ligaIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}liga_index'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      siege: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}siege'],
      )!,
    );
  }

  @override
  $LigenEintraegeTable createAlias(String alias) {
    return $LigenEintraegeTable(attachedDatabase, alias);
  }
}

class LigenEintraegeData extends DataClass
    implements Insertable<LigenEintraegeData> {
  final int kindId;
  final int ligaIndex;
  final String name;
  final int siege;
  const LigenEintraegeData({
    required this.kindId,
    required this.ligaIndex,
    required this.name,
    required this.siege,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind_id'] = Variable<int>(kindId);
    map['liga_index'] = Variable<int>(ligaIndex);
    map['name'] = Variable<String>(name);
    map['siege'] = Variable<int>(siege);
    return map;
  }

  LigenEintraegeCompanion toCompanion(bool nullToAbsent) {
    return LigenEintraegeCompanion(
      kindId: Value(kindId),
      ligaIndex: Value(ligaIndex),
      name: Value(name),
      siege: Value(siege),
    );
  }

  factory LigenEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LigenEintraegeData(
      kindId: serializer.fromJson<int>(json['kindId']),
      ligaIndex: serializer.fromJson<int>(json['ligaIndex']),
      name: serializer.fromJson<String>(json['name']),
      siege: serializer.fromJson<int>(json['siege']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kindId': serializer.toJson<int>(kindId),
      'ligaIndex': serializer.toJson<int>(ligaIndex),
      'name': serializer.toJson<String>(name),
      'siege': serializer.toJson<int>(siege),
    };
  }

  LigenEintraegeData copyWith({
    int? kindId,
    int? ligaIndex,
    String? name,
    int? siege,
  }) => LigenEintraegeData(
    kindId: kindId ?? this.kindId,
    ligaIndex: ligaIndex ?? this.ligaIndex,
    name: name ?? this.name,
    siege: siege ?? this.siege,
  );
  LigenEintraegeData copyWithCompanion(LigenEintraegeCompanion data) {
    return LigenEintraegeData(
      kindId: data.kindId.present ? data.kindId.value : this.kindId,
      ligaIndex: data.ligaIndex.present ? data.ligaIndex.value : this.ligaIndex,
      name: data.name.present ? data.name.value : this.name,
      siege: data.siege.present ? data.siege.value : this.siege,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LigenEintraegeData(')
          ..write('kindId: $kindId, ')
          ..write('ligaIndex: $ligaIndex, ')
          ..write('name: $name, ')
          ..write('siege: $siege')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kindId, ligaIndex, name, siege);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LigenEintraegeData &&
          other.kindId == this.kindId &&
          other.ligaIndex == this.ligaIndex &&
          other.name == this.name &&
          other.siege == this.siege);
}

class LigenEintraegeCompanion extends UpdateCompanion<LigenEintraegeData> {
  final Value<int> kindId;
  final Value<int> ligaIndex;
  final Value<String> name;
  final Value<int> siege;
  const LigenEintraegeCompanion({
    this.kindId = const Value.absent(),
    this.ligaIndex = const Value.absent(),
    this.name = const Value.absent(),
    this.siege = const Value.absent(),
  });
  LigenEintraegeCompanion.insert({
    this.kindId = const Value.absent(),
    required int ligaIndex,
    required String name,
    required int siege,
  }) : ligaIndex = Value(ligaIndex),
       name = Value(name),
       siege = Value(siege);
  static Insertable<LigenEintraegeData> custom({
    Expression<int>? kindId,
    Expression<int>? ligaIndex,
    Expression<String>? name,
    Expression<int>? siege,
  }) {
    return RawValuesInsertable({
      if (kindId != null) 'kind_id': kindId,
      if (ligaIndex != null) 'liga_index': ligaIndex,
      if (name != null) 'name': name,
      if (siege != null) 'siege': siege,
    });
  }

  LigenEintraegeCompanion copyWith({
    Value<int>? kindId,
    Value<int>? ligaIndex,
    Value<String>? name,
    Value<int>? siege,
  }) {
    return LigenEintraegeCompanion(
      kindId: kindId ?? this.kindId,
      ligaIndex: ligaIndex ?? this.ligaIndex,
      name: name ?? this.name,
      siege: siege ?? this.siege,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kindId.present) {
      map['kind_id'] = Variable<int>(kindId.value);
    }
    if (ligaIndex.present) {
      map['liga_index'] = Variable<int>(ligaIndex.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (siege.present) {
      map['siege'] = Variable<int>(siege.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LigenEintraegeCompanion(')
          ..write('kindId: $kindId, ')
          ..write('ligaIndex: $ligaIndex, ')
          ..write('name: $name, ')
          ..write('siege: $siege')
          ..write(')'))
        .toString();
  }
}

class $UrkundenEintraegeTable extends UrkundenEintraege
    with TableInfo<$UrkundenEintraegeTable, UrkundenEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UrkundenEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindIdMeta = const VerificationMeta('kindId');
  @override
  late final GeneratedColumn<int> kindId = GeneratedColumn<int>(
    'kind_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kinder (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _typMeta = const VerificationMeta('typ');
  @override
  late final GeneratedColumn<String> typ = GeneratedColumn<String>(
    'typ',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kindId, typ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'urkunden';
  @override
  VerificationContext validateIntegrity(
    Insertable<UrkundenEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind_id')) {
      context.handle(
        _kindIdMeta,
        kindId.isAcceptableOrUnknown(data['kind_id']!, _kindIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kindIdMeta);
    }
    if (data.containsKey('typ')) {
      context.handle(
        _typMeta,
        typ.isAcceptableOrUnknown(data['typ']!, _typMeta),
      );
    } else if (isInserting) {
      context.missing(_typMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kindId, typ};
  @override
  UrkundenEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UrkundenEintraegeData(
      kindId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind_id'],
      )!,
      typ: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}typ'],
      )!,
    );
  }

  @override
  $UrkundenEintraegeTable createAlias(String alias) {
    return $UrkundenEintraegeTable(attachedDatabase, alias);
  }
}

class UrkundenEintraegeData extends DataClass
    implements Insertable<UrkundenEintraegeData> {
  final int kindId;
  final String typ;
  const UrkundenEintraegeData({required this.kindId, required this.typ});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind_id'] = Variable<int>(kindId);
    map['typ'] = Variable<String>(typ);
    return map;
  }

  UrkundenEintraegeCompanion toCompanion(bool nullToAbsent) {
    return UrkundenEintraegeCompanion(kindId: Value(kindId), typ: Value(typ));
  }

  factory UrkundenEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UrkundenEintraegeData(
      kindId: serializer.fromJson<int>(json['kindId']),
      typ: serializer.fromJson<String>(json['typ']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kindId': serializer.toJson<int>(kindId),
      'typ': serializer.toJson<String>(typ),
    };
  }

  UrkundenEintraegeData copyWith({int? kindId, String? typ}) =>
      UrkundenEintraegeData(
        kindId: kindId ?? this.kindId,
        typ: typ ?? this.typ,
      );
  UrkundenEintraegeData copyWithCompanion(UrkundenEintraegeCompanion data) {
    return UrkundenEintraegeData(
      kindId: data.kindId.present ? data.kindId.value : this.kindId,
      typ: data.typ.present ? data.typ.value : this.typ,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UrkundenEintraegeData(')
          ..write('kindId: $kindId, ')
          ..write('typ: $typ')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kindId, typ);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UrkundenEintraegeData &&
          other.kindId == this.kindId &&
          other.typ == this.typ);
}

class UrkundenEintraegeCompanion
    extends UpdateCompanion<UrkundenEintraegeData> {
  final Value<int> kindId;
  final Value<String> typ;
  final Value<int> rowid;
  const UrkundenEintraegeCompanion({
    this.kindId = const Value.absent(),
    this.typ = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UrkundenEintraegeCompanion.insert({
    required int kindId,
    required String typ,
    this.rowid = const Value.absent(),
  }) : kindId = Value(kindId),
       typ = Value(typ);
  static Insertable<UrkundenEintraegeData> custom({
    Expression<int>? kindId,
    Expression<String>? typ,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kindId != null) 'kind_id': kindId,
      if (typ != null) 'typ': typ,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UrkundenEintraegeCompanion copyWith({
    Value<int>? kindId,
    Value<String>? typ,
    Value<int>? rowid,
  }) {
    return UrkundenEintraegeCompanion(
      kindId: kindId ?? this.kindId,
      typ: typ ?? this.typ,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kindId.present) {
      map['kind_id'] = Variable<int>(kindId.value);
    }
    if (typ.present) {
      map['typ'] = Variable<String>(typ.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UrkundenEintraegeCompanion(')
          ..write('kindId: $kindId, ')
          ..write('typ: $typ, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LernstandEintraegeTable extends LernstandEintraege
    with TableInfo<$LernstandEintraegeTable, LernstandEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LernstandEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindIdMeta = const VerificationMeta('kindId');
  @override
  late final GeneratedColumn<int> kindId = GeneratedColumn<int>(
    'kind_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kinder (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bereichMeta = const VerificationMeta(
    'bereich',
  );
  @override
  late final GeneratedColumn<String> bereich = GeneratedColumn<String>(
    'bereich',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stufeMeta = const VerificationMeta('stufe');
  @override
  late final GeneratedColumn<int> stufe = GeneratedColumn<int>(
    'stufe',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fensterMeta = const VerificationMeta(
    'fenster',
  );
  @override
  late final GeneratedColumn<String> fenster = GeneratedColumn<String>(
    'fenster',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kindId, bereich, stufe, fenster];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lernstand';
  @override
  VerificationContext validateIntegrity(
    Insertable<LernstandEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind_id')) {
      context.handle(
        _kindIdMeta,
        kindId.isAcceptableOrUnknown(data['kind_id']!, _kindIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kindIdMeta);
    }
    if (data.containsKey('bereich')) {
      context.handle(
        _bereichMeta,
        bereich.isAcceptableOrUnknown(data['bereich']!, _bereichMeta),
      );
    } else if (isInserting) {
      context.missing(_bereichMeta);
    }
    if (data.containsKey('stufe')) {
      context.handle(
        _stufeMeta,
        stufe.isAcceptableOrUnknown(data['stufe']!, _stufeMeta),
      );
    } else if (isInserting) {
      context.missing(_stufeMeta);
    }
    if (data.containsKey('fenster')) {
      context.handle(
        _fensterMeta,
        fenster.isAcceptableOrUnknown(data['fenster']!, _fensterMeta),
      );
    } else if (isInserting) {
      context.missing(_fensterMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kindId, bereich};
  @override
  LernstandEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LernstandEintraegeData(
      kindId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind_id'],
      )!,
      bereich: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bereich'],
      )!,
      stufe: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stufe'],
      )!,
      fenster: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fenster'],
      )!,
    );
  }

  @override
  $LernstandEintraegeTable createAlias(String alias) {
    return $LernstandEintraegeTable(attachedDatabase, alias);
  }
}

class LernstandEintraegeData extends DataClass
    implements Insertable<LernstandEintraegeData> {
  final int kindId;
  final String bereich;
  final int stufe;
  final String fenster;
  const LernstandEintraegeData({
    required this.kindId,
    required this.bereich,
    required this.stufe,
    required this.fenster,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind_id'] = Variable<int>(kindId);
    map['bereich'] = Variable<String>(bereich);
    map['stufe'] = Variable<int>(stufe);
    map['fenster'] = Variable<String>(fenster);
    return map;
  }

  LernstandEintraegeCompanion toCompanion(bool nullToAbsent) {
    return LernstandEintraegeCompanion(
      kindId: Value(kindId),
      bereich: Value(bereich),
      stufe: Value(stufe),
      fenster: Value(fenster),
    );
  }

  factory LernstandEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LernstandEintraegeData(
      kindId: serializer.fromJson<int>(json['kindId']),
      bereich: serializer.fromJson<String>(json['bereich']),
      stufe: serializer.fromJson<int>(json['stufe']),
      fenster: serializer.fromJson<String>(json['fenster']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kindId': serializer.toJson<int>(kindId),
      'bereich': serializer.toJson<String>(bereich),
      'stufe': serializer.toJson<int>(stufe),
      'fenster': serializer.toJson<String>(fenster),
    };
  }

  LernstandEintraegeData copyWith({
    int? kindId,
    String? bereich,
    int? stufe,
    String? fenster,
  }) => LernstandEintraegeData(
    kindId: kindId ?? this.kindId,
    bereich: bereich ?? this.bereich,
    stufe: stufe ?? this.stufe,
    fenster: fenster ?? this.fenster,
  );
  LernstandEintraegeData copyWithCompanion(LernstandEintraegeCompanion data) {
    return LernstandEintraegeData(
      kindId: data.kindId.present ? data.kindId.value : this.kindId,
      bereich: data.bereich.present ? data.bereich.value : this.bereich,
      stufe: data.stufe.present ? data.stufe.value : this.stufe,
      fenster: data.fenster.present ? data.fenster.value : this.fenster,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LernstandEintraegeData(')
          ..write('kindId: $kindId, ')
          ..write('bereich: $bereich, ')
          ..write('stufe: $stufe, ')
          ..write('fenster: $fenster')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kindId, bereich, stufe, fenster);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LernstandEintraegeData &&
          other.kindId == this.kindId &&
          other.bereich == this.bereich &&
          other.stufe == this.stufe &&
          other.fenster == this.fenster);
}

class LernstandEintraegeCompanion
    extends UpdateCompanion<LernstandEintraegeData> {
  final Value<int> kindId;
  final Value<String> bereich;
  final Value<int> stufe;
  final Value<String> fenster;
  final Value<int> rowid;
  const LernstandEintraegeCompanion({
    this.kindId = const Value.absent(),
    this.bereich = const Value.absent(),
    this.stufe = const Value.absent(),
    this.fenster = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LernstandEintraegeCompanion.insert({
    required int kindId,
    required String bereich,
    required int stufe,
    required String fenster,
    this.rowid = const Value.absent(),
  }) : kindId = Value(kindId),
       bereich = Value(bereich),
       stufe = Value(stufe),
       fenster = Value(fenster);
  static Insertable<LernstandEintraegeData> custom({
    Expression<int>? kindId,
    Expression<String>? bereich,
    Expression<int>? stufe,
    Expression<String>? fenster,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kindId != null) 'kind_id': kindId,
      if (bereich != null) 'bereich': bereich,
      if (stufe != null) 'stufe': stufe,
      if (fenster != null) 'fenster': fenster,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LernstandEintraegeCompanion copyWith({
    Value<int>? kindId,
    Value<String>? bereich,
    Value<int>? stufe,
    Value<String>? fenster,
    Value<int>? rowid,
  }) {
    return LernstandEintraegeCompanion(
      kindId: kindId ?? this.kindId,
      bereich: bereich ?? this.bereich,
      stufe: stufe ?? this.stufe,
      fenster: fenster ?? this.fenster,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kindId.present) {
      map['kind_id'] = Variable<int>(kindId.value);
    }
    if (bereich.present) {
      map['bereich'] = Variable<String>(bereich.value);
    }
    if (stufe.present) {
      map['stufe'] = Variable<int>(stufe.value);
    }
    if (fenster.present) {
      map['fenster'] = Variable<String>(fenster.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LernstandEintraegeCompanion(')
          ..write('kindId: $kindId, ')
          ..write('bereich: $bereich, ')
          ..write('stufe: $stufe, ')
          ..write('fenster: $fenster, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WeltWahlEintraegeTable extends WeltWahlEintraege
    with TableInfo<$WeltWahlEintraegeTable, WeltWahlEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeltWahlEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weltMeta = const VerificationMeta('welt');
  @override
  late final GeneratedColumn<String> welt = GeneratedColumn<String>(
    'welt',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, welt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'welt_wahl';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeltWahlEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('welt')) {
      context.handle(
        _weltMeta,
        welt.isAcceptableOrUnknown(data['welt']!, _weltMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeltWahlEintraegeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeltWahlEintraegeData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      welt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}welt'],
      ),
    );
  }

  @override
  $WeltWahlEintraegeTable createAlias(String alias) {
    return $WeltWahlEintraegeTable(attachedDatabase, alias);
  }
}

class WeltWahlEintraegeData extends DataClass
    implements Insertable<WeltWahlEintraegeData> {
  final int id;
  final String? welt;
  const WeltWahlEintraegeData({required this.id, this.welt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || welt != null) {
      map['welt'] = Variable<String>(welt);
    }
    return map;
  }

  WeltWahlEintraegeCompanion toCompanion(bool nullToAbsent) {
    return WeltWahlEintraegeCompanion(
      id: Value(id),
      welt: welt == null && nullToAbsent ? const Value.absent() : Value(welt),
    );
  }

  factory WeltWahlEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeltWahlEintraegeData(
      id: serializer.fromJson<int>(json['id']),
      welt: serializer.fromJson<String?>(json['welt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'welt': serializer.toJson<String?>(welt),
    };
  }

  WeltWahlEintraegeData copyWith({
    int? id,
    Value<String?> welt = const Value.absent(),
  }) => WeltWahlEintraegeData(
    id: id ?? this.id,
    welt: welt.present ? welt.value : this.welt,
  );
  WeltWahlEintraegeData copyWithCompanion(WeltWahlEintraegeCompanion data) {
    return WeltWahlEintraegeData(
      id: data.id.present ? data.id.value : this.id,
      welt: data.welt.present ? data.welt.value : this.welt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeltWahlEintraegeData(')
          ..write('id: $id, ')
          ..write('welt: $welt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, welt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeltWahlEintraegeData &&
          other.id == this.id &&
          other.welt == this.welt);
}

class WeltWahlEintraegeCompanion
    extends UpdateCompanion<WeltWahlEintraegeData> {
  final Value<int> id;
  final Value<String?> welt;
  const WeltWahlEintraegeCompanion({
    this.id = const Value.absent(),
    this.welt = const Value.absent(),
  });
  WeltWahlEintraegeCompanion.insert({
    this.id = const Value.absent(),
    this.welt = const Value.absent(),
  });
  static Insertable<WeltWahlEintraegeData> custom({
    Expression<int>? id,
    Expression<String>? welt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (welt != null) 'welt': welt,
    });
  }

  WeltWahlEintraegeCompanion copyWith({Value<int>? id, Value<String?>? welt}) {
    return WeltWahlEintraegeCompanion(
      id: id ?? this.id,
      welt: welt ?? this.welt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (welt.present) {
      map['welt'] = Variable<String>(welt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeltWahlEintraegeCompanion(')
          ..write('id: $id, ')
          ..write('welt: $welt')
          ..write(')'))
        .toString();
  }
}

class $StickerSlotEintraegeTable extends StickerSlotEintraege
    with TableInfo<$StickerSlotEintraegeTable, StickerSlotEintraegeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StickerSlotEintraegeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _kindIdMeta = const VerificationMeta('kindId');
  @override
  late final GeneratedColumn<int> kindId = GeneratedColumn<int>(
    'kind_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES kinder (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _slotIndexMeta = const VerificationMeta(
    'slotIndex',
  );
  @override
  late final GeneratedColumn<int> slotIndex = GeneratedColumn<int>(
    'slot_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [kindId, slotIndex];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sticker_slots';
  @override
  VerificationContext validateIntegrity(
    Insertable<StickerSlotEintraegeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('kind_id')) {
      context.handle(
        _kindIdMeta,
        kindId.isAcceptableOrUnknown(data['kind_id']!, _kindIdMeta),
      );
    } else if (isInserting) {
      context.missing(_kindIdMeta);
    }
    if (data.containsKey('slot_index')) {
      context.handle(
        _slotIndexMeta,
        slotIndex.isAcceptableOrUnknown(data['slot_index']!, _slotIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_slotIndexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {kindId, slotIndex};
  @override
  StickerSlotEintraegeData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StickerSlotEintraegeData(
      kindId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kind_id'],
      )!,
      slotIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot_index'],
      )!,
    );
  }

  @override
  $StickerSlotEintraegeTable createAlias(String alias) {
    return $StickerSlotEintraegeTable(attachedDatabase, alias);
  }
}

class StickerSlotEintraegeData extends DataClass
    implements Insertable<StickerSlotEintraegeData> {
  final int kindId;
  final int slotIndex;
  const StickerSlotEintraegeData({
    required this.kindId,
    required this.slotIndex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['kind_id'] = Variable<int>(kindId);
    map['slot_index'] = Variable<int>(slotIndex);
    return map;
  }

  StickerSlotEintraegeCompanion toCompanion(bool nullToAbsent) {
    return StickerSlotEintraegeCompanion(
      kindId: Value(kindId),
      slotIndex: Value(slotIndex),
    );
  }

  factory StickerSlotEintraegeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StickerSlotEintraegeData(
      kindId: serializer.fromJson<int>(json['kindId']),
      slotIndex: serializer.fromJson<int>(json['slotIndex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'kindId': serializer.toJson<int>(kindId),
      'slotIndex': serializer.toJson<int>(slotIndex),
    };
  }

  StickerSlotEintraegeData copyWith({int? kindId, int? slotIndex}) =>
      StickerSlotEintraegeData(
        kindId: kindId ?? this.kindId,
        slotIndex: slotIndex ?? this.slotIndex,
      );
  StickerSlotEintraegeData copyWithCompanion(
    StickerSlotEintraegeCompanion data,
  ) {
    return StickerSlotEintraegeData(
      kindId: data.kindId.present ? data.kindId.value : this.kindId,
      slotIndex: data.slotIndex.present ? data.slotIndex.value : this.slotIndex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StickerSlotEintraegeData(')
          ..write('kindId: $kindId, ')
          ..write('slotIndex: $slotIndex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(kindId, slotIndex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StickerSlotEintraegeData &&
          other.kindId == this.kindId &&
          other.slotIndex == this.slotIndex);
}

class StickerSlotEintraegeCompanion
    extends UpdateCompanion<StickerSlotEintraegeData> {
  final Value<int> kindId;
  final Value<int> slotIndex;
  final Value<int> rowid;
  const StickerSlotEintraegeCompanion({
    this.kindId = const Value.absent(),
    this.slotIndex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StickerSlotEintraegeCompanion.insert({
    required int kindId,
    required int slotIndex,
    this.rowid = const Value.absent(),
  }) : kindId = Value(kindId),
       slotIndex = Value(slotIndex);
  static Insertable<StickerSlotEintraegeData> custom({
    Expression<int>? kindId,
    Expression<int>? slotIndex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (kindId != null) 'kind_id': kindId,
      if (slotIndex != null) 'slot_index': slotIndex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StickerSlotEintraegeCompanion copyWith({
    Value<int>? kindId,
    Value<int>? slotIndex,
    Value<int>? rowid,
  }) {
    return StickerSlotEintraegeCompanion(
      kindId: kindId ?? this.kindId,
      slotIndex: slotIndex ?? this.slotIndex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (kindId.present) {
      map['kind_id'] = Variable<int>(kindId.value);
    }
    if (slotIndex.present) {
      map['slot_index'] = Variable<int>(slotIndex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StickerSlotEintraegeCompanion(')
          ..write('kindId: $kindId, ')
          ..write('slotIndex: $slotIndex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$FortschrittDb extends GeneratedDatabase {
  _$FortschrittDb(QueryExecutor e) : super(e);
  $FortschrittDbManager get managers => $FortschrittDbManager(this);
  late final $MetaEintraegeTable metaEintraege = $MetaEintraegeTable(this);
  late final $KinderEintraegeTable kinderEintraege = $KinderEintraegeTable(
    this,
  );
  late final $StickerEintraegeTable stickerEintraege = $StickerEintraegeTable(
    this,
  );
  late final $LigenEintraegeTable ligenEintraege = $LigenEintraegeTable(this);
  late final $UrkundenEintraegeTable urkundenEintraege =
      $UrkundenEintraegeTable(this);
  late final $LernstandEintraegeTable lernstandEintraege =
      $LernstandEintraegeTable(this);
  late final $WeltWahlEintraegeTable weltWahlEintraege =
      $WeltWahlEintraegeTable(this);
  late final $StickerSlotEintraegeTable stickerSlotEintraege =
      $StickerSlotEintraegeTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    metaEintraege,
    kinderEintraege,
    stickerEintraege,
    ligenEintraege,
    urkundenEintraege,
    lernstandEintraege,
    weltWahlEintraege,
    stickerSlotEintraege,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kinder',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sticker', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kinder',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('ligen', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kinder',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('urkunden', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kinder',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('lernstand', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'kinder',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sticker_slots', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$MetaEintraegeTableCreateCompanionBuilder =
    MetaEintraegeCompanion Function({
      Value<int> id,
      required int schemaVersion,
      required DateTime gespeichertAt,
    });
typedef $$MetaEintraegeTableUpdateCompanionBuilder =
    MetaEintraegeCompanion Function({
      Value<int> id,
      Value<int> schemaVersion,
      Value<DateTime> gespeichertAt,
    });

class $$MetaEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $MetaEintraegeTable> {
  $$MetaEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get gespeichertAt => $composableBuilder(
    column: $table.gespeichertAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MetaEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $MetaEintraegeTable> {
  $$MetaEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get gespeichertAt => $composableBuilder(
    column: $table.gespeichertAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MetaEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $MetaEintraegeTable> {
  $$MetaEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get gespeichertAt => $composableBuilder(
    column: $table.gespeichertAt,
    builder: (column) => column,
  );
}

class $$MetaEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $MetaEintraegeTable,
          MetaEintraegeData,
          $$MetaEintraegeTableFilterComposer,
          $$MetaEintraegeTableOrderingComposer,
          $$MetaEintraegeTableAnnotationComposer,
          $$MetaEintraegeTableCreateCompanionBuilder,
          $$MetaEintraegeTableUpdateCompanionBuilder,
          (
            MetaEintraegeData,
            BaseReferences<
              _$FortschrittDb,
              $MetaEintraegeTable,
              MetaEintraegeData
            >,
          ),
          MetaEintraegeData,
          PrefetchHooks Function()
        > {
  $$MetaEintraegeTableTableManager(
    _$FortschrittDb db,
    $MetaEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MetaEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MetaEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MetaEintraegeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<DateTime> gespeichertAt = const Value.absent(),
              }) => MetaEintraegeCompanion(
                id: id,
                schemaVersion: schemaVersion,
                gespeichertAt: gespeichertAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int schemaVersion,
                required DateTime gespeichertAt,
              }) => MetaEintraegeCompanion.insert(
                id: id,
                schemaVersion: schemaVersion,
                gespeichertAt: gespeichertAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MetaEintraegeTable, MetaEintraegeData>(table),
                  BaseReferences<
                    _$FortschrittDb,
                    $MetaEintraegeTable,
                    MetaEintraegeData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MetaEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $MetaEintraegeTable,
      MetaEintraegeData,
      $$MetaEintraegeTableFilterComposer,
      $$MetaEintraegeTableOrderingComposer,
      $$MetaEintraegeTableAnnotationComposer,
      $$MetaEintraegeTableCreateCompanionBuilder,
      $$MetaEintraegeTableUpdateCompanionBuilder,
      (
        MetaEintraegeData,
        BaseReferences<_$FortschrittDb, $MetaEintraegeTable, MetaEintraegeData>,
      ),
      MetaEintraegeData,
      PrefetchHooks Function()
    >;
typedef $$KinderEintraegeTableCreateCompanionBuilder =
    KinderEintraegeCompanion Function({
      Value<int> id,
      required int xp,
      required int muenzen,
    });
typedef $$KinderEintraegeTableUpdateCompanionBuilder =
    KinderEintraegeCompanion Function({
      Value<int> id,
      Value<int> xp,
      Value<int> muenzen,
    });

final class $$KinderEintraegeTableReferences
    extends
        BaseReferences<
          _$FortschrittDb,
          $KinderEintraegeTable,
          KinderEintraegeData
        > {
  $$KinderEintraegeTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$StickerEintraegeTable, List<StickerEintraegeData>>
  _stickerEintraegeRefsTable(_$FortschrittDb db) =>
      MultiTypedResultKey.fromTable(
        db.stickerEintraege,
        aliasName: 'kinder__id__sticker__kind_id',
      );

  $$StickerEintraegeTableProcessedTableManager get stickerEintraegeRefs {
    final manager = $$StickerEintraegeTableTableManager(
      $_db,
      $_db.stickerEintraege,
    ).filter((f) => f.kindId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _stickerEintraegeRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LigenEintraegeTable, List<LigenEintraegeData>>
  _ligenEintraegeRefsTable(_$FortschrittDb db) => MultiTypedResultKey.fromTable(
    db.ligenEintraege,
    aliasName: 'kinder__id__ligen__kind_id',
  );

  $$LigenEintraegeTableProcessedTableManager get ligenEintraegeRefs {
    final manager = $$LigenEintraegeTableTableManager(
      $_db,
      $_db.ligenEintraege,
    ).filter((f) => f.kindId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_ligenEintraegeRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $UrkundenEintraegeTable,
    List<UrkundenEintraegeData>
  >
  _urkundenEintraegeRefsTable(_$FortschrittDb db) =>
      MultiTypedResultKey.fromTable(
        db.urkundenEintraege,
        aliasName: 'kinder__id__urkunden__kind_id',
      );

  $$UrkundenEintraegeTableProcessedTableManager get urkundenEintraegeRefs {
    final manager = $$UrkundenEintraegeTableTableManager(
      $_db,
      $_db.urkundenEintraege,
    ).filter((f) => f.kindId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _urkundenEintraegeRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $LernstandEintraegeTable,
    List<LernstandEintraegeData>
  >
  _lernstandEintraegeRefsTable(_$FortschrittDb db) =>
      MultiTypedResultKey.fromTable(
        db.lernstandEintraege,
        aliasName: 'kinder__id__lernstand__kind_id',
      );

  $$LernstandEintraegeTableProcessedTableManager get lernstandEintraegeRefs {
    final manager = $$LernstandEintraegeTableTableManager(
      $_db,
      $_db.lernstandEintraege,
    ).filter((f) => f.kindId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _lernstandEintraegeRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $StickerSlotEintraegeTable,
    List<StickerSlotEintraegeData>
  >
  _stickerSlotEintraegeRefsTable(_$FortschrittDb db) =>
      MultiTypedResultKey.fromTable(
        db.stickerSlotEintraege,
        aliasName: 'kinder__id__sticker_slots__kind_id',
      );

  $$StickerSlotEintraegeTableProcessedTableManager
  get stickerSlotEintraegeRefs {
    final manager = $$StickerSlotEintraegeTableTableManager(
      $_db,
      $_db.stickerSlotEintraege,
    ).filter((f) => f.kindId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _stickerSlotEintraegeRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$KinderEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $KinderEintraegeTable> {
  $$KinderEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get xp => $composableBuilder(
    column: $table.xp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get muenzen => $composableBuilder(
    column: $table.muenzen,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> stickerEintraegeRefs(
    Expression<bool> Function($$StickerEintraegeTableFilterComposer f) f,
  ) {
    final $$StickerEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stickerEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StickerEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.stickerEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ligenEintraegeRefs(
    Expression<bool> Function($$LigenEintraegeTableFilterComposer f) f,
  ) {
    final $$LigenEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ligenEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LigenEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.ligenEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> urkundenEintraegeRefs(
    Expression<bool> Function($$UrkundenEintraegeTableFilterComposer f) f,
  ) {
    final $$UrkundenEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.urkundenEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UrkundenEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.urkundenEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> lernstandEintraegeRefs(
    Expression<bool> Function($$LernstandEintraegeTableFilterComposer f) f,
  ) {
    final $$LernstandEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lernstandEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LernstandEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.lernstandEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> stickerSlotEintraegeRefs(
    Expression<bool> Function($$StickerSlotEintraegeTableFilterComposer f) f,
  ) {
    final $$StickerSlotEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stickerSlotEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StickerSlotEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.stickerSlotEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$KinderEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $KinderEintraegeTable> {
  $$KinderEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get xp => $composableBuilder(
    column: $table.xp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get muenzen => $composableBuilder(
    column: $table.muenzen,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KinderEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $KinderEintraegeTable> {
  $$KinderEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get xp =>
      $composableBuilder(column: $table.xp, builder: (column) => column);

  GeneratedColumn<int> get muenzen =>
      $composableBuilder(column: $table.muenzen, builder: (column) => column);

  Expression<T> stickerEintraegeRefs<T extends Object>(
    Expression<T> Function($$StickerEintraegeTableAnnotationComposer a) f,
  ) {
    final $$StickerEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.stickerEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StickerEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.stickerEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ligenEintraegeRefs<T extends Object>(
    Expression<T> Function($$LigenEintraegeTableAnnotationComposer a) f,
  ) {
    final $$LigenEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ligenEintraege,
      getReferencedColumn: (t) => t.kindId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LigenEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.ligenEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> urkundenEintraegeRefs<T extends Object>(
    Expression<T> Function($$UrkundenEintraegeTableAnnotationComposer a) f,
  ) {
    final $$UrkundenEintraegeTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.urkundenEintraege,
          getReferencedColumn: (t) => t.kindId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$UrkundenEintraegeTableAnnotationComposer(
                $db: $db,
                $table: $db.urkundenEintraege,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> lernstandEintraegeRefs<T extends Object>(
    Expression<T> Function($$LernstandEintraegeTableAnnotationComposer a) f,
  ) {
    final $$LernstandEintraegeTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.lernstandEintraege,
          getReferencedColumn: (t) => t.kindId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$LernstandEintraegeTableAnnotationComposer(
                $db: $db,
                $table: $db.lernstandEintraege,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> stickerSlotEintraegeRefs<T extends Object>(
    Expression<T> Function($$StickerSlotEintraegeTableAnnotationComposer a) f,
  ) {
    final $$StickerSlotEintraegeTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.stickerSlotEintraege,
          getReferencedColumn: (t) => t.kindId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$StickerSlotEintraegeTableAnnotationComposer(
                $db: $db,
                $table: $db.stickerSlotEintraege,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$KinderEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $KinderEintraegeTable,
          KinderEintraegeData,
          $$KinderEintraegeTableFilterComposer,
          $$KinderEintraegeTableOrderingComposer,
          $$KinderEintraegeTableAnnotationComposer,
          $$KinderEintraegeTableCreateCompanionBuilder,
          $$KinderEintraegeTableUpdateCompanionBuilder,
          (KinderEintraegeData, $$KinderEintraegeTableReferences),
          KinderEintraegeData,
          PrefetchHooks Function({
            bool stickerEintraegeRefs,
            bool ligenEintraegeRefs,
            bool urkundenEintraegeRefs,
            bool lernstandEintraegeRefs,
            bool stickerSlotEintraegeRefs,
          })
        > {
  $$KinderEintraegeTableTableManager(
    _$FortschrittDb db,
    $KinderEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KinderEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KinderEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KinderEintraegeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> xp = const Value.absent(),
            Value<int> muenzen = const Value.absent(),
          }) => KinderEintraegeCompanion(id: id, xp: xp, muenzen: muenzen),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int xp,
                required int muenzen,
              }) => KinderEintraegeCompanion.insert(
                id: id,
                xp: xp,
                muenzen: muenzen,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KinderEintraegeTable, KinderEintraegeData>(
                    table,
                  ),
                  $$KinderEintraegeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                stickerEintraegeRefs = false,
                ligenEintraegeRefs = false,
                urkundenEintraegeRefs = false,
                lernstandEintraegeRefs = false,
                stickerSlotEintraegeRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (stickerEintraegeRefs) db.stickerEintraege,
                    if (ligenEintraegeRefs) db.ligenEintraege,
                    if (urkundenEintraegeRefs) db.urkundenEintraege,
                    if (lernstandEintraegeRefs) db.lernstandEintraege,
                    if (stickerSlotEintraegeRefs) db.stickerSlotEintraege,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (stickerEintraegeRefs)
                        await $_getPrefetchedDataByColumns<
                          KinderEintraegeData,
                          $KinderEintraegeTable,
                          StickerEintraegeData,
                          $StickerEintraegeTable
                        >(
                          currentTable: table,
                          referencedTable: $$KinderEintraegeTableReferences
                              ._stickerEintraegeRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KinderEintraegeTableReferences(
                                db,
                                table,
                                p0,
                              ).stickerEintraegeRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kind_id',
                          typedResults: items,
                        ),
                      if (ligenEintraegeRefs)
                        await $_getPrefetchedDataByColumns<
                          KinderEintraegeData,
                          $KinderEintraegeTable,
                          LigenEintraegeData,
                          $LigenEintraegeTable
                        >(
                          currentTable: table,
                          referencedTable: $$KinderEintraegeTableReferences
                              ._ligenEintraegeRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KinderEintraegeTableReferences(
                                db,
                                table,
                                p0,
                              ).ligenEintraegeRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kind_id',
                          typedResults: items,
                        ),
                      if (urkundenEintraegeRefs)
                        await $_getPrefetchedDataByColumns<
                          KinderEintraegeData,
                          $KinderEintraegeTable,
                          UrkundenEintraegeData,
                          $UrkundenEintraegeTable
                        >(
                          currentTable: table,
                          referencedTable: $$KinderEintraegeTableReferences
                              ._urkundenEintraegeRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KinderEintraegeTableReferences(
                                db,
                                table,
                                p0,
                              ).urkundenEintraegeRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kind_id',
                          typedResults: items,
                        ),
                      if (lernstandEintraegeRefs)
                        await $_getPrefetchedDataByColumns<
                          KinderEintraegeData,
                          $KinderEintraegeTable,
                          LernstandEintraegeData,
                          $LernstandEintraegeTable
                        >(
                          currentTable: table,
                          referencedTable: $$KinderEintraegeTableReferences
                              ._lernstandEintraegeRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KinderEintraegeTableReferences(
                                db,
                                table,
                                p0,
                              ).lernstandEintraegeRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kind_id',
                          typedResults: items,
                        ),
                      if (stickerSlotEintraegeRefs)
                        await $_getPrefetchedDataByColumns<
                          KinderEintraegeData,
                          $KinderEintraegeTable,
                          StickerSlotEintraegeData,
                          $StickerSlotEintraegeTable
                        >(
                          currentTable: table,
                          referencedTable: $$KinderEintraegeTableReferences
                              ._stickerSlotEintraegeRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$KinderEintraegeTableReferences(
                                db,
                                table,
                                p0,
                              ).stickerSlotEintraegeRefs,
                          currentColumn: 'id',
                          referencedColumn: 'kind_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$KinderEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $KinderEintraegeTable,
      KinderEintraegeData,
      $$KinderEintraegeTableFilterComposer,
      $$KinderEintraegeTableOrderingComposer,
      $$KinderEintraegeTableAnnotationComposer,
      $$KinderEintraegeTableCreateCompanionBuilder,
      $$KinderEintraegeTableUpdateCompanionBuilder,
      (KinderEintraegeData, $$KinderEintraegeTableReferences),
      KinderEintraegeData,
      PrefetchHooks Function({
        bool stickerEintraegeRefs,
        bool ligenEintraegeRefs,
        bool urkundenEintraegeRefs,
        bool lernstandEintraegeRefs,
        bool stickerSlotEintraegeRefs,
      })
    >;
typedef $$StickerEintraegeTableCreateCompanionBuilder =
    StickerEintraegeCompanion Function({
      required int kindId,
      required String bereich,
      required int anzahl,
      Value<int> rowid,
    });
typedef $$StickerEintraegeTableUpdateCompanionBuilder =
    StickerEintraegeCompanion Function({
      Value<int> kindId,
      Value<String> bereich,
      Value<int> anzahl,
      Value<int> rowid,
    });

final class $$StickerEintraegeTableReferences
    extends
        BaseReferences<
          _$FortschrittDb,
          $StickerEintraegeTable,
          StickerEintraegeData
        > {
  $$StickerEintraegeTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KinderEintraegeTable _kindIdTable(_$FortschrittDb db) =>
      db.kinderEintraege.createAlias('sticker__kind_id__kinder__id');

  $$KinderEintraegeTableProcessedTableManager get kindId {
    final $_column = $_itemColumn<int>('kind_id')!;

    final manager = $$KinderEintraegeTableTableManager(
      $_db,
      $_db.kinderEintraege,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kindIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StickerEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $StickerEintraegeTable> {
  $$StickerEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bereich => $composableBuilder(
    column: $table.bereich,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get anzahl => $composableBuilder(
    column: $table.anzahl,
    builder: (column) => ColumnFilters(column),
  );

  $$KinderEintraegeTableFilterComposer get kindId {
    final $$KinderEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StickerEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $StickerEintraegeTable> {
  $$StickerEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bereich => $composableBuilder(
    column: $table.bereich,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get anzahl => $composableBuilder(
    column: $table.anzahl,
    builder: (column) => ColumnOrderings(column),
  );

  $$KinderEintraegeTableOrderingComposer get kindId {
    final $$KinderEintraegeTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableOrderingComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StickerEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $StickerEintraegeTable> {
  $$StickerEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bereich =>
      $composableBuilder(column: $table.bereich, builder: (column) => column);

  GeneratedColumn<int> get anzahl =>
      $composableBuilder(column: $table.anzahl, builder: (column) => column);

  $$KinderEintraegeTableAnnotationComposer get kindId {
    final $$KinderEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StickerEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $StickerEintraegeTable,
          StickerEintraegeData,
          $$StickerEintraegeTableFilterComposer,
          $$StickerEintraegeTableOrderingComposer,
          $$StickerEintraegeTableAnnotationComposer,
          $$StickerEintraegeTableCreateCompanionBuilder,
          $$StickerEintraegeTableUpdateCompanionBuilder,
          (StickerEintraegeData, $$StickerEintraegeTableReferences),
          StickerEintraegeData,
          PrefetchHooks Function({bool kindId})
        > {
  $$StickerEintraegeTableTableManager(
    _$FortschrittDb db,
    $StickerEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StickerEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StickerEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StickerEintraegeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> kindId = const Value.absent(),
                Value<String> bereich = const Value.absent(),
                Value<int> anzahl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StickerEintraegeCompanion(
                kindId: kindId,
                bereich: bereich,
                anzahl: anzahl,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int kindId,
                required String bereich,
                required int anzahl,
                Value<int> rowid = const Value.absent(),
              }) => StickerEintraegeCompanion.insert(
                kindId: kindId,
                bereich: bereich,
                anzahl: anzahl,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StickerEintraegeTable, StickerEintraegeData>(
                    table,
                  ),
                  $$StickerEintraegeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kindId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kindId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kindId,
                        referencedTable: $$StickerEintraegeTableReferences
                            ._kindIdTable(db),
                        referencedColumn: $$StickerEintraegeTableReferences
                            ._kindIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$StickerEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $StickerEintraegeTable,
      StickerEintraegeData,
      $$StickerEintraegeTableFilterComposer,
      $$StickerEintraegeTableOrderingComposer,
      $$StickerEintraegeTableAnnotationComposer,
      $$StickerEintraegeTableCreateCompanionBuilder,
      $$StickerEintraegeTableUpdateCompanionBuilder,
      (StickerEintraegeData, $$StickerEintraegeTableReferences),
      StickerEintraegeData,
      PrefetchHooks Function({bool kindId})
    >;
typedef $$LigenEintraegeTableCreateCompanionBuilder =
    LigenEintraegeCompanion Function({
      Value<int> kindId,
      required int ligaIndex,
      required String name,
      required int siege,
    });
typedef $$LigenEintraegeTableUpdateCompanionBuilder =
    LigenEintraegeCompanion Function({
      Value<int> kindId,
      Value<int> ligaIndex,
      Value<String> name,
      Value<int> siege,
    });

final class $$LigenEintraegeTableReferences
    extends
        BaseReferences<
          _$FortschrittDb,
          $LigenEintraegeTable,
          LigenEintraegeData
        > {
  $$LigenEintraegeTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KinderEintraegeTable _kindIdTable(_$FortschrittDb db) =>
      db.kinderEintraege.createAlias('ligen__kind_id__kinder__id');

  $$KinderEintraegeTableProcessedTableManager get kindId {
    final $_column = $_itemColumn<int>('kind_id')!;

    final manager = $$KinderEintraegeTableTableManager(
      $_db,
      $_db.kinderEintraege,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kindIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LigenEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $LigenEintraegeTable> {
  $$LigenEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get ligaIndex => $composableBuilder(
    column: $table.ligaIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get siege => $composableBuilder(
    column: $table.siege,
    builder: (column) => ColumnFilters(column),
  );

  $$KinderEintraegeTableFilterComposer get kindId {
    final $$KinderEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LigenEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $LigenEintraegeTable> {
  $$LigenEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get ligaIndex => $composableBuilder(
    column: $table.ligaIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get siege => $composableBuilder(
    column: $table.siege,
    builder: (column) => ColumnOrderings(column),
  );

  $$KinderEintraegeTableOrderingComposer get kindId {
    final $$KinderEintraegeTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableOrderingComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LigenEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $LigenEintraegeTable> {
  $$LigenEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get ligaIndex =>
      $composableBuilder(column: $table.ligaIndex, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get siege =>
      $composableBuilder(column: $table.siege, builder: (column) => column);

  $$KinderEintraegeTableAnnotationComposer get kindId {
    final $$KinderEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LigenEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $LigenEintraegeTable,
          LigenEintraegeData,
          $$LigenEintraegeTableFilterComposer,
          $$LigenEintraegeTableOrderingComposer,
          $$LigenEintraegeTableAnnotationComposer,
          $$LigenEintraegeTableCreateCompanionBuilder,
          $$LigenEintraegeTableUpdateCompanionBuilder,
          (LigenEintraegeData, $$LigenEintraegeTableReferences),
          LigenEintraegeData,
          PrefetchHooks Function({bool kindId})
        > {
  $$LigenEintraegeTableTableManager(
    _$FortschrittDb db,
    $LigenEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LigenEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LigenEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LigenEintraegeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> kindId = const Value.absent(),
                Value<int> ligaIndex = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> siege = const Value.absent(),
              }) => LigenEintraegeCompanion(
                kindId: kindId,
                ligaIndex: ligaIndex,
                name: name,
                siege: siege,
              ),
          createCompanionCallback:
              ({
                Value<int> kindId = const Value.absent(),
                required int ligaIndex,
                required String name,
                required int siege,
              }) => LigenEintraegeCompanion.insert(
                kindId: kindId,
                ligaIndex: ligaIndex,
                name: name,
                siege: siege,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LigenEintraegeTable, LigenEintraegeData>(table),
                  $$LigenEintraegeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kindId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kindId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kindId,
                        referencedTable: $$LigenEintraegeTableReferences
                            ._kindIdTable(db),
                        referencedColumn: $$LigenEintraegeTableReferences
                            ._kindIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LigenEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $LigenEintraegeTable,
      LigenEintraegeData,
      $$LigenEintraegeTableFilterComposer,
      $$LigenEintraegeTableOrderingComposer,
      $$LigenEintraegeTableAnnotationComposer,
      $$LigenEintraegeTableCreateCompanionBuilder,
      $$LigenEintraegeTableUpdateCompanionBuilder,
      (LigenEintraegeData, $$LigenEintraegeTableReferences),
      LigenEintraegeData,
      PrefetchHooks Function({bool kindId})
    >;
typedef $$UrkundenEintraegeTableCreateCompanionBuilder =
    UrkundenEintraegeCompanion Function({
      required int kindId,
      required String typ,
      Value<int> rowid,
    });
typedef $$UrkundenEintraegeTableUpdateCompanionBuilder =
    UrkundenEintraegeCompanion Function({
      Value<int> kindId,
      Value<String> typ,
      Value<int> rowid,
    });

final class $$UrkundenEintraegeTableReferences
    extends
        BaseReferences<
          _$FortschrittDb,
          $UrkundenEintraegeTable,
          UrkundenEintraegeData
        > {
  $$UrkundenEintraegeTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KinderEintraegeTable _kindIdTable(_$FortschrittDb db) =>
      db.kinderEintraege.createAlias('urkunden__kind_id__kinder__id');

  $$KinderEintraegeTableProcessedTableManager get kindId {
    final $_column = $_itemColumn<int>('kind_id')!;

    final manager = $$KinderEintraegeTableTableManager(
      $_db,
      $_db.kinderEintraege,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kindIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UrkundenEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $UrkundenEintraegeTable> {
  $$UrkundenEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get typ => $composableBuilder(
    column: $table.typ,
    builder: (column) => ColumnFilters(column),
  );

  $$KinderEintraegeTableFilterComposer get kindId {
    final $$KinderEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UrkundenEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $UrkundenEintraegeTable> {
  $$UrkundenEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get typ => $composableBuilder(
    column: $table.typ,
    builder: (column) => ColumnOrderings(column),
  );

  $$KinderEintraegeTableOrderingComposer get kindId {
    final $$KinderEintraegeTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableOrderingComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UrkundenEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $UrkundenEintraegeTable> {
  $$UrkundenEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get typ =>
      $composableBuilder(column: $table.typ, builder: (column) => column);

  $$KinderEintraegeTableAnnotationComposer get kindId {
    final $$KinderEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UrkundenEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $UrkundenEintraegeTable,
          UrkundenEintraegeData,
          $$UrkundenEintraegeTableFilterComposer,
          $$UrkundenEintraegeTableOrderingComposer,
          $$UrkundenEintraegeTableAnnotationComposer,
          $$UrkundenEintraegeTableCreateCompanionBuilder,
          $$UrkundenEintraegeTableUpdateCompanionBuilder,
          (UrkundenEintraegeData, $$UrkundenEintraegeTableReferences),
          UrkundenEintraegeData,
          PrefetchHooks Function({bool kindId})
        > {
  $$UrkundenEintraegeTableTableManager(
    _$FortschrittDb db,
    $UrkundenEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UrkundenEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UrkundenEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UrkundenEintraegeTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> kindId = const Value.absent(),
                Value<String> typ = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UrkundenEintraegeCompanion(
                kindId: kindId,
                typ: typ,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int kindId,
                required String typ,
                Value<int> rowid = const Value.absent(),
              }) => UrkundenEintraegeCompanion.insert(
                kindId: kindId,
                typ: typ,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UrkundenEintraegeTable, UrkundenEintraegeData>(
                    table,
                  ),
                  $$UrkundenEintraegeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kindId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kindId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kindId,
                        referencedTable: $$UrkundenEintraegeTableReferences
                            ._kindIdTable(db),
                        referencedColumn: $$UrkundenEintraegeTableReferences
                            ._kindIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$UrkundenEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $UrkundenEintraegeTable,
      UrkundenEintraegeData,
      $$UrkundenEintraegeTableFilterComposer,
      $$UrkundenEintraegeTableOrderingComposer,
      $$UrkundenEintraegeTableAnnotationComposer,
      $$UrkundenEintraegeTableCreateCompanionBuilder,
      $$UrkundenEintraegeTableUpdateCompanionBuilder,
      (UrkundenEintraegeData, $$UrkundenEintraegeTableReferences),
      UrkundenEintraegeData,
      PrefetchHooks Function({bool kindId})
    >;
typedef $$LernstandEintraegeTableCreateCompanionBuilder =
    LernstandEintraegeCompanion Function({
      required int kindId,
      required String bereich,
      required int stufe,
      required String fenster,
      Value<int> rowid,
    });
typedef $$LernstandEintraegeTableUpdateCompanionBuilder =
    LernstandEintraegeCompanion Function({
      Value<int> kindId,
      Value<String> bereich,
      Value<int> stufe,
      Value<String> fenster,
      Value<int> rowid,
    });

final class $$LernstandEintraegeTableReferences
    extends
        BaseReferences<
          _$FortschrittDb,
          $LernstandEintraegeTable,
          LernstandEintraegeData
        > {
  $$LernstandEintraegeTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KinderEintraegeTable _kindIdTable(_$FortschrittDb db) =>
      db.kinderEintraege.createAlias('lernstand__kind_id__kinder__id');

  $$KinderEintraegeTableProcessedTableManager get kindId {
    final $_column = $_itemColumn<int>('kind_id')!;

    final manager = $$KinderEintraegeTableTableManager(
      $_db,
      $_db.kinderEintraege,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kindIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LernstandEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $LernstandEintraegeTable> {
  $$LernstandEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bereich => $composableBuilder(
    column: $table.bereich,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stufe => $composableBuilder(
    column: $table.stufe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fenster => $composableBuilder(
    column: $table.fenster,
    builder: (column) => ColumnFilters(column),
  );

  $$KinderEintraegeTableFilterComposer get kindId {
    final $$KinderEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LernstandEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $LernstandEintraegeTable> {
  $$LernstandEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bereich => $composableBuilder(
    column: $table.bereich,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stufe => $composableBuilder(
    column: $table.stufe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fenster => $composableBuilder(
    column: $table.fenster,
    builder: (column) => ColumnOrderings(column),
  );

  $$KinderEintraegeTableOrderingComposer get kindId {
    final $$KinderEintraegeTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableOrderingComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LernstandEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $LernstandEintraegeTable> {
  $$LernstandEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bereich =>
      $composableBuilder(column: $table.bereich, builder: (column) => column);

  GeneratedColumn<int> get stufe =>
      $composableBuilder(column: $table.stufe, builder: (column) => column);

  GeneratedColumn<String> get fenster =>
      $composableBuilder(column: $table.fenster, builder: (column) => column);

  $$KinderEintraegeTableAnnotationComposer get kindId {
    final $$KinderEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LernstandEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $LernstandEintraegeTable,
          LernstandEintraegeData,
          $$LernstandEintraegeTableFilterComposer,
          $$LernstandEintraegeTableOrderingComposer,
          $$LernstandEintraegeTableAnnotationComposer,
          $$LernstandEintraegeTableCreateCompanionBuilder,
          $$LernstandEintraegeTableUpdateCompanionBuilder,
          (LernstandEintraegeData, $$LernstandEintraegeTableReferences),
          LernstandEintraegeData,
          PrefetchHooks Function({bool kindId})
        > {
  $$LernstandEintraegeTableTableManager(
    _$FortschrittDb db,
    $LernstandEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LernstandEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LernstandEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LernstandEintraegeTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> kindId = const Value.absent(),
                Value<String> bereich = const Value.absent(),
                Value<int> stufe = const Value.absent(),
                Value<String> fenster = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LernstandEintraegeCompanion(
                kindId: kindId,
                bereich: bereich,
                stufe: stufe,
                fenster: fenster,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int kindId,
                required String bereich,
                required int stufe,
                required String fenster,
                Value<int> rowid = const Value.absent(),
              }) => LernstandEintraegeCompanion.insert(
                kindId: kindId,
                bereich: bereich,
                stufe: stufe,
                fenster: fenster,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LernstandEintraegeTable, LernstandEintraegeData>(
                    table,
                  ),
                  $$LernstandEintraegeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kindId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kindId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kindId,
                        referencedTable: $$LernstandEintraegeTableReferences
                            ._kindIdTable(db),
                        referencedColumn: $$LernstandEintraegeTableReferences
                            ._kindIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LernstandEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $LernstandEintraegeTable,
      LernstandEintraegeData,
      $$LernstandEintraegeTableFilterComposer,
      $$LernstandEintraegeTableOrderingComposer,
      $$LernstandEintraegeTableAnnotationComposer,
      $$LernstandEintraegeTableCreateCompanionBuilder,
      $$LernstandEintraegeTableUpdateCompanionBuilder,
      (LernstandEintraegeData, $$LernstandEintraegeTableReferences),
      LernstandEintraegeData,
      PrefetchHooks Function({bool kindId})
    >;
typedef $$WeltWahlEintraegeTableCreateCompanionBuilder =
    WeltWahlEintraegeCompanion Function({Value<int> id, Value<String?> welt});
typedef $$WeltWahlEintraegeTableUpdateCompanionBuilder =
    WeltWahlEintraegeCompanion Function({Value<int> id, Value<String?> welt});

class $$WeltWahlEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $WeltWahlEintraegeTable> {
  $$WeltWahlEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get welt => $composableBuilder(
    column: $table.welt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WeltWahlEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $WeltWahlEintraegeTable> {
  $$WeltWahlEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get welt => $composableBuilder(
    column: $table.welt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WeltWahlEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $WeltWahlEintraegeTable> {
  $$WeltWahlEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get welt =>
      $composableBuilder(column: $table.welt, builder: (column) => column);
}

class $$WeltWahlEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $WeltWahlEintraegeTable,
          WeltWahlEintraegeData,
          $$WeltWahlEintraegeTableFilterComposer,
          $$WeltWahlEintraegeTableOrderingComposer,
          $$WeltWahlEintraegeTableAnnotationComposer,
          $$WeltWahlEintraegeTableCreateCompanionBuilder,
          $$WeltWahlEintraegeTableUpdateCompanionBuilder,
          (
            WeltWahlEintraegeData,
            BaseReferences<
              _$FortschrittDb,
              $WeltWahlEintraegeTable,
              WeltWahlEintraegeData
            >,
          ),
          WeltWahlEintraegeData,
          PrefetchHooks Function()
        > {
  $$WeltWahlEintraegeTableTableManager(
    _$FortschrittDb db,
    $WeltWahlEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeltWahlEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeltWahlEintraegeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeltWahlEintraegeTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> welt = const Value.absent(),
          }) => WeltWahlEintraegeCompanion(id: id, welt: welt),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> welt = const Value.absent(),
          }) => WeltWahlEintraegeCompanion.insert(id: id, welt: welt),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeltWahlEintraegeTable, WeltWahlEintraegeData>(
                    table,
                  ),
                  BaseReferences<
                    _$FortschrittDb,
                    $WeltWahlEintraegeTable,
                    WeltWahlEintraegeData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WeltWahlEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $WeltWahlEintraegeTable,
      WeltWahlEintraegeData,
      $$WeltWahlEintraegeTableFilterComposer,
      $$WeltWahlEintraegeTableOrderingComposer,
      $$WeltWahlEintraegeTableAnnotationComposer,
      $$WeltWahlEintraegeTableCreateCompanionBuilder,
      $$WeltWahlEintraegeTableUpdateCompanionBuilder,
      (
        WeltWahlEintraegeData,
        BaseReferences<
          _$FortschrittDb,
          $WeltWahlEintraegeTable,
          WeltWahlEintraegeData
        >,
      ),
      WeltWahlEintraegeData,
      PrefetchHooks Function()
    >;
typedef $$StickerSlotEintraegeTableCreateCompanionBuilder =
    StickerSlotEintraegeCompanion Function({
      required int kindId,
      required int slotIndex,
      Value<int> rowid,
    });
typedef $$StickerSlotEintraegeTableUpdateCompanionBuilder =
    StickerSlotEintraegeCompanion Function({
      Value<int> kindId,
      Value<int> slotIndex,
      Value<int> rowid,
    });

final class $$StickerSlotEintraegeTableReferences
    extends
        BaseReferences<
          _$FortschrittDb,
          $StickerSlotEintraegeTable,
          StickerSlotEintraegeData
        > {
  $$StickerSlotEintraegeTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $KinderEintraegeTable _kindIdTable(_$FortschrittDb db) =>
      db.kinderEintraege.createAlias('sticker_slots__kind_id__kinder__id');

  $$KinderEintraegeTableProcessedTableManager get kindId {
    final $_column = $_itemColumn<int>('kind_id')!;

    final manager = $$KinderEintraegeTableTableManager(
      $_db,
      $_db.kinderEintraege,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_kindIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StickerSlotEintraegeTableFilterComposer
    extends Composer<_$FortschrittDb, $StickerSlotEintraegeTable> {
  $$StickerSlotEintraegeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get slotIndex => $composableBuilder(
    column: $table.slotIndex,
    builder: (column) => ColumnFilters(column),
  );

  $$KinderEintraegeTableFilterComposer get kindId {
    final $$KinderEintraegeTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableFilterComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StickerSlotEintraegeTableOrderingComposer
    extends Composer<_$FortschrittDb, $StickerSlotEintraegeTable> {
  $$StickerSlotEintraegeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get slotIndex => $composableBuilder(
    column: $table.slotIndex,
    builder: (column) => ColumnOrderings(column),
  );

  $$KinderEintraegeTableOrderingComposer get kindId {
    final $$KinderEintraegeTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableOrderingComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StickerSlotEintraegeTableAnnotationComposer
    extends Composer<_$FortschrittDb, $StickerSlotEintraegeTable> {
  $$StickerSlotEintraegeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get slotIndex =>
      $composableBuilder(column: $table.slotIndex, builder: (column) => column);

  $$KinderEintraegeTableAnnotationComposer get kindId {
    final $$KinderEintraegeTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.kindId,
      referencedTable: $db.kinderEintraege,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KinderEintraegeTableAnnotationComposer(
            $db: $db,
            $table: $db.kinderEintraege,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StickerSlotEintraegeTableTableManager
    extends
        RootTableManager<
          _$FortschrittDb,
          $StickerSlotEintraegeTable,
          StickerSlotEintraegeData,
          $$StickerSlotEintraegeTableFilterComposer,
          $$StickerSlotEintraegeTableOrderingComposer,
          $$StickerSlotEintraegeTableAnnotationComposer,
          $$StickerSlotEintraegeTableCreateCompanionBuilder,
          $$StickerSlotEintraegeTableUpdateCompanionBuilder,
          (StickerSlotEintraegeData, $$StickerSlotEintraegeTableReferences),
          StickerSlotEintraegeData,
          PrefetchHooks Function({bool kindId})
        > {
  $$StickerSlotEintraegeTableTableManager(
    _$FortschrittDb db,
    $StickerSlotEintraegeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StickerSlotEintraegeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StickerSlotEintraegeTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$StickerSlotEintraegeTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> kindId = const Value.absent(),
                Value<int> slotIndex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StickerSlotEintraegeCompanion(
                kindId: kindId,
                slotIndex: slotIndex,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int kindId,
                required int slotIndex,
                Value<int> rowid = const Value.absent(),
              }) => StickerSlotEintraegeCompanion.insert(
                kindId: kindId,
                slotIndex: slotIndex,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $StickerSlotEintraegeTable,
                    StickerSlotEintraegeData
                  >(table),
                  $$StickerSlotEintraegeTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({kindId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (kindId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.kindId,
                        referencedTable: $$StickerSlotEintraegeTableReferences
                            ._kindIdTable(db),
                        referencedColumn: $$StickerSlotEintraegeTableReferences
                            ._kindIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$StickerSlotEintraegeTableProcessedTableManager =
    ProcessedTableManager<
      _$FortschrittDb,
      $StickerSlotEintraegeTable,
      StickerSlotEintraegeData,
      $$StickerSlotEintraegeTableFilterComposer,
      $$StickerSlotEintraegeTableOrderingComposer,
      $$StickerSlotEintraegeTableAnnotationComposer,
      $$StickerSlotEintraegeTableCreateCompanionBuilder,
      $$StickerSlotEintraegeTableUpdateCompanionBuilder,
      (StickerSlotEintraegeData, $$StickerSlotEintraegeTableReferences),
      StickerSlotEintraegeData,
      PrefetchHooks Function({bool kindId})
    >;

class $FortschrittDbManager {
  final _$FortschrittDb _db;
  $FortschrittDbManager(this._db);
  $$MetaEintraegeTableTableManager get metaEintraege =>
      $$MetaEintraegeTableTableManager(_db, _db.metaEintraege);
  $$KinderEintraegeTableTableManager get kinderEintraege =>
      $$KinderEintraegeTableTableManager(_db, _db.kinderEintraege);
  $$StickerEintraegeTableTableManager get stickerEintraege =>
      $$StickerEintraegeTableTableManager(_db, _db.stickerEintraege);
  $$LigenEintraegeTableTableManager get ligenEintraege =>
      $$LigenEintraegeTableTableManager(_db, _db.ligenEintraege);
  $$UrkundenEintraegeTableTableManager get urkundenEintraege =>
      $$UrkundenEintraegeTableTableManager(_db, _db.urkundenEintraege);
  $$LernstandEintraegeTableTableManager get lernstandEintraege =>
      $$LernstandEintraegeTableTableManager(_db, _db.lernstandEintraege);
  $$WeltWahlEintraegeTableTableManager get weltWahlEintraege =>
      $$WeltWahlEintraegeTableTableManager(_db, _db.weltWahlEintraege);
  $$StickerSlotEintraegeTableTableManager get stickerSlotEintraege =>
      $$StickerSlotEintraegeTableTableManager(_db, _db.stickerSlotEintraege);
}
