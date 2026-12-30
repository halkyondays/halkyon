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

/// A release of another instance's studyset, pinned by its hash the first
/// time it was fetched: kept for good, while its files are kept only until
/// nobody needed them for a while. Server only.
abstract class ElsewhereRelease
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ElsewhereRelease._({
    this.id,
    required this.elsewhereStudysetId,
    required this.version,
    required this.hash,
    required this.about,
    required this.usedAt,
    this.vouchedAt,
    this.contradictedAt,
  });

  factory ElsewhereRelease({
    int? id,
    required int elsewhereStudysetId,
    required int version,
    required String hash,
    required String about,
    required DateTime usedAt,
    DateTime? vouchedAt,
    DateTime? contradictedAt,
  }) = _ElsewhereReleaseImpl;

  factory ElsewhereRelease.fromJson(Map<String, dynamic> jsonSerialization) {
    return ElsewhereRelease(
      id: jsonSerialization['id'] as int?,
      elsewhereStudysetId: jsonSerialization['elsewhereStudysetId'] as int,
      version: jsonSerialization['version'] as int,
      hash: jsonSerialization['hash'] as String,
      about: jsonSerialization['about'] as String,
      usedAt: _is.DateTimeJsonExtension.fromJson(jsonSerialization['usedAt']),
      vouchedAt: jsonSerialization['vouchedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['vouchedAt']),
      contradictedAt: jsonSerialization['contradictedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['contradictedAt'],
            ),
    );
  }

  static final t = ElsewhereReleaseTable();

  static const db = ElsewhereReleaseRepository._();

  @override
  int? id;

  /// The studyset.
  int elsewhereStudysetId;

  /// The release, by its version.
  int version;

  /// The hash of what it holds (`ReleaseDocument.hash`): another one for the
  /// same version is refused.
  String hash;

  /// What it says of itself (`ReleaseAbout`, as its JSON).
  String about;

  /// When somebody here last needed it, in UTC.
  DateTime usedAt;

  /// When the index the operator trusts (`STUDYSET_SUMS`) vouched for the
  /// same hash, in UTC; null while it hasn't.
  DateTime? vouchedAt;

  /// When that index first said another hash than this, in UTC: nobody is
  /// given it while an index is trusted; null where it never did.
  DateTime? contradictedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ElsewhereRelease]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ElsewhereRelease copyWith({
    int? id,
    int? elsewhereStudysetId,
    int? version,
    String? hash,
    String? about,
    DateTime? usedAt,
    DateTime? vouchedAt = const _is.$UndefinedDateTime(),
    DateTime? contradictedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ElsewhereRelease',
      if (id != null) 'id': id,
      'elsewhereStudysetId': elsewhereStudysetId,
      'version': version,
      'hash': hash,
      'about': about,
      'usedAt': usedAt.toJson(),
      if (vouchedAt != null) 'vouchedAt': vouchedAt?.toJson(),
      if (contradictedAt != null) 'contradictedAt': contradictedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ElsewhereReleaseInclude include() {
    return ElsewhereReleaseInclude._();
  }

  static ElsewhereReleaseIncludeList includeList({
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    ElsewhereReleaseInclude? include,
  }) {
    return ElsewhereReleaseIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ElsewhereReleaseImpl extends ElsewhereRelease {
  _ElsewhereReleaseImpl({
    int? id,
    required int elsewhereStudysetId,
    required int version,
    required String hash,
    required String about,
    required DateTime usedAt,
    DateTime? vouchedAt,
    DateTime? contradictedAt,
  }) : super._(
         id: id,
         elsewhereStudysetId: elsewhereStudysetId,
         version: version,
         hash: hash,
         about: about,
         usedAt: usedAt,
         vouchedAt: vouchedAt,
         contradictedAt: contradictedAt,
       );

  /// Returns a shallow copy of this [ElsewhereRelease]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ElsewhereRelease copyWith({
    Object? id = _Undefined,
    int? elsewhereStudysetId,
    int? version,
    String? hash,
    String? about,
    DateTime? usedAt,
    DateTime? vouchedAt = const _is.$UndefinedDateTime(),
    DateTime? contradictedAt = const _is.$UndefinedDateTime(),
  }) {
    return ElsewhereRelease(
      id: id is int? ? id : this.id,
      elsewhereStudysetId: elsewhereStudysetId ?? this.elsewhereStudysetId,
      version: version ?? this.version,
      hash: hash ?? this.hash,
      about: about ?? this.about,
      usedAt: usedAt ?? this.usedAt,
      vouchedAt: vouchedAt is _is.UndefinedSentinel
          ? this.vouchedAt
          : vouchedAt,
      contradictedAt: contradictedAt is _is.UndefinedSentinel
          ? this.contradictedAt
          : contradictedAt,
    );
  }
}

class ElsewhereReleaseUpdateTable
    extends _is.UpdateTable<ElsewhereReleaseTable> {
  ElsewhereReleaseUpdateTable(super.table);

  _is.ColumnValue<int, int> elsewhereStudysetId(int value) => _is.ColumnValue(
    table.elsewhereStudysetId,
    value,
  );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<String, String> hash(String value) => _is.ColumnValue(
    table.hash,
    value,
  );

  _is.ColumnValue<String, String> about(String value) => _is.ColumnValue(
    table.about,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> usedAt(DateTime value) => _is.ColumnValue(
    table.usedAt,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> vouchedAt(DateTime? value) =>
      _is.ColumnValue(
        table.vouchedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> contradictedAt(DateTime? value) =>
      _is.ColumnValue(
        table.contradictedAt,
        value,
      );
}

class ElsewhereReleaseTable extends _is.Table<int?> {
  ElsewhereReleaseTable({super.tableRelation})
    : super(tableName: 'elsewhere_release') {
    updateTable = ElsewhereReleaseUpdateTable(this);
    elsewhereStudysetId = _is.ColumnInt(
      'elsewhereStudysetId',
      this,
    );
    version = _is.ColumnInt(
      'version',
      this,
    );
    hash = _is.ColumnString(
      'hash',
      this,
    );
    about = _is.ColumnString(
      'about',
      this,
    );
    usedAt = _is.ColumnDateTime(
      'usedAt',
      this,
    );
    vouchedAt = _is.ColumnDateTime(
      'vouchedAt',
      this,
    );
    contradictedAt = _is.ColumnDateTime(
      'contradictedAt',
      this,
    );
  }

  late final ElsewhereReleaseUpdateTable updateTable;

  /// The studyset.
  late final _is.ColumnInt elsewhereStudysetId;

  /// The release, by its version.
  late final _is.ColumnInt version;

  /// The hash of what it holds (`ReleaseDocument.hash`): another one for the
  /// same version is refused.
  late final _is.ColumnString hash;

  /// What it says of itself (`ReleaseAbout`, as its JSON).
  late final _is.ColumnString about;

  /// When somebody here last needed it, in UTC.
  late final _is.ColumnDateTime usedAt;

  /// When the index the operator trusts (`STUDYSET_SUMS`) vouched for the
  /// same hash, in UTC; null while it hasn't.
  late final _is.ColumnDateTime vouchedAt;

  /// When that index first said another hash than this, in UTC: nobody is
  /// given it while an index is trusted; null where it never did.
  late final _is.ColumnDateTime contradictedAt;

  @override
  List<_is.Column> get columns => [
    id,
    elsewhereStudysetId,
    version,
    hash,
    about,
    usedAt,
    vouchedAt,
    contradictedAt,
  ];
}

class ElsewhereReleaseInclude extends _is.IncludeObject {
  ElsewhereReleaseInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ElsewhereRelease.t;
}

class ElsewhereReleaseIncludeList extends _is.IncludeList {
  ElsewhereReleaseIncludeList._({
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ElsewhereRelease.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ElsewhereRelease.t;
}

class ElsewhereReleaseRepository {
  const ElsewhereReleaseRepository._();

  /// Returns a list of [ElsewhereRelease]s matching the given query parameters.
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
  Future<List<ElsewhereRelease>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ElsewhereRelease>(
      where: where?.call(ElsewhereRelease.t),
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ElsewhereRelease]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ElsewhereRelease.t`.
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
  _ida.Stream<List<ElsewhereRelease>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ElsewhereRelease>(
      where: where?.call(ElsewhereRelease.t),
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ElsewhereRelease] matching the given query parameters.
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
  Future<ElsewhereRelease?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? where,
    int? offset,
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ElsewhereRelease>(
      where: where?.call(ElsewhereRelease.t),
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ElsewhereRelease] by its [id] or null if no such row exists.
  Future<ElsewhereRelease?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ElsewhereRelease>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ElsewhereRelease]s in the list and returns the inserted rows.
  ///
  /// The returned [ElsewhereRelease]s will have their `id` fields set.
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
  Future<List<ElsewhereRelease>> insert(
    _is.DatabaseSession session,
    List<ElsewhereRelease> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ElsewhereRelease>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ElsewhereRelease] and returns the inserted row.
  ///
  /// The returned [ElsewhereRelease] will have its `id` field set.
  Future<ElsewhereRelease> insertRow(
    _is.DatabaseSession session,
    ElsewhereRelease row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ElsewhereRelease>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ElsewhereRelease]s in the list and returns the resulting rows.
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
  /// The returned [ElsewhereRelease]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereRelease>> upsert(
    _is.DatabaseSession session,
    List<ElsewhereRelease> rows, {
    required _is.ColumnSelections<ElsewhereReleaseTable> conflictColumns,
    _is.ColumnSelections<ElsewhereReleaseTable>? updateColumns,
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ElsewhereRelease>(
      rows,
      conflictColumns: conflictColumns(ElsewhereRelease.t),
      updateColumns: updateColumns?.call(ElsewhereRelease.t),
      updateWhere: updateWhere?.call(ElsewhereRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ElsewhereRelease] and returns the resulting row.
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
  /// The returned [ElsewhereRelease] will have its `id` field set.
  Future<ElsewhereRelease?> upsertRow(
    _is.DatabaseSession session,
    ElsewhereRelease row, {
    required _is.ColumnSelections<ElsewhereReleaseTable> conflictColumns,
    _is.ColumnSelections<ElsewhereReleaseTable>? updateColumns,
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ElsewhereRelease>(
      row,
      conflictColumns: conflictColumns(ElsewhereRelease.t),
      updateColumns: updateColumns?.call(ElsewhereRelease.t),
      updateWhere: updateWhere?.call(ElsewhereRelease.t),
      transaction: transaction,
    );
  }

  /// Updates all [ElsewhereRelease]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereRelease>> update(
    _is.DatabaseSession session,
    List<ElsewhereRelease> rows, {
    _is.ColumnSelections<ElsewhereReleaseTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ElsewhereRelease>(
      rows,
      columns: columns?.call(ElsewhereRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ElsewhereRelease]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ElsewhereRelease> updateRow(
    _is.DatabaseSession session,
    ElsewhereRelease row, {
    _is.ColumnSelections<ElsewhereReleaseTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ElsewhereRelease>(
      row,
      columns: columns?.call(ElsewhereRelease.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ElsewhereRelease] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ElsewhereRelease?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ElsewhereReleaseUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ElsewhereRelease>(
      id,
      columnValues: columnValues(ElsewhereRelease.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ElsewhereRelease]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereRelease>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ElsewhereReleaseUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ElsewhereReleaseTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ElsewhereRelease>(
      columnValues: columnValues(ElsewhereRelease.t.updateTable),
      where: where(ElsewhereRelease.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ElsewhereRelease]s in the list and returns the deleted rows.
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
  Future<List<ElsewhereRelease>> delete(
    _is.DatabaseSession session,
    List<ElsewhereRelease> rows, {
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ElsewhereRelease>(
      rows,
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ElsewhereRelease].
  Future<ElsewhereRelease> deleteRow(
    _is.DatabaseSession session,
    ElsewhereRelease row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ElsewhereRelease>(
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
  Future<List<ElsewhereRelease>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ElsewhereReleaseTable> where,
    _is.OrderByBuilder<ElsewhereReleaseTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereReleaseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ElsewhereRelease>(
      where: where(ElsewhereRelease.t),
      orderBy: orderBy?.call(ElsewhereRelease.t),
      orderByList: orderByList?.call(ElsewhereRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereReleaseTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ElsewhereRelease>(
      where: where?.call(ElsewhereRelease.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ElsewhereRelease] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ElsewhereReleaseTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ElsewhereRelease>(
      where: where(ElsewhereRelease.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
