/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_null_comparison

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;

import 'package:halkyone_federation_server/src/generated/protocol.dart'
    as _iw7bz8j6;
import 'package:serverpod/serverpod.dart' as _is;

import 'activity_pub_remote_actor.dart' as _ikh507ji;

/// An actor of another server following a local one, or asking to.
abstract class ActivityPubFollower
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  ActivityPubFollower._({
    this.id,
    required this.identifier,
    required this.remoteActorId,
    this.remoteActor,
    required this.activity,
    required this.isAccepted,
    required this.createdAt,
  });

  factory ActivityPubFollower({
    _is.UuidValue? id,
    required String identifier,
    required _is.UuidValue remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor,
    required String activity,
    required bool isAccepted,
    required DateTime createdAt,
  }) = _ActivityPubFollowerImpl;

  factory ActivityPubFollower.fromJson(Map<String, dynamic> jsonSerialization) {
    return ActivityPubFollower(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      identifier: jsonSerialization['identifier'] as String,
      remoteActorId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['remoteActorId'],
      ),
      remoteActor: jsonSerialization['remoteActor'] == null
          ? null
          : _iw7bz8j6.Protocol().deserialize<_ikh507ji.ActivityPubRemoteActor>(
              jsonSerialization['remoteActor'],
            ),
      activity: jsonSerialization['activity'] as String,
      isAccepted: _is.BoolJsonExtension.fromJson(
        jsonSerialization['isAccepted'],
      ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = ActivityPubFollowerTable();

  static const db = ActivityPubFollowerRepository._();

  @override
  _is.UuidValue? id;

  /// The local actor followed.
  String identifier;

  _is.UuidValue remoteActorId;

  _ikh507ji.ActivityPubRemoteActor? remoteActor;

  /// The address of the `Follow` that asked for it.
  String activity;

  bool isAccepted;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ActivityPubFollower]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ActivityPubFollower copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? identifier,
    _is.UuidValue? remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor =
        const _UndefinedActivityPubFollower$remoteActor(),
    String? activity,
    bool? isAccepted,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.ActivityPubFollower',
      if (id != null) 'id': id?.toJson(),
      'identifier': identifier,
      'remoteActorId': remoteActorId.toJson(),
      if (remoteActor != null) 'remoteActor': remoteActor?.toJson(),
      'activity': activity,
      'isAccepted': isAccepted,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ActivityPubFollowerInclude include({
    _ikh507ji.ActivityPubRemoteActorInclude? remoteActor,
  }) {
    return ActivityPubFollowerInclude._(remoteActor: remoteActor);
  }

  static ActivityPubFollowerIncludeList includeList({
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    ActivityPubFollowerInclude? include,
  }) {
    return ActivityPubFollowerIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedActivityPubFollower$remoteActor extends _is.UndefinedSentinel
    implements _ikh507ji.ActivityPubRemoteActor {
  const _UndefinedActivityPubFollower$remoteActor();
}

class _ActivityPubFollowerImpl extends ActivityPubFollower {
  _ActivityPubFollowerImpl({
    _is.UuidValue? id,
    required String identifier,
    required _is.UuidValue remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor,
    required String activity,
    required bool isAccepted,
    required DateTime createdAt,
  }) : super._(
         id: id,
         identifier: identifier,
         remoteActorId: remoteActorId,
         remoteActor: remoteActor,
         activity: activity,
         isAccepted: isAccepted,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ActivityPubFollower]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ActivityPubFollower copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? identifier,
    _is.UuidValue? remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor =
        const _UndefinedActivityPubFollower$remoteActor(),
    String? activity,
    bool? isAccepted,
    DateTime? createdAt,
  }) {
    return ActivityPubFollower(
      id: id is _is.UndefinedSentinel ? this.id : id,
      identifier: identifier ?? this.identifier,
      remoteActorId: remoteActorId ?? this.remoteActorId,
      remoteActor: remoteActor is _is.UndefinedSentinel
          ? this.remoteActor?.copyWith()
          : remoteActor,
      activity: activity ?? this.activity,
      isAccepted: isAccepted ?? this.isAccepted,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ActivityPubFollowerUpdateTable
    extends _is.UpdateTable<ActivityPubFollowerTable> {
  ActivityPubFollowerUpdateTable(super.table);

  _is.ColumnValue<String, String> identifier(String value) => _is.ColumnValue(
    table.identifier,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> remoteActorId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.remoteActorId,
    value,
  );

  _is.ColumnValue<String, String> activity(String value) => _is.ColumnValue(
    table.activity,
    value,
  );

  _is.ColumnValue<bool, bool> isAccepted(bool value) => _is.ColumnValue(
    table.isAccepted,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ActivityPubFollowerTable extends _is.Table<_is.UuidValue?> {
  ActivityPubFollowerTable({super.tableRelation})
    : super(tableName: 'activitypub_follower') {
    updateTable = ActivityPubFollowerUpdateTable(this);
    identifier = _is.ColumnString(
      'identifier',
      this,
    );
    remoteActorId = _is.ColumnUuid(
      'remoteActorId',
      this,
    );
    activity = _is.ColumnString(
      'activity',
      this,
    );
    isAccepted = _is.ColumnBool(
      'isAccepted',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final ActivityPubFollowerUpdateTable updateTable;

  /// The local actor followed.
  late final _is.ColumnString identifier;

  late final _is.ColumnUuid remoteActorId;

  _ikh507ji.ActivityPubRemoteActorTable? _remoteActor;

  /// The address of the `Follow` that asked for it.
  late final _is.ColumnString activity;

  late final _is.ColumnBool isAccepted;

  late final _is.ColumnDateTime createdAt;

  _ikh507ji.ActivityPubRemoteActorTable get remoteActor {
    if (_remoteActor != null) return _remoteActor!;
    _remoteActor = _is.createRelationTable(
      relationFieldName: 'remoteActor',
      field: ActivityPubFollower.t.remoteActorId,
      foreignField: _ikh507ji.ActivityPubRemoteActor.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ikh507ji.ActivityPubRemoteActorTable(
            tableRelation: foreignTableRelation,
          ),
    );
    return _remoteActor!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    identifier,
    remoteActorId,
    activity,
    isAccepted,
    createdAt,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'remoteActor') {
      return remoteActor;
    }
    return null;
  }
}

class ActivityPubFollowerInclude extends _is.IncludeObject {
  ActivityPubFollowerInclude._({
    _ikh507ji.ActivityPubRemoteActorInclude? remoteActor,
  }) {
    _remoteActor = remoteActor;
  }

  _ikh507ji.ActivityPubRemoteActorInclude? _remoteActor;

  @override
  Map<String, _is.Include?> get includes => {'remoteActor': _remoteActor};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubFollower.t;
}

class ActivityPubFollowerIncludeList extends _is.IncludeList {
  ActivityPubFollowerIncludeList._({
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ActivityPubFollower.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubFollower.t;
}

class ActivityPubFollowerRepository {
  const ActivityPubFollowerRepository._();

  final attachRow = const ActivityPubFollowerAttachRowRepository._();

  /// Returns a list of [ActivityPubFollower]s matching the given query parameters.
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
  Future<List<ActivityPubFollower>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    _is.Transaction? transaction,
    ActivityPubFollowerInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ActivityPubFollower>(
      where: where?.call(ActivityPubFollower.t),
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ActivityPubFollower]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ActivityPubFollower.t`.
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
  _ida.Stream<List<ActivityPubFollower>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    ActivityPubFollowerInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ActivityPubFollower>(
      where: where?.call(ActivityPubFollower.t),
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ActivityPubFollower] matching the given query parameters.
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
  Future<ActivityPubFollower?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? where,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    _is.Transaction? transaction,
    ActivityPubFollowerInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ActivityPubFollower>(
      where: where?.call(ActivityPubFollower.t),
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ActivityPubFollower] by its [id] or null if no such row exists.
  Future<ActivityPubFollower?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    ActivityPubFollowerInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ActivityPubFollower>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ActivityPubFollower]s in the list and returns the inserted rows.
  ///
  /// The returned [ActivityPubFollower]s will have their `id` fields set.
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
  Future<List<ActivityPubFollower>> insert(
    _is.DatabaseSession session,
    List<ActivityPubFollower> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ActivityPubFollower>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ActivityPubFollower] and returns the inserted row.
  ///
  /// The returned [ActivityPubFollower] will have its `id` field set.
  Future<ActivityPubFollower> insertRow(
    _is.DatabaseSession session,
    ActivityPubFollower row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ActivityPubFollower>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ActivityPubFollower]s in the list and returns the resulting rows.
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
  /// The returned [ActivityPubFollower]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubFollower>> upsert(
    _is.DatabaseSession session,
    List<ActivityPubFollower> rows, {
    required _is.ColumnSelections<ActivityPubFollowerTable> conflictColumns,
    _is.ColumnSelections<ActivityPubFollowerTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ActivityPubFollower>(
      rows,
      conflictColumns: conflictColumns(ActivityPubFollower.t),
      updateColumns: updateColumns?.call(ActivityPubFollower.t),
      updateWhere: updateWhere?.call(ActivityPubFollower.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ActivityPubFollower] and returns the resulting row.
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
  /// The returned [ActivityPubFollower] will have its `id` field set.
  Future<ActivityPubFollower?> upsertRow(
    _is.DatabaseSession session,
    ActivityPubFollower row, {
    required _is.ColumnSelections<ActivityPubFollowerTable> conflictColumns,
    _is.ColumnSelections<ActivityPubFollowerTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ActivityPubFollower>(
      row,
      conflictColumns: conflictColumns(ActivityPubFollower.t),
      updateColumns: updateColumns?.call(ActivityPubFollower.t),
      updateWhere: updateWhere?.call(ActivityPubFollower.t),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubFollower]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubFollower>> update(
    _is.DatabaseSession session,
    List<ActivityPubFollower> rows, {
    _is.ColumnSelections<ActivityPubFollowerTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ActivityPubFollower>(
      rows,
      columns: columns?.call(ActivityPubFollower.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ActivityPubFollower]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ActivityPubFollower> updateRow(
    _is.DatabaseSession session,
    ActivityPubFollower row, {
    _is.ColumnSelections<ActivityPubFollowerTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ActivityPubFollower>(
      row,
      columns: columns?.call(ActivityPubFollower.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ActivityPubFollower] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ActivityPubFollower?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<ActivityPubFollowerUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ActivityPubFollower>(
      id,
      columnValues: columnValues(ActivityPubFollower.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubFollower]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubFollower>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ActivityPubFollowerUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ActivityPubFollowerTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ActivityPubFollower>(
      columnValues: columnValues(ActivityPubFollower.t.updateTable),
      where: where(ActivityPubFollower.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ActivityPubFollower]s in the list and returns the deleted rows.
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
  Future<List<ActivityPubFollower>> delete(
    _is.DatabaseSession session,
    List<ActivityPubFollower> rows, {
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ActivityPubFollower>(
      rows,
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ActivityPubFollower].
  Future<ActivityPubFollower> deleteRow(
    _is.DatabaseSession session,
    ActivityPubFollower row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ActivityPubFollower>(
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
  Future<List<ActivityPubFollower>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubFollowerTable> where,
    _is.OrderByBuilder<ActivityPubFollowerTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ActivityPubFollower>(
      where: where(ActivityPubFollower.t),
      orderBy: orderBy?.call(ActivityPubFollower.t),
      orderByList: orderByList?.call(ActivityPubFollower.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowerTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ActivityPubFollower>(
      where: where?.call(ActivityPubFollower.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ActivityPubFollower] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubFollowerTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ActivityPubFollower>(
      where: where(ActivityPubFollower.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class ActivityPubFollowerAttachRowRepository {
  const ActivityPubFollowerAttachRowRepository._();

  /// Creates a relation between the given [ActivityPubFollower] and [ActivityPubRemoteActor]
  /// by setting the [ActivityPubFollower]'s foreign key `remoteActorId` to refer to the [ActivityPubRemoteActor].
  Future<void> remoteActor(
    _is.DatabaseSession session,
    ActivityPubFollower activityPubFollower,
    _ikh507ji.ActivityPubRemoteActor remoteActor, {
    _is.Transaction? transaction,
  }) async {
    if (activityPubFollower.id == null) {
      throw ArgumentError.notNull('activityPubFollower.id');
    }
    if (remoteActor.id == null) {
      throw ArgumentError.notNull('remoteActor.id');
    }

    var $activityPubFollower = activityPubFollower.copyWith(
      remoteActorId: remoteActor.id,
    );
    await session.db.updateRow<ActivityPubFollower>(
      $activityPubFollower,
      columns: [ActivityPubFollower.t.remoteActorId],
      transaction: transaction,
    );
  }
}
