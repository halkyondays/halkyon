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

/// A person who chose that they and their published studysets can be followed
/// from other servers, over ActivityPub (ADR 0050). Kept once chosen, as
/// [actorId] is what other servers know them by for good; [pausedAt] says
/// whether they switched it off since. Server only.
abstract class FederatedPerson
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FederatedPerson._({
    this.id,
    required this.authUserId,
    required this.actorId,
    required this.since,
    this.pausedAt,
  });

  factory FederatedPerson({
    int? id,
    required _is.UuidValue authUserId,
    required _is.UuidValue actorId,
    required DateTime since,
    DateTime? pausedAt,
  }) = _FederatedPersonImpl;

  factory FederatedPerson.fromJson(Map<String, dynamic> jsonSerialization) {
    return FederatedPerson(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      actorId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['actorId'],
      ),
      since: _is.DateTimeJsonExtension.fromJson(jsonSerialization['since']),
      pausedAt: jsonSerialization['pausedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['pausedAt']),
    );
  }

  static final t = FederatedPersonTable();

  static const db = FederatedPersonRepository._();

  @override
  int? id;

  /// The person: the AuthUser's id.
  _is.UuidValue authUserId;

  /// What other servers know them by, for good (`/ap/actors/<id>`): made
  /// here, so that it tells nobody the person's own id.
  _is.UuidValue actorId;

  /// When they first chose it, in UTC.
  DateTime since;

  /// When they switched it off, in UTC; null while it is on. Nothing of
  /// theirs is shown to other servers or on the web meanwhile, and their
  /// followers are kept for when they switch it on again.
  DateTime? pausedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FederatedPerson]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FederatedPerson copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _is.UuidValue? actorId,
    DateTime? since,
    DateTime? pausedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FederatedPerson',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'actorId': actorId.toJson(),
      'since': since.toJson(),
      if (pausedAt != null) 'pausedAt': pausedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FederatedPersonInclude include() {
    return FederatedPersonInclude._();
  }

  static FederatedPersonIncludeList includeList({
    _is.WhereExpressionBuilder<FederatedPersonTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    FederatedPersonInclude? include,
  }) {
    return FederatedPersonIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FederatedPersonImpl extends FederatedPerson {
  _FederatedPersonImpl({
    int? id,
    required _is.UuidValue authUserId,
    required _is.UuidValue actorId,
    required DateTime since,
    DateTime? pausedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         actorId: actorId,
         since: since,
         pausedAt: pausedAt,
       );

  /// Returns a shallow copy of this [FederatedPerson]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FederatedPerson copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _is.UuidValue? actorId,
    DateTime? since,
    DateTime? pausedAt = const _is.$UndefinedDateTime(),
  }) {
    return FederatedPerson(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      actorId: actorId ?? this.actorId,
      since: since ?? this.since,
      pausedAt: pausedAt is _is.UndefinedSentinel ? this.pausedAt : pausedAt,
    );
  }
}

class FederatedPersonUpdateTable extends _is.UpdateTable<FederatedPersonTable> {
  FederatedPersonUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> actorId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.actorId,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> since(DateTime value) => _is.ColumnValue(
    table.since,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> pausedAt(DateTime? value) =>
      _is.ColumnValue(
        table.pausedAt,
        value,
      );
}

class FederatedPersonTable extends _is.Table<int?> {
  FederatedPersonTable({super.tableRelation})
    : super(tableName: 'federated_person') {
    updateTable = FederatedPersonUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    actorId = _is.ColumnUuid(
      'actorId',
      this,
    );
    since = _is.ColumnDateTime(
      'since',
      this,
    );
    pausedAt = _is.ColumnDateTime(
      'pausedAt',
      this,
    );
  }

  late final FederatedPersonUpdateTable updateTable;

  /// The person: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// What other servers know them by, for good (`/ap/actors/<id>`): made
  /// here, so that it tells nobody the person's own id.
  late final _is.ColumnUuid actorId;

  /// When they first chose it, in UTC.
  late final _is.ColumnDateTime since;

  /// When they switched it off, in UTC; null while it is on. Nothing of
  /// theirs is shown to other servers or on the web meanwhile, and their
  /// followers are kept for when they switch it on again.
  late final _is.ColumnDateTime pausedAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    actorId,
    since,
    pausedAt,
  ];
}

class FederatedPersonInclude extends _is.IncludeObject {
  FederatedPersonInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FederatedPerson.t;
}

class FederatedPersonIncludeList extends _is.IncludeList {
  FederatedPersonIncludeList._({
    _is.WhereExpressionBuilder<FederatedPersonTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FederatedPerson.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FederatedPerson.t;
}

class FederatedPersonRepository {
  const FederatedPersonRepository._();

  /// Returns a list of [FederatedPerson]s matching the given query parameters.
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
  Future<List<FederatedPerson>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederatedPersonTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FederatedPerson>(
      where: where?.call(FederatedPerson.t),
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FederatedPerson]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FederatedPerson.t`.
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
  _ida.Stream<List<FederatedPerson>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederatedPersonTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FederatedPerson>(
      where: where?.call(FederatedPerson.t),
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FederatedPerson] matching the given query parameters.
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
  Future<FederatedPerson?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederatedPersonTable>? where,
    int? offset,
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FederatedPerson>(
      where: where?.call(FederatedPerson.t),
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FederatedPerson] by its [id] or null if no such row exists.
  Future<FederatedPerson?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FederatedPerson>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FederatedPerson]s in the list and returns the inserted rows.
  ///
  /// The returned [FederatedPerson]s will have their `id` fields set.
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
  Future<List<FederatedPerson>> insert(
    _is.DatabaseSession session,
    List<FederatedPerson> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FederatedPerson>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FederatedPerson] and returns the inserted row.
  ///
  /// The returned [FederatedPerson] will have its `id` field set.
  Future<FederatedPerson> insertRow(
    _is.DatabaseSession session,
    FederatedPerson row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FederatedPerson>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FederatedPerson]s in the list and returns the resulting rows.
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
  /// The returned [FederatedPerson]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederatedPerson>> upsert(
    _is.DatabaseSession session,
    List<FederatedPerson> rows, {
    required _is.ColumnSelections<FederatedPersonTable> conflictColumns,
    _is.ColumnSelections<FederatedPersonTable>? updateColumns,
    _is.WhereExpressionBuilder<FederatedPersonTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FederatedPerson>(
      rows,
      conflictColumns: conflictColumns(FederatedPerson.t),
      updateColumns: updateColumns?.call(FederatedPerson.t),
      updateWhere: updateWhere?.call(FederatedPerson.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FederatedPerson] and returns the resulting row.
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
  /// The returned [FederatedPerson] will have its `id` field set.
  Future<FederatedPerson?> upsertRow(
    _is.DatabaseSession session,
    FederatedPerson row, {
    required _is.ColumnSelections<FederatedPersonTable> conflictColumns,
    _is.ColumnSelections<FederatedPersonTable>? updateColumns,
    _is.WhereExpressionBuilder<FederatedPersonTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FederatedPerson>(
      row,
      conflictColumns: conflictColumns(FederatedPerson.t),
      updateColumns: updateColumns?.call(FederatedPerson.t),
      updateWhere: updateWhere?.call(FederatedPerson.t),
      transaction: transaction,
    );
  }

  /// Updates all [FederatedPerson]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederatedPerson>> update(
    _is.DatabaseSession session,
    List<FederatedPerson> rows, {
    _is.ColumnSelections<FederatedPersonTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FederatedPerson>(
      rows,
      columns: columns?.call(FederatedPerson.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FederatedPerson]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FederatedPerson> updateRow(
    _is.DatabaseSession session,
    FederatedPerson row, {
    _is.ColumnSelections<FederatedPersonTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FederatedPerson>(
      row,
      columns: columns?.call(FederatedPerson.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FederatedPerson] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FederatedPerson?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FederatedPersonUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FederatedPerson>(
      id,
      columnValues: columnValues(FederatedPerson.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FederatedPerson]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederatedPerson>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FederatedPersonUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<FederatedPersonTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FederatedPerson>(
      columnValues: columnValues(FederatedPerson.t.updateTable),
      where: where(FederatedPerson.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FederatedPerson]s in the list and returns the deleted rows.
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
  Future<List<FederatedPerson>> delete(
    _is.DatabaseSession session,
    List<FederatedPerson> rows, {
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FederatedPerson>(
      rows,
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FederatedPerson].
  Future<FederatedPerson> deleteRow(
    _is.DatabaseSession session,
    FederatedPerson row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FederatedPerson>(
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
  Future<List<FederatedPerson>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederatedPersonTable> where,
    _is.OrderByBuilder<FederatedPersonTable>? orderBy,
    _is.OrderByListBuilder<FederatedPersonTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FederatedPerson>(
      where: where(FederatedPerson.t),
      orderBy: orderBy?.call(FederatedPerson.t),
      orderByList: orderByList?.call(FederatedPerson.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederatedPersonTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FederatedPerson>(
      where: where?.call(FederatedPerson.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FederatedPerson] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederatedPersonTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FederatedPerson>(
      where: where(FederatedPerson.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
