// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $MachinesTable extends Machines
    with TableInfo<$MachinesTable, MachineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MachinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vendorMeta = const VerificationMeta('vendor');
  @override
  late final GeneratedColumn<String> vendor = GeneratedColumn<String>(
    'vendor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gpusMeta = const VerificationMeta('gpus');
  @override
  late final GeneratedColumn<String> gpus = GeneratedColumn<String>(
    'gpus',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _memoryMeta = const VerificationMeta('memory');
  @override
  late final GeneratedColumn<String> memory = GeneratedColumn<String>(
    'memory',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onlineMeta = const VerificationMeta('online');
  @override
  late final GeneratedColumn<bool> online = GeneratedColumn<bool>(
    'online',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("online" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    address,
    vendor,
    gpus,
    memory,
    online,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'machines';
  @override
  VerificationContext validateIntegrity(
    Insertable<MachineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('vendor')) {
      context.handle(
        _vendorMeta,
        vendor.isAcceptableOrUnknown(data['vendor']!, _vendorMeta),
      );
    }
    if (data.containsKey('gpus')) {
      context.handle(
        _gpusMeta,
        gpus.isAcceptableOrUnknown(data['gpus']!, _gpusMeta),
      );
    }
    if (data.containsKey('memory')) {
      context.handle(
        _memoryMeta,
        memory.isAcceptableOrUnknown(data['memory']!, _memoryMeta),
      );
    }
    if (data.containsKey('online')) {
      context.handle(
        _onlineMeta,
        online.isAcceptableOrUnknown(data['online']!, _onlineMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MachineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MachineRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      vendor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vendor'],
      ),
      gpus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gpus'],
      ),
      memory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memory'],
      ),
      online: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}online'],
      )!,
    );
  }

  @override
  $MachinesTable createAlias(String alias) {
    return $MachinesTable(attachedDatabase, alias);
  }
}

class MachineRow extends DataClass implements Insertable<MachineRow> {
  final String id;
  final String name;
  final String address;

  /// [Vendor.name], or null if unknown.
  final String? vendor;
  final String? gpus;
  final String? memory;
  final bool online;
  const MachineRow({
    required this.id,
    required this.name,
    required this.address,
    this.vendor,
    this.gpus,
    this.memory,
    required this.online,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['address'] = Variable<String>(address);
    if (!nullToAbsent || vendor != null) {
      map['vendor'] = Variable<String>(vendor);
    }
    if (!nullToAbsent || gpus != null) {
      map['gpus'] = Variable<String>(gpus);
    }
    if (!nullToAbsent || memory != null) {
      map['memory'] = Variable<String>(memory);
    }
    map['online'] = Variable<bool>(online);
    return map;
  }

  MachinesCompanion toCompanion(bool nullToAbsent) {
    return MachinesCompanion(
      id: Value(id),
      name: Value(name),
      address: Value(address),
      vendor: vendor == null && nullToAbsent
          ? const Value.absent()
          : Value(vendor),
      gpus: gpus == null && nullToAbsent ? const Value.absent() : Value(gpus),
      memory: memory == null && nullToAbsent
          ? const Value.absent()
          : Value(memory),
      online: Value(online),
    );
  }

  factory MachineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MachineRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String>(json['address']),
      vendor: serializer.fromJson<String?>(json['vendor']),
      gpus: serializer.fromJson<String?>(json['gpus']),
      memory: serializer.fromJson<String?>(json['memory']),
      online: serializer.fromJson<bool>(json['online']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String>(address),
      'vendor': serializer.toJson<String?>(vendor),
      'gpus': serializer.toJson<String?>(gpus),
      'memory': serializer.toJson<String?>(memory),
      'online': serializer.toJson<bool>(online),
    };
  }

  MachineRow copyWith({
    String? id,
    String? name,
    String? address,
    Value<String?> vendor = const Value.absent(),
    Value<String?> gpus = const Value.absent(),
    Value<String?> memory = const Value.absent(),
    bool? online,
  }) => MachineRow(
    id: id ?? this.id,
    name: name ?? this.name,
    address: address ?? this.address,
    vendor: vendor.present ? vendor.value : this.vendor,
    gpus: gpus.present ? gpus.value : this.gpus,
    memory: memory.present ? memory.value : this.memory,
    online: online ?? this.online,
  );
  MachineRow copyWithCompanion(MachinesCompanion data) {
    return MachineRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      vendor: data.vendor.present ? data.vendor.value : this.vendor,
      gpus: data.gpus.present ? data.gpus.value : this.gpus,
      memory: data.memory.present ? data.memory.value : this.memory,
      online: data.online.present ? data.online.value : this.online,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MachineRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('vendor: $vendor, ')
          ..write('gpus: $gpus, ')
          ..write('memory: $memory, ')
          ..write('online: $online')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, address, vendor, gpus, memory, online);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MachineRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.address == this.address &&
          other.vendor == this.vendor &&
          other.gpus == this.gpus &&
          other.memory == this.memory &&
          other.online == this.online);
}

class MachinesCompanion extends UpdateCompanion<MachineRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> address;
  final Value<String?> vendor;
  final Value<String?> gpus;
  final Value<String?> memory;
  final Value<bool> online;
  final Value<int> rowid;
  const MachinesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.vendor = const Value.absent(),
    this.gpus = const Value.absent(),
    this.memory = const Value.absent(),
    this.online = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MachinesCompanion.insert({
    required String id,
    required String name,
    required String address,
    this.vendor = const Value.absent(),
    this.gpus = const Value.absent(),
    this.memory = const Value.absent(),
    this.online = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       address = Value(address);
  static Insertable<MachineRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? address,
    Expression<String>? vendor,
    Expression<String>? gpus,
    Expression<String>? memory,
    Expression<bool>? online,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (vendor != null) 'vendor': vendor,
      if (gpus != null) 'gpus': gpus,
      if (memory != null) 'memory': memory,
      if (online != null) 'online': online,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MachinesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? address,
    Value<String?>? vendor,
    Value<String?>? gpus,
    Value<String?>? memory,
    Value<bool>? online,
    Value<int>? rowid,
  }) {
    return MachinesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      vendor: vendor ?? this.vendor,
      gpus: gpus ?? this.gpus,
      memory: memory ?? this.memory,
      online: online ?? this.online,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (vendor.present) {
      map['vendor'] = Variable<String>(vendor.value);
    }
    if (gpus.present) {
      map['gpus'] = Variable<String>(gpus.value);
    }
    if (memory.present) {
      map['memory'] = Variable<String>(memory.value);
    }
    if (online.present) {
      map['online'] = Variable<bool>(online.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MachinesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('vendor: $vendor, ')
          ..write('gpus: $gpus, ')
          ..write('memory: $memory, ')
          ..write('online: $online, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BrowserHistoryEntriesTable extends BrowserHistoryEntries
    with TableInfo<$BrowserHistoryEntriesTable, BrowserHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BrowserHistoryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _visitedAtMeta = const VerificationMeta(
    'visitedAt',
  );
  @override
  late final GeneratedColumn<DateTime> visitedAt = GeneratedColumn<DateTime>(
    'visited_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [url, visitedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'browser_history_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<BrowserHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('visited_at')) {
      context.handle(
        _visitedAtMeta,
        visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_visitedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  BrowserHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BrowserHistoryRow(
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visited_at'],
      )!,
    );
  }

  @override
  $BrowserHistoryEntriesTable createAlias(String alias) {
    return $BrowserHistoryEntriesTable(attachedDatabase, alias);
  }
}

class BrowserHistoryRow extends DataClass
    implements Insertable<BrowserHistoryRow> {
  final String url;
  final DateTime visitedAt;
  const BrowserHistoryRow({required this.url, required this.visitedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    map['visited_at'] = Variable<DateTime>(visitedAt);
    return map;
  }

  BrowserHistoryEntriesCompanion toCompanion(bool nullToAbsent) {
    return BrowserHistoryEntriesCompanion(
      url: Value(url),
      visitedAt: Value(visitedAt),
    );
  }

  factory BrowserHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BrowserHistoryRow(
      url: serializer.fromJson<String>(json['url']),
      visitedAt: serializer.fromJson<DateTime>(json['visitedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'visitedAt': serializer.toJson<DateTime>(visitedAt),
    };
  }

  BrowserHistoryRow copyWith({String? url, DateTime? visitedAt}) =>
      BrowserHistoryRow(
        url: url ?? this.url,
        visitedAt: visitedAt ?? this.visitedAt,
      );
  BrowserHistoryRow copyWithCompanion(BrowserHistoryEntriesCompanion data) {
    return BrowserHistoryRow(
      url: data.url.present ? data.url.value : this.url,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BrowserHistoryRow(')
          ..write('url: $url, ')
          ..write('visitedAt: $visitedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(url, visitedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BrowserHistoryRow &&
          other.url == this.url &&
          other.visitedAt == this.visitedAt);
}

class BrowserHistoryEntriesCompanion
    extends UpdateCompanion<BrowserHistoryRow> {
  final Value<String> url;
  final Value<DateTime> visitedAt;
  final Value<int> rowid;
  const BrowserHistoryEntriesCompanion({
    this.url = const Value.absent(),
    this.visitedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BrowserHistoryEntriesCompanion.insert({
    required String url,
    required DateTime visitedAt,
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       visitedAt = Value(visitedAt);
  static Insertable<BrowserHistoryRow> custom({
    Expression<String>? url,
    Expression<DateTime>? visitedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (visitedAt != null) 'visited_at': visitedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BrowserHistoryEntriesCompanion copyWith({
    Value<String>? url,
    Value<DateTime>? visitedAt,
    Value<int>? rowid,
  }) {
    return BrowserHistoryEntriesCompanion(
      url: url ?? this.url,
      visitedAt: visitedAt ?? this.visitedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<DateTime>(visitedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BrowserHistoryEntriesCompanion(')
          ..write('url: $url, ')
          ..write('visitedAt: $visitedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedBenchmarksTable extends SavedBenchmarks
    with TableInfo<$SavedBenchmarksTable, SavedBenchmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedBenchmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _endpointMeta = const VerificationMeta(
    'endpoint',
  );
  @override
  late final GeneratedColumn<String> endpoint = GeneratedColumn<String>(
    'endpoint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _machineNameMeta = const VerificationMeta(
    'machineName',
  );
  @override
  late final GeneratedColumn<String> machineName = GeneratedColumn<String>(
    'machine_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _promptMeta = const VerificationMeta('prompt');
  @override
  late final GeneratedColumn<String> prompt = GeneratedColumn<String>(
    'prompt',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _audioNameMeta = const VerificationMeta(
    'audioName',
  );
  @override
  late final GeneratedColumn<String> audioName = GeneratedColumn<String>(
    'audio_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _requestModeMeta = const VerificationMeta(
    'requestMode',
  );
  @override
  late final GeneratedColumn<String> requestMode = GeneratedColumn<String>(
    'request_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelAliasMeta = const VerificationMeta(
    'modelAlias',
  );
  @override
  late final GeneratedColumn<String> modelAlias = GeneratedColumn<String>(
    'model_alias',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hardwareMeta = const VerificationMeta(
    'hardware',
  );
  @override
  late final GeneratedColumn<String> hardware = GeneratedColumn<String>(
    'hardware',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverVersionMeta = const VerificationMeta(
    'serverVersion',
  );
  @override
  late final GeneratedColumn<String> serverVersion = GeneratedColumn<String>(
    'server_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverCommitMeta = const VerificationMeta(
    'serverCommit',
  );
  @override
  late final GeneratedColumn<String> serverCommit = GeneratedColumn<String>(
    'server_commit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _maxTokensMeta = const VerificationMeta(
    'maxTokens',
  );
  @override
  late final GeneratedColumn<int> maxTokens = GeneratedColumn<int>(
    'max_tokens',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _temperatureMeta = const VerificationMeta(
    'temperature',
  );
  @override
  late final GeneratedColumn<double> temperature = GeneratedColumn<double>(
    'temperature',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ignoreEosMeta = const VerificationMeta(
    'ignoreEos',
  );
  @override
  late final GeneratedColumn<bool> ignoreEos = GeneratedColumn<bool>(
    'ignore_eos',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ignore_eos" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _batchSizeMeta = const VerificationMeta(
    'batchSize',
  );
  @override
  late final GeneratedColumn<int> batchSize = GeneratedColumn<int>(
    'batch_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aggregateTokensPerSecondMeta =
      const VerificationMeta('aggregateTokensPerSecond');
  @override
  late final GeneratedColumn<double> aggregateTokensPerSecond =
      GeneratedColumn<double>(
        'aggregate_tokens_per_second',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _completedMeta = const VerificationMeta(
    'completed',
  );
  @override
  late final GeneratedColumn<int> completed = GeneratedColumn<int>(
    'completed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _medianTtftMsMeta = const VerificationMeta(
    'medianTtftMs',
  );
  @override
  late final GeneratedColumn<int> medianTtftMs = GeneratedColumn<int>(
    'median_ttft_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _elapsedMsMeta = const VerificationMeta(
    'elapsedMs',
  );
  @override
  late final GeneratedColumn<int> elapsedMs = GeneratedColumn<int>(
    'elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestsJsonMeta = const VerificationMeta(
    'requestsJson',
  );
  @override
  late final GeneratedColumn<String> requestsJson = GeneratedColumn<String>(
    'requests_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _samplesJsonMeta = const VerificationMeta(
    'samplesJson',
  );
  @override
  late final GeneratedColumn<String> samplesJson = GeneratedColumn<String>(
    'samples_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    endpoint,
    machineName,
    prompt,
    audioName,
    requestMode,
    model,
    modelAlias,
    hardware,
    serverVersion,
    serverCommit,
    tagsJson,
    notes,
    maxTokens,
    temperature,
    ignoreEos,
    batchSize,
    aggregateTokensPerSecond,
    completed,
    medianTtftMs,
    elapsedMs,
    createdAt,
    requestsJson,
    samplesJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_benchmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedBenchmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('endpoint')) {
      context.handle(
        _endpointMeta,
        endpoint.isAcceptableOrUnknown(data['endpoint']!, _endpointMeta),
      );
    } else if (isInserting) {
      context.missing(_endpointMeta);
    }
    if (data.containsKey('machine_name')) {
      context.handle(
        _machineNameMeta,
        machineName.isAcceptableOrUnknown(
          data['machine_name']!,
          _machineNameMeta,
        ),
      );
    }
    if (data.containsKey('prompt')) {
      context.handle(
        _promptMeta,
        prompt.isAcceptableOrUnknown(data['prompt']!, _promptMeta),
      );
    } else if (isInserting) {
      context.missing(_promptMeta);
    }
    if (data.containsKey('audio_name')) {
      context.handle(
        _audioNameMeta,
        audioName.isAcceptableOrUnknown(data['audio_name']!, _audioNameMeta),
      );
    }
    if (data.containsKey('request_mode')) {
      context.handle(
        _requestModeMeta,
        requestMode.isAcceptableOrUnknown(
          data['request_mode']!,
          _requestModeMeta,
        ),
      );
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('model_alias')) {
      context.handle(
        _modelAliasMeta,
        modelAlias.isAcceptableOrUnknown(data['model_alias']!, _modelAliasMeta),
      );
    }
    if (data.containsKey('hardware')) {
      context.handle(
        _hardwareMeta,
        hardware.isAcceptableOrUnknown(data['hardware']!, _hardwareMeta),
      );
    }
    if (data.containsKey('server_version')) {
      context.handle(
        _serverVersionMeta,
        serverVersion.isAcceptableOrUnknown(
          data['server_version']!,
          _serverVersionMeta,
        ),
      );
    }
    if (data.containsKey('server_commit')) {
      context.handle(
        _serverCommitMeta,
        serverCommit.isAcceptableOrUnknown(
          data['server_commit']!,
          _serverCommitMeta,
        ),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('max_tokens')) {
      context.handle(
        _maxTokensMeta,
        maxTokens.isAcceptableOrUnknown(data['max_tokens']!, _maxTokensMeta),
      );
    }
    if (data.containsKey('temperature')) {
      context.handle(
        _temperatureMeta,
        temperature.isAcceptableOrUnknown(
          data['temperature']!,
          _temperatureMeta,
        ),
      );
    }
    if (data.containsKey('ignore_eos')) {
      context.handle(
        _ignoreEosMeta,
        ignoreEos.isAcceptableOrUnknown(data['ignore_eos']!, _ignoreEosMeta),
      );
    }
    if (data.containsKey('batch_size')) {
      context.handle(
        _batchSizeMeta,
        batchSize.isAcceptableOrUnknown(data['batch_size']!, _batchSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_batchSizeMeta);
    }
    if (data.containsKey('aggregate_tokens_per_second')) {
      context.handle(
        _aggregateTokensPerSecondMeta,
        aggregateTokensPerSecond.isAcceptableOrUnknown(
          data['aggregate_tokens_per_second']!,
          _aggregateTokensPerSecondMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_aggregateTokensPerSecondMeta);
    }
    if (data.containsKey('completed')) {
      context.handle(
        _completedMeta,
        completed.isAcceptableOrUnknown(data['completed']!, _completedMeta),
      );
    } else if (isInserting) {
      context.missing(_completedMeta);
    }
    if (data.containsKey('median_ttft_ms')) {
      context.handle(
        _medianTtftMsMeta,
        medianTtftMs.isAcceptableOrUnknown(
          data['median_ttft_ms']!,
          _medianTtftMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_medianTtftMsMeta);
    }
    if (data.containsKey('elapsed_ms')) {
      context.handle(
        _elapsedMsMeta,
        elapsedMs.isAcceptableOrUnknown(data['elapsed_ms']!, _elapsedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_elapsedMsMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('requests_json')) {
      context.handle(
        _requestsJsonMeta,
        requestsJson.isAcceptableOrUnknown(
          data['requests_json']!,
          _requestsJsonMeta,
        ),
      );
    }
    if (data.containsKey('samples_json')) {
      context.handle(
        _samplesJsonMeta,
        samplesJson.isAcceptableOrUnknown(
          data['samples_json']!,
          _samplesJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedBenchmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedBenchmarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      endpoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint'],
      )!,
      machineName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_name'],
      ),
      prompt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt'],
      )!,
      audioName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_name'],
      ),
      requestMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_mode'],
      ),
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      ),
      modelAlias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_alias'],
      ),
      hardware: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hardware'],
      ),
      serverVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_version'],
      ),
      serverCommit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_commit'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      maxTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_tokens'],
      ),
      temperature: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temperature'],
      ),
      ignoreEos: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ignore_eos'],
      )!,
      batchSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}batch_size'],
      )!,
      aggregateTokensPerSecond: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}aggregate_tokens_per_second'],
      )!,
      completed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed'],
      )!,
      medianTtftMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}median_ttft_ms'],
      )!,
      elapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elapsed_ms'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      requestsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}requests_json'],
      )!,
      samplesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}samples_json'],
      )!,
    );
  }

  @override
  $SavedBenchmarksTable createAlias(String alias) {
    return $SavedBenchmarksTable(attachedDatabase, alias);
  }
}

class SavedBenchmarkRow extends DataClass
    implements Insertable<SavedBenchmarkRow> {
  final String id;
  final String name;
  final String endpoint;

  /// The machine it ran on, for display. Nullable: rows saved before this
  /// column existed fall back to the endpoint's host part.
  final String? machineName;
  final String prompt;
  final String? audioName;
  final String? requestMode;

  /// The run's request settings. Nullable: rows saved before they were
  /// tracked (and, for the last two, runs that left them to the server).
  final String? model;

  /// Edited afterwards, as a perf run's meta.json: a name shown instead of
  /// [model], the hardware, the server's version and commit, tags (a JSON
  /// list) and notes.
  final String? modelAlias;
  final String? hardware;
  final String? serverVersion;
  final String? serverCommit;
  final String tagsJson;
  final String notes;
  final int? maxTokens;
  final double? temperature;
  final bool ignoreEos;
  final int batchSize;
  final double aggregateTokensPerSecond;
  final int completed;
  final int medianTtftMs;
  final int elapsedMs;
  final DateTime createdAt;

  /// JSON-encoded `List<BenchmarkRequest>` — the saved per-request responses.
  final String requestsJson;

  /// JSON-encoded `List<BenchmarkSample>` — the throughput time-series.
  final String samplesJson;
  const SavedBenchmarkRow({
    required this.id,
    required this.name,
    required this.endpoint,
    this.machineName,
    required this.prompt,
    this.audioName,
    this.requestMode,
    this.model,
    this.modelAlias,
    this.hardware,
    this.serverVersion,
    this.serverCommit,
    required this.tagsJson,
    required this.notes,
    this.maxTokens,
    this.temperature,
    required this.ignoreEos,
    required this.batchSize,
    required this.aggregateTokensPerSecond,
    required this.completed,
    required this.medianTtftMs,
    required this.elapsedMs,
    required this.createdAt,
    required this.requestsJson,
    required this.samplesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['endpoint'] = Variable<String>(endpoint);
    if (!nullToAbsent || machineName != null) {
      map['machine_name'] = Variable<String>(machineName);
    }
    map['prompt'] = Variable<String>(prompt);
    if (!nullToAbsent || audioName != null) {
      map['audio_name'] = Variable<String>(audioName);
    }
    if (!nullToAbsent || requestMode != null) {
      map['request_mode'] = Variable<String>(requestMode);
    }
    if (!nullToAbsent || model != null) {
      map['model'] = Variable<String>(model);
    }
    if (!nullToAbsent || modelAlias != null) {
      map['model_alias'] = Variable<String>(modelAlias);
    }
    if (!nullToAbsent || hardware != null) {
      map['hardware'] = Variable<String>(hardware);
    }
    if (!nullToAbsent || serverVersion != null) {
      map['server_version'] = Variable<String>(serverVersion);
    }
    if (!nullToAbsent || serverCommit != null) {
      map['server_commit'] = Variable<String>(serverCommit);
    }
    map['tags_json'] = Variable<String>(tagsJson);
    map['notes'] = Variable<String>(notes);
    if (!nullToAbsent || maxTokens != null) {
      map['max_tokens'] = Variable<int>(maxTokens);
    }
    if (!nullToAbsent || temperature != null) {
      map['temperature'] = Variable<double>(temperature);
    }
    map['ignore_eos'] = Variable<bool>(ignoreEos);
    map['batch_size'] = Variable<int>(batchSize);
    map['aggregate_tokens_per_second'] = Variable<double>(
      aggregateTokensPerSecond,
    );
    map['completed'] = Variable<int>(completed);
    map['median_ttft_ms'] = Variable<int>(medianTtftMs);
    map['elapsed_ms'] = Variable<int>(elapsedMs);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['requests_json'] = Variable<String>(requestsJson);
    map['samples_json'] = Variable<String>(samplesJson);
    return map;
  }

  SavedBenchmarksCompanion toCompanion(bool nullToAbsent) {
    return SavedBenchmarksCompanion(
      id: Value(id),
      name: Value(name),
      endpoint: Value(endpoint),
      machineName: machineName == null && nullToAbsent
          ? const Value.absent()
          : Value(machineName),
      prompt: Value(prompt),
      audioName: audioName == null && nullToAbsent
          ? const Value.absent()
          : Value(audioName),
      requestMode: requestMode == null && nullToAbsent
          ? const Value.absent()
          : Value(requestMode),
      model: model == null && nullToAbsent
          ? const Value.absent()
          : Value(model),
      modelAlias: modelAlias == null && nullToAbsent
          ? const Value.absent()
          : Value(modelAlias),
      hardware: hardware == null && nullToAbsent
          ? const Value.absent()
          : Value(hardware),
      serverVersion: serverVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(serverVersion),
      serverCommit: serverCommit == null && nullToAbsent
          ? const Value.absent()
          : Value(serverCommit),
      tagsJson: Value(tagsJson),
      notes: Value(notes),
      maxTokens: maxTokens == null && nullToAbsent
          ? const Value.absent()
          : Value(maxTokens),
      temperature: temperature == null && nullToAbsent
          ? const Value.absent()
          : Value(temperature),
      ignoreEos: Value(ignoreEos),
      batchSize: Value(batchSize),
      aggregateTokensPerSecond: Value(aggregateTokensPerSecond),
      completed: Value(completed),
      medianTtftMs: Value(medianTtftMs),
      elapsedMs: Value(elapsedMs),
      createdAt: Value(createdAt),
      requestsJson: Value(requestsJson),
      samplesJson: Value(samplesJson),
    );
  }

  factory SavedBenchmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedBenchmarkRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      endpoint: serializer.fromJson<String>(json['endpoint']),
      machineName: serializer.fromJson<String?>(json['machineName']),
      prompt: serializer.fromJson<String>(json['prompt']),
      audioName: serializer.fromJson<String?>(json['audioName']),
      requestMode: serializer.fromJson<String?>(json['requestMode']),
      model: serializer.fromJson<String?>(json['model']),
      modelAlias: serializer.fromJson<String?>(json['modelAlias']),
      hardware: serializer.fromJson<String?>(json['hardware']),
      serverVersion: serializer.fromJson<String?>(json['serverVersion']),
      serverCommit: serializer.fromJson<String?>(json['serverCommit']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      notes: serializer.fromJson<String>(json['notes']),
      maxTokens: serializer.fromJson<int?>(json['maxTokens']),
      temperature: serializer.fromJson<double?>(json['temperature']),
      ignoreEos: serializer.fromJson<bool>(json['ignoreEos']),
      batchSize: serializer.fromJson<int>(json['batchSize']),
      aggregateTokensPerSecond: serializer.fromJson<double>(
        json['aggregateTokensPerSecond'],
      ),
      completed: serializer.fromJson<int>(json['completed']),
      medianTtftMs: serializer.fromJson<int>(json['medianTtftMs']),
      elapsedMs: serializer.fromJson<int>(json['elapsedMs']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      requestsJson: serializer.fromJson<String>(json['requestsJson']),
      samplesJson: serializer.fromJson<String>(json['samplesJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'endpoint': serializer.toJson<String>(endpoint),
      'machineName': serializer.toJson<String?>(machineName),
      'prompt': serializer.toJson<String>(prompt),
      'audioName': serializer.toJson<String?>(audioName),
      'requestMode': serializer.toJson<String?>(requestMode),
      'model': serializer.toJson<String?>(model),
      'modelAlias': serializer.toJson<String?>(modelAlias),
      'hardware': serializer.toJson<String?>(hardware),
      'serverVersion': serializer.toJson<String?>(serverVersion),
      'serverCommit': serializer.toJson<String?>(serverCommit),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'notes': serializer.toJson<String>(notes),
      'maxTokens': serializer.toJson<int?>(maxTokens),
      'temperature': serializer.toJson<double?>(temperature),
      'ignoreEos': serializer.toJson<bool>(ignoreEos),
      'batchSize': serializer.toJson<int>(batchSize),
      'aggregateTokensPerSecond': serializer.toJson<double>(
        aggregateTokensPerSecond,
      ),
      'completed': serializer.toJson<int>(completed),
      'medianTtftMs': serializer.toJson<int>(medianTtftMs),
      'elapsedMs': serializer.toJson<int>(elapsedMs),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'requestsJson': serializer.toJson<String>(requestsJson),
      'samplesJson': serializer.toJson<String>(samplesJson),
    };
  }

  SavedBenchmarkRow copyWith({
    String? id,
    String? name,
    String? endpoint,
    Value<String?> machineName = const Value.absent(),
    String? prompt,
    Value<String?> audioName = const Value.absent(),
    Value<String?> requestMode = const Value.absent(),
    Value<String?> model = const Value.absent(),
    Value<String?> modelAlias = const Value.absent(),
    Value<String?> hardware = const Value.absent(),
    Value<String?> serverVersion = const Value.absent(),
    Value<String?> serverCommit = const Value.absent(),
    String? tagsJson,
    String? notes,
    Value<int?> maxTokens = const Value.absent(),
    Value<double?> temperature = const Value.absent(),
    bool? ignoreEos,
    int? batchSize,
    double? aggregateTokensPerSecond,
    int? completed,
    int? medianTtftMs,
    int? elapsedMs,
    DateTime? createdAt,
    String? requestsJson,
    String? samplesJson,
  }) => SavedBenchmarkRow(
    id: id ?? this.id,
    name: name ?? this.name,
    endpoint: endpoint ?? this.endpoint,
    machineName: machineName.present ? machineName.value : this.machineName,
    prompt: prompt ?? this.prompt,
    audioName: audioName.present ? audioName.value : this.audioName,
    requestMode: requestMode.present ? requestMode.value : this.requestMode,
    model: model.present ? model.value : this.model,
    modelAlias: modelAlias.present ? modelAlias.value : this.modelAlias,
    hardware: hardware.present ? hardware.value : this.hardware,
    serverVersion: serverVersion.present
        ? serverVersion.value
        : this.serverVersion,
    serverCommit: serverCommit.present ? serverCommit.value : this.serverCommit,
    tagsJson: tagsJson ?? this.tagsJson,
    notes: notes ?? this.notes,
    maxTokens: maxTokens.present ? maxTokens.value : this.maxTokens,
    temperature: temperature.present ? temperature.value : this.temperature,
    ignoreEos: ignoreEos ?? this.ignoreEos,
    batchSize: batchSize ?? this.batchSize,
    aggregateTokensPerSecond:
        aggregateTokensPerSecond ?? this.aggregateTokensPerSecond,
    completed: completed ?? this.completed,
    medianTtftMs: medianTtftMs ?? this.medianTtftMs,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    createdAt: createdAt ?? this.createdAt,
    requestsJson: requestsJson ?? this.requestsJson,
    samplesJson: samplesJson ?? this.samplesJson,
  );
  SavedBenchmarkRow copyWithCompanion(SavedBenchmarksCompanion data) {
    return SavedBenchmarkRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      endpoint: data.endpoint.present ? data.endpoint.value : this.endpoint,
      machineName: data.machineName.present
          ? data.machineName.value
          : this.machineName,
      prompt: data.prompt.present ? data.prompt.value : this.prompt,
      audioName: data.audioName.present ? data.audioName.value : this.audioName,
      requestMode: data.requestMode.present
          ? data.requestMode.value
          : this.requestMode,
      model: data.model.present ? data.model.value : this.model,
      modelAlias: data.modelAlias.present
          ? data.modelAlias.value
          : this.modelAlias,
      hardware: data.hardware.present ? data.hardware.value : this.hardware,
      serverVersion: data.serverVersion.present
          ? data.serverVersion.value
          : this.serverVersion,
      serverCommit: data.serverCommit.present
          ? data.serverCommit.value
          : this.serverCommit,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      notes: data.notes.present ? data.notes.value : this.notes,
      maxTokens: data.maxTokens.present ? data.maxTokens.value : this.maxTokens,
      temperature: data.temperature.present
          ? data.temperature.value
          : this.temperature,
      ignoreEos: data.ignoreEos.present ? data.ignoreEos.value : this.ignoreEos,
      batchSize: data.batchSize.present ? data.batchSize.value : this.batchSize,
      aggregateTokensPerSecond: data.aggregateTokensPerSecond.present
          ? data.aggregateTokensPerSecond.value
          : this.aggregateTokensPerSecond,
      completed: data.completed.present ? data.completed.value : this.completed,
      medianTtftMs: data.medianTtftMs.present
          ? data.medianTtftMs.value
          : this.medianTtftMs,
      elapsedMs: data.elapsedMs.present ? data.elapsedMs.value : this.elapsedMs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      requestsJson: data.requestsJson.present
          ? data.requestsJson.value
          : this.requestsJson,
      samplesJson: data.samplesJson.present
          ? data.samplesJson.value
          : this.samplesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedBenchmarkRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('endpoint: $endpoint, ')
          ..write('machineName: $machineName, ')
          ..write('prompt: $prompt, ')
          ..write('audioName: $audioName, ')
          ..write('requestMode: $requestMode, ')
          ..write('model: $model, ')
          ..write('modelAlias: $modelAlias, ')
          ..write('hardware: $hardware, ')
          ..write('serverVersion: $serverVersion, ')
          ..write('serverCommit: $serverCommit, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('notes: $notes, ')
          ..write('maxTokens: $maxTokens, ')
          ..write('temperature: $temperature, ')
          ..write('ignoreEos: $ignoreEos, ')
          ..write('batchSize: $batchSize, ')
          ..write('aggregateTokensPerSecond: $aggregateTokensPerSecond, ')
          ..write('completed: $completed, ')
          ..write('medianTtftMs: $medianTtftMs, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('createdAt: $createdAt, ')
          ..write('requestsJson: $requestsJson, ')
          ..write('samplesJson: $samplesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    endpoint,
    machineName,
    prompt,
    audioName,
    requestMode,
    model,
    modelAlias,
    hardware,
    serverVersion,
    serverCommit,
    tagsJson,
    notes,
    maxTokens,
    temperature,
    ignoreEos,
    batchSize,
    aggregateTokensPerSecond,
    completed,
    medianTtftMs,
    elapsedMs,
    createdAt,
    requestsJson,
    samplesJson,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedBenchmarkRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.endpoint == this.endpoint &&
          other.machineName == this.machineName &&
          other.prompt == this.prompt &&
          other.audioName == this.audioName &&
          other.requestMode == this.requestMode &&
          other.model == this.model &&
          other.modelAlias == this.modelAlias &&
          other.hardware == this.hardware &&
          other.serverVersion == this.serverVersion &&
          other.serverCommit == this.serverCommit &&
          other.tagsJson == this.tagsJson &&
          other.notes == this.notes &&
          other.maxTokens == this.maxTokens &&
          other.temperature == this.temperature &&
          other.ignoreEos == this.ignoreEos &&
          other.batchSize == this.batchSize &&
          other.aggregateTokensPerSecond == this.aggregateTokensPerSecond &&
          other.completed == this.completed &&
          other.medianTtftMs == this.medianTtftMs &&
          other.elapsedMs == this.elapsedMs &&
          other.createdAt == this.createdAt &&
          other.requestsJson == this.requestsJson &&
          other.samplesJson == this.samplesJson);
}

class SavedBenchmarksCompanion extends UpdateCompanion<SavedBenchmarkRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> endpoint;
  final Value<String?> machineName;
  final Value<String> prompt;
  final Value<String?> audioName;
  final Value<String?> requestMode;
  final Value<String?> model;
  final Value<String?> modelAlias;
  final Value<String?> hardware;
  final Value<String?> serverVersion;
  final Value<String?> serverCommit;
  final Value<String> tagsJson;
  final Value<String> notes;
  final Value<int?> maxTokens;
  final Value<double?> temperature;
  final Value<bool> ignoreEos;
  final Value<int> batchSize;
  final Value<double> aggregateTokensPerSecond;
  final Value<int> completed;
  final Value<int> medianTtftMs;
  final Value<int> elapsedMs;
  final Value<DateTime> createdAt;
  final Value<String> requestsJson;
  final Value<String> samplesJson;
  final Value<int> rowid;
  const SavedBenchmarksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.endpoint = const Value.absent(),
    this.machineName = const Value.absent(),
    this.prompt = const Value.absent(),
    this.audioName = const Value.absent(),
    this.requestMode = const Value.absent(),
    this.model = const Value.absent(),
    this.modelAlias = const Value.absent(),
    this.hardware = const Value.absent(),
    this.serverVersion = const Value.absent(),
    this.serverCommit = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.notes = const Value.absent(),
    this.maxTokens = const Value.absent(),
    this.temperature = const Value.absent(),
    this.ignoreEos = const Value.absent(),
    this.batchSize = const Value.absent(),
    this.aggregateTokensPerSecond = const Value.absent(),
    this.completed = const Value.absent(),
    this.medianTtftMs = const Value.absent(),
    this.elapsedMs = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.requestsJson = const Value.absent(),
    this.samplesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedBenchmarksCompanion.insert({
    required String id,
    required String name,
    required String endpoint,
    this.machineName = const Value.absent(),
    required String prompt,
    this.audioName = const Value.absent(),
    this.requestMode = const Value.absent(),
    this.model = const Value.absent(),
    this.modelAlias = const Value.absent(),
    this.hardware = const Value.absent(),
    this.serverVersion = const Value.absent(),
    this.serverCommit = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.notes = const Value.absent(),
    this.maxTokens = const Value.absent(),
    this.temperature = const Value.absent(),
    this.ignoreEos = const Value.absent(),
    required int batchSize,
    required double aggregateTokensPerSecond,
    required int completed,
    required int medianTtftMs,
    required int elapsedMs,
    required DateTime createdAt,
    this.requestsJson = const Value.absent(),
    this.samplesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       endpoint = Value(endpoint),
       prompt = Value(prompt),
       batchSize = Value(batchSize),
       aggregateTokensPerSecond = Value(aggregateTokensPerSecond),
       completed = Value(completed),
       medianTtftMs = Value(medianTtftMs),
       elapsedMs = Value(elapsedMs),
       createdAt = Value(createdAt);
  static Insertable<SavedBenchmarkRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? endpoint,
    Expression<String>? machineName,
    Expression<String>? prompt,
    Expression<String>? audioName,
    Expression<String>? requestMode,
    Expression<String>? model,
    Expression<String>? modelAlias,
    Expression<String>? hardware,
    Expression<String>? serverVersion,
    Expression<String>? serverCommit,
    Expression<String>? tagsJson,
    Expression<String>? notes,
    Expression<int>? maxTokens,
    Expression<double>? temperature,
    Expression<bool>? ignoreEos,
    Expression<int>? batchSize,
    Expression<double>? aggregateTokensPerSecond,
    Expression<int>? completed,
    Expression<int>? medianTtftMs,
    Expression<int>? elapsedMs,
    Expression<DateTime>? createdAt,
    Expression<String>? requestsJson,
    Expression<String>? samplesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (endpoint != null) 'endpoint': endpoint,
      if (machineName != null) 'machine_name': machineName,
      if (prompt != null) 'prompt': prompt,
      if (audioName != null) 'audio_name': audioName,
      if (requestMode != null) 'request_mode': requestMode,
      if (model != null) 'model': model,
      if (modelAlias != null) 'model_alias': modelAlias,
      if (hardware != null) 'hardware': hardware,
      if (serverVersion != null) 'server_version': serverVersion,
      if (serverCommit != null) 'server_commit': serverCommit,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (notes != null) 'notes': notes,
      if (maxTokens != null) 'max_tokens': maxTokens,
      if (temperature != null) 'temperature': temperature,
      if (ignoreEos != null) 'ignore_eos': ignoreEos,
      if (batchSize != null) 'batch_size': batchSize,
      if (aggregateTokensPerSecond != null)
        'aggregate_tokens_per_second': aggregateTokensPerSecond,
      if (completed != null) 'completed': completed,
      if (medianTtftMs != null) 'median_ttft_ms': medianTtftMs,
      if (elapsedMs != null) 'elapsed_ms': elapsedMs,
      if (createdAt != null) 'created_at': createdAt,
      if (requestsJson != null) 'requests_json': requestsJson,
      if (samplesJson != null) 'samples_json': samplesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedBenchmarksCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? endpoint,
    Value<String?>? machineName,
    Value<String>? prompt,
    Value<String?>? audioName,
    Value<String?>? requestMode,
    Value<String?>? model,
    Value<String?>? modelAlias,
    Value<String?>? hardware,
    Value<String?>? serverVersion,
    Value<String?>? serverCommit,
    Value<String>? tagsJson,
    Value<String>? notes,
    Value<int?>? maxTokens,
    Value<double?>? temperature,
    Value<bool>? ignoreEos,
    Value<int>? batchSize,
    Value<double>? aggregateTokensPerSecond,
    Value<int>? completed,
    Value<int>? medianTtftMs,
    Value<int>? elapsedMs,
    Value<DateTime>? createdAt,
    Value<String>? requestsJson,
    Value<String>? samplesJson,
    Value<int>? rowid,
  }) {
    return SavedBenchmarksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      endpoint: endpoint ?? this.endpoint,
      machineName: machineName ?? this.machineName,
      prompt: prompt ?? this.prompt,
      audioName: audioName ?? this.audioName,
      requestMode: requestMode ?? this.requestMode,
      model: model ?? this.model,
      modelAlias: modelAlias ?? this.modelAlias,
      hardware: hardware ?? this.hardware,
      serverVersion: serverVersion ?? this.serverVersion,
      serverCommit: serverCommit ?? this.serverCommit,
      tagsJson: tagsJson ?? this.tagsJson,
      notes: notes ?? this.notes,
      maxTokens: maxTokens ?? this.maxTokens,
      temperature: temperature ?? this.temperature,
      ignoreEos: ignoreEos ?? this.ignoreEos,
      batchSize: batchSize ?? this.batchSize,
      aggregateTokensPerSecond:
          aggregateTokensPerSecond ?? this.aggregateTokensPerSecond,
      completed: completed ?? this.completed,
      medianTtftMs: medianTtftMs ?? this.medianTtftMs,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      createdAt: createdAt ?? this.createdAt,
      requestsJson: requestsJson ?? this.requestsJson,
      samplesJson: samplesJson ?? this.samplesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (endpoint.present) {
      map['endpoint'] = Variable<String>(endpoint.value);
    }
    if (machineName.present) {
      map['machine_name'] = Variable<String>(machineName.value);
    }
    if (prompt.present) {
      map['prompt'] = Variable<String>(prompt.value);
    }
    if (audioName.present) {
      map['audio_name'] = Variable<String>(audioName.value);
    }
    if (requestMode.present) {
      map['request_mode'] = Variable<String>(requestMode.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (modelAlias.present) {
      map['model_alias'] = Variable<String>(modelAlias.value);
    }
    if (hardware.present) {
      map['hardware'] = Variable<String>(hardware.value);
    }
    if (serverVersion.present) {
      map['server_version'] = Variable<String>(serverVersion.value);
    }
    if (serverCommit.present) {
      map['server_commit'] = Variable<String>(serverCommit.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (maxTokens.present) {
      map['max_tokens'] = Variable<int>(maxTokens.value);
    }
    if (temperature.present) {
      map['temperature'] = Variable<double>(temperature.value);
    }
    if (ignoreEos.present) {
      map['ignore_eos'] = Variable<bool>(ignoreEos.value);
    }
    if (batchSize.present) {
      map['batch_size'] = Variable<int>(batchSize.value);
    }
    if (aggregateTokensPerSecond.present) {
      map['aggregate_tokens_per_second'] = Variable<double>(
        aggregateTokensPerSecond.value,
      );
    }
    if (completed.present) {
      map['completed'] = Variable<int>(completed.value);
    }
    if (medianTtftMs.present) {
      map['median_ttft_ms'] = Variable<int>(medianTtftMs.value);
    }
    if (elapsedMs.present) {
      map['elapsed_ms'] = Variable<int>(elapsedMs.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (requestsJson.present) {
      map['requests_json'] = Variable<String>(requestsJson.value);
    }
    if (samplesJson.present) {
      map['samples_json'] = Variable<String>(samplesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedBenchmarksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('endpoint: $endpoint, ')
          ..write('machineName: $machineName, ')
          ..write('prompt: $prompt, ')
          ..write('audioName: $audioName, ')
          ..write('requestMode: $requestMode, ')
          ..write('model: $model, ')
          ..write('modelAlias: $modelAlias, ')
          ..write('hardware: $hardware, ')
          ..write('serverVersion: $serverVersion, ')
          ..write('serverCommit: $serverCommit, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('notes: $notes, ')
          ..write('maxTokens: $maxTokens, ')
          ..write('temperature: $temperature, ')
          ..write('ignoreEos: $ignoreEos, ')
          ..write('batchSize: $batchSize, ')
          ..write('aggregateTokensPerSecond: $aggregateTokensPerSecond, ')
          ..write('completed: $completed, ')
          ..write('medianTtftMs: $medianTtftMs, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('createdAt: $createdAt, ')
          ..write('requestsJson: $requestsJson, ')
          ..write('samplesJson: $samplesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PerfReportsTable extends PerfReports
    with TableInfo<$PerfReportsTable, PerfReportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PerfReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _machineNameMeta = const VerificationMeta(
    'machineName',
  );
  @override
  late final GeneratedColumn<String> machineName = GeneratedColumn<String>(
    'machine_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endpointMeta = const VerificationMeta(
    'endpoint',
  );
  @override
  late final GeneratedColumn<String> endpoint = GeneratedColumn<String>(
    'endpoint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalRequestsMeta = const VerificationMeta(
    'totalRequests',
  );
  @override
  late final GeneratedColumn<int> totalRequests = GeneratedColumn<int>(
    'total_requests',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tokensPerSecondMeta = const VerificationMeta(
    'tokensPerSecond',
  );
  @override
  late final GeneratedColumn<double> tokensPerSecond = GeneratedColumn<double>(
    'tokens_per_second',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requestsPerSecondMeta = const VerificationMeta(
    'requestsPerSecond',
  );
  @override
  late final GeneratedColumn<double> requestsPerSecond =
      GeneratedColumn<double>(
        'requests_per_second',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _reportJsonMeta = const VerificationMeta(
    'reportJson',
  );
  @override
  late final GeneratedColumn<String> reportJson = GeneratedColumn<String>(
    'report_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    machineName,
    endpoint,
    createdAt,
    totalRequests,
    tokensPerSecond,
    requestsPerSecond,
    reportJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'perf_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<PerfReportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('machine_name')) {
      context.handle(
        _machineNameMeta,
        machineName.isAcceptableOrUnknown(
          data['machine_name']!,
          _machineNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_machineNameMeta);
    }
    if (data.containsKey('endpoint')) {
      context.handle(
        _endpointMeta,
        endpoint.isAcceptableOrUnknown(data['endpoint']!, _endpointMeta),
      );
    } else if (isInserting) {
      context.missing(_endpointMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('total_requests')) {
      context.handle(
        _totalRequestsMeta,
        totalRequests.isAcceptableOrUnknown(
          data['total_requests']!,
          _totalRequestsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalRequestsMeta);
    }
    if (data.containsKey('tokens_per_second')) {
      context.handle(
        _tokensPerSecondMeta,
        tokensPerSecond.isAcceptableOrUnknown(
          data['tokens_per_second']!,
          _tokensPerSecondMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tokensPerSecondMeta);
    }
    if (data.containsKey('requests_per_second')) {
      context.handle(
        _requestsPerSecondMeta,
        requestsPerSecond.isAcceptableOrUnknown(
          data['requests_per_second']!,
          _requestsPerSecondMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestsPerSecondMeta);
    }
    if (data.containsKey('report_json')) {
      context.handle(
        _reportJsonMeta,
        reportJson.isAcceptableOrUnknown(data['report_json']!, _reportJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PerfReportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PerfReportRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      machineName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}machine_name'],
      )!,
      endpoint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      totalRequests: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_requests'],
      )!,
      tokensPerSecond: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}tokens_per_second'],
      )!,
      requestsPerSecond: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}requests_per_second'],
      )!,
      reportJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_json'],
      )!,
    );
  }

  @override
  $PerfReportsTable createAlias(String alias) {
    return $PerfReportsTable(attachedDatabase, alias);
  }
}

class PerfReportRow extends DataClass implements Insertable<PerfReportRow> {
  final String id;
  final String name;
  final String machineName;
  final String endpoint;
  final DateTime createdAt;
  final int totalRequests;
  final double tokensPerSecond;
  final double requestsPerSecond;

  /// JSON-encoded remainder of the [PerfReport].
  final String reportJson;
  const PerfReportRow({
    required this.id,
    required this.name,
    required this.machineName,
    required this.endpoint,
    required this.createdAt,
    required this.totalRequests,
    required this.tokensPerSecond,
    required this.requestsPerSecond,
    required this.reportJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['machine_name'] = Variable<String>(machineName);
    map['endpoint'] = Variable<String>(endpoint);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['total_requests'] = Variable<int>(totalRequests);
    map['tokens_per_second'] = Variable<double>(tokensPerSecond);
    map['requests_per_second'] = Variable<double>(requestsPerSecond);
    map['report_json'] = Variable<String>(reportJson);
    return map;
  }

  PerfReportsCompanion toCompanion(bool nullToAbsent) {
    return PerfReportsCompanion(
      id: Value(id),
      name: Value(name),
      machineName: Value(machineName),
      endpoint: Value(endpoint),
      createdAt: Value(createdAt),
      totalRequests: Value(totalRequests),
      tokensPerSecond: Value(tokensPerSecond),
      requestsPerSecond: Value(requestsPerSecond),
      reportJson: Value(reportJson),
    );
  }

  factory PerfReportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PerfReportRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      machineName: serializer.fromJson<String>(json['machineName']),
      endpoint: serializer.fromJson<String>(json['endpoint']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      totalRequests: serializer.fromJson<int>(json['totalRequests']),
      tokensPerSecond: serializer.fromJson<double>(json['tokensPerSecond']),
      requestsPerSecond: serializer.fromJson<double>(json['requestsPerSecond']),
      reportJson: serializer.fromJson<String>(json['reportJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'machineName': serializer.toJson<String>(machineName),
      'endpoint': serializer.toJson<String>(endpoint),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'totalRequests': serializer.toJson<int>(totalRequests),
      'tokensPerSecond': serializer.toJson<double>(tokensPerSecond),
      'requestsPerSecond': serializer.toJson<double>(requestsPerSecond),
      'reportJson': serializer.toJson<String>(reportJson),
    };
  }

  PerfReportRow copyWith({
    String? id,
    String? name,
    String? machineName,
    String? endpoint,
    DateTime? createdAt,
    int? totalRequests,
    double? tokensPerSecond,
    double? requestsPerSecond,
    String? reportJson,
  }) => PerfReportRow(
    id: id ?? this.id,
    name: name ?? this.name,
    machineName: machineName ?? this.machineName,
    endpoint: endpoint ?? this.endpoint,
    createdAt: createdAt ?? this.createdAt,
    totalRequests: totalRequests ?? this.totalRequests,
    tokensPerSecond: tokensPerSecond ?? this.tokensPerSecond,
    requestsPerSecond: requestsPerSecond ?? this.requestsPerSecond,
    reportJson: reportJson ?? this.reportJson,
  );
  PerfReportRow copyWithCompanion(PerfReportsCompanion data) {
    return PerfReportRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      machineName: data.machineName.present
          ? data.machineName.value
          : this.machineName,
      endpoint: data.endpoint.present ? data.endpoint.value : this.endpoint,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      totalRequests: data.totalRequests.present
          ? data.totalRequests.value
          : this.totalRequests,
      tokensPerSecond: data.tokensPerSecond.present
          ? data.tokensPerSecond.value
          : this.tokensPerSecond,
      requestsPerSecond: data.requestsPerSecond.present
          ? data.requestsPerSecond.value
          : this.requestsPerSecond,
      reportJson: data.reportJson.present
          ? data.reportJson.value
          : this.reportJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PerfReportRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('machineName: $machineName, ')
          ..write('endpoint: $endpoint, ')
          ..write('createdAt: $createdAt, ')
          ..write('totalRequests: $totalRequests, ')
          ..write('tokensPerSecond: $tokensPerSecond, ')
          ..write('requestsPerSecond: $requestsPerSecond, ')
          ..write('reportJson: $reportJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    machineName,
    endpoint,
    createdAt,
    totalRequests,
    tokensPerSecond,
    requestsPerSecond,
    reportJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PerfReportRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.machineName == this.machineName &&
          other.endpoint == this.endpoint &&
          other.createdAt == this.createdAt &&
          other.totalRequests == this.totalRequests &&
          other.tokensPerSecond == this.tokensPerSecond &&
          other.requestsPerSecond == this.requestsPerSecond &&
          other.reportJson == this.reportJson);
}

class PerfReportsCompanion extends UpdateCompanion<PerfReportRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> machineName;
  final Value<String> endpoint;
  final Value<DateTime> createdAt;
  final Value<int> totalRequests;
  final Value<double> tokensPerSecond;
  final Value<double> requestsPerSecond;
  final Value<String> reportJson;
  final Value<int> rowid;
  const PerfReportsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.machineName = const Value.absent(),
    this.endpoint = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.totalRequests = const Value.absent(),
    this.tokensPerSecond = const Value.absent(),
    this.requestsPerSecond = const Value.absent(),
    this.reportJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PerfReportsCompanion.insert({
    required String id,
    required String name,
    required String machineName,
    required String endpoint,
    required DateTime createdAt,
    required int totalRequests,
    required double tokensPerSecond,
    required double requestsPerSecond,
    this.reportJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       machineName = Value(machineName),
       endpoint = Value(endpoint),
       createdAt = Value(createdAt),
       totalRequests = Value(totalRequests),
       tokensPerSecond = Value(tokensPerSecond),
       requestsPerSecond = Value(requestsPerSecond);
  static Insertable<PerfReportRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? machineName,
    Expression<String>? endpoint,
    Expression<DateTime>? createdAt,
    Expression<int>? totalRequests,
    Expression<double>? tokensPerSecond,
    Expression<double>? requestsPerSecond,
    Expression<String>? reportJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (machineName != null) 'machine_name': machineName,
      if (endpoint != null) 'endpoint': endpoint,
      if (createdAt != null) 'created_at': createdAt,
      if (totalRequests != null) 'total_requests': totalRequests,
      if (tokensPerSecond != null) 'tokens_per_second': tokensPerSecond,
      if (requestsPerSecond != null) 'requests_per_second': requestsPerSecond,
      if (reportJson != null) 'report_json': reportJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PerfReportsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? machineName,
    Value<String>? endpoint,
    Value<DateTime>? createdAt,
    Value<int>? totalRequests,
    Value<double>? tokensPerSecond,
    Value<double>? requestsPerSecond,
    Value<String>? reportJson,
    Value<int>? rowid,
  }) {
    return PerfReportsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      machineName: machineName ?? this.machineName,
      endpoint: endpoint ?? this.endpoint,
      createdAt: createdAt ?? this.createdAt,
      totalRequests: totalRequests ?? this.totalRequests,
      tokensPerSecond: tokensPerSecond ?? this.tokensPerSecond,
      requestsPerSecond: requestsPerSecond ?? this.requestsPerSecond,
      reportJson: reportJson ?? this.reportJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (machineName.present) {
      map['machine_name'] = Variable<String>(machineName.value);
    }
    if (endpoint.present) {
      map['endpoint'] = Variable<String>(endpoint.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (totalRequests.present) {
      map['total_requests'] = Variable<int>(totalRequests.value);
    }
    if (tokensPerSecond.present) {
      map['tokens_per_second'] = Variable<double>(tokensPerSecond.value);
    }
    if (requestsPerSecond.present) {
      map['requests_per_second'] = Variable<double>(requestsPerSecond.value);
    }
    if (reportJson.present) {
      map['report_json'] = Variable<String>(reportJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PerfReportsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('machineName: $machineName, ')
          ..write('endpoint: $endpoint, ')
          ..write('createdAt: $createdAt, ')
          ..write('totalRequests: $totalRequests, ')
          ..write('tokensPerSecond: $tokensPerSecond, ')
          ..write('requestsPerSecond: $requestsPerSecond, ')
          ..write('reportJson: $reportJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ApiEndpointsTable extends ApiEndpoints
    with TableInfo<$ApiEndpointsTable, ApiEndpointRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ApiEndpointsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasApiKeyMeta = const VerificationMeta(
    'hasApiKey',
  );
  @override
  late final GeneratedColumn<bool> hasApiKey = GeneratedColumn<bool>(
    'has_api_key',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_api_key" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    baseUrl,
    hasApiKey,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'api_endpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<ApiEndpointRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_baseUrlMeta);
    }
    if (data.containsKey('has_api_key')) {
      context.handle(
        _hasApiKeyMeta,
        hasApiKey.isAcceptableOrUnknown(data['has_api_key']!, _hasApiKeyMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ApiEndpointRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ApiEndpointRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      )!,
      hasApiKey: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_api_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ApiEndpointsTable createAlias(String alias) {
    return $ApiEndpointsTable(attachedDatabase, alias);
  }
}

class ApiEndpointRow extends DataClass implements Insertable<ApiEndpointRow> {
  final String id;
  final String name;
  final String baseUrl;
  final bool hasApiKey;
  final DateTime createdAt;
  const ApiEndpointRow({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.hasApiKey,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['base_url'] = Variable<String>(baseUrl);
    map['has_api_key'] = Variable<bool>(hasApiKey);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ApiEndpointsCompanion toCompanion(bool nullToAbsent) {
    return ApiEndpointsCompanion(
      id: Value(id),
      name: Value(name),
      baseUrl: Value(baseUrl),
      hasApiKey: Value(hasApiKey),
      createdAt: Value(createdAt),
    );
  }

  factory ApiEndpointRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ApiEndpointRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      baseUrl: serializer.fromJson<String>(json['baseUrl']),
      hasApiKey: serializer.fromJson<bool>(json['hasApiKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'baseUrl': serializer.toJson<String>(baseUrl),
      'hasApiKey': serializer.toJson<bool>(hasApiKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ApiEndpointRow copyWith({
    String? id,
    String? name,
    String? baseUrl,
    bool? hasApiKey,
    DateTime? createdAt,
  }) => ApiEndpointRow(
    id: id ?? this.id,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    hasApiKey: hasApiKey ?? this.hasApiKey,
    createdAt: createdAt ?? this.createdAt,
  );
  ApiEndpointRow copyWithCompanion(ApiEndpointsCompanion data) {
    return ApiEndpointRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      hasApiKey: data.hasApiKey.present ? data.hasApiKey.value : this.hasApiKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ApiEndpointRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('hasApiKey: $hasApiKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, baseUrl, hasApiKey, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ApiEndpointRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.baseUrl == this.baseUrl &&
          other.hasApiKey == this.hasApiKey &&
          other.createdAt == this.createdAt);
}

class ApiEndpointsCompanion extends UpdateCompanion<ApiEndpointRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> baseUrl;
  final Value<bool> hasApiKey;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ApiEndpointsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.hasApiKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ApiEndpointsCompanion.insert({
    required String id,
    required String name,
    required String baseUrl,
    this.hasApiKey = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       baseUrl = Value(baseUrl),
       createdAt = Value(createdAt);
  static Insertable<ApiEndpointRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? baseUrl,
    Expression<bool>? hasApiKey,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (baseUrl != null) 'base_url': baseUrl,
      if (hasApiKey != null) 'has_api_key': hasApiKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ApiEndpointsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? baseUrl,
    Value<bool>? hasApiKey,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ApiEndpointsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (hasApiKey.present) {
      map['has_api_key'] = Variable<bool>(hasApiKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ApiEndpointsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('hasApiKey: $hasApiKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MachinesTable machines = $MachinesTable(this);
  late final $BrowserHistoryEntriesTable browserHistoryEntries =
      $BrowserHistoryEntriesTable(this);
  late final $SavedBenchmarksTable savedBenchmarks = $SavedBenchmarksTable(
    this,
  );
  late final $PerfReportsTable perfReports = $PerfReportsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $ApiEndpointsTable apiEndpoints = $ApiEndpointsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    machines,
    browserHistoryEntries,
    savedBenchmarks,
    perfReports,
    settings,
    apiEndpoints,
  ];
}

typedef $$MachinesTableCreateCompanionBuilder =
    MachinesCompanion Function({
      required String id,
      required String name,
      required String address,
      Value<String?> vendor,
      Value<String?> gpus,
      Value<String?> memory,
      Value<bool> online,
      Value<int> rowid,
    });
typedef $$MachinesTableUpdateCompanionBuilder =
    MachinesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> address,
      Value<String?> vendor,
      Value<String?> gpus,
      Value<String?> memory,
      Value<bool> online,
      Value<int> rowid,
    });

class $$MachinesTableFilterComposer
    extends Composer<_$AppDatabase, $MachinesTable> {
  $$MachinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vendor => $composableBuilder(
    column: $table.vendor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gpus => $composableBuilder(
    column: $table.gpus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memory => $composableBuilder(
    column: $table.memory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get online => $composableBuilder(
    column: $table.online,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MachinesTableOrderingComposer
    extends Composer<_$AppDatabase, $MachinesTable> {
  $$MachinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vendor => $composableBuilder(
    column: $table.vendor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gpus => $composableBuilder(
    column: $table.gpus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memory => $composableBuilder(
    column: $table.memory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get online => $composableBuilder(
    column: $table.online,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MachinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MachinesTable> {
  $$MachinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get vendor =>
      $composableBuilder(column: $table.vendor, builder: (column) => column);

  GeneratedColumn<String> get gpus =>
      $composableBuilder(column: $table.gpus, builder: (column) => column);

  GeneratedColumn<String> get memory =>
      $composableBuilder(column: $table.memory, builder: (column) => column);

  GeneratedColumn<bool> get online =>
      $composableBuilder(column: $table.online, builder: (column) => column);
}

class $$MachinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MachinesTable,
          MachineRow,
          $$MachinesTableFilterComposer,
          $$MachinesTableOrderingComposer,
          $$MachinesTableAnnotationComposer,
          $$MachinesTableCreateCompanionBuilder,
          $$MachinesTableUpdateCompanionBuilder,
          (
            MachineRow,
            BaseReferences<_$AppDatabase, $MachinesTable, MachineRow>,
          ),
          MachineRow,
          PrefetchHooks Function()
        > {
  $$MachinesTableTableManager(_$AppDatabase db, $MachinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MachinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MachinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MachinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String?> vendor = const Value.absent(),
                Value<String?> gpus = const Value.absent(),
                Value<String?> memory = const Value.absent(),
                Value<bool> online = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MachinesCompanion(
                id: id,
                name: name,
                address: address,
                vendor: vendor,
                gpus: gpus,
                memory: memory,
                online: online,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String address,
                Value<String?> vendor = const Value.absent(),
                Value<String?> gpus = const Value.absent(),
                Value<String?> memory = const Value.absent(),
                Value<bool> online = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MachinesCompanion.insert(
                id: id,
                name: name,
                address: address,
                vendor: vendor,
                gpus: gpus,
                memory: memory,
                online: online,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MachinesTable, MachineRow>(table),
                  BaseReferences<_$AppDatabase, $MachinesTable, MachineRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MachinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MachinesTable,
      MachineRow,
      $$MachinesTableFilterComposer,
      $$MachinesTableOrderingComposer,
      $$MachinesTableAnnotationComposer,
      $$MachinesTableCreateCompanionBuilder,
      $$MachinesTableUpdateCompanionBuilder,
      (MachineRow, BaseReferences<_$AppDatabase, $MachinesTable, MachineRow>),
      MachineRow,
      PrefetchHooks Function()
    >;
typedef $$BrowserHistoryEntriesTableCreateCompanionBuilder =
    BrowserHistoryEntriesCompanion Function({
      required String url,
      required DateTime visitedAt,
      Value<int> rowid,
    });
typedef $$BrowserHistoryEntriesTableUpdateCompanionBuilder =
    BrowserHistoryEntriesCompanion Function({
      Value<String> url,
      Value<DateTime> visitedAt,
      Value<int> rowid,
    });

class $$BrowserHistoryEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $BrowserHistoryEntriesTable> {
  $$BrowserHistoryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BrowserHistoryEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $BrowserHistoryEntriesTable> {
  $$BrowserHistoryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BrowserHistoryEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BrowserHistoryEntriesTable> {
  $$BrowserHistoryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<DateTime> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);
}

class $$BrowserHistoryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BrowserHistoryEntriesTable,
          BrowserHistoryRow,
          $$BrowserHistoryEntriesTableFilterComposer,
          $$BrowserHistoryEntriesTableOrderingComposer,
          $$BrowserHistoryEntriesTableAnnotationComposer,
          $$BrowserHistoryEntriesTableCreateCompanionBuilder,
          $$BrowserHistoryEntriesTableUpdateCompanionBuilder,
          (
            BrowserHistoryRow,
            BaseReferences<
              _$AppDatabase,
              $BrowserHistoryEntriesTable,
              BrowserHistoryRow
            >,
          ),
          BrowserHistoryRow,
          PrefetchHooks Function()
        > {
  $$BrowserHistoryEntriesTableTableManager(
    _$AppDatabase db,
    $BrowserHistoryEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BrowserHistoryEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$BrowserHistoryEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BrowserHistoryEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> url = const Value.absent(),
                Value<DateTime> visitedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BrowserHistoryEntriesCompanion(
                url: url,
                visitedAt: visitedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String url,
                required DateTime visitedAt,
                Value<int> rowid = const Value.absent(),
              }) => BrowserHistoryEntriesCompanion.insert(
                url: url,
                visitedAt: visitedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BrowserHistoryEntriesTable, BrowserHistoryRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $BrowserHistoryEntriesTable,
                    BrowserHistoryRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BrowserHistoryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BrowserHistoryEntriesTable,
      BrowserHistoryRow,
      $$BrowserHistoryEntriesTableFilterComposer,
      $$BrowserHistoryEntriesTableOrderingComposer,
      $$BrowserHistoryEntriesTableAnnotationComposer,
      $$BrowserHistoryEntriesTableCreateCompanionBuilder,
      $$BrowserHistoryEntriesTableUpdateCompanionBuilder,
      (
        BrowserHistoryRow,
        BaseReferences<
          _$AppDatabase,
          $BrowserHistoryEntriesTable,
          BrowserHistoryRow
        >,
      ),
      BrowserHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$SavedBenchmarksTableCreateCompanionBuilder =
    SavedBenchmarksCompanion Function({
      required String id,
      required String name,
      required String endpoint,
      Value<String?> machineName,
      required String prompt,
      Value<String?> audioName,
      Value<String?> requestMode,
      Value<String?> model,
      Value<String?> modelAlias,
      Value<String?> hardware,
      Value<String?> serverVersion,
      Value<String?> serverCommit,
      Value<String> tagsJson,
      Value<String> notes,
      Value<int?> maxTokens,
      Value<double?> temperature,
      Value<bool> ignoreEos,
      required int batchSize,
      required double aggregateTokensPerSecond,
      required int completed,
      required int medianTtftMs,
      required int elapsedMs,
      required DateTime createdAt,
      Value<String> requestsJson,
      Value<String> samplesJson,
      Value<int> rowid,
    });
typedef $$SavedBenchmarksTableUpdateCompanionBuilder =
    SavedBenchmarksCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> endpoint,
      Value<String?> machineName,
      Value<String> prompt,
      Value<String?> audioName,
      Value<String?> requestMode,
      Value<String?> model,
      Value<String?> modelAlias,
      Value<String?> hardware,
      Value<String?> serverVersion,
      Value<String?> serverCommit,
      Value<String> tagsJson,
      Value<String> notes,
      Value<int?> maxTokens,
      Value<double?> temperature,
      Value<bool> ignoreEos,
      Value<int> batchSize,
      Value<double> aggregateTokensPerSecond,
      Value<int> completed,
      Value<int> medianTtftMs,
      Value<int> elapsedMs,
      Value<DateTime> createdAt,
      Value<String> requestsJson,
      Value<String> samplesJson,
      Value<int> rowid,
    });

class $$SavedBenchmarksTableFilterComposer
    extends Composer<_$AppDatabase, $SavedBenchmarksTable> {
  $$SavedBenchmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prompt => $composableBuilder(
    column: $table.prompt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioName => $composableBuilder(
    column: $table.audioName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestMode => $composableBuilder(
    column: $table.requestMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelAlias => $composableBuilder(
    column: $table.modelAlias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hardware => $composableBuilder(
    column: $table.hardware,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverVersion => $composableBuilder(
    column: $table.serverVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverCommit => $composableBuilder(
    column: $table.serverCommit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxTokens => $composableBuilder(
    column: $table.maxTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get ignoreEos => $composableBuilder(
    column: $table.ignoreEos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get batchSize => $composableBuilder(
    column: $table.batchSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get aggregateTokensPerSecond => $composableBuilder(
    column: $table.aggregateTokensPerSecond,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get medianTtftMs => $composableBuilder(
    column: $table.medianTtftMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestsJson => $composableBuilder(
    column: $table.requestsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get samplesJson => $composableBuilder(
    column: $table.samplesJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedBenchmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedBenchmarksTable> {
  $$SavedBenchmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prompt => $composableBuilder(
    column: $table.prompt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioName => $composableBuilder(
    column: $table.audioName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestMode => $composableBuilder(
    column: $table.requestMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelAlias => $composableBuilder(
    column: $table.modelAlias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hardware => $composableBuilder(
    column: $table.hardware,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverVersion => $composableBuilder(
    column: $table.serverVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverCommit => $composableBuilder(
    column: $table.serverCommit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxTokens => $composableBuilder(
    column: $table.maxTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get ignoreEos => $composableBuilder(
    column: $table.ignoreEos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get batchSize => $composableBuilder(
    column: $table.batchSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get aggregateTokensPerSecond => $composableBuilder(
    column: $table.aggregateTokensPerSecond,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completed => $composableBuilder(
    column: $table.completed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get medianTtftMs => $composableBuilder(
    column: $table.medianTtftMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestsJson => $composableBuilder(
    column: $table.requestsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get samplesJson => $composableBuilder(
    column: $table.samplesJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedBenchmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedBenchmarksTable> {
  $$SavedBenchmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get endpoint =>
      $composableBuilder(column: $table.endpoint, builder: (column) => column);

  GeneratedColumn<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prompt =>
      $composableBuilder(column: $table.prompt, builder: (column) => column);

  GeneratedColumn<String> get audioName =>
      $composableBuilder(column: $table.audioName, builder: (column) => column);

  GeneratedColumn<String> get requestMode => $composableBuilder(
    column: $table.requestMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<String> get modelAlias => $composableBuilder(
    column: $table.modelAlias,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hardware =>
      $composableBuilder(column: $table.hardware, builder: (column) => column);

  GeneratedColumn<String> get serverVersion => $composableBuilder(
    column: $table.serverVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverCommit => $composableBuilder(
    column: $table.serverCommit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get maxTokens =>
      $composableBuilder(column: $table.maxTokens, builder: (column) => column);

  GeneratedColumn<double> get temperature => $composableBuilder(
    column: $table.temperature,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get ignoreEos =>
      $composableBuilder(column: $table.ignoreEos, builder: (column) => column);

  GeneratedColumn<int> get batchSize =>
      $composableBuilder(column: $table.batchSize, builder: (column) => column);

  GeneratedColumn<double> get aggregateTokensPerSecond => $composableBuilder(
    column: $table.aggregateTokensPerSecond,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completed =>
      $composableBuilder(column: $table.completed, builder: (column) => column);

  GeneratedColumn<int> get medianTtftMs => $composableBuilder(
    column: $table.medianTtftMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get elapsedMs =>
      $composableBuilder(column: $table.elapsedMs, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get requestsJson => $composableBuilder(
    column: $table.requestsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get samplesJson => $composableBuilder(
    column: $table.samplesJson,
    builder: (column) => column,
  );
}

class $$SavedBenchmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedBenchmarksTable,
          SavedBenchmarkRow,
          $$SavedBenchmarksTableFilterComposer,
          $$SavedBenchmarksTableOrderingComposer,
          $$SavedBenchmarksTableAnnotationComposer,
          $$SavedBenchmarksTableCreateCompanionBuilder,
          $$SavedBenchmarksTableUpdateCompanionBuilder,
          (
            SavedBenchmarkRow,
            BaseReferences<
              _$AppDatabase,
              $SavedBenchmarksTable,
              SavedBenchmarkRow
            >,
          ),
          SavedBenchmarkRow,
          PrefetchHooks Function()
        > {
  $$SavedBenchmarksTableTableManager(
    _$AppDatabase db,
    $SavedBenchmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedBenchmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedBenchmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedBenchmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> endpoint = const Value.absent(),
                Value<String?> machineName = const Value.absent(),
                Value<String> prompt = const Value.absent(),
                Value<String?> audioName = const Value.absent(),
                Value<String?> requestMode = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<String?> modelAlias = const Value.absent(),
                Value<String?> hardware = const Value.absent(),
                Value<String?> serverVersion = const Value.absent(),
                Value<String?> serverCommit = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int?> maxTokens = const Value.absent(),
                Value<double?> temperature = const Value.absent(),
                Value<bool> ignoreEos = const Value.absent(),
                Value<int> batchSize = const Value.absent(),
                Value<double> aggregateTokensPerSecond = const Value.absent(),
                Value<int> completed = const Value.absent(),
                Value<int> medianTtftMs = const Value.absent(),
                Value<int> elapsedMs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> requestsJson = const Value.absent(),
                Value<String> samplesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedBenchmarksCompanion(
                id: id,
                name: name,
                endpoint: endpoint,
                machineName: machineName,
                prompt: prompt,
                audioName: audioName,
                requestMode: requestMode,
                model: model,
                modelAlias: modelAlias,
                hardware: hardware,
                serverVersion: serverVersion,
                serverCommit: serverCommit,
                tagsJson: tagsJson,
                notes: notes,
                maxTokens: maxTokens,
                temperature: temperature,
                ignoreEos: ignoreEos,
                batchSize: batchSize,
                aggregateTokensPerSecond: aggregateTokensPerSecond,
                completed: completed,
                medianTtftMs: medianTtftMs,
                elapsedMs: elapsedMs,
                createdAt: createdAt,
                requestsJson: requestsJson,
                samplesJson: samplesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String endpoint,
                Value<String?> machineName = const Value.absent(),
                required String prompt,
                Value<String?> audioName = const Value.absent(),
                Value<String?> requestMode = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<String?> modelAlias = const Value.absent(),
                Value<String?> hardware = const Value.absent(),
                Value<String?> serverVersion = const Value.absent(),
                Value<String?> serverCommit = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int?> maxTokens = const Value.absent(),
                Value<double?> temperature = const Value.absent(),
                Value<bool> ignoreEos = const Value.absent(),
                required int batchSize,
                required double aggregateTokensPerSecond,
                required int completed,
                required int medianTtftMs,
                required int elapsedMs,
                required DateTime createdAt,
                Value<String> requestsJson = const Value.absent(),
                Value<String> samplesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedBenchmarksCompanion.insert(
                id: id,
                name: name,
                endpoint: endpoint,
                machineName: machineName,
                prompt: prompt,
                audioName: audioName,
                requestMode: requestMode,
                model: model,
                modelAlias: modelAlias,
                hardware: hardware,
                serverVersion: serverVersion,
                serverCommit: serverCommit,
                tagsJson: tagsJson,
                notes: notes,
                maxTokens: maxTokens,
                temperature: temperature,
                ignoreEos: ignoreEos,
                batchSize: batchSize,
                aggregateTokensPerSecond: aggregateTokensPerSecond,
                completed: completed,
                medianTtftMs: medianTtftMs,
                elapsedMs: elapsedMs,
                createdAt: createdAt,
                requestsJson: requestsJson,
                samplesJson: samplesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedBenchmarksTable, SavedBenchmarkRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SavedBenchmarksTable,
                    SavedBenchmarkRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedBenchmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedBenchmarksTable,
      SavedBenchmarkRow,
      $$SavedBenchmarksTableFilterComposer,
      $$SavedBenchmarksTableOrderingComposer,
      $$SavedBenchmarksTableAnnotationComposer,
      $$SavedBenchmarksTableCreateCompanionBuilder,
      $$SavedBenchmarksTableUpdateCompanionBuilder,
      (
        SavedBenchmarkRow,
        BaseReferences<_$AppDatabase, $SavedBenchmarksTable, SavedBenchmarkRow>,
      ),
      SavedBenchmarkRow,
      PrefetchHooks Function()
    >;
typedef $$PerfReportsTableCreateCompanionBuilder =
    PerfReportsCompanion Function({
      required String id,
      required String name,
      required String machineName,
      required String endpoint,
      required DateTime createdAt,
      required int totalRequests,
      required double tokensPerSecond,
      required double requestsPerSecond,
      Value<String> reportJson,
      Value<int> rowid,
    });
typedef $$PerfReportsTableUpdateCompanionBuilder =
    PerfReportsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> machineName,
      Value<String> endpoint,
      Value<DateTime> createdAt,
      Value<int> totalRequests,
      Value<double> tokensPerSecond,
      Value<double> requestsPerSecond,
      Value<String> reportJson,
      Value<int> rowid,
    });

class $$PerfReportsTableFilterComposer
    extends Composer<_$AppDatabase, $PerfReportsTable> {
  $$PerfReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalRequests => $composableBuilder(
    column: $table.totalRequests,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get tokensPerSecond => $composableBuilder(
    column: $table.tokensPerSecond,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get requestsPerSecond => $composableBuilder(
    column: $table.requestsPerSecond,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportJson => $composableBuilder(
    column: $table.reportJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PerfReportsTableOrderingComposer
    extends Composer<_$AppDatabase, $PerfReportsTable> {
  $$PerfReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpoint => $composableBuilder(
    column: $table.endpoint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalRequests => $composableBuilder(
    column: $table.totalRequests,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get tokensPerSecond => $composableBuilder(
    column: $table.tokensPerSecond,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get requestsPerSecond => $composableBuilder(
    column: $table.requestsPerSecond,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportJson => $composableBuilder(
    column: $table.reportJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PerfReportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PerfReportsTable> {
  $$PerfReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get machineName => $composableBuilder(
    column: $table.machineName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endpoint =>
      $composableBuilder(column: $table.endpoint, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get totalRequests => $composableBuilder(
    column: $table.totalRequests,
    builder: (column) => column,
  );

  GeneratedColumn<double> get tokensPerSecond => $composableBuilder(
    column: $table.tokensPerSecond,
    builder: (column) => column,
  );

  GeneratedColumn<double> get requestsPerSecond => $composableBuilder(
    column: $table.requestsPerSecond,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportJson => $composableBuilder(
    column: $table.reportJson,
    builder: (column) => column,
  );
}

class $$PerfReportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PerfReportsTable,
          PerfReportRow,
          $$PerfReportsTableFilterComposer,
          $$PerfReportsTableOrderingComposer,
          $$PerfReportsTableAnnotationComposer,
          $$PerfReportsTableCreateCompanionBuilder,
          $$PerfReportsTableUpdateCompanionBuilder,
          (
            PerfReportRow,
            BaseReferences<_$AppDatabase, $PerfReportsTable, PerfReportRow>,
          ),
          PerfReportRow,
          PrefetchHooks Function()
        > {
  $$PerfReportsTableTableManager(_$AppDatabase db, $PerfReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PerfReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PerfReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PerfReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> machineName = const Value.absent(),
                Value<String> endpoint = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> totalRequests = const Value.absent(),
                Value<double> tokensPerSecond = const Value.absent(),
                Value<double> requestsPerSecond = const Value.absent(),
                Value<String> reportJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PerfReportsCompanion(
                id: id,
                name: name,
                machineName: machineName,
                endpoint: endpoint,
                createdAt: createdAt,
                totalRequests: totalRequests,
                tokensPerSecond: tokensPerSecond,
                requestsPerSecond: requestsPerSecond,
                reportJson: reportJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String machineName,
                required String endpoint,
                required DateTime createdAt,
                required int totalRequests,
                required double tokensPerSecond,
                required double requestsPerSecond,
                Value<String> reportJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PerfReportsCompanion.insert(
                id: id,
                name: name,
                machineName: machineName,
                endpoint: endpoint,
                createdAt: createdAt,
                totalRequests: totalRequests,
                tokensPerSecond: tokensPerSecond,
                requestsPerSecond: requestsPerSecond,
                reportJson: reportJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PerfReportsTable, PerfReportRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PerfReportsTable,
                    PerfReportRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PerfReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PerfReportsTable,
      PerfReportRow,
      $$PerfReportsTableFilterComposer,
      $$PerfReportsTableOrderingComposer,
      $$PerfReportsTableAnnotationComposer,
      $$PerfReportsTableCreateCompanionBuilder,
      $$PerfReportsTableUpdateCompanionBuilder,
      (
        PerfReportRow,
        BaseReferences<_$AppDatabase, $PerfReportsTable, PerfReportRow>,
      ),
      PerfReportRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder =
    SettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsTableUpdateCompanionBuilder =
    SettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$ApiEndpointsTableCreateCompanionBuilder =
    ApiEndpointsCompanion Function({
      required String id,
      required String name,
      required String baseUrl,
      Value<bool> hasApiKey,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$ApiEndpointsTableUpdateCompanionBuilder =
    ApiEndpointsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> baseUrl,
      Value<bool> hasApiKey,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$ApiEndpointsTableFilterComposer
    extends Composer<_$AppDatabase, $ApiEndpointsTable> {
  $$ApiEndpointsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasApiKey => $composableBuilder(
    column: $table.hasApiKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ApiEndpointsTableOrderingComposer
    extends Composer<_$AppDatabase, $ApiEndpointsTable> {
  $$ApiEndpointsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasApiKey => $composableBuilder(
    column: $table.hasApiKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ApiEndpointsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ApiEndpointsTable> {
  $$ApiEndpointsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<bool> get hasApiKey =>
      $composableBuilder(column: $table.hasApiKey, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ApiEndpointsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ApiEndpointsTable,
          ApiEndpointRow,
          $$ApiEndpointsTableFilterComposer,
          $$ApiEndpointsTableOrderingComposer,
          $$ApiEndpointsTableAnnotationComposer,
          $$ApiEndpointsTableCreateCompanionBuilder,
          $$ApiEndpointsTableUpdateCompanionBuilder,
          (
            ApiEndpointRow,
            BaseReferences<_$AppDatabase, $ApiEndpointsTable, ApiEndpointRow>,
          ),
          ApiEndpointRow,
          PrefetchHooks Function()
        > {
  $$ApiEndpointsTableTableManager(_$AppDatabase db, $ApiEndpointsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ApiEndpointsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ApiEndpointsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ApiEndpointsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> baseUrl = const Value.absent(),
                Value<bool> hasApiKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ApiEndpointsCompanion(
                id: id,
                name: name,
                baseUrl: baseUrl,
                hasApiKey: hasApiKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String baseUrl,
                Value<bool> hasApiKey = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ApiEndpointsCompanion.insert(
                id: id,
                name: name,
                baseUrl: baseUrl,
                hasApiKey: hasApiKey,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ApiEndpointsTable, ApiEndpointRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ApiEndpointsTable,
                    ApiEndpointRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ApiEndpointsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ApiEndpointsTable,
      ApiEndpointRow,
      $$ApiEndpointsTableFilterComposer,
      $$ApiEndpointsTableOrderingComposer,
      $$ApiEndpointsTableAnnotationComposer,
      $$ApiEndpointsTableCreateCompanionBuilder,
      $$ApiEndpointsTableUpdateCompanionBuilder,
      (
        ApiEndpointRow,
        BaseReferences<_$AppDatabase, $ApiEndpointsTable, ApiEndpointRow>,
      ),
      ApiEndpointRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MachinesTableTableManager get machines =>
      $$MachinesTableTableManager(_db, _db.machines);
  $$BrowserHistoryEntriesTableTableManager get browserHistoryEntries =>
      $$BrowserHistoryEntriesTableTableManager(_db, _db.browserHistoryEntries);
  $$SavedBenchmarksTableTableManager get savedBenchmarks =>
      $$SavedBenchmarksTableTableManager(_db, _db.savedBenchmarks);
  $$PerfReportsTableTableManager get perfReports =>
      $$PerfReportsTableTableManager(_db, _db.perfReports);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$ApiEndpointsTableTableManager get apiEndpoints =>
      $$ApiEndpointsTableTableManager(_db, _db.apiEndpoints);
}
