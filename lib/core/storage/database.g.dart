// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SearchHistoryTable extends SearchHistory
    with TableInfo<$SearchHistoryTable, SearchHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SearchHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _keywordMeta = const VerificationMeta(
    'keyword',
  );
  @override
  late final GeneratedColumn<String> keyword = GeneratedColumn<String>(
    'keyword',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
    'last_used_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, keyword, lastUsedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'search_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<SearchHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('keyword')) {
      context.handle(
        _keywordMeta,
        keyword.isAcceptableOrUnknown(data['keyword']!, _keywordMeta),
      );
    } else if (isInserting) {
      context.missing(_keywordMeta);
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastUsedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SearchHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SearchHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      keyword: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}keyword'],
      )!,
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_used_at'],
      )!,
    );
  }

  @override
  $SearchHistoryTable createAlias(String alias) {
    return $SearchHistoryTable(attachedDatabase, alias);
  }
}

class SearchHistoryData extends DataClass
    implements Insertable<SearchHistoryData> {
  final int id;
  final String keyword;
  final DateTime lastUsedAt;
  const SearchHistoryData({
    required this.id,
    required this.keyword,
    required this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['keyword'] = Variable<String>(keyword);
    map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    return map;
  }

  SearchHistoryCompanion toCompanion(bool nullToAbsent) {
    return SearchHistoryCompanion(
      id: Value(id),
      keyword: Value(keyword),
      lastUsedAt: Value(lastUsedAt),
    );
  }

  factory SearchHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SearchHistoryData(
      id: serializer.fromJson<int>(json['id']),
      keyword: serializer.fromJson<String>(json['keyword']),
      lastUsedAt: serializer.fromJson<DateTime>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'keyword': serializer.toJson<String>(keyword),
      'lastUsedAt': serializer.toJson<DateTime>(lastUsedAt),
    };
  }

  SearchHistoryData copyWith({
    int? id,
    String? keyword,
    DateTime? lastUsedAt,
  }) => SearchHistoryData(
    id: id ?? this.id,
    keyword: keyword ?? this.keyword,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );
  SearchHistoryData copyWithCompanion(SearchHistoryCompanion data) {
    return SearchHistoryData(
      id: data.id.present ? data.id.value : this.id,
      keyword: data.keyword.present ? data.keyword.value : this.keyword,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SearchHistoryData(')
          ..write('id: $id, ')
          ..write('keyword: $keyword, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, keyword, lastUsedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SearchHistoryData &&
          other.id == this.id &&
          other.keyword == this.keyword &&
          other.lastUsedAt == this.lastUsedAt);
}

class SearchHistoryCompanion extends UpdateCompanion<SearchHistoryData> {
  final Value<int> id;
  final Value<String> keyword;
  final Value<DateTime> lastUsedAt;
  const SearchHistoryCompanion({
    this.id = const Value.absent(),
    this.keyword = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
  });
  SearchHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String keyword,
    required DateTime lastUsedAt,
  }) : keyword = Value(keyword),
       lastUsedAt = Value(lastUsedAt);
  static Insertable<SearchHistoryData> custom({
    Expression<int>? id,
    Expression<String>? keyword,
    Expression<DateTime>? lastUsedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (keyword != null) 'keyword': keyword,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
    });
  }

  SearchHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? keyword,
    Value<DateTime>? lastUsedAt,
  }) {
    return SearchHistoryCompanion(
      id: id ?? this.id,
      keyword: keyword ?? this.keyword,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (keyword.present) {
      map['keyword'] = Variable<String>(keyword.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SearchHistoryCompanion(')
          ..write('id: $id, ')
          ..write('keyword: $keyword, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }
}

class $PlaylistTable extends Playlist
    with TableInfo<$PlaylistTable, PlaylistData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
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
  PlaylistData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PlaylistTable createAlias(String alias) {
    return $PlaylistTable(attachedDatabase, alias);
  }
}

class PlaylistData extends DataClass implements Insertable<PlaylistData> {
  final int id;
  final String name;
  final DateTime createdAt;
  const PlaylistData({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PlaylistCompanion toCompanion(bool nullToAbsent) {
    return PlaylistCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory PlaylistData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PlaylistData copyWith({int? id, String? name, DateTime? createdAt}) =>
      PlaylistData(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
      );
  PlaylistData copyWithCompanion(PlaylistCompanion data) {
    return PlaylistData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistData &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class PlaylistCompanion extends UpdateCompanion<PlaylistData> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  const PlaylistCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PlaylistCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required DateTime createdAt,
  }) : name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<PlaylistData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PlaylistCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
  }) {
    return PlaylistCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PlaylistSongTable extends PlaylistSong
    with TableInfo<$PlaylistSongTable, PlaylistSongData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistSongTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _playlistIdMeta = const VerificationMeta(
    'playlistId',
  );
  @override
  late final GeneratedColumn<int> playlistId = GeneratedColumn<int>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES playlist(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _songKeyMeta = const VerificationMeta(
    'songKey',
  );
  @override
  late final GeneratedColumn<String> songKey = GeneratedColumn<String>(
    'song_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songJsonMeta = const VerificationMeta(
    'songJson',
  );
  @override
  late final GeneratedColumn<String> songJson = GeneratedColumn<String>(
    'song_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    playlistId,
    songKey,
    songJson,
    addedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist_song';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistSongData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('playlist_id')) {
      context.handle(
        _playlistIdMeta,
        playlistId.isAcceptableOrUnknown(data['playlist_id']!, _playlistIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('song_key')) {
      context.handle(
        _songKeyMeta,
        songKey.isAcceptableOrUnknown(data['song_key']!, _songKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_songKeyMeta);
    }
    if (data.containsKey('song_json')) {
      context.handle(
        _songJsonMeta,
        songJson.isAcceptableOrUnknown(data['song_json']!, _songJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_songJsonMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {playlistId, songKey},
  ];
  @override
  PlaylistSongData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistSongData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      playlistId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}playlist_id'],
      )!,
      songKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_key'],
      )!,
      songJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_json'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $PlaylistSongTable createAlias(String alias) {
    return $PlaylistSongTable(attachedDatabase, alias);
  }
}

class PlaylistSongData extends DataClass
    implements Insertable<PlaylistSongData> {
  final int id;
  final int playlistId;
  final String songKey;
  final String songJson;
  final DateTime addedAt;
  const PlaylistSongData({
    required this.id,
    required this.playlistId,
    required this.songKey,
    required this.songJson,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['playlist_id'] = Variable<int>(playlistId);
    map['song_key'] = Variable<String>(songKey);
    map['song_json'] = Variable<String>(songJson);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  PlaylistSongCompanion toCompanion(bool nullToAbsent) {
    return PlaylistSongCompanion(
      id: Value(id),
      playlistId: Value(playlistId),
      songKey: Value(songKey),
      songJson: Value(songJson),
      addedAt: Value(addedAt),
    );
  }

  factory PlaylistSongData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistSongData(
      id: serializer.fromJson<int>(json['id']),
      playlistId: serializer.fromJson<int>(json['playlistId']),
      songKey: serializer.fromJson<String>(json['songKey']),
      songJson: serializer.fromJson<String>(json['songJson']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'playlistId': serializer.toJson<int>(playlistId),
      'songKey': serializer.toJson<String>(songKey),
      'songJson': serializer.toJson<String>(songJson),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  PlaylistSongData copyWith({
    int? id,
    int? playlistId,
    String? songKey,
    String? songJson,
    DateTime? addedAt,
  }) => PlaylistSongData(
    id: id ?? this.id,
    playlistId: playlistId ?? this.playlistId,
    songKey: songKey ?? this.songKey,
    songJson: songJson ?? this.songJson,
    addedAt: addedAt ?? this.addedAt,
  );
  PlaylistSongData copyWithCompanion(PlaylistSongCompanion data) {
    return PlaylistSongData(
      id: data.id.present ? data.id.value : this.id,
      playlistId: data.playlistId.present
          ? data.playlistId.value
          : this.playlistId,
      songKey: data.songKey.present ? data.songKey.value : this.songKey,
      songJson: data.songJson.present ? data.songJson.value : this.songJson,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistSongData(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('songKey: $songKey, ')
          ..write('songJson: $songJson, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, playlistId, songKey, songJson, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistSongData &&
          other.id == this.id &&
          other.playlistId == this.playlistId &&
          other.songKey == this.songKey &&
          other.songJson == this.songJson &&
          other.addedAt == this.addedAt);
}

class PlaylistSongCompanion extends UpdateCompanion<PlaylistSongData> {
  final Value<int> id;
  final Value<int> playlistId;
  final Value<String> songKey;
  final Value<String> songJson;
  final Value<DateTime> addedAt;
  const PlaylistSongCompanion({
    this.id = const Value.absent(),
    this.playlistId = const Value.absent(),
    this.songKey = const Value.absent(),
    this.songJson = const Value.absent(),
    this.addedAt = const Value.absent(),
  });
  PlaylistSongCompanion.insert({
    this.id = const Value.absent(),
    required int playlistId,
    required String songKey,
    required String songJson,
    required DateTime addedAt,
  }) : playlistId = Value(playlistId),
       songKey = Value(songKey),
       songJson = Value(songJson),
       addedAt = Value(addedAt);
  static Insertable<PlaylistSongData> custom({
    Expression<int>? id,
    Expression<int>? playlistId,
    Expression<String>? songKey,
    Expression<String>? songJson,
    Expression<DateTime>? addedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (playlistId != null) 'playlist_id': playlistId,
      if (songKey != null) 'song_key': songKey,
      if (songJson != null) 'song_json': songJson,
      if (addedAt != null) 'added_at': addedAt,
    });
  }

  PlaylistSongCompanion copyWith({
    Value<int>? id,
    Value<int>? playlistId,
    Value<String>? songKey,
    Value<String>? songJson,
    Value<DateTime>? addedAt,
  }) {
    return PlaylistSongCompanion(
      id: id ?? this.id,
      playlistId: playlistId ?? this.playlistId,
      songKey: songKey ?? this.songKey,
      songJson: songJson ?? this.songJson,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (playlistId.present) {
      map['playlist_id'] = Variable<int>(playlistId.value);
    }
    if (songKey.present) {
      map['song_key'] = Variable<String>(songKey.value);
    }
    if (songJson.present) {
      map['song_json'] = Variable<String>(songJson.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistSongCompanion(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('songKey: $songKey, ')
          ..write('songJson: $songJson, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }
}

class $RecentPlayedTable extends RecentPlayed
    with TableInfo<$RecentPlayedTable, RecentPlayedData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecentPlayedTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songKeyMeta = const VerificationMeta(
    'songKey',
  );
  @override
  late final GeneratedColumn<String> songKey = GeneratedColumn<String>(
    'song_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _songJsonMeta = const VerificationMeta(
    'songJson',
  );
  @override
  late final GeneratedColumn<String> songJson = GeneratedColumn<String>(
    'song_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPlayedAtMeta = const VerificationMeta(
    'lastPlayedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
    'last_played_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, songKey, songJson, lastPlayedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recent_played';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecentPlayedData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_key')) {
      context.handle(
        _songKeyMeta,
        songKey.isAcceptableOrUnknown(data['song_key']!, _songKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_songKeyMeta);
    }
    if (data.containsKey('song_json')) {
      context.handle(
        _songJsonMeta,
        songJson.isAcceptableOrUnknown(data['song_json']!, _songJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_songJsonMeta);
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
        _lastPlayedAtMeta,
        lastPlayedAt.isAcceptableOrUnknown(
          data['last_played_at']!,
          _lastPlayedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastPlayedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecentPlayedData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecentPlayedData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_key'],
      )!,
      songJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_json'],
      )!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_played_at'],
      )!,
    );
  }

  @override
  $RecentPlayedTable createAlias(String alias) {
    return $RecentPlayedTable(attachedDatabase, alias);
  }
}

class RecentPlayedData extends DataClass
    implements Insertable<RecentPlayedData> {
  final int id;
  final String songKey;
  final String songJson;
  final DateTime lastPlayedAt;
  const RecentPlayedData({
    required this.id,
    required this.songKey,
    required this.songJson,
    required this.lastPlayedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_key'] = Variable<String>(songKey);
    map['song_json'] = Variable<String>(songJson);
    map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    return map;
  }

  RecentPlayedCompanion toCompanion(bool nullToAbsent) {
    return RecentPlayedCompanion(
      id: Value(id),
      songKey: Value(songKey),
      songJson: Value(songJson),
      lastPlayedAt: Value(lastPlayedAt),
    );
  }

  factory RecentPlayedData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecentPlayedData(
      id: serializer.fromJson<int>(json['id']),
      songKey: serializer.fromJson<String>(json['songKey']),
      songJson: serializer.fromJson<String>(json['songJson']),
      lastPlayedAt: serializer.fromJson<DateTime>(json['lastPlayedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songKey': serializer.toJson<String>(songKey),
      'songJson': serializer.toJson<String>(songJson),
      'lastPlayedAt': serializer.toJson<DateTime>(lastPlayedAt),
    };
  }

  RecentPlayedData copyWith({
    int? id,
    String? songKey,
    String? songJson,
    DateTime? lastPlayedAt,
  }) => RecentPlayedData(
    id: id ?? this.id,
    songKey: songKey ?? this.songKey,
    songJson: songJson ?? this.songJson,
    lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
  );
  RecentPlayedData copyWithCompanion(RecentPlayedCompanion data) {
    return RecentPlayedData(
      id: data.id.present ? data.id.value : this.id,
      songKey: data.songKey.present ? data.songKey.value : this.songKey,
      songJson: data.songJson.present ? data.songJson.value : this.songJson,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecentPlayedData(')
          ..write('id: $id, ')
          ..write('songKey: $songKey, ')
          ..write('songJson: $songJson, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songKey, songJson, lastPlayedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecentPlayedData &&
          other.id == this.id &&
          other.songKey == this.songKey &&
          other.songJson == this.songJson &&
          other.lastPlayedAt == this.lastPlayedAt);
}

class RecentPlayedCompanion extends UpdateCompanion<RecentPlayedData> {
  final Value<int> id;
  final Value<String> songKey;
  final Value<String> songJson;
  final Value<DateTime> lastPlayedAt;
  const RecentPlayedCompanion({
    this.id = const Value.absent(),
    this.songKey = const Value.absent(),
    this.songJson = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
  });
  RecentPlayedCompanion.insert({
    this.id = const Value.absent(),
    required String songKey,
    required String songJson,
    required DateTime lastPlayedAt,
  }) : songKey = Value(songKey),
       songJson = Value(songJson),
       lastPlayedAt = Value(lastPlayedAt);
  static Insertable<RecentPlayedData> custom({
    Expression<int>? id,
    Expression<String>? songKey,
    Expression<String>? songJson,
    Expression<DateTime>? lastPlayedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songKey != null) 'song_key': songKey,
      if (songJson != null) 'song_json': songJson,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
    });
  }

  RecentPlayedCompanion copyWith({
    Value<int>? id,
    Value<String>? songKey,
    Value<String>? songJson,
    Value<DateTime>? lastPlayedAt,
  }) {
    return RecentPlayedCompanion(
      id: id ?? this.id,
      songKey: songKey ?? this.songKey,
      songJson: songJson ?? this.songJson,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songKey.present) {
      map['song_key'] = Variable<String>(songKey.value);
    }
    if (songJson.present) {
      map['song_json'] = Variable<String>(songJson.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecentPlayedCompanion(')
          ..write('id: $id, ')
          ..write('songKey: $songKey, ')
          ..write('songJson: $songJson, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }
}

class $DownloadTable extends Download
    with TableInfo<$DownloadTable, DownloadData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songKeyMeta = const VerificationMeta(
    'songKey',
  );
  @override
  late final GeneratedColumn<String> songKey = GeneratedColumn<String>(
    'song_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _songJsonMeta = const VerificationMeta(
    'songJson',
  );
  @override
  late final GeneratedColumn<String> songJson = GeneratedColumn<String>(
    'song_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qualityCodeMeta = const VerificationMeta(
    'qualityCode',
  );
  @override
  late final GeneratedColumn<String> qualityCode = GeneratedColumn<String>(
    'quality_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songKey,
    songJson,
    status,
    qualityCode,
    bytes,
    totalBytes,
    localPath,
    errorMessage,
    createdAt,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'downloads';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_key')) {
      context.handle(
        _songKeyMeta,
        songKey.isAcceptableOrUnknown(data['song_key']!, _songKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_songKeyMeta);
    }
    if (data.containsKey('song_json')) {
      context.handle(
        _songJsonMeta,
        songJson.isAcceptableOrUnknown(data['song_json']!, _songJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_songJsonMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('quality_code')) {
      context.handle(
        _qualityCodeMeta,
        qualityCode.isAcceptableOrUnknown(
          data['quality_code']!,
          _qualityCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_qualityCodeMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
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
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DownloadData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_key'],
      )!,
      songJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}song_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      qualityCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quality_code'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      ),
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  $DownloadTable createAlias(String alias) {
    return $DownloadTable(attachedDatabase, alias);
  }
}

class DownloadData extends DataClass implements Insertable<DownloadData> {
  final int id;
  final String songKey;
  final String songJson;
  final String status;
  final String qualityCode;
  final int bytes;
  final int totalBytes;
  final String? localPath;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? completedAt;
  const DownloadData({
    required this.id,
    required this.songKey,
    required this.songJson,
    required this.status,
    required this.qualityCode,
    required this.bytes,
    required this.totalBytes,
    this.localPath,
    this.errorMessage,
    required this.createdAt,
    this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_key'] = Variable<String>(songKey);
    map['song_json'] = Variable<String>(songJson);
    map['status'] = Variable<String>(status);
    map['quality_code'] = Variable<String>(qualityCode);
    map['bytes'] = Variable<int>(bytes);
    map['total_bytes'] = Variable<int>(totalBytes);
    if (!nullToAbsent || localPath != null) {
      map['local_path'] = Variable<String>(localPath);
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    return map;
  }

  DownloadCompanion toCompanion(bool nullToAbsent) {
    return DownloadCompanion(
      id: Value(id),
      songKey: Value(songKey),
      songJson: Value(songJson),
      status: Value(status),
      qualityCode: Value(qualityCode),
      bytes: Value(bytes),
      totalBytes: Value(totalBytes),
      localPath: localPath == null && nullToAbsent
          ? const Value.absent()
          : Value(localPath),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      createdAt: Value(createdAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory DownloadData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadData(
      id: serializer.fromJson<int>(json['id']),
      songKey: serializer.fromJson<String>(json['songKey']),
      songJson: serializer.fromJson<String>(json['songJson']),
      status: serializer.fromJson<String>(json['status']),
      qualityCode: serializer.fromJson<String>(json['qualityCode']),
      bytes: serializer.fromJson<int>(json['bytes']),
      totalBytes: serializer.fromJson<int>(json['totalBytes']),
      localPath: serializer.fromJson<String?>(json['localPath']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songKey': serializer.toJson<String>(songKey),
      'songJson': serializer.toJson<String>(songJson),
      'status': serializer.toJson<String>(status),
      'qualityCode': serializer.toJson<String>(qualityCode),
      'bytes': serializer.toJson<int>(bytes),
      'totalBytes': serializer.toJson<int>(totalBytes),
      'localPath': serializer.toJson<String?>(localPath),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
    };
  }

  DownloadData copyWith({
    int? id,
    String? songKey,
    String? songJson,
    String? status,
    String? qualityCode,
    int? bytes,
    int? totalBytes,
    Value<String?> localPath = const Value.absent(),
    Value<String?> errorMessage = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> completedAt = const Value.absent(),
  }) => DownloadData(
    id: id ?? this.id,
    songKey: songKey ?? this.songKey,
    songJson: songJson ?? this.songJson,
    status: status ?? this.status,
    qualityCode: qualityCode ?? this.qualityCode,
    bytes: bytes ?? this.bytes,
    totalBytes: totalBytes ?? this.totalBytes,
    localPath: localPath.present ? localPath.value : this.localPath,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    createdAt: createdAt ?? this.createdAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  DownloadData copyWithCompanion(DownloadCompanion data) {
    return DownloadData(
      id: data.id.present ? data.id.value : this.id,
      songKey: data.songKey.present ? data.songKey.value : this.songKey,
      songJson: data.songJson.present ? data.songJson.value : this.songJson,
      status: data.status.present ? data.status.value : this.status,
      qualityCode: data.qualityCode.present
          ? data.qualityCode.value
          : this.qualityCode,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadData(')
          ..write('id: $id, ')
          ..write('songKey: $songKey, ')
          ..write('songJson: $songJson, ')
          ..write('status: $status, ')
          ..write('qualityCode: $qualityCode, ')
          ..write('bytes: $bytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('localPath: $localPath, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    songKey,
    songJson,
    status,
    qualityCode,
    bytes,
    totalBytes,
    localPath,
    errorMessage,
    createdAt,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadData &&
          other.id == this.id &&
          other.songKey == this.songKey &&
          other.songJson == this.songJson &&
          other.status == this.status &&
          other.qualityCode == this.qualityCode &&
          other.bytes == this.bytes &&
          other.totalBytes == this.totalBytes &&
          other.localPath == this.localPath &&
          other.errorMessage == this.errorMessage &&
          other.createdAt == this.createdAt &&
          other.completedAt == this.completedAt);
}

class DownloadCompanion extends UpdateCompanion<DownloadData> {
  final Value<int> id;
  final Value<String> songKey;
  final Value<String> songJson;
  final Value<String> status;
  final Value<String> qualityCode;
  final Value<int> bytes;
  final Value<int> totalBytes;
  final Value<String?> localPath;
  final Value<String?> errorMessage;
  final Value<DateTime> createdAt;
  final Value<DateTime?> completedAt;
  const DownloadCompanion({
    this.id = const Value.absent(),
    this.songKey = const Value.absent(),
    this.songJson = const Value.absent(),
    this.status = const Value.absent(),
    this.qualityCode = const Value.absent(),
    this.bytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.localPath = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.completedAt = const Value.absent(),
  });
  DownloadCompanion.insert({
    this.id = const Value.absent(),
    required String songKey,
    required String songJson,
    required String status,
    required String qualityCode,
    this.bytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.localPath = const Value.absent(),
    this.errorMessage = const Value.absent(),
    required DateTime createdAt,
    this.completedAt = const Value.absent(),
  }) : songKey = Value(songKey),
       songJson = Value(songJson),
       status = Value(status),
       qualityCode = Value(qualityCode),
       createdAt = Value(createdAt);
  static Insertable<DownloadData> custom({
    Expression<int>? id,
    Expression<String>? songKey,
    Expression<String>? songJson,
    Expression<String>? status,
    Expression<String>? qualityCode,
    Expression<int>? bytes,
    Expression<int>? totalBytes,
    Expression<String>? localPath,
    Expression<String>? errorMessage,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? completedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songKey != null) 'song_key': songKey,
      if (songJson != null) 'song_json': songJson,
      if (status != null) 'status': status,
      if (qualityCode != null) 'quality_code': qualityCode,
      if (bytes != null) 'bytes': bytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (localPath != null) 'local_path': localPath,
      if (errorMessage != null) 'error_message': errorMessage,
      if (createdAt != null) 'created_at': createdAt,
      if (completedAt != null) 'completed_at': completedAt,
    });
  }

  DownloadCompanion copyWith({
    Value<int>? id,
    Value<String>? songKey,
    Value<String>? songJson,
    Value<String>? status,
    Value<String>? qualityCode,
    Value<int>? bytes,
    Value<int>? totalBytes,
    Value<String?>? localPath,
    Value<String?>? errorMessage,
    Value<DateTime>? createdAt,
    Value<DateTime?>? completedAt,
  }) {
    return DownloadCompanion(
      id: id ?? this.id,
      songKey: songKey ?? this.songKey,
      songJson: songJson ?? this.songJson,
      status: status ?? this.status,
      qualityCode: qualityCode ?? this.qualityCode,
      bytes: bytes ?? this.bytes,
      totalBytes: totalBytes ?? this.totalBytes,
      localPath: localPath ?? this.localPath,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songKey.present) {
      map['song_key'] = Variable<String>(songKey.value);
    }
    if (songJson.present) {
      map['song_json'] = Variable<String>(songJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (qualityCode.present) {
      map['quality_code'] = Variable<String>(qualityCode.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadCompanion(')
          ..write('id: $id, ')
          ..write('songKey: $songKey, ')
          ..write('songJson: $songJson, ')
          ..write('status: $status, ')
          ..write('qualityCode: $qualityCode, ')
          ..write('bytes: $bytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('localPath: $localPath, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }
}

class $AudioBookmarkTable extends AudioBookmark
    with TableInfo<$AudioBookmarkTable, AudioBookmarkData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AudioBookmarkTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _bookJsonMeta = const VerificationMeta(
    'bookJson',
  );
  @override
  late final GeneratedColumn<String> bookJson = GeneratedColumn<String>(
    'book_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalEpisodesMeta = const VerificationMeta(
    'totalEpisodes',
  );
  @override
  late final GeneratedColumn<int> totalEpisodes = GeneratedColumn<int>(
    'total_episodes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastEpisodeIndexMeta = const VerificationMeta(
    'lastEpisodeIndex',
  );
  @override
  late final GeneratedColumn<int> lastEpisodeIndex = GeneratedColumn<int>(
    'last_episode_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastEpisodeCidMeta = const VerificationMeta(
    'lastEpisodeCid',
  );
  @override
  late final GeneratedColumn<String> lastEpisodeCid = GeneratedColumn<String>(
    'last_episode_cid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastEpisodeTitleMeta = const VerificationMeta(
    'lastEpisodeTitle',
  );
  @override
  late final GeneratedColumn<String> lastEpisodeTitle = GeneratedColumn<String>(
    'last_episode_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPositionMsMeta = const VerificationMeta(
    'lastPositionMs',
  );
  @override
  late final GeneratedColumn<int> lastPositionMs = GeneratedColumn<int>(
    'last_position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastPlayedAtMeta = const VerificationMeta(
    'lastPlayedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastPlayedAt = GeneratedColumn<DateTime>(
    'last_played_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    bookJson,
    totalEpisodes,
    lastEpisodeIndex,
    lastEpisodeCid,
    lastEpisodeTitle,
    lastPositionMs,
    savedAt,
    lastPlayedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audio_bookmark';
  @override
  VerificationContext validateIntegrity(
    Insertable<AudioBookmarkData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('book_json')) {
      context.handle(
        _bookJsonMeta,
        bookJson.isAcceptableOrUnknown(data['book_json']!, _bookJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_bookJsonMeta);
    }
    if (data.containsKey('total_episodes')) {
      context.handle(
        _totalEpisodesMeta,
        totalEpisodes.isAcceptableOrUnknown(
          data['total_episodes']!,
          _totalEpisodesMeta,
        ),
      );
    }
    if (data.containsKey('last_episode_index')) {
      context.handle(
        _lastEpisodeIndexMeta,
        lastEpisodeIndex.isAcceptableOrUnknown(
          data['last_episode_index']!,
          _lastEpisodeIndexMeta,
        ),
      );
    }
    if (data.containsKey('last_episode_cid')) {
      context.handle(
        _lastEpisodeCidMeta,
        lastEpisodeCid.isAcceptableOrUnknown(
          data['last_episode_cid']!,
          _lastEpisodeCidMeta,
        ),
      );
    }
    if (data.containsKey('last_episode_title')) {
      context.handle(
        _lastEpisodeTitleMeta,
        lastEpisodeTitle.isAcceptableOrUnknown(
          data['last_episode_title']!,
          _lastEpisodeTitleMeta,
        ),
      );
    }
    if (data.containsKey('last_position_ms')) {
      context.handle(
        _lastPositionMsMeta,
        lastPositionMs.isAcceptableOrUnknown(
          data['last_position_ms']!,
          _lastPositionMsMeta,
        ),
      );
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    if (data.containsKey('last_played_at')) {
      context.handle(
        _lastPlayedAtMeta,
        lastPlayedAt.isAcceptableOrUnknown(
          data['last_played_at']!,
          _lastPlayedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AudioBookmarkData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AudioBookmarkData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      bookJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_json'],
      )!,
      totalEpisodes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_episodes'],
      )!,
      lastEpisodeIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_episode_index'],
      )!,
      lastEpisodeCid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_episode_cid'],
      ),
      lastEpisodeTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_episode_title'],
      ),
      lastPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_position_ms'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
      lastPlayedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_played_at'],
      ),
    );
  }

  @override
  $AudioBookmarkTable createAlias(String alias) {
    return $AudioBookmarkTable(attachedDatabase, alias);
  }
}

class AudioBookmarkData extends DataClass
    implements Insertable<AudioBookmarkData> {
  final int id;
  final String bookId;
  final String bookJson;
  final int totalEpisodes;
  final int lastEpisodeIndex;
  final String? lastEpisodeCid;
  final String? lastEpisodeTitle;
  final int lastPositionMs;
  final DateTime savedAt;
  final DateTime? lastPlayedAt;
  const AudioBookmarkData({
    required this.id,
    required this.bookId,
    required this.bookJson,
    required this.totalEpisodes,
    required this.lastEpisodeIndex,
    this.lastEpisodeCid,
    this.lastEpisodeTitle,
    required this.lastPositionMs,
    required this.savedAt,
    this.lastPlayedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<String>(bookId);
    map['book_json'] = Variable<String>(bookJson);
    map['total_episodes'] = Variable<int>(totalEpisodes);
    map['last_episode_index'] = Variable<int>(lastEpisodeIndex);
    if (!nullToAbsent || lastEpisodeCid != null) {
      map['last_episode_cid'] = Variable<String>(lastEpisodeCid);
    }
    if (!nullToAbsent || lastEpisodeTitle != null) {
      map['last_episode_title'] = Variable<String>(lastEpisodeTitle);
    }
    map['last_position_ms'] = Variable<int>(lastPositionMs);
    map['saved_at'] = Variable<DateTime>(savedAt);
    if (!nullToAbsent || lastPlayedAt != null) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt);
    }
    return map;
  }

  AudioBookmarkCompanion toCompanion(bool nullToAbsent) {
    return AudioBookmarkCompanion(
      id: Value(id),
      bookId: Value(bookId),
      bookJson: Value(bookJson),
      totalEpisodes: Value(totalEpisodes),
      lastEpisodeIndex: Value(lastEpisodeIndex),
      lastEpisodeCid: lastEpisodeCid == null && nullToAbsent
          ? const Value.absent()
          : Value(lastEpisodeCid),
      lastEpisodeTitle: lastEpisodeTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(lastEpisodeTitle),
      lastPositionMs: Value(lastPositionMs),
      savedAt: Value(savedAt),
      lastPlayedAt: lastPlayedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayedAt),
    );
  }

  factory AudioBookmarkData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AudioBookmarkData(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      bookJson: serializer.fromJson<String>(json['bookJson']),
      totalEpisodes: serializer.fromJson<int>(json['totalEpisodes']),
      lastEpisodeIndex: serializer.fromJson<int>(json['lastEpisodeIndex']),
      lastEpisodeCid: serializer.fromJson<String?>(json['lastEpisodeCid']),
      lastEpisodeTitle: serializer.fromJson<String?>(json['lastEpisodeTitle']),
      lastPositionMs: serializer.fromJson<int>(json['lastPositionMs']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
      lastPlayedAt: serializer.fromJson<DateTime?>(json['lastPlayedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<String>(bookId),
      'bookJson': serializer.toJson<String>(bookJson),
      'totalEpisodes': serializer.toJson<int>(totalEpisodes),
      'lastEpisodeIndex': serializer.toJson<int>(lastEpisodeIndex),
      'lastEpisodeCid': serializer.toJson<String?>(lastEpisodeCid),
      'lastEpisodeTitle': serializer.toJson<String?>(lastEpisodeTitle),
      'lastPositionMs': serializer.toJson<int>(lastPositionMs),
      'savedAt': serializer.toJson<DateTime>(savedAt),
      'lastPlayedAt': serializer.toJson<DateTime?>(lastPlayedAt),
    };
  }

  AudioBookmarkData copyWith({
    int? id,
    String? bookId,
    String? bookJson,
    int? totalEpisodes,
    int? lastEpisodeIndex,
    Value<String?> lastEpisodeCid = const Value.absent(),
    Value<String?> lastEpisodeTitle = const Value.absent(),
    int? lastPositionMs,
    DateTime? savedAt,
    Value<DateTime?> lastPlayedAt = const Value.absent(),
  }) => AudioBookmarkData(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    bookJson: bookJson ?? this.bookJson,
    totalEpisodes: totalEpisodes ?? this.totalEpisodes,
    lastEpisodeIndex: lastEpisodeIndex ?? this.lastEpisodeIndex,
    lastEpisodeCid: lastEpisodeCid.present
        ? lastEpisodeCid.value
        : this.lastEpisodeCid,
    lastEpisodeTitle: lastEpisodeTitle.present
        ? lastEpisodeTitle.value
        : this.lastEpisodeTitle,
    lastPositionMs: lastPositionMs ?? this.lastPositionMs,
    savedAt: savedAt ?? this.savedAt,
    lastPlayedAt: lastPlayedAt.present ? lastPlayedAt.value : this.lastPlayedAt,
  );
  AudioBookmarkData copyWithCompanion(AudioBookmarkCompanion data) {
    return AudioBookmarkData(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      bookJson: data.bookJson.present ? data.bookJson.value : this.bookJson,
      totalEpisodes: data.totalEpisodes.present
          ? data.totalEpisodes.value
          : this.totalEpisodes,
      lastEpisodeIndex: data.lastEpisodeIndex.present
          ? data.lastEpisodeIndex.value
          : this.lastEpisodeIndex,
      lastEpisodeCid: data.lastEpisodeCid.present
          ? data.lastEpisodeCid.value
          : this.lastEpisodeCid,
      lastEpisodeTitle: data.lastEpisodeTitle.present
          ? data.lastEpisodeTitle.value
          : this.lastEpisodeTitle,
      lastPositionMs: data.lastPositionMs.present
          ? data.lastPositionMs.value
          : this.lastPositionMs,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
      lastPlayedAt: data.lastPlayedAt.present
          ? data.lastPlayedAt.value
          : this.lastPlayedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AudioBookmarkData(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('bookJson: $bookJson, ')
          ..write('totalEpisodes: $totalEpisodes, ')
          ..write('lastEpisodeIndex: $lastEpisodeIndex, ')
          ..write('lastEpisodeCid: $lastEpisodeCid, ')
          ..write('lastEpisodeTitle: $lastEpisodeTitle, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('savedAt: $savedAt, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    bookJson,
    totalEpisodes,
    lastEpisodeIndex,
    lastEpisodeCid,
    lastEpisodeTitle,
    lastPositionMs,
    savedAt,
    lastPlayedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioBookmarkData &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.bookJson == this.bookJson &&
          other.totalEpisodes == this.totalEpisodes &&
          other.lastEpisodeIndex == this.lastEpisodeIndex &&
          other.lastEpisodeCid == this.lastEpisodeCid &&
          other.lastEpisodeTitle == this.lastEpisodeTitle &&
          other.lastPositionMs == this.lastPositionMs &&
          other.savedAt == this.savedAt &&
          other.lastPlayedAt == this.lastPlayedAt);
}

class AudioBookmarkCompanion extends UpdateCompanion<AudioBookmarkData> {
  final Value<int> id;
  final Value<String> bookId;
  final Value<String> bookJson;
  final Value<int> totalEpisodes;
  final Value<int> lastEpisodeIndex;
  final Value<String?> lastEpisodeCid;
  final Value<String?> lastEpisodeTitle;
  final Value<int> lastPositionMs;
  final Value<DateTime> savedAt;
  final Value<DateTime?> lastPlayedAt;
  const AudioBookmarkCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.bookJson = const Value.absent(),
    this.totalEpisodes = const Value.absent(),
    this.lastEpisodeIndex = const Value.absent(),
    this.lastEpisodeCid = const Value.absent(),
    this.lastEpisodeTitle = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.lastPlayedAt = const Value.absent(),
  });
  AudioBookmarkCompanion.insert({
    this.id = const Value.absent(),
    required String bookId,
    required String bookJson,
    this.totalEpisodes = const Value.absent(),
    this.lastEpisodeIndex = const Value.absent(),
    this.lastEpisodeCid = const Value.absent(),
    this.lastEpisodeTitle = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    required DateTime savedAt,
    this.lastPlayedAt = const Value.absent(),
  }) : bookId = Value(bookId),
       bookJson = Value(bookJson),
       savedAt = Value(savedAt);
  static Insertable<AudioBookmarkData> custom({
    Expression<int>? id,
    Expression<String>? bookId,
    Expression<String>? bookJson,
    Expression<int>? totalEpisodes,
    Expression<int>? lastEpisodeIndex,
    Expression<String>? lastEpisodeCid,
    Expression<String>? lastEpisodeTitle,
    Expression<int>? lastPositionMs,
    Expression<DateTime>? savedAt,
    Expression<DateTime>? lastPlayedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (bookJson != null) 'book_json': bookJson,
      if (totalEpisodes != null) 'total_episodes': totalEpisodes,
      if (lastEpisodeIndex != null) 'last_episode_index': lastEpisodeIndex,
      if (lastEpisodeCid != null) 'last_episode_cid': lastEpisodeCid,
      if (lastEpisodeTitle != null) 'last_episode_title': lastEpisodeTitle,
      if (lastPositionMs != null) 'last_position_ms': lastPositionMs,
      if (savedAt != null) 'saved_at': savedAt,
      if (lastPlayedAt != null) 'last_played_at': lastPlayedAt,
    });
  }

  AudioBookmarkCompanion copyWith({
    Value<int>? id,
    Value<String>? bookId,
    Value<String>? bookJson,
    Value<int>? totalEpisodes,
    Value<int>? lastEpisodeIndex,
    Value<String?>? lastEpisodeCid,
    Value<String?>? lastEpisodeTitle,
    Value<int>? lastPositionMs,
    Value<DateTime>? savedAt,
    Value<DateTime?>? lastPlayedAt,
  }) {
    return AudioBookmarkCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      bookJson: bookJson ?? this.bookJson,
      totalEpisodes: totalEpisodes ?? this.totalEpisodes,
      lastEpisodeIndex: lastEpisodeIndex ?? this.lastEpisodeIndex,
      lastEpisodeCid: lastEpisodeCid ?? this.lastEpisodeCid,
      lastEpisodeTitle: lastEpisodeTitle ?? this.lastEpisodeTitle,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
      savedAt: savedAt ?? this.savedAt,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (bookJson.present) {
      map['book_json'] = Variable<String>(bookJson.value);
    }
    if (totalEpisodes.present) {
      map['total_episodes'] = Variable<int>(totalEpisodes.value);
    }
    if (lastEpisodeIndex.present) {
      map['last_episode_index'] = Variable<int>(lastEpisodeIndex.value);
    }
    if (lastEpisodeCid.present) {
      map['last_episode_cid'] = Variable<String>(lastEpisodeCid.value);
    }
    if (lastEpisodeTitle.present) {
      map['last_episode_title'] = Variable<String>(lastEpisodeTitle.value);
    }
    if (lastPositionMs.present) {
      map['last_position_ms'] = Variable<int>(lastPositionMs.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    if (lastPlayedAt.present) {
      map['last_played_at'] = Variable<DateTime>(lastPlayedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AudioBookmarkCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('bookJson: $bookJson, ')
          ..write('totalEpisodes: $totalEpisodes, ')
          ..write('lastEpisodeIndex: $lastEpisodeIndex, ')
          ..write('lastEpisodeCid: $lastEpisodeCid, ')
          ..write('lastEpisodeTitle: $lastEpisodeTitle, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('savedAt: $savedAt, ')
          ..write('lastPlayedAt: $lastPlayedAt')
          ..write(')'))
        .toString();
  }
}

class $AudioResumeTable extends AudioResume
    with TableInfo<$AudioResumeTable, AudioResumeData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AudioResumeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _bookJsonMeta = const VerificationMeta(
    'bookJson',
  );
  @override
  late final GeneratedColumn<String> bookJson = GeneratedColumn<String>(
    'book_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalEpisodesMeta = const VerificationMeta(
    'totalEpisodes',
  );
  @override
  late final GeneratedColumn<int> totalEpisodes = GeneratedColumn<int>(
    'total_episodes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _episodeIndexMeta = const VerificationMeta(
    'episodeIndex',
  );
  @override
  late final GeneratedColumn<int> episodeIndex = GeneratedColumn<int>(
    'episode_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _episodeCidMeta = const VerificationMeta(
    'episodeCid',
  );
  @override
  late final GeneratedColumn<String> episodeCid = GeneratedColumn<String>(
    'episode_cid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _episodeTitleMeta = const VerificationMeta(
    'episodeTitle',
  );
  @override
  late final GeneratedColumn<String> episodeTitle = GeneratedColumn<String>(
    'episode_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookJson,
    totalEpisodes,
    episodeIndex,
    episodeCid,
    episodeTitle,
    positionMs,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audio_resume';
  @override
  VerificationContext validateIntegrity(
    Insertable<AudioResumeData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_json')) {
      context.handle(
        _bookJsonMeta,
        bookJson.isAcceptableOrUnknown(data['book_json']!, _bookJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_bookJsonMeta);
    }
    if (data.containsKey('total_episodes')) {
      context.handle(
        _totalEpisodesMeta,
        totalEpisodes.isAcceptableOrUnknown(
          data['total_episodes']!,
          _totalEpisodesMeta,
        ),
      );
    }
    if (data.containsKey('episode_index')) {
      context.handle(
        _episodeIndexMeta,
        episodeIndex.isAcceptableOrUnknown(
          data['episode_index']!,
          _episodeIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_episodeIndexMeta);
    }
    if (data.containsKey('episode_cid')) {
      context.handle(
        _episodeCidMeta,
        episodeCid.isAcceptableOrUnknown(data['episode_cid']!, _episodeCidMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeCidMeta);
    }
    if (data.containsKey('episode_title')) {
      context.handle(
        _episodeTitleMeta,
        episodeTitle.isAcceptableOrUnknown(
          data['episode_title']!,
          _episodeTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_episodeTitleMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AudioResumeData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AudioResumeData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_json'],
      )!,
      totalEpisodes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_episodes'],
      )!,
      episodeIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}episode_index'],
      )!,
      episodeCid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_cid'],
      )!,
      episodeTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_title'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AudioResumeTable createAlias(String alias) {
    return $AudioResumeTable(attachedDatabase, alias);
  }
}

class AudioResumeData extends DataClass implements Insertable<AudioResumeData> {
  final int id;
  final String bookJson;
  final int totalEpisodes;
  final int episodeIndex;
  final String episodeCid;
  final String episodeTitle;
  final int positionMs;
  final DateTime updatedAt;
  const AudioResumeData({
    required this.id,
    required this.bookJson,
    required this.totalEpisodes,
    required this.episodeIndex,
    required this.episodeCid,
    required this.episodeTitle,
    required this.positionMs,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_json'] = Variable<String>(bookJson);
    map['total_episodes'] = Variable<int>(totalEpisodes);
    map['episode_index'] = Variable<int>(episodeIndex);
    map['episode_cid'] = Variable<String>(episodeCid);
    map['episode_title'] = Variable<String>(episodeTitle);
    map['position_ms'] = Variable<int>(positionMs);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AudioResumeCompanion toCompanion(bool nullToAbsent) {
    return AudioResumeCompanion(
      id: Value(id),
      bookJson: Value(bookJson),
      totalEpisodes: Value(totalEpisodes),
      episodeIndex: Value(episodeIndex),
      episodeCid: Value(episodeCid),
      episodeTitle: Value(episodeTitle),
      positionMs: Value(positionMs),
      updatedAt: Value(updatedAt),
    );
  }

  factory AudioResumeData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AudioResumeData(
      id: serializer.fromJson<int>(json['id']),
      bookJson: serializer.fromJson<String>(json['bookJson']),
      totalEpisodes: serializer.fromJson<int>(json['totalEpisodes']),
      episodeIndex: serializer.fromJson<int>(json['episodeIndex']),
      episodeCid: serializer.fromJson<String>(json['episodeCid']),
      episodeTitle: serializer.fromJson<String>(json['episodeTitle']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookJson': serializer.toJson<String>(bookJson),
      'totalEpisodes': serializer.toJson<int>(totalEpisodes),
      'episodeIndex': serializer.toJson<int>(episodeIndex),
      'episodeCid': serializer.toJson<String>(episodeCid),
      'episodeTitle': serializer.toJson<String>(episodeTitle),
      'positionMs': serializer.toJson<int>(positionMs),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AudioResumeData copyWith({
    int? id,
    String? bookJson,
    int? totalEpisodes,
    int? episodeIndex,
    String? episodeCid,
    String? episodeTitle,
    int? positionMs,
    DateTime? updatedAt,
  }) => AudioResumeData(
    id: id ?? this.id,
    bookJson: bookJson ?? this.bookJson,
    totalEpisodes: totalEpisodes ?? this.totalEpisodes,
    episodeIndex: episodeIndex ?? this.episodeIndex,
    episodeCid: episodeCid ?? this.episodeCid,
    episodeTitle: episodeTitle ?? this.episodeTitle,
    positionMs: positionMs ?? this.positionMs,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AudioResumeData copyWithCompanion(AudioResumeCompanion data) {
    return AudioResumeData(
      id: data.id.present ? data.id.value : this.id,
      bookJson: data.bookJson.present ? data.bookJson.value : this.bookJson,
      totalEpisodes: data.totalEpisodes.present
          ? data.totalEpisodes.value
          : this.totalEpisodes,
      episodeIndex: data.episodeIndex.present
          ? data.episodeIndex.value
          : this.episodeIndex,
      episodeCid: data.episodeCid.present
          ? data.episodeCid.value
          : this.episodeCid,
      episodeTitle: data.episodeTitle.present
          ? data.episodeTitle.value
          : this.episodeTitle,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AudioResumeData(')
          ..write('id: $id, ')
          ..write('bookJson: $bookJson, ')
          ..write('totalEpisodes: $totalEpisodes, ')
          ..write('episodeIndex: $episodeIndex, ')
          ..write('episodeCid: $episodeCid, ')
          ..write('episodeTitle: $episodeTitle, ')
          ..write('positionMs: $positionMs, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookJson,
    totalEpisodes,
    episodeIndex,
    episodeCid,
    episodeTitle,
    positionMs,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioResumeData &&
          other.id == this.id &&
          other.bookJson == this.bookJson &&
          other.totalEpisodes == this.totalEpisodes &&
          other.episodeIndex == this.episodeIndex &&
          other.episodeCid == this.episodeCid &&
          other.episodeTitle == this.episodeTitle &&
          other.positionMs == this.positionMs &&
          other.updatedAt == this.updatedAt);
}

class AudioResumeCompanion extends UpdateCompanion<AudioResumeData> {
  final Value<int> id;
  final Value<String> bookJson;
  final Value<int> totalEpisodes;
  final Value<int> episodeIndex;
  final Value<String> episodeCid;
  final Value<String> episodeTitle;
  final Value<int> positionMs;
  final Value<DateTime> updatedAt;
  const AudioResumeCompanion({
    this.id = const Value.absent(),
    this.bookJson = const Value.absent(),
    this.totalEpisodes = const Value.absent(),
    this.episodeIndex = const Value.absent(),
    this.episodeCid = const Value.absent(),
    this.episodeTitle = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  AudioResumeCompanion.insert({
    this.id = const Value.absent(),
    required String bookJson,
    this.totalEpisodes = const Value.absent(),
    required int episodeIndex,
    required String episodeCid,
    required String episodeTitle,
    this.positionMs = const Value.absent(),
    required DateTime updatedAt,
  }) : bookJson = Value(bookJson),
       episodeIndex = Value(episodeIndex),
       episodeCid = Value(episodeCid),
       episodeTitle = Value(episodeTitle),
       updatedAt = Value(updatedAt);
  static Insertable<AudioResumeData> custom({
    Expression<int>? id,
    Expression<String>? bookJson,
    Expression<int>? totalEpisodes,
    Expression<int>? episodeIndex,
    Expression<String>? episodeCid,
    Expression<String>? episodeTitle,
    Expression<int>? positionMs,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookJson != null) 'book_json': bookJson,
      if (totalEpisodes != null) 'total_episodes': totalEpisodes,
      if (episodeIndex != null) 'episode_index': episodeIndex,
      if (episodeCid != null) 'episode_cid': episodeCid,
      if (episodeTitle != null) 'episode_title': episodeTitle,
      if (positionMs != null) 'position_ms': positionMs,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  AudioResumeCompanion copyWith({
    Value<int>? id,
    Value<String>? bookJson,
    Value<int>? totalEpisodes,
    Value<int>? episodeIndex,
    Value<String>? episodeCid,
    Value<String>? episodeTitle,
    Value<int>? positionMs,
    Value<DateTime>? updatedAt,
  }) {
    return AudioResumeCompanion(
      id: id ?? this.id,
      bookJson: bookJson ?? this.bookJson,
      totalEpisodes: totalEpisodes ?? this.totalEpisodes,
      episodeIndex: episodeIndex ?? this.episodeIndex,
      episodeCid: episodeCid ?? this.episodeCid,
      episodeTitle: episodeTitle ?? this.episodeTitle,
      positionMs: positionMs ?? this.positionMs,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookJson.present) {
      map['book_json'] = Variable<String>(bookJson.value);
    }
    if (totalEpisodes.present) {
      map['total_episodes'] = Variable<int>(totalEpisodes.value);
    }
    if (episodeIndex.present) {
      map['episode_index'] = Variable<int>(episodeIndex.value);
    }
    if (episodeCid.present) {
      map['episode_cid'] = Variable<String>(episodeCid.value);
    }
    if (episodeTitle.present) {
      map['episode_title'] = Variable<String>(episodeTitle.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AudioResumeCompanion(')
          ..write('id: $id, ')
          ..write('bookJson: $bookJson, ')
          ..write('totalEpisodes: $totalEpisodes, ')
          ..write('episodeIndex: $episodeIndex, ')
          ..write('episodeCid: $episodeCid, ')
          ..write('episodeTitle: $episodeTitle, ')
          ..write('positionMs: $positionMs, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AudioEpisodeCacheTable extends AudioEpisodeCache
    with TableInfo<$AudioEpisodeCacheTable, AudioEpisodeCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AudioEpisodeCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookKeyMeta = const VerificationMeta(
    'bookKey',
  );
  @override
  late final GeneratedColumn<String> bookKey = GeneratedColumn<String>(
    'book_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookJsonMeta = const VerificationMeta(
    'bookJson',
  );
  @override
  late final GeneratedColumn<String> bookJson = GeneratedColumn<String>(
    'book_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _episodeIndexMeta = const VerificationMeta(
    'episodeIndex',
  );
  @override
  late final GeneratedColumn<int> episodeIndex = GeneratedColumn<int>(
    'episode_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _episodeCidMeta = const VerificationMeta(
    'episodeCid',
  );
  @override
  late final GeneratedColumn<String> episodeCid = GeneratedColumn<String>(
    'episode_cid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _episodeTitleMeta = const VerificationMeta(
    'episodeTitle',
  );
  @override
  late final GeneratedColumn<String> episodeTitle = GeneratedColumn<String>(
    'episode_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAccessedAtMeta = const VerificationMeta(
    'lastAccessedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastAccessedAt =
      GeneratedColumn<DateTime>(
        'last_accessed_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    cacheKey,
    bookKey,
    bookJson,
    episodeIndex,
    episodeCid,
    episodeTitle,
    status,
    bytes,
    totalBytes,
    localPath,
    errorMessage,
    updatedAt,
    lastAccessedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audio_episode_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<AudioEpisodeCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('book_key')) {
      context.handle(
        _bookKeyMeta,
        bookKey.isAcceptableOrUnknown(data['book_key']!, _bookKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_bookKeyMeta);
    }
    if (data.containsKey('book_json')) {
      context.handle(
        _bookJsonMeta,
        bookJson.isAcceptableOrUnknown(data['book_json']!, _bookJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_bookJsonMeta);
    }
    if (data.containsKey('episode_index')) {
      context.handle(
        _episodeIndexMeta,
        episodeIndex.isAcceptableOrUnknown(
          data['episode_index']!,
          _episodeIndexMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_episodeIndexMeta);
    }
    if (data.containsKey('episode_cid')) {
      context.handle(
        _episodeCidMeta,
        episodeCid.isAcceptableOrUnknown(data['episode_cid']!, _episodeCidMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeCidMeta);
    }
    if (data.containsKey('episode_title')) {
      context.handle(
        _episodeTitleMeta,
        episodeTitle.isAcceptableOrUnknown(
          data['episode_title']!,
          _episodeTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_episodeTitleMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_accessed_at')) {
      context.handle(
        _lastAccessedAtMeta,
        lastAccessedAt.isAcceptableOrUnknown(
          data['last_accessed_at']!,
          _lastAccessedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastAccessedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  AudioEpisodeCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AudioEpisodeCacheData(
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      bookKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_key'],
      )!,
      bookJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_json'],
      )!,
      episodeIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}episode_index'],
      )!,
      episodeCid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_cid'],
      )!,
      episodeTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_title'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      )!,
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      ),
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAccessedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_accessed_at'],
      )!,
    );
  }

  @override
  $AudioEpisodeCacheTable createAlias(String alias) {
    return $AudioEpisodeCacheTable(attachedDatabase, alias);
  }
}

class AudioEpisodeCacheData extends DataClass
    implements Insertable<AudioEpisodeCacheData> {
  final String cacheKey;
  final String bookKey;
  final String bookJson;
  final int episodeIndex;
  final String episodeCid;
  final String episodeTitle;
  final String status;
  final int bytes;
  final int totalBytes;
  final String? localPath;
  final String? errorMessage;
  final DateTime updatedAt;
  final DateTime lastAccessedAt;
  const AudioEpisodeCacheData({
    required this.cacheKey,
    required this.bookKey,
    required this.bookJson,
    required this.episodeIndex,
    required this.episodeCid,
    required this.episodeTitle,
    required this.status,
    required this.bytes,
    required this.totalBytes,
    this.localPath,
    this.errorMessage,
    required this.updatedAt,
    required this.lastAccessedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['book_key'] = Variable<String>(bookKey);
    map['book_json'] = Variable<String>(bookJson);
    map['episode_index'] = Variable<int>(episodeIndex);
    map['episode_cid'] = Variable<String>(episodeCid);
    map['episode_title'] = Variable<String>(episodeTitle);
    map['status'] = Variable<String>(status);
    map['bytes'] = Variable<int>(bytes);
    map['total_bytes'] = Variable<int>(totalBytes);
    if (!nullToAbsent || localPath != null) {
      map['local_path'] = Variable<String>(localPath);
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['last_accessed_at'] = Variable<DateTime>(lastAccessedAt);
    return map;
  }

  AudioEpisodeCacheCompanion toCompanion(bool nullToAbsent) {
    return AudioEpisodeCacheCompanion(
      cacheKey: Value(cacheKey),
      bookKey: Value(bookKey),
      bookJson: Value(bookJson),
      episodeIndex: Value(episodeIndex),
      episodeCid: Value(episodeCid),
      episodeTitle: Value(episodeTitle),
      status: Value(status),
      bytes: Value(bytes),
      totalBytes: Value(totalBytes),
      localPath: localPath == null && nullToAbsent
          ? const Value.absent()
          : Value(localPath),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      updatedAt: Value(updatedAt),
      lastAccessedAt: Value(lastAccessedAt),
    );
  }

  factory AudioEpisodeCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AudioEpisodeCacheData(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      bookKey: serializer.fromJson<String>(json['bookKey']),
      bookJson: serializer.fromJson<String>(json['bookJson']),
      episodeIndex: serializer.fromJson<int>(json['episodeIndex']),
      episodeCid: serializer.fromJson<String>(json['episodeCid']),
      episodeTitle: serializer.fromJson<String>(json['episodeTitle']),
      status: serializer.fromJson<String>(json['status']),
      bytes: serializer.fromJson<int>(json['bytes']),
      totalBytes: serializer.fromJson<int>(json['totalBytes']),
      localPath: serializer.fromJson<String?>(json['localPath']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      lastAccessedAt: serializer.fromJson<DateTime>(json['lastAccessedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'bookKey': serializer.toJson<String>(bookKey),
      'bookJson': serializer.toJson<String>(bookJson),
      'episodeIndex': serializer.toJson<int>(episodeIndex),
      'episodeCid': serializer.toJson<String>(episodeCid),
      'episodeTitle': serializer.toJson<String>(episodeTitle),
      'status': serializer.toJson<String>(status),
      'bytes': serializer.toJson<int>(bytes),
      'totalBytes': serializer.toJson<int>(totalBytes),
      'localPath': serializer.toJson<String?>(localPath),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'lastAccessedAt': serializer.toJson<DateTime>(lastAccessedAt),
    };
  }

  AudioEpisodeCacheData copyWith({
    String? cacheKey,
    String? bookKey,
    String? bookJson,
    int? episodeIndex,
    String? episodeCid,
    String? episodeTitle,
    String? status,
    int? bytes,
    int? totalBytes,
    Value<String?> localPath = const Value.absent(),
    Value<String?> errorMessage = const Value.absent(),
    DateTime? updatedAt,
    DateTime? lastAccessedAt,
  }) => AudioEpisodeCacheData(
    cacheKey: cacheKey ?? this.cacheKey,
    bookKey: bookKey ?? this.bookKey,
    bookJson: bookJson ?? this.bookJson,
    episodeIndex: episodeIndex ?? this.episodeIndex,
    episodeCid: episodeCid ?? this.episodeCid,
    episodeTitle: episodeTitle ?? this.episodeTitle,
    status: status ?? this.status,
    bytes: bytes ?? this.bytes,
    totalBytes: totalBytes ?? this.totalBytes,
    localPath: localPath.present ? localPath.value : this.localPath,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
  );
  AudioEpisodeCacheData copyWithCompanion(AudioEpisodeCacheCompanion data) {
    return AudioEpisodeCacheData(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      bookKey: data.bookKey.present ? data.bookKey.value : this.bookKey,
      bookJson: data.bookJson.present ? data.bookJson.value : this.bookJson,
      episodeIndex: data.episodeIndex.present
          ? data.episodeIndex.value
          : this.episodeIndex,
      episodeCid: data.episodeCid.present
          ? data.episodeCid.value
          : this.episodeCid,
      episodeTitle: data.episodeTitle.present
          ? data.episodeTitle.value
          : this.episodeTitle,
      status: data.status.present ? data.status.value : this.status,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAccessedAt: data.lastAccessedAt.present
          ? data.lastAccessedAt.value
          : this.lastAccessedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AudioEpisodeCacheData(')
          ..write('cacheKey: $cacheKey, ')
          ..write('bookKey: $bookKey, ')
          ..write('bookJson: $bookJson, ')
          ..write('episodeIndex: $episodeIndex, ')
          ..write('episodeCid: $episodeCid, ')
          ..write('episodeTitle: $episodeTitle, ')
          ..write('status: $status, ')
          ..write('bytes: $bytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('localPath: $localPath, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAccessedAt: $lastAccessedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cacheKey,
    bookKey,
    bookJson,
    episodeIndex,
    episodeCid,
    episodeTitle,
    status,
    bytes,
    totalBytes,
    localPath,
    errorMessage,
    updatedAt,
    lastAccessedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioEpisodeCacheData &&
          other.cacheKey == this.cacheKey &&
          other.bookKey == this.bookKey &&
          other.bookJson == this.bookJson &&
          other.episodeIndex == this.episodeIndex &&
          other.episodeCid == this.episodeCid &&
          other.episodeTitle == this.episodeTitle &&
          other.status == this.status &&
          other.bytes == this.bytes &&
          other.totalBytes == this.totalBytes &&
          other.localPath == this.localPath &&
          other.errorMessage == this.errorMessage &&
          other.updatedAt == this.updatedAt &&
          other.lastAccessedAt == this.lastAccessedAt);
}

class AudioEpisodeCacheCompanion
    extends UpdateCompanion<AudioEpisodeCacheData> {
  final Value<String> cacheKey;
  final Value<String> bookKey;
  final Value<String> bookJson;
  final Value<int> episodeIndex;
  final Value<String> episodeCid;
  final Value<String> episodeTitle;
  final Value<String> status;
  final Value<int> bytes;
  final Value<int> totalBytes;
  final Value<String?> localPath;
  final Value<String?> errorMessage;
  final Value<DateTime> updatedAt;
  final Value<DateTime> lastAccessedAt;
  final Value<int> rowid;
  const AudioEpisodeCacheCompanion({
    this.cacheKey = const Value.absent(),
    this.bookKey = const Value.absent(),
    this.bookJson = const Value.absent(),
    this.episodeIndex = const Value.absent(),
    this.episodeCid = const Value.absent(),
    this.episodeTitle = const Value.absent(),
    this.status = const Value.absent(),
    this.bytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.localPath = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAccessedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AudioEpisodeCacheCompanion.insert({
    required String cacheKey,
    required String bookKey,
    required String bookJson,
    required int episodeIndex,
    required String episodeCid,
    required String episodeTitle,
    required String status,
    this.bytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.localPath = const Value.absent(),
    this.errorMessage = const Value.absent(),
    required DateTime updatedAt,
    required DateTime lastAccessedAt,
    this.rowid = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       bookKey = Value(bookKey),
       bookJson = Value(bookJson),
       episodeIndex = Value(episodeIndex),
       episodeCid = Value(episodeCid),
       episodeTitle = Value(episodeTitle),
       status = Value(status),
       updatedAt = Value(updatedAt),
       lastAccessedAt = Value(lastAccessedAt);
  static Insertable<AudioEpisodeCacheData> custom({
    Expression<String>? cacheKey,
    Expression<String>? bookKey,
    Expression<String>? bookJson,
    Expression<int>? episodeIndex,
    Expression<String>? episodeCid,
    Expression<String>? episodeTitle,
    Expression<String>? status,
    Expression<int>? bytes,
    Expression<int>? totalBytes,
    Expression<String>? localPath,
    Expression<String>? errorMessage,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? lastAccessedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (bookKey != null) 'book_key': bookKey,
      if (bookJson != null) 'book_json': bookJson,
      if (episodeIndex != null) 'episode_index': episodeIndex,
      if (episodeCid != null) 'episode_cid': episodeCid,
      if (episodeTitle != null) 'episode_title': episodeTitle,
      if (status != null) 'status': status,
      if (bytes != null) 'bytes': bytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (localPath != null) 'local_path': localPath,
      if (errorMessage != null) 'error_message': errorMessage,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAccessedAt != null) 'last_accessed_at': lastAccessedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AudioEpisodeCacheCompanion copyWith({
    Value<String>? cacheKey,
    Value<String>? bookKey,
    Value<String>? bookJson,
    Value<int>? episodeIndex,
    Value<String>? episodeCid,
    Value<String>? episodeTitle,
    Value<String>? status,
    Value<int>? bytes,
    Value<int>? totalBytes,
    Value<String?>? localPath,
    Value<String?>? errorMessage,
    Value<DateTime>? updatedAt,
    Value<DateTime>? lastAccessedAt,
    Value<int>? rowid,
  }) {
    return AudioEpisodeCacheCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      bookKey: bookKey ?? this.bookKey,
      bookJson: bookJson ?? this.bookJson,
      episodeIndex: episodeIndex ?? this.episodeIndex,
      episodeCid: episodeCid ?? this.episodeCid,
      episodeTitle: episodeTitle ?? this.episodeTitle,
      status: status ?? this.status,
      bytes: bytes ?? this.bytes,
      totalBytes: totalBytes ?? this.totalBytes,
      localPath: localPath ?? this.localPath,
      errorMessage: errorMessage ?? this.errorMessage,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (bookKey.present) {
      map['book_key'] = Variable<String>(bookKey.value);
    }
    if (bookJson.present) {
      map['book_json'] = Variable<String>(bookJson.value);
    }
    if (episodeIndex.present) {
      map['episode_index'] = Variable<int>(episodeIndex.value);
    }
    if (episodeCid.present) {
      map['episode_cid'] = Variable<String>(episodeCid.value);
    }
    if (episodeTitle.present) {
      map['episode_title'] = Variable<String>(episodeTitle.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastAccessedAt.present) {
      map['last_accessed_at'] = Variable<DateTime>(lastAccessedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AudioEpisodeCacheCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('bookKey: $bookKey, ')
          ..write('bookJson: $bookJson, ')
          ..write('episodeIndex: $episodeIndex, ')
          ..write('episodeCid: $episodeCid, ')
          ..write('episodeTitle: $episodeTitle, ')
          ..write('status: $status, ')
          ..write('bytes: $bytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('localPath: $localPath, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAccessedAt: $lastAccessedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SearchHistoryTable searchHistory = $SearchHistoryTable(this);
  late final $PlaylistTable playlist = $PlaylistTable(this);
  late final $PlaylistSongTable playlistSong = $PlaylistSongTable(this);
  late final $RecentPlayedTable recentPlayed = $RecentPlayedTable(this);
  late final $DownloadTable download = $DownloadTable(this);
  late final $AudioBookmarkTable audioBookmark = $AudioBookmarkTable(this);
  late final $AudioResumeTable audioResume = $AudioResumeTable(this);
  late final $AudioEpisodeCacheTable audioEpisodeCache =
      $AudioEpisodeCacheTable(this);
  late final SearchHistoryDao searchHistoryDao = SearchHistoryDao(
    this as AppDatabase,
  );
  late final PlaylistDao playlistDao = PlaylistDao(this as AppDatabase);
  late final RecentPlayedDao recentPlayedDao = RecentPlayedDao(
    this as AppDatabase,
  );
  late final DownloadDao downloadDao = DownloadDao(this as AppDatabase);
  late final AudioBookmarkDao audioBookmarkDao = AudioBookmarkDao(
    this as AppDatabase,
  );
  late final AudioResumeDao audioResumeDao = AudioResumeDao(
    this as AppDatabase,
  );
  late final AudioEpisodeCacheDao audioEpisodeCacheDao = AudioEpisodeCacheDao(
    this as AppDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    searchHistory,
    playlist,
    playlistSong,
    recentPlayed,
    download,
    audioBookmark,
    audioResume,
    audioEpisodeCache,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'playlist',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('playlist_song', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SearchHistoryTableCreateCompanionBuilder =
    SearchHistoryCompanion Function({
      Value<int> id,
      required String keyword,
      required DateTime lastUsedAt,
    });
typedef $$SearchHistoryTableUpdateCompanionBuilder =
    SearchHistoryCompanion Function({
      Value<int> id,
      Value<String> keyword,
      Value<DateTime> lastUsedAt,
    });

class $$SearchHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $SearchHistoryTable> {
  $$SearchHistoryTableFilterComposer({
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

  ColumnFilters<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SearchHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $SearchHistoryTable> {
  $$SearchHistoryTableOrderingComposer({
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

  ColumnOrderings<String> get keyword => $composableBuilder(
    column: $table.keyword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SearchHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $SearchHistoryTable> {
  $$SearchHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get keyword =>
      $composableBuilder(column: $table.keyword, builder: (column) => column);

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$SearchHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SearchHistoryTable,
          SearchHistoryData,
          $$SearchHistoryTableFilterComposer,
          $$SearchHistoryTableOrderingComposer,
          $$SearchHistoryTableAnnotationComposer,
          $$SearchHistoryTableCreateCompanionBuilder,
          $$SearchHistoryTableUpdateCompanionBuilder,
          (
            SearchHistoryData,
            BaseReferences<
              _$AppDatabase,
              $SearchHistoryTable,
              SearchHistoryData
            >,
          ),
          SearchHistoryData,
          PrefetchHooks Function()
        > {
  $$SearchHistoryTableTableManager(_$AppDatabase db, $SearchHistoryTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SearchHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SearchHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SearchHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> keyword = const Value.absent(),
                Value<DateTime> lastUsedAt = const Value.absent(),
              }) => SearchHistoryCompanion(
                id: id,
                keyword: keyword,
                lastUsedAt: lastUsedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String keyword,
                required DateTime lastUsedAt,
              }) => SearchHistoryCompanion.insert(
                id: id,
                keyword: keyword,
                lastUsedAt: lastUsedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SearchHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SearchHistoryTable,
      SearchHistoryData,
      $$SearchHistoryTableFilterComposer,
      $$SearchHistoryTableOrderingComposer,
      $$SearchHistoryTableAnnotationComposer,
      $$SearchHistoryTableCreateCompanionBuilder,
      $$SearchHistoryTableUpdateCompanionBuilder,
      (
        SearchHistoryData,
        BaseReferences<_$AppDatabase, $SearchHistoryTable, SearchHistoryData>,
      ),
      SearchHistoryData,
      PrefetchHooks Function()
    >;
typedef $$PlaylistTableCreateCompanionBuilder =
    PlaylistCompanion Function({
      Value<int> id,
      required String name,
      required DateTime createdAt,
    });
typedef $$PlaylistTableUpdateCompanionBuilder =
    PlaylistCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<DateTime> createdAt,
    });

final class $$PlaylistTableReferences
    extends BaseReferences<_$AppDatabase, $PlaylistTable, PlaylistData> {
  $$PlaylistTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlaylistSongTable, List<PlaylistSongData>>
  _playlistSongRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playlistSong,
    aliasName: $_aliasNameGenerator(db.playlist.id, db.playlistSong.playlistId),
  );

  $$PlaylistSongTableProcessedTableManager get playlistSongRefs {
    final manager = $$PlaylistSongTableTableManager(
      $_db,
      $_db.playlistSong,
    ).filter((f) => f.playlistId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistSongRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PlaylistTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistTable> {
  $$PlaylistTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> playlistSongRefs(
    Expression<bool> Function($$PlaylistSongTableFilterComposer f) f,
  ) {
    final $$PlaylistSongTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistSong,
      getReferencedColumn: (t) => t.playlistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistSongTableFilterComposer(
            $db: $db,
            $table: $db.playlistSong,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistTable> {
  $$PlaylistTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaylistTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistTable> {
  $$PlaylistTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> playlistSongRefs<T extends Object>(
    Expression<T> Function($$PlaylistSongTableAnnotationComposer a) f,
  ) {
    final $$PlaylistSongTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistSong,
      getReferencedColumn: (t) => t.playlistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistSongTableAnnotationComposer(
            $db: $db,
            $table: $db.playlistSong,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistTable,
          PlaylistData,
          $$PlaylistTableFilterComposer,
          $$PlaylistTableOrderingComposer,
          $$PlaylistTableAnnotationComposer,
          $$PlaylistTableCreateCompanionBuilder,
          $$PlaylistTableUpdateCompanionBuilder,
          (PlaylistData, $$PlaylistTableReferences),
          PlaylistData,
          PrefetchHooks Function({bool playlistSongRefs})
        > {
  $$PlaylistTableTableManager(_$AppDatabase db, $PlaylistTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PlaylistCompanion(id: id, name: name, createdAt: createdAt),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required DateTime createdAt,
              }) => PlaylistCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlaylistTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistSongRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (playlistSongRefs) db.playlistSong],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (playlistSongRefs)
                    await $_getPrefetchedData<
                      PlaylistData,
                      $PlaylistTable,
                      PlaylistSongData
                    >(
                      currentTable: table,
                      referencedTable: $$PlaylistTableReferences
                          ._playlistSongRefsTable(db),
                      managerFromTypedResult: (p0) => $$PlaylistTableReferences(
                        db,
                        table,
                        p0,
                      ).playlistSongRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.playlistId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistTable,
      PlaylistData,
      $$PlaylistTableFilterComposer,
      $$PlaylistTableOrderingComposer,
      $$PlaylistTableAnnotationComposer,
      $$PlaylistTableCreateCompanionBuilder,
      $$PlaylistTableUpdateCompanionBuilder,
      (PlaylistData, $$PlaylistTableReferences),
      PlaylistData,
      PrefetchHooks Function({bool playlistSongRefs})
    >;
typedef $$PlaylistSongTableCreateCompanionBuilder =
    PlaylistSongCompanion Function({
      Value<int> id,
      required int playlistId,
      required String songKey,
      required String songJson,
      required DateTime addedAt,
    });
typedef $$PlaylistSongTableUpdateCompanionBuilder =
    PlaylistSongCompanion Function({
      Value<int> id,
      Value<int> playlistId,
      Value<String> songKey,
      Value<String> songJson,
      Value<DateTime> addedAt,
    });

final class $$PlaylistSongTableReferences
    extends
        BaseReferences<_$AppDatabase, $PlaylistSongTable, PlaylistSongData> {
  $$PlaylistSongTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlaylistTable _playlistIdTable(_$AppDatabase db) =>
      db.playlist.createAlias(
        $_aliasNameGenerator(db.playlistSong.playlistId, db.playlist.id),
      );

  $$PlaylistTableProcessedTableManager get playlistId {
    final $_column = $_itemColumn<int>('playlist_id')!;

    final manager = $$PlaylistTableTableManager(
      $_db,
      $_db.playlist,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playlistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlaylistSongTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistSongTable> {
  $$PlaylistSongTableFilterComposer({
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

  ColumnFilters<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PlaylistTableFilterComposer get playlistId {
    final $$PlaylistTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlist,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistTableFilterComposer(
            $db: $db,
            $table: $db.playlist,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistSongTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistSongTable> {
  $$PlaylistSongTableOrderingComposer({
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

  ColumnOrderings<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlaylistTableOrderingComposer get playlistId {
    final $$PlaylistTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlist,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistTableOrderingComposer(
            $db: $db,
            $table: $db.playlist,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistSongTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistSongTable> {
  $$PlaylistSongTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get songKey =>
      $composableBuilder(column: $table.songKey, builder: (column) => column);

  GeneratedColumn<String> get songJson =>
      $composableBuilder(column: $table.songJson, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  $$PlaylistTableAnnotationComposer get playlistId {
    final $$PlaylistTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlist,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistTableAnnotationComposer(
            $db: $db,
            $table: $db.playlist,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistSongTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistSongTable,
          PlaylistSongData,
          $$PlaylistSongTableFilterComposer,
          $$PlaylistSongTableOrderingComposer,
          $$PlaylistSongTableAnnotationComposer,
          $$PlaylistSongTableCreateCompanionBuilder,
          $$PlaylistSongTableUpdateCompanionBuilder,
          (PlaylistSongData, $$PlaylistSongTableReferences),
          PlaylistSongData,
          PrefetchHooks Function({bool playlistId})
        > {
  $$PlaylistSongTableTableManager(_$AppDatabase db, $PlaylistSongTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistSongTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistSongTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistSongTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> playlistId = const Value.absent(),
                Value<String> songKey = const Value.absent(),
                Value<String> songJson = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
              }) => PlaylistSongCompanion(
                id: id,
                playlistId: playlistId,
                songKey: songKey,
                songJson: songJson,
                addedAt: addedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int playlistId,
                required String songKey,
                required String songJson,
                required DateTime addedAt,
              }) => PlaylistSongCompanion.insert(
                id: id,
                playlistId: playlistId,
                songKey: songKey,
                songJson: songJson,
                addedAt: addedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$PlaylistSongTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistId = false}) {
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
                    if (playlistId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.playlistId,
                                referencedTable: $$PlaylistSongTableReferences
                                    ._playlistIdTable(db),
                                referencedColumn: $$PlaylistSongTableReferences
                                    ._playlistIdTable(db)
                                    .id,
                              )
                              as T;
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

typedef $$PlaylistSongTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistSongTable,
      PlaylistSongData,
      $$PlaylistSongTableFilterComposer,
      $$PlaylistSongTableOrderingComposer,
      $$PlaylistSongTableAnnotationComposer,
      $$PlaylistSongTableCreateCompanionBuilder,
      $$PlaylistSongTableUpdateCompanionBuilder,
      (PlaylistSongData, $$PlaylistSongTableReferences),
      PlaylistSongData,
      PrefetchHooks Function({bool playlistId})
    >;
typedef $$RecentPlayedTableCreateCompanionBuilder =
    RecentPlayedCompanion Function({
      Value<int> id,
      required String songKey,
      required String songJson,
      required DateTime lastPlayedAt,
    });
typedef $$RecentPlayedTableUpdateCompanionBuilder =
    RecentPlayedCompanion Function({
      Value<int> id,
      Value<String> songKey,
      Value<String> songJson,
      Value<DateTime> lastPlayedAt,
    });

class $$RecentPlayedTableFilterComposer
    extends Composer<_$AppDatabase, $RecentPlayedTable> {
  $$RecentPlayedTableFilterComposer({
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

  ColumnFilters<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecentPlayedTableOrderingComposer
    extends Composer<_$AppDatabase, $RecentPlayedTable> {
  $$RecentPlayedTableOrderingComposer({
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

  ColumnOrderings<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecentPlayedTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecentPlayedTable> {
  $$RecentPlayedTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get songKey =>
      $composableBuilder(column: $table.songKey, builder: (column) => column);

  GeneratedColumn<String> get songJson =>
      $composableBuilder(column: $table.songJson, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => column,
  );
}

class $$RecentPlayedTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RecentPlayedTable,
          RecentPlayedData,
          $$RecentPlayedTableFilterComposer,
          $$RecentPlayedTableOrderingComposer,
          $$RecentPlayedTableAnnotationComposer,
          $$RecentPlayedTableCreateCompanionBuilder,
          $$RecentPlayedTableUpdateCompanionBuilder,
          (
            RecentPlayedData,
            BaseReferences<_$AppDatabase, $RecentPlayedTable, RecentPlayedData>,
          ),
          RecentPlayedData,
          PrefetchHooks Function()
        > {
  $$RecentPlayedTableTableManager(_$AppDatabase db, $RecentPlayedTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecentPlayedTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecentPlayedTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecentPlayedTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> songKey = const Value.absent(),
                Value<String> songJson = const Value.absent(),
                Value<DateTime> lastPlayedAt = const Value.absent(),
              }) => RecentPlayedCompanion(
                id: id,
                songKey: songKey,
                songJson: songJson,
                lastPlayedAt: lastPlayedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String songKey,
                required String songJson,
                required DateTime lastPlayedAt,
              }) => RecentPlayedCompanion.insert(
                id: id,
                songKey: songKey,
                songJson: songJson,
                lastPlayedAt: lastPlayedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecentPlayedTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RecentPlayedTable,
      RecentPlayedData,
      $$RecentPlayedTableFilterComposer,
      $$RecentPlayedTableOrderingComposer,
      $$RecentPlayedTableAnnotationComposer,
      $$RecentPlayedTableCreateCompanionBuilder,
      $$RecentPlayedTableUpdateCompanionBuilder,
      (
        RecentPlayedData,
        BaseReferences<_$AppDatabase, $RecentPlayedTable, RecentPlayedData>,
      ),
      RecentPlayedData,
      PrefetchHooks Function()
    >;
typedef $$DownloadTableCreateCompanionBuilder =
    DownloadCompanion Function({
      Value<int> id,
      required String songKey,
      required String songJson,
      required String status,
      required String qualityCode,
      Value<int> bytes,
      Value<int> totalBytes,
      Value<String?> localPath,
      Value<String?> errorMessage,
      required DateTime createdAt,
      Value<DateTime?> completedAt,
    });
typedef $$DownloadTableUpdateCompanionBuilder =
    DownloadCompanion Function({
      Value<int> id,
      Value<String> songKey,
      Value<String> songJson,
      Value<String> status,
      Value<String> qualityCode,
      Value<int> bytes,
      Value<int> totalBytes,
      Value<String?> localPath,
      Value<String?> errorMessage,
      Value<DateTime> createdAt,
      Value<DateTime?> completedAt,
    });

class $$DownloadTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadTable> {
  $$DownloadTableFilterComposer({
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

  ColumnFilters<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qualityCode => $composableBuilder(
    column: $table.qualityCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadTable> {
  $$DownloadTableOrderingComposer({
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

  ColumnOrderings<String> get songKey => $composableBuilder(
    column: $table.songKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get songJson => $composableBuilder(
    column: $table.songJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qualityCode => $composableBuilder(
    column: $table.qualityCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadTable> {
  $$DownloadTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get songKey =>
      $composableBuilder(column: $table.songKey, builder: (column) => column);

  GeneratedColumn<String> get songJson =>
      $composableBuilder(column: $table.songJson, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get qualityCode => $composableBuilder(
    column: $table.qualityCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );
}

class $$DownloadTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadTable,
          DownloadData,
          $$DownloadTableFilterComposer,
          $$DownloadTableOrderingComposer,
          $$DownloadTableAnnotationComposer,
          $$DownloadTableCreateCompanionBuilder,
          $$DownloadTableUpdateCompanionBuilder,
          (
            DownloadData,
            BaseReferences<_$AppDatabase, $DownloadTable, DownloadData>,
          ),
          DownloadData,
          PrefetchHooks Function()
        > {
  $$DownloadTableTableManager(_$AppDatabase db, $DownloadTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> songKey = const Value.absent(),
                Value<String> songJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> qualityCode = const Value.absent(),
                Value<int> bytes = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
              }) => DownloadCompanion(
                id: id,
                songKey: songKey,
                songJson: songJson,
                status: status,
                qualityCode: qualityCode,
                bytes: bytes,
                totalBytes: totalBytes,
                localPath: localPath,
                errorMessage: errorMessage,
                createdAt: createdAt,
                completedAt: completedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String songKey,
                required String songJson,
                required String status,
                required String qualityCode,
                Value<int> bytes = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> completedAt = const Value.absent(),
              }) => DownloadCompanion.insert(
                id: id,
                songKey: songKey,
                songJson: songJson,
                status: status,
                qualityCode: qualityCode,
                bytes: bytes,
                totalBytes: totalBytes,
                localPath: localPath,
                errorMessage: errorMessage,
                createdAt: createdAt,
                completedAt: completedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DownloadTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadTable,
      DownloadData,
      $$DownloadTableFilterComposer,
      $$DownloadTableOrderingComposer,
      $$DownloadTableAnnotationComposer,
      $$DownloadTableCreateCompanionBuilder,
      $$DownloadTableUpdateCompanionBuilder,
      (
        DownloadData,
        BaseReferences<_$AppDatabase, $DownloadTable, DownloadData>,
      ),
      DownloadData,
      PrefetchHooks Function()
    >;
typedef $$AudioBookmarkTableCreateCompanionBuilder =
    AudioBookmarkCompanion Function({
      Value<int> id,
      required String bookId,
      required String bookJson,
      Value<int> totalEpisodes,
      Value<int> lastEpisodeIndex,
      Value<String?> lastEpisodeCid,
      Value<String?> lastEpisodeTitle,
      Value<int> lastPositionMs,
      required DateTime savedAt,
      Value<DateTime?> lastPlayedAt,
    });
typedef $$AudioBookmarkTableUpdateCompanionBuilder =
    AudioBookmarkCompanion Function({
      Value<int> id,
      Value<String> bookId,
      Value<String> bookJson,
      Value<int> totalEpisodes,
      Value<int> lastEpisodeIndex,
      Value<String?> lastEpisodeCid,
      Value<String?> lastEpisodeTitle,
      Value<int> lastPositionMs,
      Value<DateTime> savedAt,
      Value<DateTime?> lastPlayedAt,
    });

class $$AudioBookmarkTableFilterComposer
    extends Composer<_$AppDatabase, $AudioBookmarkTable> {
  $$AudioBookmarkTableFilterComposer({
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

  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookJson => $composableBuilder(
    column: $table.bookJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalEpisodes => $composableBuilder(
    column: $table.totalEpisodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastEpisodeIndex => $composableBuilder(
    column: $table.lastEpisodeIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastEpisodeCid => $composableBuilder(
    column: $table.lastEpisodeCid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastEpisodeTitle => $composableBuilder(
    column: $table.lastEpisodeTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AudioBookmarkTableOrderingComposer
    extends Composer<_$AppDatabase, $AudioBookmarkTable> {
  $$AudioBookmarkTableOrderingComposer({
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

  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookJson => $composableBuilder(
    column: $table.bookJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalEpisodes => $composableBuilder(
    column: $table.totalEpisodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastEpisodeIndex => $composableBuilder(
    column: $table.lastEpisodeIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastEpisodeCid => $composableBuilder(
    column: $table.lastEpisodeCid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastEpisodeTitle => $composableBuilder(
    column: $table.lastEpisodeTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AudioBookmarkTableAnnotationComposer
    extends Composer<_$AppDatabase, $AudioBookmarkTable> {
  $$AudioBookmarkTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get bookJson =>
      $composableBuilder(column: $table.bookJson, builder: (column) => column);

  GeneratedColumn<int> get totalEpisodes => $composableBuilder(
    column: $table.totalEpisodes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastEpisodeIndex => $composableBuilder(
    column: $table.lastEpisodeIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastEpisodeCid => $composableBuilder(
    column: $table.lastEpisodeCid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastEpisodeTitle => $composableBuilder(
    column: $table.lastEpisodeTitle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastPlayedAt => $composableBuilder(
    column: $table.lastPlayedAt,
    builder: (column) => column,
  );
}

class $$AudioBookmarkTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AudioBookmarkTable,
          AudioBookmarkData,
          $$AudioBookmarkTableFilterComposer,
          $$AudioBookmarkTableOrderingComposer,
          $$AudioBookmarkTableAnnotationComposer,
          $$AudioBookmarkTableCreateCompanionBuilder,
          $$AudioBookmarkTableUpdateCompanionBuilder,
          (
            AudioBookmarkData,
            BaseReferences<
              _$AppDatabase,
              $AudioBookmarkTable,
              AudioBookmarkData
            >,
          ),
          AudioBookmarkData,
          PrefetchHooks Function()
        > {
  $$AudioBookmarkTableTableManager(_$AppDatabase db, $AudioBookmarkTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AudioBookmarkTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AudioBookmarkTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AudioBookmarkTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> bookJson = const Value.absent(),
                Value<int> totalEpisodes = const Value.absent(),
                Value<int> lastEpisodeIndex = const Value.absent(),
                Value<String?> lastEpisodeCid = const Value.absent(),
                Value<String?> lastEpisodeTitle = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
                Value<DateTime?> lastPlayedAt = const Value.absent(),
              }) => AudioBookmarkCompanion(
                id: id,
                bookId: bookId,
                bookJson: bookJson,
                totalEpisodes: totalEpisodes,
                lastEpisodeIndex: lastEpisodeIndex,
                lastEpisodeCid: lastEpisodeCid,
                lastEpisodeTitle: lastEpisodeTitle,
                lastPositionMs: lastPositionMs,
                savedAt: savedAt,
                lastPlayedAt: lastPlayedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String bookId,
                required String bookJson,
                Value<int> totalEpisodes = const Value.absent(),
                Value<int> lastEpisodeIndex = const Value.absent(),
                Value<String?> lastEpisodeCid = const Value.absent(),
                Value<String?> lastEpisodeTitle = const Value.absent(),
                Value<int> lastPositionMs = const Value.absent(),
                required DateTime savedAt,
                Value<DateTime?> lastPlayedAt = const Value.absent(),
              }) => AudioBookmarkCompanion.insert(
                id: id,
                bookId: bookId,
                bookJson: bookJson,
                totalEpisodes: totalEpisodes,
                lastEpisodeIndex: lastEpisodeIndex,
                lastEpisodeCid: lastEpisodeCid,
                lastEpisodeTitle: lastEpisodeTitle,
                lastPositionMs: lastPositionMs,
                savedAt: savedAt,
                lastPlayedAt: lastPlayedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AudioBookmarkTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AudioBookmarkTable,
      AudioBookmarkData,
      $$AudioBookmarkTableFilterComposer,
      $$AudioBookmarkTableOrderingComposer,
      $$AudioBookmarkTableAnnotationComposer,
      $$AudioBookmarkTableCreateCompanionBuilder,
      $$AudioBookmarkTableUpdateCompanionBuilder,
      (
        AudioBookmarkData,
        BaseReferences<_$AppDatabase, $AudioBookmarkTable, AudioBookmarkData>,
      ),
      AudioBookmarkData,
      PrefetchHooks Function()
    >;
typedef $$AudioResumeTableCreateCompanionBuilder =
    AudioResumeCompanion Function({
      Value<int> id,
      required String bookJson,
      Value<int> totalEpisodes,
      required int episodeIndex,
      required String episodeCid,
      required String episodeTitle,
      Value<int> positionMs,
      required DateTime updatedAt,
    });
typedef $$AudioResumeTableUpdateCompanionBuilder =
    AudioResumeCompanion Function({
      Value<int> id,
      Value<String> bookJson,
      Value<int> totalEpisodes,
      Value<int> episodeIndex,
      Value<String> episodeCid,
      Value<String> episodeTitle,
      Value<int> positionMs,
      Value<DateTime> updatedAt,
    });

class $$AudioResumeTableFilterComposer
    extends Composer<_$AppDatabase, $AudioResumeTable> {
  $$AudioResumeTableFilterComposer({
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

  ColumnFilters<String> get bookJson => $composableBuilder(
    column: $table.bookJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalEpisodes => $composableBuilder(
    column: $table.totalEpisodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get episodeIndex => $composableBuilder(
    column: $table.episodeIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeCid => $composableBuilder(
    column: $table.episodeCid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeTitle => $composableBuilder(
    column: $table.episodeTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AudioResumeTableOrderingComposer
    extends Composer<_$AppDatabase, $AudioResumeTable> {
  $$AudioResumeTableOrderingComposer({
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

  ColumnOrderings<String> get bookJson => $composableBuilder(
    column: $table.bookJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalEpisodes => $composableBuilder(
    column: $table.totalEpisodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get episodeIndex => $composableBuilder(
    column: $table.episodeIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeCid => $composableBuilder(
    column: $table.episodeCid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeTitle => $composableBuilder(
    column: $table.episodeTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AudioResumeTableAnnotationComposer
    extends Composer<_$AppDatabase, $AudioResumeTable> {
  $$AudioResumeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bookJson =>
      $composableBuilder(column: $table.bookJson, builder: (column) => column);

  GeneratedColumn<int> get totalEpisodes => $composableBuilder(
    column: $table.totalEpisodes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get episodeIndex => $composableBuilder(
    column: $table.episodeIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get episodeCid => $composableBuilder(
    column: $table.episodeCid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get episodeTitle => $composableBuilder(
    column: $table.episodeTitle,
    builder: (column) => column,
  );

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AudioResumeTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AudioResumeTable,
          AudioResumeData,
          $$AudioResumeTableFilterComposer,
          $$AudioResumeTableOrderingComposer,
          $$AudioResumeTableAnnotationComposer,
          $$AudioResumeTableCreateCompanionBuilder,
          $$AudioResumeTableUpdateCompanionBuilder,
          (
            AudioResumeData,
            BaseReferences<_$AppDatabase, $AudioResumeTable, AudioResumeData>,
          ),
          AudioResumeData,
          PrefetchHooks Function()
        > {
  $$AudioResumeTableTableManager(_$AppDatabase db, $AudioResumeTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AudioResumeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AudioResumeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AudioResumeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> bookJson = const Value.absent(),
                Value<int> totalEpisodes = const Value.absent(),
                Value<int> episodeIndex = const Value.absent(),
                Value<String> episodeCid = const Value.absent(),
                Value<String> episodeTitle = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => AudioResumeCompanion(
                id: id,
                bookJson: bookJson,
                totalEpisodes: totalEpisodes,
                episodeIndex: episodeIndex,
                episodeCid: episodeCid,
                episodeTitle: episodeTitle,
                positionMs: positionMs,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String bookJson,
                Value<int> totalEpisodes = const Value.absent(),
                required int episodeIndex,
                required String episodeCid,
                required String episodeTitle,
                Value<int> positionMs = const Value.absent(),
                required DateTime updatedAt,
              }) => AudioResumeCompanion.insert(
                id: id,
                bookJson: bookJson,
                totalEpisodes: totalEpisodes,
                episodeIndex: episodeIndex,
                episodeCid: episodeCid,
                episodeTitle: episodeTitle,
                positionMs: positionMs,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AudioResumeTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AudioResumeTable,
      AudioResumeData,
      $$AudioResumeTableFilterComposer,
      $$AudioResumeTableOrderingComposer,
      $$AudioResumeTableAnnotationComposer,
      $$AudioResumeTableCreateCompanionBuilder,
      $$AudioResumeTableUpdateCompanionBuilder,
      (
        AudioResumeData,
        BaseReferences<_$AppDatabase, $AudioResumeTable, AudioResumeData>,
      ),
      AudioResumeData,
      PrefetchHooks Function()
    >;
typedef $$AudioEpisodeCacheTableCreateCompanionBuilder =
    AudioEpisodeCacheCompanion Function({
      required String cacheKey,
      required String bookKey,
      required String bookJson,
      required int episodeIndex,
      required String episodeCid,
      required String episodeTitle,
      required String status,
      Value<int> bytes,
      Value<int> totalBytes,
      Value<String?> localPath,
      Value<String?> errorMessage,
      required DateTime updatedAt,
      required DateTime lastAccessedAt,
      Value<int> rowid,
    });
typedef $$AudioEpisodeCacheTableUpdateCompanionBuilder =
    AudioEpisodeCacheCompanion Function({
      Value<String> cacheKey,
      Value<String> bookKey,
      Value<String> bookJson,
      Value<int> episodeIndex,
      Value<String> episodeCid,
      Value<String> episodeTitle,
      Value<String> status,
      Value<int> bytes,
      Value<int> totalBytes,
      Value<String?> localPath,
      Value<String?> errorMessage,
      Value<DateTime> updatedAt,
      Value<DateTime> lastAccessedAt,
      Value<int> rowid,
    });

class $$AudioEpisodeCacheTableFilterComposer
    extends Composer<_$AppDatabase, $AudioEpisodeCacheTable> {
  $$AudioEpisodeCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookKey => $composableBuilder(
    column: $table.bookKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookJson => $composableBuilder(
    column: $table.bookJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get episodeIndex => $composableBuilder(
    column: $table.episodeIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeCid => $composableBuilder(
    column: $table.episodeCid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeTitle => $composableBuilder(
    column: $table.episodeTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AudioEpisodeCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $AudioEpisodeCacheTable> {
  $$AudioEpisodeCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookKey => $composableBuilder(
    column: $table.bookKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookJson => $composableBuilder(
    column: $table.bookJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get episodeIndex => $composableBuilder(
    column: $table.episodeIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeCid => $composableBuilder(
    column: $table.episodeCid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeTitle => $composableBuilder(
    column: $table.episodeTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AudioEpisodeCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $AudioEpisodeCacheTable> {
  $$AudioEpisodeCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get bookKey =>
      $composableBuilder(column: $table.bookKey, builder: (column) => column);

  GeneratedColumn<String> get bookJson =>
      $composableBuilder(column: $table.bookJson, builder: (column) => column);

  GeneratedColumn<int> get episodeIndex => $composableBuilder(
    column: $table.episodeIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get episodeCid => $composableBuilder(
    column: $table.episodeCid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get episodeTitle => $composableBuilder(
    column: $table.episodeTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastAccessedAt => $composableBuilder(
    column: $table.lastAccessedAt,
    builder: (column) => column,
  );
}

class $$AudioEpisodeCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AudioEpisodeCacheTable,
          AudioEpisodeCacheData,
          $$AudioEpisodeCacheTableFilterComposer,
          $$AudioEpisodeCacheTableOrderingComposer,
          $$AudioEpisodeCacheTableAnnotationComposer,
          $$AudioEpisodeCacheTableCreateCompanionBuilder,
          $$AudioEpisodeCacheTableUpdateCompanionBuilder,
          (
            AudioEpisodeCacheData,
            BaseReferences<
              _$AppDatabase,
              $AudioEpisodeCacheTable,
              AudioEpisodeCacheData
            >,
          ),
          AudioEpisodeCacheData,
          PrefetchHooks Function()
        > {
  $$AudioEpisodeCacheTableTableManager(
    _$AppDatabase db,
    $AudioEpisodeCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AudioEpisodeCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AudioEpisodeCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AudioEpisodeCacheTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> cacheKey = const Value.absent(),
                Value<String> bookKey = const Value.absent(),
                Value<String> bookJson = const Value.absent(),
                Value<int> episodeIndex = const Value.absent(),
                Value<String> episodeCid = const Value.absent(),
                Value<String> episodeTitle = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> bytes = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime> lastAccessedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AudioEpisodeCacheCompanion(
                cacheKey: cacheKey,
                bookKey: bookKey,
                bookJson: bookJson,
                episodeIndex: episodeIndex,
                episodeCid: episodeCid,
                episodeTitle: episodeTitle,
                status: status,
                bytes: bytes,
                totalBytes: totalBytes,
                localPath: localPath,
                errorMessage: errorMessage,
                updatedAt: updatedAt,
                lastAccessedAt: lastAccessedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cacheKey,
                required String bookKey,
                required String bookJson,
                required int episodeIndex,
                required String episodeCid,
                required String episodeTitle,
                required String status,
                Value<int> bytes = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                required DateTime updatedAt,
                required DateTime lastAccessedAt,
                Value<int> rowid = const Value.absent(),
              }) => AudioEpisodeCacheCompanion.insert(
                cacheKey: cacheKey,
                bookKey: bookKey,
                bookJson: bookJson,
                episodeIndex: episodeIndex,
                episodeCid: episodeCid,
                episodeTitle: episodeTitle,
                status: status,
                bytes: bytes,
                totalBytes: totalBytes,
                localPath: localPath,
                errorMessage: errorMessage,
                updatedAt: updatedAt,
                lastAccessedAt: lastAccessedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AudioEpisodeCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AudioEpisodeCacheTable,
      AudioEpisodeCacheData,
      $$AudioEpisodeCacheTableFilterComposer,
      $$AudioEpisodeCacheTableOrderingComposer,
      $$AudioEpisodeCacheTableAnnotationComposer,
      $$AudioEpisodeCacheTableCreateCompanionBuilder,
      $$AudioEpisodeCacheTableUpdateCompanionBuilder,
      (
        AudioEpisodeCacheData,
        BaseReferences<
          _$AppDatabase,
          $AudioEpisodeCacheTable,
          AudioEpisodeCacheData
        >,
      ),
      AudioEpisodeCacheData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SearchHistoryTableTableManager get searchHistory =>
      $$SearchHistoryTableTableManager(_db, _db.searchHistory);
  $$PlaylistTableTableManager get playlist =>
      $$PlaylistTableTableManager(_db, _db.playlist);
  $$PlaylistSongTableTableManager get playlistSong =>
      $$PlaylistSongTableTableManager(_db, _db.playlistSong);
  $$RecentPlayedTableTableManager get recentPlayed =>
      $$RecentPlayedTableTableManager(_db, _db.recentPlayed);
  $$DownloadTableTableManager get download =>
      $$DownloadTableTableManager(_db, _db.download);
  $$AudioBookmarkTableTableManager get audioBookmark =>
      $$AudioBookmarkTableTableManager(_db, _db.audioBookmark);
  $$AudioResumeTableTableManager get audioResume =>
      $$AudioResumeTableTableManager(_db, _db.audioResume);
  $$AudioEpisodeCacheTableTableManager get audioEpisodeCache =>
      $$AudioEpisodeCacheTableTableManager(_db, _db.audioEpisodeCache);
}

mixin _$SearchHistoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $SearchHistoryTable get searchHistory => attachedDatabase.searchHistory;
  SearchHistoryDaoManager get managers => SearchHistoryDaoManager(this);
}

class SearchHistoryDaoManager {
  final _$SearchHistoryDaoMixin _db;
  SearchHistoryDaoManager(this._db);
  $$SearchHistoryTableTableManager get searchHistory =>
      $$SearchHistoryTableTableManager(_db.attachedDatabase, _db.searchHistory);
}

mixin _$PlaylistDaoMixin on DatabaseAccessor<AppDatabase> {
  $PlaylistTable get playlist => attachedDatabase.playlist;
  $PlaylistSongTable get playlistSong => attachedDatabase.playlistSong;
  PlaylistDaoManager get managers => PlaylistDaoManager(this);
}

class PlaylistDaoManager {
  final _$PlaylistDaoMixin _db;
  PlaylistDaoManager(this._db);
  $$PlaylistTableTableManager get playlist =>
      $$PlaylistTableTableManager(_db.attachedDatabase, _db.playlist);
  $$PlaylistSongTableTableManager get playlistSong =>
      $$PlaylistSongTableTableManager(_db.attachedDatabase, _db.playlistSong);
}

mixin _$RecentPlayedDaoMixin on DatabaseAccessor<AppDatabase> {
  $RecentPlayedTable get recentPlayed => attachedDatabase.recentPlayed;
  RecentPlayedDaoManager get managers => RecentPlayedDaoManager(this);
}

class RecentPlayedDaoManager {
  final _$RecentPlayedDaoMixin _db;
  RecentPlayedDaoManager(this._db);
  $$RecentPlayedTableTableManager get recentPlayed =>
      $$RecentPlayedTableTableManager(_db.attachedDatabase, _db.recentPlayed);
}

mixin _$DownloadDaoMixin on DatabaseAccessor<AppDatabase> {
  $DownloadTable get download => attachedDatabase.download;
  DownloadDaoManager get managers => DownloadDaoManager(this);
}

class DownloadDaoManager {
  final _$DownloadDaoMixin _db;
  DownloadDaoManager(this._db);
  $$DownloadTableTableManager get download =>
      $$DownloadTableTableManager(_db.attachedDatabase, _db.download);
}

mixin _$AudioBookmarkDaoMixin on DatabaseAccessor<AppDatabase> {
  $AudioBookmarkTable get audioBookmark => attachedDatabase.audioBookmark;
  AudioBookmarkDaoManager get managers => AudioBookmarkDaoManager(this);
}

class AudioBookmarkDaoManager {
  final _$AudioBookmarkDaoMixin _db;
  AudioBookmarkDaoManager(this._db);
  $$AudioBookmarkTableTableManager get audioBookmark =>
      $$AudioBookmarkTableTableManager(_db.attachedDatabase, _db.audioBookmark);
}

mixin _$AudioResumeDaoMixin on DatabaseAccessor<AppDatabase> {
  $AudioResumeTable get audioResume => attachedDatabase.audioResume;
  AudioResumeDaoManager get managers => AudioResumeDaoManager(this);
}

class AudioResumeDaoManager {
  final _$AudioResumeDaoMixin _db;
  AudioResumeDaoManager(this._db);
  $$AudioResumeTableTableManager get audioResume =>
      $$AudioResumeTableTableManager(_db.attachedDatabase, _db.audioResume);
}

mixin _$AudioEpisodeCacheDaoMixin on DatabaseAccessor<AppDatabase> {
  $AudioEpisodeCacheTable get audioEpisodeCache =>
      attachedDatabase.audioEpisodeCache;
  AudioEpisodeCacheDaoManager get managers => AudioEpisodeCacheDaoManager(this);
}

class AudioEpisodeCacheDaoManager {
  final _$AudioEpisodeCacheDaoMixin _db;
  AudioEpisodeCacheDaoManager(this._db);
  $$AudioEpisodeCacheTableTableManager get audioEpisodeCache =>
      $$AudioEpisodeCacheTableTableManager(
        _db.attachedDatabase,
        _db.audioEpisodeCache,
      );
}
