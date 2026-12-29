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

/// An actor of another server as this one last read it.
abstract class ActivityPubRemoteActor
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  ActivityPubRemoteActor._({
    this.id,
    required this.uri,
    required this.host,
    required this.document,
    required this.inbox,
    this.sharedInbox,
    required this.fetchedAt,
  });

  factory ActivityPubRemoteActor({
    _is.UuidValue? id,
    required String uri,
    required String host,
    required String document,
    required String inbox,
    String? sharedInbox,
    required DateTime fetchedAt,
  }) = _ActivityPubRemoteActorImpl;

  factory ActivityPubRemoteActor.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ActivityPubRemoteActor(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      uri: jsonSerialization['uri'] as String,
      host: jsonSerialization['host'] as String,
      document: jsonSerialization['document'] as String,
      inbox: jsonSerialization['inbox'] as String,
      sharedInbox: jsonSerialization['sharedInbox'] as String?,
      fetchedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['fetchedAt'],
      ),
    );
  }

  static final t = ActivityPubRemoteActorTable();

  static const db = ActivityPubRemoteActorRepository._();

  @override
  _is.UuidValue? id;

  /// Its address, by which everyone knows it.
  String uri;

  /// The address's host, by which a server is blocked.
  String host;

  /// Its document, as JSON.
  String document;

  String inbox;

  /// The inbox its server has for everyone there; null for none.
  String? sharedInbox;

  DateTime fetchedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ActivityPubRemoteActor]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ActivityPubRemoteActor copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? uri,
    String? host,
    String? document,
    String? inbox,
    String? sharedInbox,
    DateTime? fetchedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.ActivityPubRemoteActor',
      if (id != null) 'id': id?.toJson(),
      'uri': uri,
      'host': host,
      'document': document,
      'inbox': inbox,
      if (sharedInbox != null) 'sharedInbox': sharedInbox,
      'fetchedAt': fetchedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ActivityPubRemoteActorInclude include() {
    return ActivityPubRemoteActorInclude._();
  }

  static ActivityPubRemoteActorIncludeList includeList({
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    ActivityPubRemoteActorInclude? include,
  }) {
    return ActivityPubRemoteActorIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ActivityPubRemoteActorImpl extends ActivityPubRemoteActor {
  _ActivityPubRemoteActorImpl({
    _is.UuidValue? id,
    required String uri,
    required String host,
    required String document,
    required String inbox,
    String? sharedInbox,
    required DateTime fetchedAt,
  }) : super._(
         id: id,
         uri: uri,
         host: host,
         document: document,
         inbox: inbox,
         sharedInbox: sharedInbox,
         fetchedAt: fetchedAt,
       );

  /// Returns a shallow copy of this [ActivityPubRemoteActor]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ActivityPubRemoteActor copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? uri,
    String? host,
    String? document,
    String? inbox,
    Object? sharedInbox = _Undefined,
    DateTime? fetchedAt,
  }) {
    return ActivityPubRemoteActor(
      id: id is _is.UndefinedSentinel ? this.id : id,
      uri: uri ?? this.uri,
      host: host ?? this.host,
      document: document ?? this.document,
      inbox: inbox ?? this.inbox,
      sharedInbox: sharedInbox is String? ? sharedInbox : this.sharedInbox,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }
}

class ActivityPubRemoteActorUpdateTable
    extends _is.UpdateTable<ActivityPubRemoteActorTable> {
  ActivityPubRemoteActorUpdateTable(super.table);

  _is.ColumnValue<String, String> uri(String value) => _is.ColumnValue(
    table.uri,
    value,
  );

  _is.ColumnValue<String, String> host(String value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> document(String value) => _is.ColumnValue(
    table.document,
    value,
  );

  _is.ColumnValue<String, String> inbox(String value) => _is.ColumnValue(
    table.inbox,
    value,
  );

  _is.ColumnValue<String, String> sharedInbox(String? value) => _is.ColumnValue(
    table.sharedInbox,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> fetchedAt(DateTime value) =>
      _is.ColumnValue(
        table.fetchedAt,
        value,
      );
}

class ActivityPubRemoteActorTable extends _is.Table<_is.UuidValue?> {
  ActivityPubRemoteActorTable({super.tableRelation})
    : super(tableName: 'activitypub_remote_actor') {
    updateTable = ActivityPubRemoteActorUpdateTable(this);
    uri = _is.ColumnString(
      'uri',
      this,
    );
    host = _is.ColumnString(
      'host',
      this,
    );
    document = _is.ColumnString(
      'document',
      this,
    );
    inbox = _is.ColumnString(
      'inbox',
      this,
    );
    sharedInbox = _is.ColumnString(
      'sharedInbox',
      this,
    );
    fetchedAt = _is.ColumnDateTime(
      'fetchedAt',
      this,
    );
  }

  late final ActivityPubRemoteActorUpdateTable updateTable;

  /// Its address, by which everyone knows it.
  late final _is.ColumnString uri;

  /// The address's host, by which a server is blocked.
  late final _is.ColumnString host;

  /// Its document, as JSON.
  late final _is.ColumnString document;

  late final _is.ColumnString inbox;

  /// The inbox its server has for everyone there; null for none.
  late final _is.ColumnString sharedInbox;

  late final _is.ColumnDateTime fetchedAt;

  @override
  List<_is.Column> get columns => [
    id,
    uri,
    host,
    document,
    inbox,
    sharedInbox,
    fetchedAt,
  ];
}

class ActivityPubRemoteActorInclude extends _is.IncludeObject {
  ActivityPubRemoteActorInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubRemoteActor.t;
}

class ActivityPubRemoteActorIncludeList extends _is.IncludeList {
  ActivityPubRemoteActorIncludeList._({
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ActivityPubRemoteActor.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubRemoteActor.t;
}

class ActivityPubRemoteActorRepository {
  const ActivityPubRemoteActorRepository._();

  /// Returns a list of [ActivityPubRemoteActor]s matching the given query parameters.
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
  Future<List<ActivityPubRemoteActor>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ActivityPubRemoteActor>(
      where: where?.call(ActivityPubRemoteActor.t),
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ActivityPubRemoteActor]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ActivityPubRemoteActor.t`.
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
  _ida.Stream<List<ActivityPubRemoteActor>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ActivityPubRemoteActor>(
      where: where?.call(ActivityPubRemoteActor.t),
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ActivityPubRemoteActor] matching the given query parameters.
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
  Future<ActivityPubRemoteActor?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? where,
    int? offset,
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ActivityPubRemoteActor>(
      where: where?.call(ActivityPubRemoteActor.t),
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ActivityPubRemoteActor] by its [id] or null if no such row exists.
  Future<ActivityPubRemoteActor?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ActivityPubRemoteActor>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ActivityPubRemoteActor]s in the list and returns the inserted rows.
  ///
  /// The returned [ActivityPubRemoteActor]s will have their `id` fields set.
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
  Future<List<ActivityPubRemoteActor>> insert(
    _is.DatabaseSession session,
    List<ActivityPubRemoteActor> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ActivityPubRemoteActor>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ActivityPubRemoteActor] and returns the inserted row.
  ///
  /// The returned [ActivityPubRemoteActor] will have its `id` field set.
  Future<ActivityPubRemoteActor> insertRow(
    _is.DatabaseSession session,
    ActivityPubRemoteActor row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ActivityPubRemoteActor>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ActivityPubRemoteActor]s in the list and returns the resulting rows.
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
  /// The returned [ActivityPubRemoteActor]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubRemoteActor>> upsert(
    _is.DatabaseSession session,
    List<ActivityPubRemoteActor> rows, {
    required _is.ColumnSelections<ActivityPubRemoteActorTable> conflictColumns,
    _is.ColumnSelections<ActivityPubRemoteActorTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ActivityPubRemoteActor>(
      rows,
      conflictColumns: conflictColumns(ActivityPubRemoteActor.t),
      updateColumns: updateColumns?.call(ActivityPubRemoteActor.t),
      updateWhere: updateWhere?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ActivityPubRemoteActor] and returns the resulting row.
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
  /// The returned [ActivityPubRemoteActor] will have its `id` field set.
  Future<ActivityPubRemoteActor?> upsertRow(
    _is.DatabaseSession session,
    ActivityPubRemoteActor row, {
    required _is.ColumnSelections<ActivityPubRemoteActorTable> conflictColumns,
    _is.ColumnSelections<ActivityPubRemoteActorTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ActivityPubRemoteActor>(
      row,
      conflictColumns: conflictColumns(ActivityPubRemoteActor.t),
      updateColumns: updateColumns?.call(ActivityPubRemoteActor.t),
      updateWhere: updateWhere?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubRemoteActor]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubRemoteActor>> update(
    _is.DatabaseSession session,
    List<ActivityPubRemoteActor> rows, {
    _is.ColumnSelections<ActivityPubRemoteActorTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ActivityPubRemoteActor>(
      rows,
      columns: columns?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ActivityPubRemoteActor]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ActivityPubRemoteActor> updateRow(
    _is.DatabaseSession session,
    ActivityPubRemoteActor row, {
    _is.ColumnSelections<ActivityPubRemoteActorTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ActivityPubRemoteActor>(
      row,
      columns: columns?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ActivityPubRemoteActor] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ActivityPubRemoteActor?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<ActivityPubRemoteActorUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ActivityPubRemoteActor>(
      id,
      columnValues: columnValues(ActivityPubRemoteActor.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubRemoteActor]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubRemoteActor>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ActivityPubRemoteActorUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ActivityPubRemoteActorTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ActivityPubRemoteActor>(
      columnValues: columnValues(ActivityPubRemoteActor.t.updateTable),
      where: where(ActivityPubRemoteActor.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ActivityPubRemoteActor]s in the list and returns the deleted rows.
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
  Future<List<ActivityPubRemoteActor>> delete(
    _is.DatabaseSession session,
    List<ActivityPubRemoteActor> rows, {
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ActivityPubRemoteActor>(
      rows,
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ActivityPubRemoteActor].
  Future<ActivityPubRemoteActor> deleteRow(
    _is.DatabaseSession session,
    ActivityPubRemoteActor row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ActivityPubRemoteActor>(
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
  Future<List<ActivityPubRemoteActor>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubRemoteActorTable> where,
    _is.OrderByBuilder<ActivityPubRemoteActorTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubRemoteActorTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ActivityPubRemoteActor>(
      where: where(ActivityPubRemoteActor.t),
      orderBy: orderBy?.call(ActivityPubRemoteActor.t),
      orderByList: orderByList?.call(ActivityPubRemoteActor.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubRemoteActorTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ActivityPubRemoteActor>(
      where: where?.call(ActivityPubRemoteActor.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ActivityPubRemoteActor] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubRemoteActorTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ActivityPubRemoteActor>(
      where: where(ActivityPubRemoteActor.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
