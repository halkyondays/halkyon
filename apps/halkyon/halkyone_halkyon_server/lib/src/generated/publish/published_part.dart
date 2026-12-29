/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;

import 'package:serverpod/serverpod.dart' as _is;

/// A studyset of a published tree, the published one itself or one inside it,
/// as its latest release holds it: each has an address of its own,
/// `/s/<name>` (ADR 0065, D5), which it keeps for good, wherever in its
/// author's trees it goes. Server only.
abstract class PublishedPart
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  PublishedPart._({
    this.id,
    required this.publishedStudysetId,
    required this.authUserId,
    required this.studysetId,
    required this.actorId,
    required this.name,
    this.parentStudysetId,
    String? position,
    String? title,
    this.secondaryTitle,
    this.description,
    this.license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    required this.digest,
    required this.firstVersion,
    required this.changedVersion,
    this.goneVersion,
  }) : position = position ?? '',
       title = title ?? '',
       studysetCount = studysetCount ?? 0,
       cardCount = cardCount ?? 0,
       noteCount = noteCount ?? 0,
       pathCount = pathCount ?? 0,
       pdfCount = pdfCount ?? 0;

  factory PublishedPart({
    int? id,
    required int publishedStudysetId,
    required _is.UuidValue authUserId,
    required _is.UuidValue studysetId,
    required _is.UuidValue actorId,
    required String name,
    _is.UuidValue? parentStudysetId,
    String? position,
    String? title,
    String? secondaryTitle,
    String? description,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    required String digest,
    required int firstVersion,
    required int changedVersion,
    int? goneVersion,
  }) = _PublishedPartImpl;

  factory PublishedPart.fromJson(Map<String, dynamic> jsonSerialization) {
    return PublishedPart(
      id: jsonSerialization['id'] as int?,
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      studysetId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
      actorId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['actorId'],
      ),
      name: jsonSerialization['name'] as String,
      parentStudysetId: jsonSerialization['parentStudysetId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['parentStudysetId'],
            ),
      position: jsonSerialization['position'] as String?,
      title: jsonSerialization['title'] as String?,
      secondaryTitle: jsonSerialization['secondaryTitle'] as String?,
      description: jsonSerialization['description'] as String?,
      license: jsonSerialization['license'] as String?,
      studysetCount: jsonSerialization['studysetCount'] as int?,
      cardCount: jsonSerialization['cardCount'] as int?,
      noteCount: jsonSerialization['noteCount'] as int?,
      pathCount: jsonSerialization['pathCount'] as int?,
      pdfCount: jsonSerialization['pdfCount'] as int?,
      digest: jsonSerialization['digest'] as String,
      firstVersion: jsonSerialization['firstVersion'] as int,
      changedVersion: jsonSerialization['changedVersion'] as int,
      goneVersion: jsonSerialization['goneVersion'] as int?,
    );
  }

  static final t = PublishedPartTable();

  static const db = PublishedPartRepository._();

  @override
  int? id;

  /// The published studyset whose releases hold it.
  int publishedStudysetId;

  /// Whose it is: the AuthUser's id.
  _is.UuidValue authUserId;

  /// The studyset, in its author's space: what tells it is the same one
  /// when it moves or is published on its own later.
  _is.UuidValue studysetId;

  /// What other servers know it by, for good (`/ap/actors/<id>`): made
  /// here, never a synced row's id, which devices make.
  _is.UuidValue actorId;

  /// Its address's last part, for good: its title then and four random
  /// characters (`japanese-x7k2`).
  String name;

  /// The studyset it is inside of; null for the published one.
  _is.UuidValue? parentStudysetId;

  /// Its place among those beside it.
  String position;

  /// What its page shows, as the release says: the title, the secondary
  /// title, the description (rich text, as its JSON) and the licence, its
  /// own or the nearest above.
  String title;

  String? secondaryTitle;

  String? description;

  String? license;

  /// What it holds, with everything inside it.
  int studysetCount;

  int cardCount;

  int noteCount;

  int pathCount;

  int pdfCount;

  /// The SHA-256 of all of that, by which a release is seen to change it.
  String digest;

  /// The release that brought it here, and the latest that changed it.
  int firstVersion;

  int changedVersion;

  /// The release it was gone from, whose tree it left; null while it is in.
  int? goneVersion;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [PublishedPart]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PublishedPart copyWith({
    int? id,
    int? publishedStudysetId,
    _is.UuidValue? authUserId,
    _is.UuidValue? studysetId,
    _is.UuidValue? actorId,
    String? name,
    _is.UuidValue? parentStudysetId = const _is.$UndefinedUuidValue(),
    String? position,
    String? title,
    String? secondaryTitle,
    String? description,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    String? digest,
    int? firstVersion,
    int? changedVersion,
    int? goneVersion,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PublishedPart',
      if (id != null) 'id': id,
      'publishedStudysetId': publishedStudysetId,
      'authUserId': authUserId.toJson(),
      'studysetId': studysetId.toJson(),
      'actorId': actorId.toJson(),
      'name': name,
      if (parentStudysetId != null)
        'parentStudysetId': parentStudysetId?.toJson(),
      'position': position,
      'title': title,
      if (secondaryTitle != null) 'secondaryTitle': secondaryTitle,
      if (description != null) 'description': description,
      if (license != null) 'license': license,
      'studysetCount': studysetCount,
      'cardCount': cardCount,
      'noteCount': noteCount,
      'pathCount': pathCount,
      'pdfCount': pdfCount,
      'digest': digest,
      'firstVersion': firstVersion,
      'changedVersion': changedVersion,
      if (goneVersion != null) 'goneVersion': goneVersion,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PublishedPartInclude include() {
    return PublishedPartInclude._();
  }

  static PublishedPartIncludeList includeList({
    _is.WhereExpressionBuilder<PublishedPartTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    PublishedPartInclude? include,
  }) {
    return PublishedPartIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PublishedPartImpl extends PublishedPart {
  _PublishedPartImpl({
    int? id,
    required int publishedStudysetId,
    required _is.UuidValue authUserId,
    required _is.UuidValue studysetId,
    required _is.UuidValue actorId,
    required String name,
    _is.UuidValue? parentStudysetId,
    String? position,
    String? title,
    String? secondaryTitle,
    String? description,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    required String digest,
    required int firstVersion,
    required int changedVersion,
    int? goneVersion,
  }) : super._(
         id: id,
         publishedStudysetId: publishedStudysetId,
         authUserId: authUserId,
         studysetId: studysetId,
         actorId: actorId,
         name: name,
         parentStudysetId: parentStudysetId,
         position: position,
         title: title,
         secondaryTitle: secondaryTitle,
         description: description,
         license: license,
         studysetCount: studysetCount,
         cardCount: cardCount,
         noteCount: noteCount,
         pathCount: pathCount,
         pdfCount: pdfCount,
         digest: digest,
         firstVersion: firstVersion,
         changedVersion: changedVersion,
         goneVersion: goneVersion,
       );

  /// Returns a shallow copy of this [PublishedPart]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PublishedPart copyWith({
    Object? id = _Undefined,
    int? publishedStudysetId,
    _is.UuidValue? authUserId,
    _is.UuidValue? studysetId,
    _is.UuidValue? actorId,
    String? name,
    _is.UuidValue? parentStudysetId = const _is.$UndefinedUuidValue(),
    String? position,
    String? title,
    Object? secondaryTitle = _Undefined,
    Object? description = _Undefined,
    Object? license = _Undefined,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    String? digest,
    int? firstVersion,
    int? changedVersion,
    Object? goneVersion = _Undefined,
  }) {
    return PublishedPart(
      id: id is int? ? id : this.id,
      publishedStudysetId: publishedStudysetId ?? this.publishedStudysetId,
      authUserId: authUserId ?? this.authUserId,
      studysetId: studysetId ?? this.studysetId,
      actorId: actorId ?? this.actorId,
      name: name ?? this.name,
      parentStudysetId: parentStudysetId is _is.UndefinedSentinel
          ? this.parentStudysetId
          : parentStudysetId,
      position: position ?? this.position,
      title: title ?? this.title,
      secondaryTitle: secondaryTitle is String?
          ? secondaryTitle
          : this.secondaryTitle,
      description: description is String? ? description : this.description,
      license: license is String? ? license : this.license,
      studysetCount: studysetCount ?? this.studysetCount,
      cardCount: cardCount ?? this.cardCount,
      noteCount: noteCount ?? this.noteCount,
      pathCount: pathCount ?? this.pathCount,
      pdfCount: pdfCount ?? this.pdfCount,
      digest: digest ?? this.digest,
      firstVersion: firstVersion ?? this.firstVersion,
      changedVersion: changedVersion ?? this.changedVersion,
      goneVersion: goneVersion is int? ? goneVersion : this.goneVersion,
    );
  }
}

class PublishedPartUpdateTable extends _is.UpdateTable<PublishedPartTable> {
  PublishedPartUpdateTable(super.table);

  _is.ColumnValue<int, int> publishedStudysetId(int value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> studysetId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.studysetId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> actorId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.actorId,
        value,
      );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> parentStudysetId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.parentStudysetId,
    value,
  );

  _is.ColumnValue<String, String> position(String value) => _is.ColumnValue(
    table.position,
    value,
  );

  _is.ColumnValue<String, String> title(String value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> secondaryTitle(String? value) =>
      _is.ColumnValue(
        table.secondaryTitle,
        value,
      );

  _is.ColumnValue<String, String> description(String? value) => _is.ColumnValue(
    table.description,
    value,
  );

  _is.ColumnValue<String, String> license(String? value) => _is.ColumnValue(
    table.license,
    value,
  );

  _is.ColumnValue<int, int> studysetCount(int value) => _is.ColumnValue(
    table.studysetCount,
    value,
  );

  _is.ColumnValue<int, int> cardCount(int value) => _is.ColumnValue(
    table.cardCount,
    value,
  );

  _is.ColumnValue<int, int> noteCount(int value) => _is.ColumnValue(
    table.noteCount,
    value,
  );

  _is.ColumnValue<int, int> pathCount(int value) => _is.ColumnValue(
    table.pathCount,
    value,
  );

  _is.ColumnValue<int, int> pdfCount(int value) => _is.ColumnValue(
    table.pdfCount,
    value,
  );

  _is.ColumnValue<String, String> digest(String value) => _is.ColumnValue(
    table.digest,
    value,
  );

  _is.ColumnValue<int, int> firstVersion(int value) => _is.ColumnValue(
    table.firstVersion,
    value,
  );

  _is.ColumnValue<int, int> changedVersion(int value) => _is.ColumnValue(
    table.changedVersion,
    value,
  );

  _is.ColumnValue<int, int> goneVersion(int? value) => _is.ColumnValue(
    table.goneVersion,
    value,
  );
}

class PublishedPartTable extends _is.Table<int?> {
  PublishedPartTable({super.tableRelation})
    : super(tableName: 'published_part') {
    updateTable = PublishedPartUpdateTable(this);
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    studysetId = _is.ColumnUuid(
      'studysetId',
      this,
    );
    actorId = _is.ColumnUuid(
      'actorId',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    parentStudysetId = _is.ColumnUuid(
      'parentStudysetId',
      this,
    );
    position = _is.ColumnString(
      'position',
      this,
      hasDefault: true,
    );
    title = _is.ColumnString(
      'title',
      this,
      hasDefault: true,
    );
    secondaryTitle = _is.ColumnString(
      'secondaryTitle',
      this,
    );
    description = _is.ColumnString(
      'description',
      this,
    );
    license = _is.ColumnString(
      'license',
      this,
    );
    studysetCount = _is.ColumnInt(
      'studysetCount',
      this,
      hasDefault: true,
    );
    cardCount = _is.ColumnInt(
      'cardCount',
      this,
      hasDefault: true,
    );
    noteCount = _is.ColumnInt(
      'noteCount',
      this,
      hasDefault: true,
    );
    pathCount = _is.ColumnInt(
      'pathCount',
      this,
      hasDefault: true,
    );
    pdfCount = _is.ColumnInt(
      'pdfCount',
      this,
      hasDefault: true,
    );
    digest = _is.ColumnString(
      'digest',
      this,
    );
    firstVersion = _is.ColumnInt(
      'firstVersion',
      this,
    );
    changedVersion = _is.ColumnInt(
      'changedVersion',
      this,
    );
    goneVersion = _is.ColumnInt(
      'goneVersion',
      this,
    );
  }

  late final PublishedPartUpdateTable updateTable;

  /// The published studyset whose releases hold it.
  late final _is.ColumnInt publishedStudysetId;

  /// Whose it is: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// The studyset, in its author's space: what tells it is the same one
  /// when it moves or is published on its own later.
  late final _is.ColumnUuid studysetId;

  /// What other servers know it by, for good (`/ap/actors/<id>`): made
  /// here, never a synced row's id, which devices make.
  late final _is.ColumnUuid actorId;

  /// Its address's last part, for good: its title then and four random
  /// characters (`japanese-x7k2`).
  late final _is.ColumnString name;

  /// The studyset it is inside of; null for the published one.
  late final _is.ColumnUuid parentStudysetId;

  /// Its place among those beside it.
  late final _is.ColumnString position;

  /// What its page shows, as the release says: the title, the secondary
  /// title, the description (rich text, as its JSON) and the licence, its
  /// own or the nearest above.
  late final _is.ColumnString title;

  late final _is.ColumnString secondaryTitle;

  late final _is.ColumnString description;

  late final _is.ColumnString license;

  /// What it holds, with everything inside it.
  late final _is.ColumnInt studysetCount;

  late final _is.ColumnInt cardCount;

  late final _is.ColumnInt noteCount;

  late final _is.ColumnInt pathCount;

  late final _is.ColumnInt pdfCount;

  /// The SHA-256 of all of that, by which a release is seen to change it.
  late final _is.ColumnString digest;

  /// The release that brought it here, and the latest that changed it.
  late final _is.ColumnInt firstVersion;

  late final _is.ColumnInt changedVersion;

  /// The release it was gone from, whose tree it left; null while it is in.
  late final _is.ColumnInt goneVersion;

  @override
  List<_is.Column> get columns => [
    id,
    publishedStudysetId,
    authUserId,
    studysetId,
    actorId,
    name,
    parentStudysetId,
    position,
    title,
    secondaryTitle,
    description,
    license,
    studysetCount,
    cardCount,
    noteCount,
    pathCount,
    pdfCount,
    digest,
    firstVersion,
    changedVersion,
    goneVersion,
  ];
}

class PublishedPartInclude extends _is.IncludeObject {
  PublishedPartInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => PublishedPart.t;
}

class PublishedPartIncludeList extends _is.IncludeList {
  PublishedPartIncludeList._({
    _is.WhereExpressionBuilder<PublishedPartTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PublishedPart.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => PublishedPart.t;
}

class PublishedPartRepository {
  const PublishedPartRepository._();

  /// Returns a list of [PublishedPart]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<PublishedPart>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedPartTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PublishedPart>(
      where: where?.call(PublishedPart.t),
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PublishedPart]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `PublishedPart.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<PublishedPart>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedPartTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PublishedPart>(
      where: where?.call(PublishedPart.t),
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PublishedPart] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<PublishedPart?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedPartTable>? where,
    int? offset,
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PublishedPart>(
      where: where?.call(PublishedPart.t),
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PublishedPart] by its [id] or null if no such row exists.
  Future<PublishedPart?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PublishedPart>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PublishedPart]s in the list and returns the inserted rows.
  ///
  /// The returned [PublishedPart]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedPart>> insert(
    _is.DatabaseSession session,
    List<PublishedPart> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PublishedPart>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PublishedPart] and returns the inserted row.
  ///
  /// The returned [PublishedPart] will have its `id` field set.
  Future<PublishedPart> insertRow(
    _is.DatabaseSession session,
    PublishedPart row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PublishedPart>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PublishedPart]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [PublishedPart]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedPart>> upsert(
    _is.DatabaseSession session,
    List<PublishedPart> rows, {
    required _is.ColumnSelections<PublishedPartTable> conflictColumns,
    _is.ColumnSelections<PublishedPartTable>? updateColumns,
    _is.WhereExpressionBuilder<PublishedPartTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PublishedPart>(
      rows,
      conflictColumns: conflictColumns(PublishedPart.t),
      updateColumns: updateColumns?.call(PublishedPart.t),
      updateWhere: updateWhere?.call(PublishedPart.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PublishedPart] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [PublishedPart] will have its `id` field set.
  Future<PublishedPart?> upsertRow(
    _is.DatabaseSession session,
    PublishedPart row, {
    required _is.ColumnSelections<PublishedPartTable> conflictColumns,
    _is.ColumnSelections<PublishedPartTable>? updateColumns,
    _is.WhereExpressionBuilder<PublishedPartTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PublishedPart>(
      row,
      conflictColumns: conflictColumns(PublishedPart.t),
      updateColumns: updateColumns?.call(PublishedPart.t),
      updateWhere: updateWhere?.call(PublishedPart.t),
      transaction: transaction,
    );
  }

  /// Updates all [PublishedPart]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedPart>> update(
    _is.DatabaseSession session,
    List<PublishedPart> rows, {
    _is.ColumnSelections<PublishedPartTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PublishedPart>(
      rows,
      columns: columns?.call(PublishedPart.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PublishedPart]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PublishedPart> updateRow(
    _is.DatabaseSession session,
    PublishedPart row, {
    _is.ColumnSelections<PublishedPartTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PublishedPart>(
      row,
      columns: columns?.call(PublishedPart.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PublishedPart] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PublishedPart?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<PublishedPartUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PublishedPart>(
      id,
      columnValues: columnValues(PublishedPart.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PublishedPart]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedPart>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PublishedPartUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<PublishedPartTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PublishedPart>(
      columnValues: columnValues(PublishedPart.t.updateTable),
      where: where(PublishedPart.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PublishedPart]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedPart>> delete(
    _is.DatabaseSession session,
    List<PublishedPart> rows, {
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PublishedPart>(
      rows,
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PublishedPart].
  Future<PublishedPart> deleteRow(
    _is.DatabaseSession session,
    PublishedPart row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PublishedPart>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedPart>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublishedPartTable> where,
    _is.OrderByBuilder<PublishedPartTable>? orderBy,
    _is.OrderByListBuilder<PublishedPartTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PublishedPart>(
      where: where(PublishedPart.t),
      orderBy: orderBy?.call(PublishedPart.t),
      orderByList: orderByList?.call(PublishedPart.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedPartTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PublishedPart>(
      where: where?.call(PublishedPart.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PublishedPart] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublishedPartTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PublishedPart>(
      where: where(PublishedPart.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
