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

/// A server this one has nothing to do with, and every name below its own.
abstract class FederationBlockedDomain
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  FederationBlockedDomain._({
    this.id,
    required this.domain,
    required this.createdAt,
  });

  factory FederationBlockedDomain({
    _is.UuidValue? id,
    required String domain,
    required DateTime createdAt,
  }) = _FederationBlockedDomainImpl;

  factory FederationBlockedDomain.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return FederationBlockedDomain(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      domain: jsonSerialization['domain'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = FederationBlockedDomainTable();

  static const db = FederationBlockedDomainRepository._();

  @override
  _is.UuidValue? id;

  /// In lower case, `example.org`.
  String domain;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [FederationBlockedDomain]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FederationBlockedDomain copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? domain,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.FederationBlockedDomain',
      if (id != null) 'id': id?.toJson(),
      'domain': domain,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FederationBlockedDomainInclude include() {
    return FederationBlockedDomainInclude._();
  }

  static FederationBlockedDomainIncludeList includeList({
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    FederationBlockedDomainInclude? include,
  }) {
    return FederationBlockedDomainIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _FederationBlockedDomainImpl extends FederationBlockedDomain {
  _FederationBlockedDomainImpl({
    _is.UuidValue? id,
    required String domain,
    required DateTime createdAt,
  }) : super._(
         id: id,
         domain: domain,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [FederationBlockedDomain]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FederationBlockedDomain copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? domain,
    DateTime? createdAt,
  }) {
    return FederationBlockedDomain(
      id: id is _is.UndefinedSentinel ? this.id : id,
      domain: domain ?? this.domain,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class FederationBlockedDomainUpdateTable
    extends _is.UpdateTable<FederationBlockedDomainTable> {
  FederationBlockedDomainUpdateTable(super.table);

  _is.ColumnValue<String, String> domain(String value) => _is.ColumnValue(
    table.domain,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class FederationBlockedDomainTable extends _is.Table<_is.UuidValue?> {
  FederationBlockedDomainTable({super.tableRelation})
    : super(tableName: 'federation_blocked_domain') {
    updateTable = FederationBlockedDomainUpdateTable(this);
    domain = _is.ColumnString(
      'domain',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final FederationBlockedDomainUpdateTable updateTable;

  /// In lower case, `example.org`.
  late final _is.ColumnString domain;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    domain,
    createdAt,
  ];
}

class FederationBlockedDomainInclude extends _is.IncludeObject {
  FederationBlockedDomainInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => FederationBlockedDomain.t;
}

class FederationBlockedDomainIncludeList extends _is.IncludeList {
  FederationBlockedDomainIncludeList._({
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FederationBlockedDomain.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => FederationBlockedDomain.t;
}

class FederationBlockedDomainRepository {
  const FederationBlockedDomainRepository._();

  /// Returns a list of [FederationBlockedDomain]s matching the given query parameters.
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
  Future<List<FederationBlockedDomain>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FederationBlockedDomain>(
      where: where?.call(FederationBlockedDomain.t),
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FederationBlockedDomain]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FederationBlockedDomain.t`.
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
  _ida.Stream<List<FederationBlockedDomain>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FederationBlockedDomain>(
      where: where?.call(FederationBlockedDomain.t),
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FederationBlockedDomain] matching the given query parameters.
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
  Future<FederationBlockedDomain?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? where,
    int? offset,
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FederationBlockedDomain>(
      where: where?.call(FederationBlockedDomain.t),
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FederationBlockedDomain] by its [id] or null if no such row exists.
  Future<FederationBlockedDomain?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FederationBlockedDomain>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FederationBlockedDomain]s in the list and returns the inserted rows.
  ///
  /// The returned [FederationBlockedDomain]s will have their `id` fields set.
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
  Future<List<FederationBlockedDomain>> insert(
    _is.DatabaseSession session,
    List<FederationBlockedDomain> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FederationBlockedDomain>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FederationBlockedDomain] and returns the inserted row.
  ///
  /// The returned [FederationBlockedDomain] will have its `id` field set.
  Future<FederationBlockedDomain> insertRow(
    _is.DatabaseSession session,
    FederationBlockedDomain row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FederationBlockedDomain>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FederationBlockedDomain]s in the list and returns the resulting rows.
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
  /// The returned [FederationBlockedDomain]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationBlockedDomain>> upsert(
    _is.DatabaseSession session,
    List<FederationBlockedDomain> rows, {
    required _is.ColumnSelections<FederationBlockedDomainTable> conflictColumns,
    _is.ColumnSelections<FederationBlockedDomainTable>? updateColumns,
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FederationBlockedDomain>(
      rows,
      conflictColumns: conflictColumns(FederationBlockedDomain.t),
      updateColumns: updateColumns?.call(FederationBlockedDomain.t),
      updateWhere: updateWhere?.call(FederationBlockedDomain.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FederationBlockedDomain] and returns the resulting row.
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
  /// The returned [FederationBlockedDomain] will have its `id` field set.
  Future<FederationBlockedDomain?> upsertRow(
    _is.DatabaseSession session,
    FederationBlockedDomain row, {
    required _is.ColumnSelections<FederationBlockedDomainTable> conflictColumns,
    _is.ColumnSelections<FederationBlockedDomainTable>? updateColumns,
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FederationBlockedDomain>(
      row,
      conflictColumns: conflictColumns(FederationBlockedDomain.t),
      updateColumns: updateColumns?.call(FederationBlockedDomain.t),
      updateWhere: updateWhere?.call(FederationBlockedDomain.t),
      transaction: transaction,
    );
  }

  /// Updates all [FederationBlockedDomain]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationBlockedDomain>> update(
    _is.DatabaseSession session,
    List<FederationBlockedDomain> rows, {
    _is.ColumnSelections<FederationBlockedDomainTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FederationBlockedDomain>(
      rows,
      columns: columns?.call(FederationBlockedDomain.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FederationBlockedDomain]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FederationBlockedDomain> updateRow(
    _is.DatabaseSession session,
    FederationBlockedDomain row, {
    _is.ColumnSelections<FederationBlockedDomainTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FederationBlockedDomain>(
      row,
      columns: columns?.call(FederationBlockedDomain.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FederationBlockedDomain] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FederationBlockedDomain?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<FederationBlockedDomainUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FederationBlockedDomain>(
      id,
      columnValues: columnValues(FederationBlockedDomain.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FederationBlockedDomain]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationBlockedDomain>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FederationBlockedDomainUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<FederationBlockedDomainTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FederationBlockedDomain>(
      columnValues: columnValues(FederationBlockedDomain.t.updateTable),
      where: where(FederationBlockedDomain.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FederationBlockedDomain]s in the list and returns the deleted rows.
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
  Future<List<FederationBlockedDomain>> delete(
    _is.DatabaseSession session,
    List<FederationBlockedDomain> rows, {
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FederationBlockedDomain>(
      rows,
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FederationBlockedDomain].
  Future<FederationBlockedDomain> deleteRow(
    _is.DatabaseSession session,
    FederationBlockedDomain row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FederationBlockedDomain>(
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
  Future<List<FederationBlockedDomain>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederationBlockedDomainTable> where,
    _is.OrderByBuilder<FederationBlockedDomainTable>? orderBy,
    _is.OrderByListBuilder<FederationBlockedDomainTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FederationBlockedDomain>(
      where: where(FederationBlockedDomain.t),
      orderBy: orderBy?.call(FederationBlockedDomain.t),
      orderByList: orderByList?.call(FederationBlockedDomain.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationBlockedDomainTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FederationBlockedDomain>(
      where: where?.call(FederationBlockedDomain.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FederationBlockedDomain] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederationBlockedDomainTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FederationBlockedDomain>(
      where: where(FederationBlockedDomain.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
