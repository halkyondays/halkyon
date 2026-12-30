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

/// A signed-in device whose person wants to be notified of news on it
/// (ADR 0054, D13): the only ones woken for it. It goes with its session, by
/// the hourly pruning, and with the person. Server only.
abstract class NewsDevice
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  NewsDevice._({
    this.id,
    required this.sessionId,
    required this.authUserId,
  });

  factory NewsDevice({
    int? id,
    required _is.UuidValue sessionId,
    required _is.UuidValue authUserId,
  }) = _NewsDeviceImpl;

  factory NewsDevice.fromJson(Map<String, dynamic> jsonSerialization) {
    return NewsDevice(
      id: jsonSerialization['id'] as int?,
      sessionId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sessionId'],
      ),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
    );
  }

  static final t = NewsDeviceTable();

  static const db = NewsDeviceRepository._();

  @override
  int? id;

  /// The server-side session's id (its `authId`).
  _is.UuidValue sessionId;

  /// Its person.
  _is.UuidValue authUserId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [NewsDevice]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  NewsDevice copyWith({
    int? id,
    _is.UuidValue? sessionId,
    _is.UuidValue? authUserId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NewsDevice',
      if (id != null) 'id': id,
      'sessionId': sessionId.toJson(),
      'authUserId': authUserId.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NewsDeviceInclude include() {
    return NewsDeviceInclude._();
  }

  static NewsDeviceIncludeList includeList({
    _is.WhereExpressionBuilder<NewsDeviceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    NewsDeviceInclude? include,
  }) {
    return NewsDeviceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NewsDeviceImpl extends NewsDevice {
  _NewsDeviceImpl({
    int? id,
    required _is.UuidValue sessionId,
    required _is.UuidValue authUserId,
  }) : super._(
         id: id,
         sessionId: sessionId,
         authUserId: authUserId,
       );

  /// Returns a shallow copy of this [NewsDevice]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  NewsDevice copyWith({
    Object? id = _Undefined,
    _is.UuidValue? sessionId,
    _is.UuidValue? authUserId,
  }) {
    return NewsDevice(
      id: id is int? ? id : this.id,
      sessionId: sessionId ?? this.sessionId,
      authUserId: authUserId ?? this.authUserId,
    );
  }
}

class NewsDeviceUpdateTable extends _is.UpdateTable<NewsDeviceTable> {
  NewsDeviceUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sessionId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.sessionId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );
}

class NewsDeviceTable extends _is.Table<int?> {
  NewsDeviceTable({super.tableRelation}) : super(tableName: 'news_device') {
    updateTable = NewsDeviceUpdateTable(this);
    sessionId = _is.ColumnUuid(
      'sessionId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
  }

  late final NewsDeviceUpdateTable updateTable;

  /// The server-side session's id (its `authId`).
  late final _is.ColumnUuid sessionId;

  /// Its person.
  late final _is.ColumnUuid authUserId;

  @override
  List<_is.Column> get columns => [
    id,
    sessionId,
    authUserId,
  ];
}

class NewsDeviceInclude extends _is.IncludeObject {
  NewsDeviceInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => NewsDevice.t;
}

class NewsDeviceIncludeList extends _is.IncludeList {
  NewsDeviceIncludeList._({
    _is.WhereExpressionBuilder<NewsDeviceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NewsDevice.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => NewsDevice.t;
}

class NewsDeviceRepository {
  const NewsDeviceRepository._();

  /// Returns a list of [NewsDevice]s matching the given query parameters.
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
  Future<List<NewsDevice>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDeviceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NewsDevice>(
      where: where?.call(NewsDevice.t),
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [NewsDevice]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `NewsDevice.t`.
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
  _ida.Stream<List<NewsDevice>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDeviceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<NewsDevice>(
      where: where?.call(NewsDevice.t),
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [NewsDevice] matching the given query parameters.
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
  Future<NewsDevice?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDeviceTable>? where,
    int? offset,
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NewsDevice>(
      where: where?.call(NewsDevice.t),
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NewsDevice] by its [id] or null if no such row exists.
  Future<NewsDevice?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NewsDevice>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NewsDevice]s in the list and returns the inserted rows.
  ///
  /// The returned [NewsDevice]s will have their `id` fields set.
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
  Future<List<NewsDevice>> insert(
    _is.DatabaseSession session,
    List<NewsDevice> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<NewsDevice>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [NewsDevice] and returns the inserted row.
  ///
  /// The returned [NewsDevice] will have its `id` field set.
  Future<NewsDevice> insertRow(
    _is.DatabaseSession session,
    NewsDevice row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<NewsDevice>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [NewsDevice]s in the list and returns the resulting rows.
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
  /// The returned [NewsDevice]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NewsDevice>> upsert(
    _is.DatabaseSession session,
    List<NewsDevice> rows, {
    required _is.ColumnSelections<NewsDeviceTable> conflictColumns,
    _is.ColumnSelections<NewsDeviceTable>? updateColumns,
    _is.WhereExpressionBuilder<NewsDeviceTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<NewsDevice>(
      rows,
      conflictColumns: conflictColumns(NewsDevice.t),
      updateColumns: updateColumns?.call(NewsDevice.t),
      updateWhere: updateWhere?.call(NewsDevice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [NewsDevice] and returns the resulting row.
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
  /// The returned [NewsDevice] will have its `id` field set.
  Future<NewsDevice?> upsertRow(
    _is.DatabaseSession session,
    NewsDevice row, {
    required _is.ColumnSelections<NewsDeviceTable> conflictColumns,
    _is.ColumnSelections<NewsDeviceTable>? updateColumns,
    _is.WhereExpressionBuilder<NewsDeviceTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<NewsDevice>(
      row,
      conflictColumns: conflictColumns(NewsDevice.t),
      updateColumns: updateColumns?.call(NewsDevice.t),
      updateWhere: updateWhere?.call(NewsDevice.t),
      transaction: transaction,
    );
  }

  /// Updates all [NewsDevice]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NewsDevice>> update(
    _is.DatabaseSession session,
    List<NewsDevice> rows, {
    _is.ColumnSelections<NewsDeviceTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<NewsDevice>(
      rows,
      columns: columns?.call(NewsDevice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [NewsDevice]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NewsDevice> updateRow(
    _is.DatabaseSession session,
    NewsDevice row, {
    _is.ColumnSelections<NewsDeviceTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<NewsDevice>(
      row,
      columns: columns?.call(NewsDevice.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NewsDevice] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NewsDevice?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<NewsDeviceUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<NewsDevice>(
      id,
      columnValues: columnValues(NewsDevice.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NewsDevice]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NewsDevice>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<NewsDeviceUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<NewsDeviceTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<NewsDevice>(
      columnValues: columnValues(NewsDevice.t.updateTable),
      where: where(NewsDevice.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [NewsDevice]s in the list and returns the deleted rows.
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
  Future<List<NewsDevice>> delete(
    _is.DatabaseSession session,
    List<NewsDevice> rows, {
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<NewsDevice>(
      rows,
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [NewsDevice].
  Future<NewsDevice> deleteRow(
    _is.DatabaseSession session,
    NewsDevice row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NewsDevice>(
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
  Future<List<NewsDevice>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NewsDeviceTable> where,
    _is.OrderByBuilder<NewsDeviceTable>? orderBy,
    _is.OrderByListBuilder<NewsDeviceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<NewsDevice>(
      where: where(NewsDevice.t),
      orderBy: orderBy?.call(NewsDevice.t),
      orderByList: orderByList?.call(NewsDevice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDeviceTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<NewsDevice>(
      where: where?.call(NewsDevice.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NewsDevice] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NewsDeviceTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NewsDevice>(
      where: where(NewsDevice.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
