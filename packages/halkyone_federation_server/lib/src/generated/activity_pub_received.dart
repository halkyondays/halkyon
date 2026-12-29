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

/// An activity that came in, noted for a month so that it counts once
/// however often it is sent.
abstract class ActivityPubReceived
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  ActivityPubReceived._({
    this.id,
    required this.activity,
    required this.inbox,
    required this.receivedAt,
  });

  factory ActivityPubReceived({
    _is.UuidValue? id,
    required String activity,
    required String inbox,
    required DateTime receivedAt,
  }) = _ActivityPubReceivedImpl;

  factory ActivityPubReceived.fromJson(Map<String, dynamic> jsonSerialization) {
    return ActivityPubReceived(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      activity: jsonSerialization['activity'] as String,
      inbox: jsonSerialization['inbox'] as String,
      receivedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['receivedAt'],
      ),
    );
  }

  static final t = ActivityPubReceivedTable();

  static const db = ActivityPubReceivedRepository._();

  @override
  _is.UuidValue? id;

  /// The activity's address.
  String activity;

  /// The local actor whose inbox it came to; empty for the shared one.
  String inbox;

  DateTime receivedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ActivityPubReceived]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ActivityPubReceived copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? activity,
    String? inbox,
    DateTime? receivedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.ActivityPubReceived',
      if (id != null) 'id': id?.toJson(),
      'activity': activity,
      'inbox': inbox,
      'receivedAt': receivedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ActivityPubReceivedInclude include() {
    return ActivityPubReceivedInclude._();
  }

  static ActivityPubReceivedIncludeList includeList({
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    ActivityPubReceivedInclude? include,
  }) {
    return ActivityPubReceivedIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _ActivityPubReceivedImpl extends ActivityPubReceived {
  _ActivityPubReceivedImpl({
    _is.UuidValue? id,
    required String activity,
    required String inbox,
    required DateTime receivedAt,
  }) : super._(
         id: id,
         activity: activity,
         inbox: inbox,
         receivedAt: receivedAt,
       );

  /// Returns a shallow copy of this [ActivityPubReceived]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ActivityPubReceived copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? activity,
    String? inbox,
    DateTime? receivedAt,
  }) {
    return ActivityPubReceived(
      id: id is _is.UndefinedSentinel ? this.id : id,
      activity: activity ?? this.activity,
      inbox: inbox ?? this.inbox,
      receivedAt: receivedAt ?? this.receivedAt,
    );
  }
}

class ActivityPubReceivedUpdateTable
    extends _is.UpdateTable<ActivityPubReceivedTable> {
  ActivityPubReceivedUpdateTable(super.table);

  _is.ColumnValue<String, String> activity(String value) => _is.ColumnValue(
    table.activity,
    value,
  );

  _is.ColumnValue<String, String> inbox(String value) => _is.ColumnValue(
    table.inbox,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> receivedAt(DateTime value) =>
      _is.ColumnValue(
        table.receivedAt,
        value,
      );
}

class ActivityPubReceivedTable extends _is.Table<_is.UuidValue?> {
  ActivityPubReceivedTable({super.tableRelation})
    : super(tableName: 'activitypub_received') {
    updateTable = ActivityPubReceivedUpdateTable(this);
    activity = _is.ColumnString(
      'activity',
      this,
    );
    inbox = _is.ColumnString(
      'inbox',
      this,
    );
    receivedAt = _is.ColumnDateTime(
      'receivedAt',
      this,
    );
  }

  late final ActivityPubReceivedUpdateTable updateTable;

  /// The activity's address.
  late final _is.ColumnString activity;

  /// The local actor whose inbox it came to; empty for the shared one.
  late final _is.ColumnString inbox;

  late final _is.ColumnDateTime receivedAt;

  @override
  List<_is.Column> get columns => [
    id,
    activity,
    inbox,
    receivedAt,
  ];
}

class ActivityPubReceivedInclude extends _is.IncludeObject {
  ActivityPubReceivedInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubReceived.t;
}

class ActivityPubReceivedIncludeList extends _is.IncludeList {
  ActivityPubReceivedIncludeList._({
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ActivityPubReceived.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubReceived.t;
}

class ActivityPubReceivedRepository {
  const ActivityPubReceivedRepository._();

  /// Returns a list of [ActivityPubReceived]s matching the given query parameters.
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
  Future<List<ActivityPubReceived>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ActivityPubReceived>(
      where: where?.call(ActivityPubReceived.t),
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ActivityPubReceived]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ActivityPubReceived.t`.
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
  _ida.Stream<List<ActivityPubReceived>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ActivityPubReceived>(
      where: where?.call(ActivityPubReceived.t),
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ActivityPubReceived] matching the given query parameters.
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
  Future<ActivityPubReceived?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? where,
    int? offset,
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ActivityPubReceived>(
      where: where?.call(ActivityPubReceived.t),
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ActivityPubReceived] by its [id] or null if no such row exists.
  Future<ActivityPubReceived?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ActivityPubReceived>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ActivityPubReceived]s in the list and returns the inserted rows.
  ///
  /// The returned [ActivityPubReceived]s will have their `id` fields set.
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
  Future<List<ActivityPubReceived>> insert(
    _is.DatabaseSession session,
    List<ActivityPubReceived> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ActivityPubReceived>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ActivityPubReceived] and returns the inserted row.
  ///
  /// The returned [ActivityPubReceived] will have its `id` field set.
  Future<ActivityPubReceived> insertRow(
    _is.DatabaseSession session,
    ActivityPubReceived row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ActivityPubReceived>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ActivityPubReceived]s in the list and returns the resulting rows.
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
  /// The returned [ActivityPubReceived]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubReceived>> upsert(
    _is.DatabaseSession session,
    List<ActivityPubReceived> rows, {
    required _is.ColumnSelections<ActivityPubReceivedTable> conflictColumns,
    _is.ColumnSelections<ActivityPubReceivedTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ActivityPubReceived>(
      rows,
      conflictColumns: conflictColumns(ActivityPubReceived.t),
      updateColumns: updateColumns?.call(ActivityPubReceived.t),
      updateWhere: updateWhere?.call(ActivityPubReceived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ActivityPubReceived] and returns the resulting row.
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
  /// The returned [ActivityPubReceived] will have its `id` field set.
  Future<ActivityPubReceived?> upsertRow(
    _is.DatabaseSession session,
    ActivityPubReceived row, {
    required _is.ColumnSelections<ActivityPubReceivedTable> conflictColumns,
    _is.ColumnSelections<ActivityPubReceivedTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ActivityPubReceived>(
      row,
      conflictColumns: conflictColumns(ActivityPubReceived.t),
      updateColumns: updateColumns?.call(ActivityPubReceived.t),
      updateWhere: updateWhere?.call(ActivityPubReceived.t),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubReceived]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubReceived>> update(
    _is.DatabaseSession session,
    List<ActivityPubReceived> rows, {
    _is.ColumnSelections<ActivityPubReceivedTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ActivityPubReceived>(
      rows,
      columns: columns?.call(ActivityPubReceived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ActivityPubReceived]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ActivityPubReceived> updateRow(
    _is.DatabaseSession session,
    ActivityPubReceived row, {
    _is.ColumnSelections<ActivityPubReceivedTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ActivityPubReceived>(
      row,
      columns: columns?.call(ActivityPubReceived.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ActivityPubReceived] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ActivityPubReceived?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<ActivityPubReceivedUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ActivityPubReceived>(
      id,
      columnValues: columnValues(ActivityPubReceived.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubReceived]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubReceived>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ActivityPubReceivedUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ActivityPubReceivedTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ActivityPubReceived>(
      columnValues: columnValues(ActivityPubReceived.t.updateTable),
      where: where(ActivityPubReceived.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ActivityPubReceived]s in the list and returns the deleted rows.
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
  Future<List<ActivityPubReceived>> delete(
    _is.DatabaseSession session,
    List<ActivityPubReceived> rows, {
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ActivityPubReceived>(
      rows,
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ActivityPubReceived].
  Future<ActivityPubReceived> deleteRow(
    _is.DatabaseSession session,
    ActivityPubReceived row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ActivityPubReceived>(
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
  Future<List<ActivityPubReceived>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubReceivedTable> where,
    _is.OrderByBuilder<ActivityPubReceivedTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubReceivedTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ActivityPubReceived>(
      where: where(ActivityPubReceived.t),
      orderBy: orderBy?.call(ActivityPubReceived.t),
      orderByList: orderByList?.call(ActivityPubReceived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubReceivedTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ActivityPubReceived>(
      where: where?.call(ActivityPubReceived.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ActivityPubReceived] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubReceivedTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ActivityPubReceived>(
      where: where(ActivityPubReceived.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
