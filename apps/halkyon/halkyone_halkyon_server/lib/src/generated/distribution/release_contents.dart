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

/// What a release holds as other instances are told (`ReleaseDocument`):
/// made once, when one first asks, and kept word for word, as its hash is
/// the release's for good. Server only.
abstract class ReleaseContents
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ReleaseContents._({
    this.id,
    required this.publishedStudysetId,
    required this.version,
    required this.document,
  });

  factory ReleaseContents({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String document,
  }) = _ReleaseContentsImpl;

  factory ReleaseContents.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReleaseContents(
      id: jsonSerialization['id'] as int?,
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int,
      version: jsonSerialization['version'] as int,
      document: jsonSerialization['document'] as String,
    );
  }

  static final t = ReleaseContentsTable();

  static const db = ReleaseContentsRepository._();

  @override
  int? id;

  /// The published studyset; this goes with it.
  int publishedStudysetId;

  /// The release, by its version.
  int version;

  /// The document, as its JSON.
  String document;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ReleaseContents]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ReleaseContents copyWith({
    int? id,
    int? publishedStudysetId,
    int? version,
    String? document,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReleaseContents',
      if (id != null) 'id': id,
      'publishedStudysetId': publishedStudysetId,
      'version': version,
      'document': document,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ReleaseContentsInclude include() {
    return ReleaseContentsInclude._();
  }

  static ReleaseContentsIncludeList includeList({
    _is.WhereExpressionBuilder<ReleaseContentsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    ReleaseContentsInclude? include,
  }) {
    return ReleaseContentsIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReleaseContentsImpl extends ReleaseContents {
  _ReleaseContentsImpl({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String document,
  }) : super._(
         id: id,
         publishedStudysetId: publishedStudysetId,
         version: version,
         document: document,
       );

  /// Returns a shallow copy of this [ReleaseContents]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ReleaseContents copyWith({
    Object? id = _Undefined,
    int? publishedStudysetId,
    int? version,
    String? document,
  }) {
    return ReleaseContents(
      id: id is int? ? id : this.id,
      publishedStudysetId: publishedStudysetId ?? this.publishedStudysetId,
      version: version ?? this.version,
      document: document ?? this.document,
    );
  }
}

class ReleaseContentsUpdateTable extends _is.UpdateTable<ReleaseContentsTable> {
  ReleaseContentsUpdateTable(super.table);

  _is.ColumnValue<int, int> publishedStudysetId(int value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<String, String> document(String value) => _is.ColumnValue(
    table.document,
    value,
  );
}

class ReleaseContentsTable extends _is.Table<int?> {
  ReleaseContentsTable({super.tableRelation})
    : super(tableName: 'release_contents') {
    updateTable = ReleaseContentsUpdateTable(this);
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    version = _is.ColumnInt(
      'version',
      this,
    );
    document = _is.ColumnString(
      'document',
      this,
    );
  }

  late final ReleaseContentsUpdateTable updateTable;

  /// The published studyset; this goes with it.
  late final _is.ColumnInt publishedStudysetId;

  /// The release, by its version.
  late final _is.ColumnInt version;

  /// The document, as its JSON.
  late final _is.ColumnString document;

  @override
  List<_is.Column> get columns => [
    id,
    publishedStudysetId,
    version,
    document,
  ];
}

class ReleaseContentsInclude extends _is.IncludeObject {
  ReleaseContentsInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ReleaseContents.t;
}

class ReleaseContentsIncludeList extends _is.IncludeList {
  ReleaseContentsIncludeList._({
    _is.WhereExpressionBuilder<ReleaseContentsTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ReleaseContents.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ReleaseContents.t;
}

class ReleaseContentsRepository {
  const ReleaseContentsRepository._();

  /// Returns a list of [ReleaseContents]s matching the given query parameters.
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
  Future<List<ReleaseContents>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseContentsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ReleaseContents>(
      where: where?.call(ReleaseContents.t),
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ReleaseContents]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ReleaseContents.t`.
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
  _ida.Stream<List<ReleaseContents>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseContentsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ReleaseContents>(
      where: where?.call(ReleaseContents.t),
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ReleaseContents] matching the given query parameters.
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
  Future<ReleaseContents?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseContentsTable>? where,
    int? offset,
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ReleaseContents>(
      where: where?.call(ReleaseContents.t),
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ReleaseContents] by its [id] or null if no such row exists.
  Future<ReleaseContents?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ReleaseContents>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ReleaseContents]s in the list and returns the inserted rows.
  ///
  /// The returned [ReleaseContents]s will have their `id` fields set.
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
  Future<List<ReleaseContents>> insert(
    _is.DatabaseSession session,
    List<ReleaseContents> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ReleaseContents>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ReleaseContents] and returns the inserted row.
  ///
  /// The returned [ReleaseContents] will have its `id` field set.
  Future<ReleaseContents> insertRow(
    _is.DatabaseSession session,
    ReleaseContents row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ReleaseContents>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ReleaseContents]s in the list and returns the resulting rows.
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
  /// The returned [ReleaseContents]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReleaseContents>> upsert(
    _is.DatabaseSession session,
    List<ReleaseContents> rows, {
    required _is.ColumnSelections<ReleaseContentsTable> conflictColumns,
    _is.ColumnSelections<ReleaseContentsTable>? updateColumns,
    _is.WhereExpressionBuilder<ReleaseContentsTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ReleaseContents>(
      rows,
      conflictColumns: conflictColumns(ReleaseContents.t),
      updateColumns: updateColumns?.call(ReleaseContents.t),
      updateWhere: updateWhere?.call(ReleaseContents.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ReleaseContents] and returns the resulting row.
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
  /// The returned [ReleaseContents] will have its `id` field set.
  Future<ReleaseContents?> upsertRow(
    _is.DatabaseSession session,
    ReleaseContents row, {
    required _is.ColumnSelections<ReleaseContentsTable> conflictColumns,
    _is.ColumnSelections<ReleaseContentsTable>? updateColumns,
    _is.WhereExpressionBuilder<ReleaseContentsTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ReleaseContents>(
      row,
      conflictColumns: conflictColumns(ReleaseContents.t),
      updateColumns: updateColumns?.call(ReleaseContents.t),
      updateWhere: updateWhere?.call(ReleaseContents.t),
      transaction: transaction,
    );
  }

  /// Updates all [ReleaseContents]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReleaseContents>> update(
    _is.DatabaseSession session,
    List<ReleaseContents> rows, {
    _is.ColumnSelections<ReleaseContentsTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ReleaseContents>(
      rows,
      columns: columns?.call(ReleaseContents.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ReleaseContents]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ReleaseContents> updateRow(
    _is.DatabaseSession session,
    ReleaseContents row, {
    _is.ColumnSelections<ReleaseContentsTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ReleaseContents>(
      row,
      columns: columns?.call(ReleaseContents.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ReleaseContents] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ReleaseContents?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ReleaseContentsUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ReleaseContents>(
      id,
      columnValues: columnValues(ReleaseContents.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ReleaseContents]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReleaseContents>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ReleaseContentsUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ReleaseContentsTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ReleaseContents>(
      columnValues: columnValues(ReleaseContents.t.updateTable),
      where: where(ReleaseContents.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ReleaseContents]s in the list and returns the deleted rows.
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
  Future<List<ReleaseContents>> delete(
    _is.DatabaseSession session,
    List<ReleaseContents> rows, {
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ReleaseContents>(
      rows,
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ReleaseContents].
  Future<ReleaseContents> deleteRow(
    _is.DatabaseSession session,
    ReleaseContents row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ReleaseContents>(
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
  Future<List<ReleaseContents>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ReleaseContentsTable> where,
    _is.OrderByBuilder<ReleaseContentsTable>? orderBy,
    _is.OrderByListBuilder<ReleaseContentsTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ReleaseContents>(
      where: where(ReleaseContents.t),
      orderBy: orderBy?.call(ReleaseContents.t),
      orderByList: orderByList?.call(ReleaseContents.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseContentsTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ReleaseContents>(
      where: where?.call(ReleaseContents.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ReleaseContents] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ReleaseContentsTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ReleaseContents>(
      where: where(ReleaseContents.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
