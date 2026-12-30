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

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

/// What another server reported of somebody here, for the instance's
/// operators (ADR 0050): gone once one of them settled it, with the person
/// reported, and with the server that sent it once it is blocked. Server
/// only.
abstract class FederationReport
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FederationReport._({
    this.id,
    required this.receivedAt,
    required this.host,
    required this.text,
    required this.authUserId,
    required this.studysets,
    required this.releases,
  });

  factory FederationReport({
    int? id,
    required DateTime receivedAt,
    required String host,
    required String text,
    required _is.UuidValue authUserId,
    required List<_is.UuidValue> studysets,
    required List<String> releases,
  }) = _FederationReportImpl;

  factory FederationReport.fromJson(Map<String, dynamic> jsonSerialization) {
    return FederationReport(
      id: jsonSerialization['id'] as int?,
      receivedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['receivedAt'],
      ),
      host: jsonSerialization['host'] as String,
      text: jsonSerialization['text'] as String,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      studysets: _ig104ati.Protocol().deserialize<List<_is.UuidValue>>(
        jsonSerialization['studysets'],
      ),
      releases: _ig104ati.Protocol().deserialize<List<String>>(
        jsonSerialization['releases'],
      ),
    );
  }

  static final t = FederationReportTable();

  static const db = FederationReportRepository._();

  @override
  int? id;

  /// When it came, in UTC.
  DateTime receivedAt;

  /// The server it came from (`mastodon.example`). Most don't say which of
  /// their people reported it.
  String host;

  /// Why, as plain text; empty for nothing said.
  String text;

  /// Who is reported: the AuthUser's id.
  _is.UuidValue authUserId;

  /// Which of their studysets, by what other servers know them by.
  List<_is.UuidValue> studysets;

  /// Which posts, about releases as `releases/<publication>/<version>`, in
  /// discussions as `discussions/<post>`, and replies to other
  /// servers' posts as `replies/<reply>`.
  List<String> releases;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FederationReport]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FederationReport copyWith({
    int? id,
    DateTime? receivedAt,
    String? host,
    String? text,
    _is.UuidValue? authUserId,
    List<_is.UuidValue>? studysets,
    List<String>? releases,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FederationReport',
      if (id != null) 'id': id,
      'receivedAt': receivedAt.toJson(),
      'host': host,
      'text': text,
      'authUserId': authUserId.toJson(),
      'studysets': studysets.toJson(valueToJson: (v) => v.toJson()),
      'releases': releases.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FederationReportInclude include() {
    return FederationReportInclude._();
  }

  static FederationReportIncludeList includeList({
    _is.WhereExpressionBuilder<FederationReportTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    FederationReportInclude? include,
  }) {
    return FederationReportIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FederationReportImpl extends FederationReport {
  _FederationReportImpl({
    int? id,
    required DateTime receivedAt,
    required String host,
    required String text,
    required _is.UuidValue authUserId,
    required List<_is.UuidValue> studysets,
    required List<String> releases,
  }) : super._(
         id: id,
         receivedAt: receivedAt,
         host: host,
         text: text,
         authUserId: authUserId,
         studysets: studysets,
         releases: releases,
       );

  /// Returns a shallow copy of this [FederationReport]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FederationReport copyWith({
    Object? id = _Undefined,
    DateTime? receivedAt,
    String? host,
    String? text,
    _is.UuidValue? authUserId,
    List<_is.UuidValue>? studysets,
    List<String>? releases,
  }) {
    return FederationReport(
      id: id is int? ? id : this.id,
      receivedAt: receivedAt ?? this.receivedAt,
      host: host ?? this.host,
      text: text ?? this.text,
      authUserId: authUserId ?? this.authUserId,
      studysets: studysets ?? this.studysets.map((e0) => e0).toList(),
      releases: releases ?? this.releases.map((e0) => e0).toList(),
    );
  }
}

class FederationReportUpdateTable
    extends _is.UpdateTable<FederationReportTable> {
  FederationReportUpdateTable(super.table);

  _is.ColumnValue<DateTime, DateTime> receivedAt(DateTime value) =>
      _is.ColumnValue(
        table.receivedAt,
        value,
      );

  _is.ColumnValue<String, String> host(String value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> text(String value) => _is.ColumnValue(
    table.text,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<List<_is.UuidValue>, List<_is.UuidValue>> studysets(
    List<_is.UuidValue> value,
  ) => _is.ColumnValue(
    table.studysets,
    value,
  );

  _is.ColumnValue<List<String>, List<String>> releases(List<String> value) =>
      _is.ColumnValue(
        table.releases,
        value,
      );
}

class FederationReportTable extends _is.Table<int?> {
  FederationReportTable({super.tableRelation})
    : super(tableName: 'federation_report') {
    updateTable = FederationReportUpdateTable(this);
    receivedAt = _is.ColumnDateTime(
      'receivedAt',
      this,
    );
    host = _is.ColumnString(
      'host',
      this,
    );
    text = _is.ColumnString(
      'text',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    studysets = _is.ColumnSerializable<List<_is.UuidValue>>(
      'studysets',
      this,
    );
    releases = _is.ColumnSerializable<List<String>>(
      'releases',
      this,
    );
  }

  late final FederationReportUpdateTable updateTable;

  /// When it came, in UTC.
  late final _is.ColumnDateTime receivedAt;

  /// The server it came from (`mastodon.example`). Most don't say which of
  /// their people reported it.
  late final _is.ColumnString host;

  /// Why, as plain text; empty for nothing said.
  late final _is.ColumnString text;

  /// Who is reported: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// Which of their studysets, by what other servers know them by.
  late final _is.ColumnSerializable<List<_is.UuidValue>> studysets;

  /// Which posts, about releases as `releases/<publication>/<version>`, in
  /// discussions as `discussions/<post>`, and replies to other
  /// servers' posts as `replies/<reply>`.
  late final _is.ColumnSerializable<List<String>> releases;

  @override
  List<_is.Column> get columns => [
    id,
    receivedAt,
    host,
    text,
    authUserId,
    studysets,
    releases,
  ];
}

class FederationReportInclude extends _is.IncludeObject {
  FederationReportInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FederationReport.t;
}

class FederationReportIncludeList extends _is.IncludeList {
  FederationReportIncludeList._({
    _is.WhereExpressionBuilder<FederationReportTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FederationReport.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FederationReport.t;
}

class FederationReportRepository {
  const FederationReportRepository._();

  /// Returns a list of [FederationReport]s matching the given query parameters.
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
  Future<List<FederationReport>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationReportTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FederationReport>(
      where: where?.call(FederationReport.t),
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FederationReport]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FederationReport.t`.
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
  _ida.Stream<List<FederationReport>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationReportTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FederationReport>(
      where: where?.call(FederationReport.t),
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FederationReport] matching the given query parameters.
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
  Future<FederationReport?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationReportTable>? where,
    int? offset,
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FederationReport>(
      where: where?.call(FederationReport.t),
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FederationReport] by its [id] or null if no such row exists.
  Future<FederationReport?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FederationReport>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FederationReport]s in the list and returns the inserted rows.
  ///
  /// The returned [FederationReport]s will have their `id` fields set.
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
  Future<List<FederationReport>> insert(
    _is.DatabaseSession session,
    List<FederationReport> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FederationReport>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FederationReport] and returns the inserted row.
  ///
  /// The returned [FederationReport] will have its `id` field set.
  Future<FederationReport> insertRow(
    _is.DatabaseSession session,
    FederationReport row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FederationReport>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FederationReport]s in the list and returns the resulting rows.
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
  /// The returned [FederationReport]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationReport>> upsert(
    _is.DatabaseSession session,
    List<FederationReport> rows, {
    required _is.ColumnSelections<FederationReportTable> conflictColumns,
    _is.ColumnSelections<FederationReportTable>? updateColumns,
    _is.WhereExpressionBuilder<FederationReportTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FederationReport>(
      rows,
      conflictColumns: conflictColumns(FederationReport.t),
      updateColumns: updateColumns?.call(FederationReport.t),
      updateWhere: updateWhere?.call(FederationReport.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FederationReport] and returns the resulting row.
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
  /// The returned [FederationReport] will have its `id` field set.
  Future<FederationReport?> upsertRow(
    _is.DatabaseSession session,
    FederationReport row, {
    required _is.ColumnSelections<FederationReportTable> conflictColumns,
    _is.ColumnSelections<FederationReportTable>? updateColumns,
    _is.WhereExpressionBuilder<FederationReportTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FederationReport>(
      row,
      conflictColumns: conflictColumns(FederationReport.t),
      updateColumns: updateColumns?.call(FederationReport.t),
      updateWhere: updateWhere?.call(FederationReport.t),
      transaction: transaction,
    );
  }

  /// Updates all [FederationReport]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationReport>> update(
    _is.DatabaseSession session,
    List<FederationReport> rows, {
    _is.ColumnSelections<FederationReportTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FederationReport>(
      rows,
      columns: columns?.call(FederationReport.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FederationReport]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FederationReport> updateRow(
    _is.DatabaseSession session,
    FederationReport row, {
    _is.ColumnSelections<FederationReportTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FederationReport>(
      row,
      columns: columns?.call(FederationReport.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FederationReport] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FederationReport?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FederationReportUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FederationReport>(
      id,
      columnValues: columnValues(FederationReport.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FederationReport]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationReport>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FederationReportUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<FederationReportTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FederationReport>(
      columnValues: columnValues(FederationReport.t.updateTable),
      where: where(FederationReport.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FederationReport]s in the list and returns the deleted rows.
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
  Future<List<FederationReport>> delete(
    _is.DatabaseSession session,
    List<FederationReport> rows, {
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FederationReport>(
      rows,
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FederationReport].
  Future<FederationReport> deleteRow(
    _is.DatabaseSession session,
    FederationReport row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FederationReport>(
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
  Future<List<FederationReport>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederationReportTable> where,
    _is.OrderByBuilder<FederationReportTable>? orderBy,
    _is.OrderByListBuilder<FederationReportTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FederationReport>(
      where: where(FederationReport.t),
      orderBy: orderBy?.call(FederationReport.t),
      orderByList: orderByList?.call(FederationReport.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationReportTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FederationReport>(
      where: where?.call(FederationReport.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FederationReport] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederationReportTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FederationReport>(
      where: where(FederationReport.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
