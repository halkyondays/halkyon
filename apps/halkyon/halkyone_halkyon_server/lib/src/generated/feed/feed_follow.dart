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

/// Somebody or something a person follows (ADR 0050), for them alone: a
/// person or a studyset here, or anybody on another server. Kept while they
/// aren't visible in the fediverse. Server only.
abstract class FeedFollow
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FeedFollow._({
    this.id,
    required this.authUserId,
    required this.source,
    this.host,
    required this.kind,
    required this.name,
    this.displayName,
    this.url,
    required this.createdAt,
    this.notifySince,
  });

  factory FeedFollow({
    int? id,
    required _is.UuidValue authUserId,
    required String source,
    String? host,
    required String kind,
    required String name,
    String? displayName,
    String? url,
    required DateTime createdAt,
    DateTime? notifySince,
  }) = _FeedFollowImpl;

  factory FeedFollow.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedFollow(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      source: jsonSerialization['source'] as String,
      host: jsonSerialization['host'] as String?,
      kind: jsonSerialization['kind'] as String,
      name: jsonSerialization['name'] as String,
      displayName: jsonSerialization['displayName'] as String?,
      url: jsonSerialization['url'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      notifySince: jsonSerialization['notifySince'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['notifySince'],
            ),
    );
  }

  static final t = FeedFollowTable();

  static const db = FeedFollowRepository._();

  @override
  int? id;

  /// Who follows: the AuthUser's id.
  _is.UuidValue authUserId;

  /// The address other servers know who is followed by, here or there.
  String source;

  /// Their server (`mastodon.example`); null for this one.
  String? host;

  /// `person`, `studyset`, or `group` for a community elsewhere.
  String kind;

  /// What people know them by (`@bob@mastodon.example`), and what they call
  /// themselves; null for nothing.
  String name;

  String? displayName;

  /// Where people read about them.
  String? url;

  /// When, in UTC.
  DateTime createdAt;

  /// Since when they want to be notified of what comes from there (ADR 0054,
  /// D13), in UTC; null for not.
  DateTime? notifySince;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FeedFollow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedFollow copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? source,
    String? host,
    String? kind,
    String? name,
    String? displayName,
    String? url,
    DateTime? createdAt,
    DateTime? notifySince = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedFollow',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'source': source,
      if (host != null) 'host': host,
      'kind': kind,
      'name': name,
      if (displayName != null) 'displayName': displayName,
      if (url != null) 'url': url,
      'createdAt': createdAt.toJson(),
      if (notifySince != null) 'notifySince': notifySince?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FeedFollowInclude include() {
    return FeedFollowInclude._();
  }

  static FeedFollowIncludeList includeList({
    _is.WhereExpressionBuilder<FeedFollowTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    FeedFollowInclude? include,
  }) {
    return FeedFollowIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedFollowImpl extends FeedFollow {
  _FeedFollowImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String source,
    String? host,
    required String kind,
    required String name,
    String? displayName,
    String? url,
    required DateTime createdAt,
    DateTime? notifySince,
  }) : super._(
         id: id,
         authUserId: authUserId,
         source: source,
         host: host,
         kind: kind,
         name: name,
         displayName: displayName,
         url: url,
         createdAt: createdAt,
         notifySince: notifySince,
       );

  /// Returns a shallow copy of this [FeedFollow]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedFollow copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? source,
    Object? host = _Undefined,
    String? kind,
    String? name,
    Object? displayName = _Undefined,
    Object? url = _Undefined,
    DateTime? createdAt,
    DateTime? notifySince = const _is.$UndefinedDateTime(),
  }) {
    return FeedFollow(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      source: source ?? this.source,
      host: host is String? ? host : this.host,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      displayName: displayName is String? ? displayName : this.displayName,
      url: url is String? ? url : this.url,
      createdAt: createdAt ?? this.createdAt,
      notifySince: notifySince is _is.UndefinedSentinel
          ? this.notifySince
          : notifySince,
    );
  }
}

class FeedFollowUpdateTable extends _is.UpdateTable<FeedFollowTable> {
  FeedFollowUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> source(String value) => _is.ColumnValue(
    table.source,
    value,
  );

  _is.ColumnValue<String, String> host(String? value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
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

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> notifySince(DateTime? value) =>
      _is.ColumnValue(
        table.notifySince,
        value,
      );
}

class FeedFollowTable extends _is.Table<int?> {
  FeedFollowTable({super.tableRelation}) : super(tableName: 'feed_follow') {
    updateTable = FeedFollowUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    source = _is.ColumnString(
      'source',
      this,
    );
    host = _is.ColumnString(
      'host',
      this,
    );
    kind = _is.ColumnString(
      'kind',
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
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    notifySince = _is.ColumnDateTime(
      'notifySince',
      this,
    );
  }

  late final FeedFollowUpdateTable updateTable;

  /// Who follows: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// The address other servers know who is followed by, here or there.
  late final _is.ColumnString source;

  /// Their server (`mastodon.example`); null for this one.
  late final _is.ColumnString host;

  /// `person`, `studyset`, or `group` for a community elsewhere.
  late final _is.ColumnString kind;

  /// What people know them by (`@bob@mastodon.example`), and what they call
  /// themselves; null for nothing.
  late final _is.ColumnString name;

  late final _is.ColumnString displayName;

  /// Where people read about them.
  late final _is.ColumnString url;

  /// When, in UTC.
  late final _is.ColumnDateTime createdAt;

  /// Since when they want to be notified of what comes from there (ADR 0054,
  /// D13), in UTC; null for not.
  late final _is.ColumnDateTime notifySince;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    source,
    host,
    kind,
    name,
    displayName,
    url,
    createdAt,
    notifySince,
  ];
}

class FeedFollowInclude extends _is.IncludeObject {
  FeedFollowInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FeedFollow.t;
}

class FeedFollowIncludeList extends _is.IncludeList {
  FeedFollowIncludeList._({
    _is.WhereExpressionBuilder<FeedFollowTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedFollow.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FeedFollow.t;
}

class FeedFollowRepository {
  const FeedFollowRepository._();

  /// Returns a list of [FeedFollow]s matching the given query parameters.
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
  Future<List<FeedFollow>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedFollowTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedFollow>(
      where: where?.call(FeedFollow.t),
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedFollow]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedFollow.t`.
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
  _ida.Stream<List<FeedFollow>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedFollowTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedFollow>(
      where: where?.call(FeedFollow.t),
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedFollow] matching the given query parameters.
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
  Future<FeedFollow?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedFollowTable>? where,
    int? offset,
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedFollow>(
      where: where?.call(FeedFollow.t),
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedFollow] by its [id] or null if no such row exists.
  Future<FeedFollow?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedFollow>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedFollow]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedFollow]s will have their `id` fields set.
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
  Future<List<FeedFollow>> insert(
    _is.DatabaseSession session,
    List<FeedFollow> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedFollow>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedFollow] and returns the inserted row.
  ///
  /// The returned [FeedFollow] will have its `id` field set.
  Future<FeedFollow> insertRow(
    _is.DatabaseSession session,
    FeedFollow row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedFollow>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedFollow]s in the list and returns the resulting rows.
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
  /// The returned [FeedFollow]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedFollow>> upsert(
    _is.DatabaseSession session,
    List<FeedFollow> rows, {
    required _is.ColumnSelections<FeedFollowTable> conflictColumns,
    _is.ColumnSelections<FeedFollowTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedFollowTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedFollow>(
      rows,
      conflictColumns: conflictColumns(FeedFollow.t),
      updateColumns: updateColumns?.call(FeedFollow.t),
      updateWhere: updateWhere?.call(FeedFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedFollow] and returns the resulting row.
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
  /// The returned [FeedFollow] will have its `id` field set.
  Future<FeedFollow?> upsertRow(
    _is.DatabaseSession session,
    FeedFollow row, {
    required _is.ColumnSelections<FeedFollowTable> conflictColumns,
    _is.ColumnSelections<FeedFollowTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedFollowTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedFollow>(
      row,
      conflictColumns: conflictColumns(FeedFollow.t),
      updateColumns: updateColumns?.call(FeedFollow.t),
      updateWhere: updateWhere?.call(FeedFollow.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedFollow]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedFollow>> update(
    _is.DatabaseSession session,
    List<FeedFollow> rows, {
    _is.ColumnSelections<FeedFollowTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedFollow>(
      rows,
      columns: columns?.call(FeedFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedFollow]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedFollow> updateRow(
    _is.DatabaseSession session,
    FeedFollow row, {
    _is.ColumnSelections<FeedFollowTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedFollow>(
      row,
      columns: columns?.call(FeedFollow.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedFollow] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedFollow?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FeedFollowUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedFollow>(
      id,
      columnValues: columnValues(FeedFollow.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedFollow]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedFollow>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FeedFollowUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FeedFollowTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedFollow>(
      columnValues: columnValues(FeedFollow.t.updateTable),
      where: where(FeedFollow.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedFollow]s in the list and returns the deleted rows.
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
  Future<List<FeedFollow>> delete(
    _is.DatabaseSession session,
    List<FeedFollow> rows, {
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedFollow>(
      rows,
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedFollow].
  Future<FeedFollow> deleteRow(
    _is.DatabaseSession session,
    FeedFollow row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedFollow>(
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
  Future<List<FeedFollow>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedFollowTable> where,
    _is.OrderByBuilder<FeedFollowTable>? orderBy,
    _is.OrderByListBuilder<FeedFollowTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedFollow>(
      where: where(FeedFollow.t),
      orderBy: orderBy?.call(FeedFollow.t),
      orderByList: orderByList?.call(FeedFollow.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedFollowTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FeedFollow>(
      where: where?.call(FeedFollow.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedFollow] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedFollowTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedFollow>(
      where: where(FeedFollow.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
