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

/// A published studyset of another instance somebody here asked for by its
/// address: for everyone here by its address, shown in nobody's Explore.
/// Server only.
abstract class ElsewhereStudyset
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ElsewhereStudyset._({
    this.id,
    required this.publicId,
    required this.address,
    required this.listing,
    required this.checkedAt,
    this.goneAt,
  });

  factory ElsewhereStudyset({
    int? id,
    required _is.UuidValue publicId,
    required String address,
    required String listing,
    required DateTime checkedAt,
    DateTime? goneAt,
  }) = _ElsewhereStudysetImpl;

  factory ElsewhereStudyset.fromJson(Map<String, dynamic> jsonSerialization) {
    return ElsewhereStudyset(
      id: jsonSerialization['id'] as int?,
      publicId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      address: jsonSerialization['address'] as String,
      listing: jsonSerialization['listing'] as String,
      checkedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['checkedAt'],
      ),
      goneAt: jsonSerialization['goneAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['goneAt']),
    );
  }

  static final t = ElsewhereStudysetTable();

  static const db = ElsewhereStudysetRepository._();

  @override
  int? id;

  /// Its identity here and on every instance but its own, made from its
  /// address (`StudysetAddress.id`), never taken from what its instance
  /// says: a publication here has a random one, which nobody elsewhere can
  /// then claim.
  _is.UuidValue publicId;

  /// Where it is, for good (`halkyon.li/s/japanese-x7k2`).
  String address;

  /// Its releases and author, as its instance said last (`ReleaseListing`,
  /// as its JSON).
  String listing;

  /// When that was, in UTC.
  DateTime checkedAt;

  /// When its instance no longer gave it out, in UTC: nobody can add it
  /// then, and copies get no updates; null while it does.
  DateTime? goneAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ElsewhereStudyset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ElsewhereStudyset copyWith({
    int? id,
    _is.UuidValue? publicId,
    String? address,
    String? listing,
    DateTime? checkedAt,
    DateTime? goneAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ElsewhereStudyset',
      if (id != null) 'id': id,
      'publicId': publicId.toJson(),
      'address': address,
      'listing': listing,
      'checkedAt': checkedAt.toJson(),
      if (goneAt != null) 'goneAt': goneAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ElsewhereStudysetInclude include() {
    return ElsewhereStudysetInclude._();
  }

  static ElsewhereStudysetIncludeList includeList({
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    ElsewhereStudysetInclude? include,
  }) {
    return ElsewhereStudysetIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ElsewhereStudysetImpl extends ElsewhereStudyset {
  _ElsewhereStudysetImpl({
    int? id,
    required _is.UuidValue publicId,
    required String address,
    required String listing,
    required DateTime checkedAt,
    DateTime? goneAt,
  }) : super._(
         id: id,
         publicId: publicId,
         address: address,
         listing: listing,
         checkedAt: checkedAt,
         goneAt: goneAt,
       );

  /// Returns a shallow copy of this [ElsewhereStudyset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ElsewhereStudyset copyWith({
    Object? id = _Undefined,
    _is.UuidValue? publicId,
    String? address,
    String? listing,
    DateTime? checkedAt,
    DateTime? goneAt = const _is.$UndefinedDateTime(),
  }) {
    return ElsewhereStudyset(
      id: id is int? ? id : this.id,
      publicId: publicId ?? this.publicId,
      address: address ?? this.address,
      listing: listing ?? this.listing,
      checkedAt: checkedAt ?? this.checkedAt,
      goneAt: goneAt is _is.UndefinedSentinel ? this.goneAt : goneAt,
    );
  }
}

class ElsewhereStudysetUpdateTable
    extends _is.UpdateTable<ElsewhereStudysetTable> {
  ElsewhereStudysetUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> publicId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.publicId,
        value,
      );

  _is.ColumnValue<String, String> address(String value) => _is.ColumnValue(
    table.address,
    value,
  );

  _is.ColumnValue<String, String> listing(String value) => _is.ColumnValue(
    table.listing,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> checkedAt(DateTime value) =>
      _is.ColumnValue(
        table.checkedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> goneAt(DateTime? value) =>
      _is.ColumnValue(
        table.goneAt,
        value,
      );
}

class ElsewhereStudysetTable extends _is.Table<int?> {
  ElsewhereStudysetTable({super.tableRelation})
    : super(tableName: 'elsewhere_studyset') {
    updateTable = ElsewhereStudysetUpdateTable(this);
    publicId = _is.ColumnUuid(
      'publicId',
      this,
    );
    address = _is.ColumnString(
      'address',
      this,
    );
    listing = _is.ColumnString(
      'listing',
      this,
    );
    checkedAt = _is.ColumnDateTime(
      'checkedAt',
      this,
    );
    goneAt = _is.ColumnDateTime(
      'goneAt',
      this,
    );
  }

  late final ElsewhereStudysetUpdateTable updateTable;

  /// Its identity here and on every instance but its own, made from its
  /// address (`StudysetAddress.id`), never taken from what its instance
  /// says: a publication here has a random one, which nobody elsewhere can
  /// then claim.
  late final _is.ColumnUuid publicId;

  /// Where it is, for good (`halkyon.li/s/japanese-x7k2`).
  late final _is.ColumnString address;

  /// Its releases and author, as its instance said last (`ReleaseListing`,
  /// as its JSON).
  late final _is.ColumnString listing;

  /// When that was, in UTC.
  late final _is.ColumnDateTime checkedAt;

  /// When its instance no longer gave it out, in UTC: nobody can add it
  /// then, and copies get no updates; null while it does.
  late final _is.ColumnDateTime goneAt;

  @override
  List<_is.Column> get columns => [
    id,
    publicId,
    address,
    listing,
    checkedAt,
    goneAt,
  ];
}

class ElsewhereStudysetInclude extends _is.IncludeObject {
  ElsewhereStudysetInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ElsewhereStudyset.t;
}

class ElsewhereStudysetIncludeList extends _is.IncludeList {
  ElsewhereStudysetIncludeList._({
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ElsewhereStudyset.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ElsewhereStudyset.t;
}

class ElsewhereStudysetRepository {
  const ElsewhereStudysetRepository._();

  /// Returns a list of [ElsewhereStudyset]s matching the given query parameters.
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
  Future<List<ElsewhereStudyset>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ElsewhereStudyset>(
      where: where?.call(ElsewhereStudyset.t),
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ElsewhereStudyset]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ElsewhereStudyset.t`.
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
  _ida.Stream<List<ElsewhereStudyset>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ElsewhereStudyset>(
      where: where?.call(ElsewhereStudyset.t),
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ElsewhereStudyset] matching the given query parameters.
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
  Future<ElsewhereStudyset?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? where,
    int? offset,
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ElsewhereStudyset>(
      where: where?.call(ElsewhereStudyset.t),
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ElsewhereStudyset] by its [id] or null if no such row exists.
  Future<ElsewhereStudyset?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ElsewhereStudyset>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ElsewhereStudyset]s in the list and returns the inserted rows.
  ///
  /// The returned [ElsewhereStudyset]s will have their `id` fields set.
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
  Future<List<ElsewhereStudyset>> insert(
    _is.DatabaseSession session,
    List<ElsewhereStudyset> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ElsewhereStudyset>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ElsewhereStudyset] and returns the inserted row.
  ///
  /// The returned [ElsewhereStudyset] will have its `id` field set.
  Future<ElsewhereStudyset> insertRow(
    _is.DatabaseSession session,
    ElsewhereStudyset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ElsewhereStudyset>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ElsewhereStudyset]s in the list and returns the resulting rows.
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
  /// The returned [ElsewhereStudyset]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereStudyset>> upsert(
    _is.DatabaseSession session,
    List<ElsewhereStudyset> rows, {
    required _is.ColumnSelections<ElsewhereStudysetTable> conflictColumns,
    _is.ColumnSelections<ElsewhereStudysetTable>? updateColumns,
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ElsewhereStudyset>(
      rows,
      conflictColumns: conflictColumns(ElsewhereStudyset.t),
      updateColumns: updateColumns?.call(ElsewhereStudyset.t),
      updateWhere: updateWhere?.call(ElsewhereStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ElsewhereStudyset] and returns the resulting row.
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
  /// The returned [ElsewhereStudyset] will have its `id` field set.
  Future<ElsewhereStudyset?> upsertRow(
    _is.DatabaseSession session,
    ElsewhereStudyset row, {
    required _is.ColumnSelections<ElsewhereStudysetTable> conflictColumns,
    _is.ColumnSelections<ElsewhereStudysetTable>? updateColumns,
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ElsewhereStudyset>(
      row,
      conflictColumns: conflictColumns(ElsewhereStudyset.t),
      updateColumns: updateColumns?.call(ElsewhereStudyset.t),
      updateWhere: updateWhere?.call(ElsewhereStudyset.t),
      transaction: transaction,
    );
  }

  /// Updates all [ElsewhereStudyset]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereStudyset>> update(
    _is.DatabaseSession session,
    List<ElsewhereStudyset> rows, {
    _is.ColumnSelections<ElsewhereStudysetTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ElsewhereStudyset>(
      rows,
      columns: columns?.call(ElsewhereStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ElsewhereStudyset]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ElsewhereStudyset> updateRow(
    _is.DatabaseSession session,
    ElsewhereStudyset row, {
    _is.ColumnSelections<ElsewhereStudysetTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ElsewhereStudyset>(
      row,
      columns: columns?.call(ElsewhereStudyset.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ElsewhereStudyset] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ElsewhereStudyset?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ElsewhereStudysetUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ElsewhereStudyset>(
      id,
      columnValues: columnValues(ElsewhereStudyset.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ElsewhereStudyset]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereStudyset>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ElsewhereStudysetUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ElsewhereStudysetTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ElsewhereStudyset>(
      columnValues: columnValues(ElsewhereStudyset.t.updateTable),
      where: where(ElsewhereStudyset.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ElsewhereStudyset]s in the list and returns the deleted rows.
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
  Future<List<ElsewhereStudyset>> delete(
    _is.DatabaseSession session,
    List<ElsewhereStudyset> rows, {
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ElsewhereStudyset>(
      rows,
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ElsewhereStudyset].
  Future<ElsewhereStudyset> deleteRow(
    _is.DatabaseSession session,
    ElsewhereStudyset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ElsewhereStudyset>(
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
  Future<List<ElsewhereStudyset>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ElsewhereStudysetTable> where,
    _is.OrderByBuilder<ElsewhereStudysetTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereStudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ElsewhereStudyset>(
      where: where(ElsewhereStudyset.t),
      orderBy: orderBy?.call(ElsewhereStudyset.t),
      orderByList: orderByList?.call(ElsewhereStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereStudysetTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ElsewhereStudyset>(
      where: where?.call(ElsewhereStudyset.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ElsewhereStudyset] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ElsewhereStudysetTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ElsewhereStudyset>(
      where: where(ElsewhereStudyset.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
