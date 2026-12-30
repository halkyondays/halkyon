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

/// That there is news for somebody whose devices are still to be woken: noted
/// with what is new, so never of what wasn't kept, and gone once they are
/// (`NewsTeller`). It doesn't say what is new. Server only.
abstract class NewsDue
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  NewsDue._({
    this.id,
    required this.authUserId,
  });

  factory NewsDue({
    int? id,
    required _is.UuidValue authUserId,
  }) = _NewsDueImpl;

  factory NewsDue.fromJson(Map<String, dynamic> jsonSerialization) {
    return NewsDue(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
    );
  }

  static final t = NewsDueTable();

  static const db = NewsDueRepository._();

  @override
  int? id;

  _is.UuidValue authUserId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [NewsDue]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  NewsDue copyWith({
    int? id,
    _is.UuidValue? authUserId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NewsDue',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NewsDueInclude include() {
    return NewsDueInclude._();
  }

  static NewsDueIncludeList includeList({
    _is.WhereExpressionBuilder<NewsDueTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    NewsDueInclude? include,
  }) {
    return NewsDueIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NewsDueImpl extends NewsDue {
  _NewsDueImpl({
    int? id,
    required _is.UuidValue authUserId,
  }) : super._(
         id: id,
         authUserId: authUserId,
       );

  /// Returns a shallow copy of this [NewsDue]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  NewsDue copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
  }) {
    return NewsDue(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
    );
  }
}

class NewsDueUpdateTable extends _is.UpdateTable<NewsDueTable> {
  NewsDueUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );
}

class NewsDueTable extends _is.Table<int?> {
  NewsDueTable({super.tableRelation}) : super(tableName: 'news_due') {
    updateTable = NewsDueUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
  }

  late final NewsDueUpdateTable updateTable;

  late final _is.ColumnUuid authUserId;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
  ];
}

class NewsDueInclude extends _is.IncludeObject {
  NewsDueInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => NewsDue.t;
}

class NewsDueIncludeList extends _is.IncludeList {
  NewsDueIncludeList._({
    _is.WhereExpressionBuilder<NewsDueTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NewsDue.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => NewsDue.t;
}

class NewsDueRepository {
  const NewsDueRepository._();

  /// Returns a list of [NewsDue]s matching the given query parameters.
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
  Future<List<NewsDue>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDueTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NewsDue>(
      where: where?.call(NewsDue.t),
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [NewsDue]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `NewsDue.t`.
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
  _ida.Stream<List<NewsDue>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDueTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<NewsDue>(
      where: where?.call(NewsDue.t),
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [NewsDue] matching the given query parameters.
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
  Future<NewsDue?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDueTable>? where,
    int? offset,
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NewsDue>(
      where: where?.call(NewsDue.t),
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NewsDue] by its [id] or null if no such row exists.
  Future<NewsDue?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NewsDue>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NewsDue]s in the list and returns the inserted rows.
  ///
  /// The returned [NewsDue]s will have their `id` fields set.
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
  Future<List<NewsDue>> insert(
    _is.DatabaseSession session,
    List<NewsDue> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<NewsDue>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [NewsDue] and returns the inserted row.
  ///
  /// The returned [NewsDue] will have its `id` field set.
  Future<NewsDue> insertRow(
    _is.DatabaseSession session,
    NewsDue row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<NewsDue>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [NewsDue]s in the list and returns the resulting rows.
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
  /// The returned [NewsDue]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NewsDue>> upsert(
    _is.DatabaseSession session,
    List<NewsDue> rows, {
    required _is.ColumnSelections<NewsDueTable> conflictColumns,
    _is.ColumnSelections<NewsDueTable>? updateColumns,
    _is.WhereExpressionBuilder<NewsDueTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<NewsDue>(
      rows,
      conflictColumns: conflictColumns(NewsDue.t),
      updateColumns: updateColumns?.call(NewsDue.t),
      updateWhere: updateWhere?.call(NewsDue.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [NewsDue] and returns the resulting row.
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
  /// The returned [NewsDue] will have its `id` field set.
  Future<NewsDue?> upsertRow(
    _is.DatabaseSession session,
    NewsDue row, {
    required _is.ColumnSelections<NewsDueTable> conflictColumns,
    _is.ColumnSelections<NewsDueTable>? updateColumns,
    _is.WhereExpressionBuilder<NewsDueTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<NewsDue>(
      row,
      conflictColumns: conflictColumns(NewsDue.t),
      updateColumns: updateColumns?.call(NewsDue.t),
      updateWhere: updateWhere?.call(NewsDue.t),
      transaction: transaction,
    );
  }

  /// Updates all [NewsDue]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NewsDue>> update(
    _is.DatabaseSession session,
    List<NewsDue> rows, {
    _is.ColumnSelections<NewsDueTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<NewsDue>(
      rows,
      columns: columns?.call(NewsDue.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [NewsDue]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NewsDue> updateRow(
    _is.DatabaseSession session,
    NewsDue row, {
    _is.ColumnSelections<NewsDueTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<NewsDue>(
      row,
      columns: columns?.call(NewsDue.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NewsDue] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NewsDue?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<NewsDueUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<NewsDue>(
      id,
      columnValues: columnValues(NewsDue.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NewsDue]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NewsDue>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<NewsDueUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<NewsDueTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<NewsDue>(
      columnValues: columnValues(NewsDue.t.updateTable),
      where: where(NewsDue.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [NewsDue]s in the list and returns the deleted rows.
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
  Future<List<NewsDue>> delete(
    _is.DatabaseSession session,
    List<NewsDue> rows, {
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<NewsDue>(
      rows,
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [NewsDue].
  Future<NewsDue> deleteRow(
    _is.DatabaseSession session,
    NewsDue row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NewsDue>(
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
  Future<List<NewsDue>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NewsDueTable> where,
    _is.OrderByBuilder<NewsDueTable>? orderBy,
    _is.OrderByListBuilder<NewsDueTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<NewsDue>(
      where: where(NewsDue.t),
      orderBy: orderBy?.call(NewsDue.t),
      orderByList: orderByList?.call(NewsDue.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NewsDueTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<NewsDue>(
      where: where?.call(NewsDue.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NewsDue] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NewsDueTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NewsDue>(
      where: where(NewsDue.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
