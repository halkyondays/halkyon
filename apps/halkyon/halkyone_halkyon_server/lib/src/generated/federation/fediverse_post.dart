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

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

/// A post of a discussion as other servers know it (ADR 0050): one written
/// there, or one from here that they were told of. Goes with the post, also
/// where that stays empty for the replies under it. Server only.
abstract class FediversePost
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FediversePost._({
    this.id,
    required this.postId,
    required this.uri,
    this.remote,
    this.host,
    this.name,
    this.displayName,
    this.url,
    required this.at,
    required this.boosts,
  });

  factory FediversePost({
    int? id,
    required _is.UuidValue postId,
    required String uri,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? url,
    required DateTime at,
    required Map<String, String> boosts,
  }) = _FediversePostImpl;

  factory FediversePost.fromJson(Map<String, dynamic> jsonSerialization) {
    return FediversePost(
      id: jsonSerialization['id'] as int?,
      postId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['postId']),
      uri: jsonSerialization['uri'] as String,
      remote: jsonSerialization['remote'] as String?,
      host: jsonSerialization['host'] as String?,
      name: jsonSerialization['name'] as String?,
      displayName: jsonSerialization['displayName'] as String?,
      url: jsonSerialization['url'] as String?,
      at: _is.DateTimeJsonExtension.fromJson(jsonSerialization['at']),
      boosts: _ig104ati.Protocol().deserialize<Map<String, String>>(
        jsonSerialization['boosts'],
      ),
    );
  }

  static final t = FediversePostTable();

  static const db = FediversePostRepository._();

  @override
  int? id;

  _is.UuidValue postId;

  /// Its address there, or here.
  String uri;

  /// Who wrote it elsewhere, by the address other servers know them by; null
  /// for somebody here.
  String? remote;

  /// Their server (`mastodon.example`).
  String? host;

  /// What people know them by (`@bob@mastodon.example`), and what they call
  /// themselves; null for nothing.
  String? name;

  String? displayName;

  /// Where people read it there.
  String? url;

  /// When it came, or was first sent, in UTC.
  DateTime at;

  /// Which studysets showed a question to their followers, by what other
  /// servers know them by, and the activity that did, which taking it back
  /// names.
  Map<String, String> boosts;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FediversePost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FediversePost copyWith({
    int? id,
    _is.UuidValue? postId,
    String? uri,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? url,
    DateTime? at,
    Map<String, String>? boosts,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FediversePost',
      if (id != null) 'id': id,
      'postId': postId.toJson(),
      'uri': uri,
      if (remote != null) 'remote': remote,
      if (host != null) 'host': host,
      if (name != null) 'name': name,
      if (displayName != null) 'displayName': displayName,
      if (url != null) 'url': url,
      'at': at.toJson(),
      'boosts': boosts.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FediversePostInclude include() {
    return FediversePostInclude._();
  }

  static FediversePostIncludeList includeList({
    _is.WhereExpressionBuilder<FediversePostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    FediversePostInclude? include,
  }) {
    return FediversePostIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FediversePostImpl extends FediversePost {
  _FediversePostImpl({
    int? id,
    required _is.UuidValue postId,
    required String uri,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? url,
    required DateTime at,
    required Map<String, String> boosts,
  }) : super._(
         id: id,
         postId: postId,
         uri: uri,
         remote: remote,
         host: host,
         name: name,
         displayName: displayName,
         url: url,
         at: at,
         boosts: boosts,
       );

  /// Returns a shallow copy of this [FediversePost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FediversePost copyWith({
    Object? id = _Undefined,
    _is.UuidValue? postId,
    String? uri,
    Object? remote = _Undefined,
    Object? host = _Undefined,
    Object? name = _Undefined,
    Object? displayName = _Undefined,
    Object? url = _Undefined,
    DateTime? at,
    Map<String, String>? boosts,
  }) {
    return FediversePost(
      id: id is int? ? id : this.id,
      postId: postId ?? this.postId,
      uri: uri ?? this.uri,
      remote: remote is String? ? remote : this.remote,
      host: host is String? ? host : this.host,
      name: name is String? ? name : this.name,
      displayName: displayName is String? ? displayName : this.displayName,
      url: url is String? ? url : this.url,
      at: at ?? this.at,
      boosts:
          boosts ??
          this.boosts.map(
            (
              key0,
              value0,
            ) => MapEntry(
              key0,
              value0,
            ),
          ),
    );
  }
}

class FediversePostUpdateTable extends _is.UpdateTable<FediversePostTable> {
  FediversePostUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> postId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.postId,
        value,
      );

  _is.ColumnValue<String, String> uri(String value) => _is.ColumnValue(
    table.uri,
    value,
  );

  _is.ColumnValue<String, String> remote(String? value) => _is.ColumnValue(
    table.remote,
    value,
  );

  _is.ColumnValue<String, String> host(String? value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> name(String? value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> displayName(String? value) => _is.ColumnValue(
    table.displayName,
    value,
  );

  _is.ColumnValue<String, String> url(String? value) => _is.ColumnValue(
    table.url,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> at(DateTime value) => _is.ColumnValue(
    table.at,
    value,
  );

  _is.ColumnValue<Map<String, String>, Map<String, String>> boosts(
    Map<String, String> value,
  ) => _is.ColumnValue(
    table.boosts,
    value,
  );
}

class FediversePostTable extends _is.Table<int?> {
  FediversePostTable({super.tableRelation})
    : super(tableName: 'fediverse_post') {
    updateTable = FediversePostUpdateTable(this);
    postId = _is.ColumnUuid(
      'postId',
      this,
    );
    uri = _is.ColumnString(
      'uri',
      this,
    );
    remote = _is.ColumnString(
      'remote',
      this,
    );
    host = _is.ColumnString(
      'host',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    displayName = _is.ColumnString(
      'displayName',
      this,
    );
    url = _is.ColumnString(
      'url',
      this,
    );
    at = _is.ColumnDateTime(
      'at',
      this,
    );
    boosts = _is.ColumnSerializable<Map<String, String>>(
      'boosts',
      this,
    );
  }

  late final FediversePostUpdateTable updateTable;

  late final _is.ColumnUuid postId;

  /// Its address there, or here.
  late final _is.ColumnString uri;

  /// Who wrote it elsewhere, by the address other servers know them by; null
  /// for somebody here.
  late final _is.ColumnString remote;

  /// Their server (`mastodon.example`).
  late final _is.ColumnString host;

  /// What people know them by (`@bob@mastodon.example`), and what they call
  /// themselves; null for nothing.
  late final _is.ColumnString name;

  late final _is.ColumnString displayName;

  /// Where people read it there.
  late final _is.ColumnString url;

  /// When it came, or was first sent, in UTC.
  late final _is.ColumnDateTime at;

  /// Which studysets showed a question to their followers, by what other
  /// servers know them by, and the activity that did, which taking it back
  /// names.
  late final _is.ColumnSerializable<Map<String, String>> boosts;

  @override
  List<_is.Column> get columns => [
    id,
    postId,
    uri,
    remote,
    host,
    name,
    displayName,
    url,
    at,
    boosts,
  ];
}

class FediversePostInclude extends _is.IncludeObject {
  FediversePostInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FediversePost.t;
}

class FediversePostIncludeList extends _is.IncludeList {
  FediversePostIncludeList._({
    _is.WhereExpressionBuilder<FediversePostTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FediversePost.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FediversePost.t;
}

class FediversePostRepository {
  const FediversePostRepository._();

  /// Returns a list of [FediversePost]s matching the given query parameters.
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
  Future<List<FediversePost>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediversePostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FediversePost>(
      where: where?.call(FediversePost.t),
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FediversePost]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FediversePost.t`.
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
  _ida.Stream<List<FediversePost>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediversePostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FediversePost>(
      where: where?.call(FediversePost.t),
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FediversePost] matching the given query parameters.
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
  Future<FediversePost?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediversePostTable>? where,
    int? offset,
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FediversePost>(
      where: where?.call(FediversePost.t),
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FediversePost] by its [id] or null if no such row exists.
  Future<FediversePost?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FediversePost>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FediversePost]s in the list and returns the inserted rows.
  ///
  /// The returned [FediversePost]s will have their `id` fields set.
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
  Future<List<FediversePost>> insert(
    _is.DatabaseSession session,
    List<FediversePost> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FediversePost>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FediversePost] and returns the inserted row.
  ///
  /// The returned [FediversePost] will have its `id` field set.
  Future<FediversePost> insertRow(
    _is.DatabaseSession session,
    FediversePost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FediversePost>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FediversePost]s in the list and returns the resulting rows.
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
  /// The returned [FediversePost]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FediversePost>> upsert(
    _is.DatabaseSession session,
    List<FediversePost> rows, {
    required _is.ColumnSelections<FediversePostTable> conflictColumns,
    _is.ColumnSelections<FediversePostTable>? updateColumns,
    _is.WhereExpressionBuilder<FediversePostTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FediversePost>(
      rows,
      conflictColumns: conflictColumns(FediversePost.t),
      updateColumns: updateColumns?.call(FediversePost.t),
      updateWhere: updateWhere?.call(FediversePost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FediversePost] and returns the resulting row.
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
  /// The returned [FediversePost] will have its `id` field set.
  Future<FediversePost?> upsertRow(
    _is.DatabaseSession session,
    FediversePost row, {
    required _is.ColumnSelections<FediversePostTable> conflictColumns,
    _is.ColumnSelections<FediversePostTable>? updateColumns,
    _is.WhereExpressionBuilder<FediversePostTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FediversePost>(
      row,
      conflictColumns: conflictColumns(FediversePost.t),
      updateColumns: updateColumns?.call(FediversePost.t),
      updateWhere: updateWhere?.call(FediversePost.t),
      transaction: transaction,
    );
  }

  /// Updates all [FediversePost]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FediversePost>> update(
    _is.DatabaseSession session,
    List<FediversePost> rows, {
    _is.ColumnSelections<FediversePostTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FediversePost>(
      rows,
      columns: columns?.call(FediversePost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FediversePost]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FediversePost> updateRow(
    _is.DatabaseSession session,
    FediversePost row, {
    _is.ColumnSelections<FediversePostTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FediversePost>(
      row,
      columns: columns?.call(FediversePost.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FediversePost] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FediversePost?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FediversePostUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FediversePost>(
      id,
      columnValues: columnValues(FediversePost.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FediversePost]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FediversePost>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FediversePostUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FediversePostTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FediversePost>(
      columnValues: columnValues(FediversePost.t.updateTable),
      where: where(FediversePost.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FediversePost]s in the list and returns the deleted rows.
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
  Future<List<FediversePost>> delete(
    _is.DatabaseSession session,
    List<FediversePost> rows, {
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FediversePost>(
      rows,
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FediversePost].
  Future<FediversePost> deleteRow(
    _is.DatabaseSession session,
    FediversePost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FediversePost>(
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
  Future<List<FediversePost>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FediversePostTable> where,
    _is.OrderByBuilder<FediversePostTable>? orderBy,
    _is.OrderByListBuilder<FediversePostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FediversePost>(
      where: where(FediversePost.t),
      orderBy: orderBy?.call(FediversePost.t),
      orderByList: orderByList?.call(FediversePost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediversePostTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FediversePost>(
      where: where?.call(FediversePost.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FediversePost] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FediversePostTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FediversePost>(
      where: where(FediversePost.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
