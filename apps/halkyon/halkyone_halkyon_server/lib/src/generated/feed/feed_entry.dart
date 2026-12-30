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

/// That a post came from somebody or something people may follow: who wrote
/// it, or passed it on. Server only.
abstract class FeedEntry
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FeedEntry._({
    this.id,
    required this.postId,
    required this.source,
    this.activity,
    required this.at,
  });

  factory FeedEntry({
    int? id,
    required int postId,
    required String source,
    String? activity,
    required DateTime at,
  }) = _FeedEntryImpl;

  factory FeedEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedEntry(
      id: jsonSerialization['id'] as int?,
      postId: jsonSerialization['postId'] as int,
      source: jsonSerialization['source'] as String,
      activity: jsonSerialization['activity'] as String?,
      at: _is.DateTimeJsonExtension.fromJson(jsonSerialization['at']),
    );
  }

  static final t = FeedEntryTable();

  static const db = FeedEntryRepository._();

  @override
  int? id;

  int postId;

  /// The address other servers know them by.
  String source;

  /// The activity that passed it on, which taking it back names; null for
  /// who wrote it, and for here.
  String? activity;

  /// When it came, in UTC.
  DateTime at;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FeedEntry]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedEntry copyWith({
    int? id,
    int? postId,
    String? source,
    String? activity,
    DateTime? at,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedEntry',
      if (id != null) 'id': id,
      'postId': postId,
      'source': source,
      if (activity != null) 'activity': activity,
      'at': at.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FeedEntryInclude include() {
    return FeedEntryInclude._();
  }

  static FeedEntryIncludeList includeList({
    _is.WhereExpressionBuilder<FeedEntryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    FeedEntryInclude? include,
  }) {
    return FeedEntryIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedEntryImpl extends FeedEntry {
  _FeedEntryImpl({
    int? id,
    required int postId,
    required String source,
    String? activity,
    required DateTime at,
  }) : super._(
         id: id,
         postId: postId,
         source: source,
         activity: activity,
         at: at,
       );

  /// Returns a shallow copy of this [FeedEntry]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedEntry copyWith({
    Object? id = _Undefined,
    int? postId,
    String? source,
    Object? activity = _Undefined,
    DateTime? at,
  }) {
    return FeedEntry(
      id: id is int? ? id : this.id,
      postId: postId ?? this.postId,
      source: source ?? this.source,
      activity: activity is String? ? activity : this.activity,
      at: at ?? this.at,
    );
  }
}

class FeedEntryUpdateTable extends _is.UpdateTable<FeedEntryTable> {
  FeedEntryUpdateTable(super.table);

  _is.ColumnValue<int, int> postId(int value) => _is.ColumnValue(
    table.postId,
    value,
  );

  _is.ColumnValue<String, String> source(String value) => _is.ColumnValue(
    table.source,
    value,
  );

  _is.ColumnValue<String, String> activity(String? value) => _is.ColumnValue(
    table.activity,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> at(DateTime value) => _is.ColumnValue(
    table.at,
    value,
  );
}

class FeedEntryTable extends _is.Table<int?> {
  FeedEntryTable({super.tableRelation}) : super(tableName: 'feed_entry') {
    updateTable = FeedEntryUpdateTable(this);
    postId = _is.ColumnInt(
      'postId',
      this,
    );
    source = _is.ColumnString(
      'source',
      this,
    );
    activity = _is.ColumnString(
      'activity',
      this,
    );
    at = _is.ColumnDateTime(
      'at',
      this,
    );
  }

  late final FeedEntryUpdateTable updateTable;

  late final _is.ColumnInt postId;

  /// The address other servers know them by.
  late final _is.ColumnString source;

  /// The activity that passed it on, which taking it back names; null for
  /// who wrote it, and for here.
  late final _is.ColumnString activity;

  /// When it came, in UTC.
  late final _is.ColumnDateTime at;

  @override
  List<_is.Column> get columns => [
    id,
    postId,
    source,
    activity,
    at,
  ];
}

class FeedEntryInclude extends _is.IncludeObject {
  FeedEntryInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FeedEntry.t;
}

class FeedEntryIncludeList extends _is.IncludeList {
  FeedEntryIncludeList._({
    _is.WhereExpressionBuilder<FeedEntryTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedEntry.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FeedEntry.t;
}

class FeedEntryRepository {
  const FeedEntryRepository._();

  /// Returns a list of [FeedEntry]s matching the given query parameters.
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
  Future<List<FeedEntry>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedEntryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedEntry>(
      where: where?.call(FeedEntry.t),
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedEntry]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedEntry.t`.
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
  _ida.Stream<List<FeedEntry>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedEntryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedEntry>(
      where: where?.call(FeedEntry.t),
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedEntry] matching the given query parameters.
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
  Future<FeedEntry?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedEntryTable>? where,
    int? offset,
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedEntry>(
      where: where?.call(FeedEntry.t),
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedEntry] by its [id] or null if no such row exists.
  Future<FeedEntry?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedEntry>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedEntry]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedEntry]s will have their `id` fields set.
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
  Future<List<FeedEntry>> insert(
    _is.DatabaseSession session,
    List<FeedEntry> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedEntry>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedEntry] and returns the inserted row.
  ///
  /// The returned [FeedEntry] will have its `id` field set.
  Future<FeedEntry> insertRow(
    _is.DatabaseSession session,
    FeedEntry row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedEntry>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedEntry]s in the list and returns the resulting rows.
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
  /// The returned [FeedEntry]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedEntry>> upsert(
    _is.DatabaseSession session,
    List<FeedEntry> rows, {
    required _is.ColumnSelections<FeedEntryTable> conflictColumns,
    _is.ColumnSelections<FeedEntryTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedEntryTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedEntry>(
      rows,
      conflictColumns: conflictColumns(FeedEntry.t),
      updateColumns: updateColumns?.call(FeedEntry.t),
      updateWhere: updateWhere?.call(FeedEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedEntry] and returns the resulting row.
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
  /// The returned [FeedEntry] will have its `id` field set.
  Future<FeedEntry?> upsertRow(
    _is.DatabaseSession session,
    FeedEntry row, {
    required _is.ColumnSelections<FeedEntryTable> conflictColumns,
    _is.ColumnSelections<FeedEntryTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedEntryTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedEntry>(
      row,
      conflictColumns: conflictColumns(FeedEntry.t),
      updateColumns: updateColumns?.call(FeedEntry.t),
      updateWhere: updateWhere?.call(FeedEntry.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedEntry]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedEntry>> update(
    _is.DatabaseSession session,
    List<FeedEntry> rows, {
    _is.ColumnSelections<FeedEntryTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedEntry>(
      rows,
      columns: columns?.call(FeedEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedEntry]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedEntry> updateRow(
    _is.DatabaseSession session,
    FeedEntry row, {
    _is.ColumnSelections<FeedEntryTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedEntry>(
      row,
      columns: columns?.call(FeedEntry.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedEntry] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedEntry?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FeedEntryUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedEntry>(
      id,
      columnValues: columnValues(FeedEntry.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedEntry]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedEntry>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FeedEntryUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FeedEntryTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedEntry>(
      columnValues: columnValues(FeedEntry.t.updateTable),
      where: where(FeedEntry.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedEntry]s in the list and returns the deleted rows.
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
  Future<List<FeedEntry>> delete(
    _is.DatabaseSession session,
    List<FeedEntry> rows, {
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedEntry>(
      rows,
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedEntry].
  Future<FeedEntry> deleteRow(
    _is.DatabaseSession session,
    FeedEntry row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedEntry>(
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
  Future<List<FeedEntry>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedEntryTable> where,
    _is.OrderByBuilder<FeedEntryTable>? orderBy,
    _is.OrderByListBuilder<FeedEntryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedEntry>(
      where: where(FeedEntry.t),
      orderBy: orderBy?.call(FeedEntry.t),
      orderByList: orderByList?.call(FeedEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedEntryTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FeedEntry>(
      where: where?.call(FeedEntry.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedEntry] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedEntryTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedEntry>(
      where: where(FeedEntry.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
