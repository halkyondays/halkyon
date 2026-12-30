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

/// What somebody here answered to a post of another server that they were
/// shown (ADR 0050). It is public, and stays when the post is forgotten here,
/// so that it can be read and taken back. Server only.
abstract class FediverseReply
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  FediverseReply._({
    this.id,
    required this.authUserId,
    required this.object,
    required this.author,
    required this.name,
    this.group,
    required this.body,
    required this.createdAt,
  });

  factory FediverseReply({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required String object,
    required String author,
    required String name,
    String? group,
    required String body,
    required DateTime createdAt,
  }) = _FediverseReplyImpl;

  factory FediverseReply.fromJson(Map<String, dynamic> jsonSerialization) {
    return FediverseReply(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      object: jsonSerialization['object'] as String,
      author: jsonSerialization['author'] as String,
      name: jsonSerialization['name'] as String,
      group: jsonSerialization['group'] as String?,
      body: jsonSerialization['body'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = FediverseReplyTable();

  static const db = FediverseReplyRepository._();

  @override
  _is.UuidValue? id;

  /// Who wrote it: the AuthUser's id.
  _is.UuidValue authUserId;

  /// The address of the post it answers, and of who wrote that, with what
  /// people know them by.
  String object;

  String author;

  String name;

  /// The community the post came through, which passes the reply on; null for
  /// none.
  String? group;

  /// What it says, as plain text.
  String body;

  /// In UTC.
  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [FediverseReply]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FediverseReply copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    String? object,
    String? author,
    String? name,
    String? group,
    String? body,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FediverseReply',
      if (id != null) 'id': id?.toJson(),
      'authUserId': authUserId.toJson(),
      'object': object,
      'author': author,
      'name': name,
      if (group != null) 'group': group,
      'body': body,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FediverseReplyInclude include() {
    return FediverseReplyInclude._();
  }

  static FediverseReplyIncludeList includeList({
    _is.WhereExpressionBuilder<FediverseReplyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    FediverseReplyInclude? include,
  }) {
    return FediverseReplyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FediverseReplyImpl extends FediverseReply {
  _FediverseReplyImpl({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required String object,
    required String author,
    required String name,
    String? group,
    required String body,
    required DateTime createdAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         object: object,
         author: author,
         name: name,
         group: group,
         body: body,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [FediverseReply]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FediverseReply copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    String? object,
    String? author,
    String? name,
    Object? group = _Undefined,
    String? body,
    DateTime? createdAt,
  }) {
    return FediverseReply(
      id: id is _is.UndefinedSentinel ? this.id : id,
      authUserId: authUserId ?? this.authUserId,
      object: object ?? this.object,
      author: author ?? this.author,
      name: name ?? this.name,
      group: group is String? ? group : this.group,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class FediverseReplyUpdateTable extends _is.UpdateTable<FediverseReplyTable> {
  FediverseReplyUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> object(String value) => _is.ColumnValue(
    table.object,
    value,
  );

  _is.ColumnValue<String, String> author(String value) => _is.ColumnValue(
    table.author,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> group(String? value) => _is.ColumnValue(
    table.group,
    value,
  );

  _is.ColumnValue<String, String> body(String value) => _is.ColumnValue(
    table.body,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class FediverseReplyTable extends _is.Table<_is.UuidValue?> {
  FediverseReplyTable({super.tableRelation})
    : super(tableName: 'fediverse_reply') {
    updateTable = FediverseReplyUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    object = _is.ColumnString(
      'object',
      this,
    );
    author = _is.ColumnString(
      'author',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    group = _is.ColumnString(
      'group',
      this,
    );
    body = _is.ColumnString(
      'body',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final FediverseReplyUpdateTable updateTable;

  /// Who wrote it: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// The address of the post it answers, and of who wrote that, with what
  /// people know them by.
  late final _is.ColumnString object;

  late final _is.ColumnString author;

  late final _is.ColumnString name;

  /// The community the post came through, which passes the reply on; null for
  /// none.
  late final _is.ColumnString group;

  /// What it says, as plain text.
  late final _is.ColumnString body;

  /// In UTC.
  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    object,
    author,
    name,
    group,
    body,
    createdAt,
  ];
}

class FediverseReplyInclude extends _is.IncludeObject {
  FediverseReplyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => FediverseReply.t;
}

class FediverseReplyIncludeList extends _is.IncludeList {
  FediverseReplyIncludeList._({
    _is.WhereExpressionBuilder<FediverseReplyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FediverseReply.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => FediverseReply.t;
}

class FediverseReplyRepository {
  const FediverseReplyRepository._();

  /// Returns a list of [FediverseReply]s matching the given query parameters.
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
  Future<List<FediverseReply>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediverseReplyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FediverseReply>(
      where: where?.call(FediverseReply.t),
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FediverseReply]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FediverseReply.t`.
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
  _ida.Stream<List<FediverseReply>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediverseReplyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FediverseReply>(
      where: where?.call(FediverseReply.t),
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FediverseReply] matching the given query parameters.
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
  Future<FediverseReply?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediverseReplyTable>? where,
    int? offset,
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FediverseReply>(
      where: where?.call(FediverseReply.t),
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FediverseReply] by its [id] or null if no such row exists.
  Future<FediverseReply?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FediverseReply>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FediverseReply]s in the list and returns the inserted rows.
  ///
  /// The returned [FediverseReply]s will have their `id` fields set.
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
  Future<List<FediverseReply>> insert(
    _is.DatabaseSession session,
    List<FediverseReply> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FediverseReply>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FediverseReply] and returns the inserted row.
  ///
  /// The returned [FediverseReply] will have its `id` field set.
  Future<FediverseReply> insertRow(
    _is.DatabaseSession session,
    FediverseReply row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FediverseReply>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FediverseReply]s in the list and returns the resulting rows.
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
  /// The returned [FediverseReply]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FediverseReply>> upsert(
    _is.DatabaseSession session,
    List<FediverseReply> rows, {
    required _is.ColumnSelections<FediverseReplyTable> conflictColumns,
    _is.ColumnSelections<FediverseReplyTable>? updateColumns,
    _is.WhereExpressionBuilder<FediverseReplyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FediverseReply>(
      rows,
      conflictColumns: conflictColumns(FediverseReply.t),
      updateColumns: updateColumns?.call(FediverseReply.t),
      updateWhere: updateWhere?.call(FediverseReply.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FediverseReply] and returns the resulting row.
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
  /// The returned [FediverseReply] will have its `id` field set.
  Future<FediverseReply?> upsertRow(
    _is.DatabaseSession session,
    FediverseReply row, {
    required _is.ColumnSelections<FediverseReplyTable> conflictColumns,
    _is.ColumnSelections<FediverseReplyTable>? updateColumns,
    _is.WhereExpressionBuilder<FediverseReplyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FediverseReply>(
      row,
      conflictColumns: conflictColumns(FediverseReply.t),
      updateColumns: updateColumns?.call(FediverseReply.t),
      updateWhere: updateWhere?.call(FediverseReply.t),
      transaction: transaction,
    );
  }

  /// Updates all [FediverseReply]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FediverseReply>> update(
    _is.DatabaseSession session,
    List<FediverseReply> rows, {
    _is.ColumnSelections<FediverseReplyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FediverseReply>(
      rows,
      columns: columns?.call(FediverseReply.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FediverseReply]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FediverseReply> updateRow(
    _is.DatabaseSession session,
    FediverseReply row, {
    _is.ColumnSelections<FediverseReplyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FediverseReply>(
      row,
      columns: columns?.call(FediverseReply.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FediverseReply] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FediverseReply?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<FediverseReplyUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FediverseReply>(
      id,
      columnValues: columnValues(FediverseReply.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FediverseReply]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FediverseReply>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FediverseReplyUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FediverseReplyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FediverseReply>(
      columnValues: columnValues(FediverseReply.t.updateTable),
      where: where(FediverseReply.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FediverseReply]s in the list and returns the deleted rows.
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
  Future<List<FediverseReply>> delete(
    _is.DatabaseSession session,
    List<FediverseReply> rows, {
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FediverseReply>(
      rows,
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FediverseReply].
  Future<FediverseReply> deleteRow(
    _is.DatabaseSession session,
    FediverseReply row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FediverseReply>(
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
  Future<List<FediverseReply>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FediverseReplyTable> where,
    _is.OrderByBuilder<FediverseReplyTable>? orderBy,
    _is.OrderByListBuilder<FediverseReplyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FediverseReply>(
      where: where(FediverseReply.t),
      orderBy: orderBy?.call(FediverseReply.t),
      orderByList: orderByList?.call(FediverseReply.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FediverseReplyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FediverseReply>(
      where: where?.call(FediverseReply.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FediverseReply] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FediverseReplyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FediverseReply>(
      where: where(FediverseReply.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
