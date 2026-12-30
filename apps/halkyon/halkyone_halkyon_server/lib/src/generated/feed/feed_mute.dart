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

/// A studyset inside one a person follows whose questions they don't want to
/// be shown because of that. Server only.
abstract class FeedMute
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FeedMute._({
    this.id,
    required this.followId,
    required this.topic,
  });

  factory FeedMute({
    int? id,
    required int followId,
    required String topic,
  }) = _FeedMuteImpl;

  factory FeedMute.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedMute(
      id: jsonSerialization['id'] as int?,
      followId: jsonSerialization['followId'] as int,
      topic: jsonSerialization['topic'] as String,
    );
  }

  static final t = FeedMuteTable();

  static const db = FeedMuteRepository._();

  @override
  int? id;

  int followId;

  /// The address other servers know that studyset by.
  String topic;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FeedMute]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedMute copyWith({
    int? id,
    int? followId,
    String? topic,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedMute',
      if (id != null) 'id': id,
      'followId': followId,
      'topic': topic,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FeedMuteInclude include() {
    return FeedMuteInclude._();
  }

  static FeedMuteIncludeList includeList({
    _is.WhereExpressionBuilder<FeedMuteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    FeedMuteInclude? include,
  }) {
    return FeedMuteIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedMuteImpl extends FeedMute {
  _FeedMuteImpl({
    int? id,
    required int followId,
    required String topic,
  }) : super._(
         id: id,
         followId: followId,
         topic: topic,
       );

  /// Returns a shallow copy of this [FeedMute]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedMute copyWith({
    Object? id = _Undefined,
    int? followId,
    String? topic,
  }) {
    return FeedMute(
      id: id is int? ? id : this.id,
      followId: followId ?? this.followId,
      topic: topic ?? this.topic,
    );
  }
}

class FeedMuteUpdateTable extends _is.UpdateTable<FeedMuteTable> {
  FeedMuteUpdateTable(super.table);

  _is.ColumnValue<int, int> followId(int value) => _is.ColumnValue(
    table.followId,
    value,
  );

  _is.ColumnValue<String, String> topic(String value) => _is.ColumnValue(
    table.topic,
    value,
  );
}

class FeedMuteTable extends _is.Table<int?> {
  FeedMuteTable({super.tableRelation}) : super(tableName: 'feed_mute') {
    updateTable = FeedMuteUpdateTable(this);
    followId = _is.ColumnInt(
      'followId',
      this,
    );
    topic = _is.ColumnString(
      'topic',
      this,
    );
  }

  late final FeedMuteUpdateTable updateTable;

  late final _is.ColumnInt followId;

  /// The address other servers know that studyset by.
  late final _is.ColumnString topic;

  @override
  List<_is.Column> get columns => [
    id,
    followId,
    topic,
  ];
}

class FeedMuteInclude extends _is.IncludeObject {
  FeedMuteInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FeedMute.t;
}

class FeedMuteIncludeList extends _is.IncludeList {
  FeedMuteIncludeList._({
    _is.WhereExpressionBuilder<FeedMuteTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedMute.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FeedMute.t;
}

class FeedMuteRepository {
  const FeedMuteRepository._();

  /// Returns a list of [FeedMute]s matching the given query parameters.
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
  Future<List<FeedMute>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedMuteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedMute>(
      where: where?.call(FeedMute.t),
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedMute]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedMute.t`.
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
  _ida.Stream<List<FeedMute>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedMuteTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedMute>(
      where: where?.call(FeedMute.t),
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedMute] matching the given query parameters.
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
  Future<FeedMute?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedMuteTable>? where,
    int? offset,
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedMute>(
      where: where?.call(FeedMute.t),
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedMute] by its [id] or null if no such row exists.
  Future<FeedMute?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedMute>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedMute]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedMute]s will have their `id` fields set.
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
  Future<List<FeedMute>> insert(
    _is.DatabaseSession session,
    List<FeedMute> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedMute>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedMute] and returns the inserted row.
  ///
  /// The returned [FeedMute] will have its `id` field set.
  Future<FeedMute> insertRow(
    _is.DatabaseSession session,
    FeedMute row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedMute>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedMute]s in the list and returns the resulting rows.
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
  /// The returned [FeedMute]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedMute>> upsert(
    _is.DatabaseSession session,
    List<FeedMute> rows, {
    required _is.ColumnSelections<FeedMuteTable> conflictColumns,
    _is.ColumnSelections<FeedMuteTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedMuteTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedMute>(
      rows,
      conflictColumns: conflictColumns(FeedMute.t),
      updateColumns: updateColumns?.call(FeedMute.t),
      updateWhere: updateWhere?.call(FeedMute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedMute] and returns the resulting row.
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
  /// The returned [FeedMute] will have its `id` field set.
  Future<FeedMute?> upsertRow(
    _is.DatabaseSession session,
    FeedMute row, {
    required _is.ColumnSelections<FeedMuteTable> conflictColumns,
    _is.ColumnSelections<FeedMuteTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedMuteTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedMute>(
      row,
      conflictColumns: conflictColumns(FeedMute.t),
      updateColumns: updateColumns?.call(FeedMute.t),
      updateWhere: updateWhere?.call(FeedMute.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedMute]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedMute>> update(
    _is.DatabaseSession session,
    List<FeedMute> rows, {
    _is.ColumnSelections<FeedMuteTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedMute>(
      rows,
      columns: columns?.call(FeedMute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedMute]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedMute> updateRow(
    _is.DatabaseSession session,
    FeedMute row, {
    _is.ColumnSelections<FeedMuteTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedMute>(
      row,
      columns: columns?.call(FeedMute.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedMute] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedMute?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FeedMuteUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedMute>(
      id,
      columnValues: columnValues(FeedMute.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedMute]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedMute>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FeedMuteUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FeedMuteTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedMute>(
      columnValues: columnValues(FeedMute.t.updateTable),
      where: where(FeedMute.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedMute]s in the list and returns the deleted rows.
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
  Future<List<FeedMute>> delete(
    _is.DatabaseSession session,
    List<FeedMute> rows, {
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedMute>(
      rows,
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedMute].
  Future<FeedMute> deleteRow(
    _is.DatabaseSession session,
    FeedMute row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedMute>(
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
  Future<List<FeedMute>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedMuteTable> where,
    _is.OrderByBuilder<FeedMuteTable>? orderBy,
    _is.OrderByListBuilder<FeedMuteTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedMute>(
      where: where(FeedMute.t),
      orderBy: orderBy?.call(FeedMute.t),
      orderByList: orderByList?.call(FeedMute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedMuteTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FeedMute>(
      where: where?.call(FeedMute.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedMute] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedMuteTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedMute>(
      where: where(FeedMute.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
