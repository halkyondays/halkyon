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

/// A local actor following one of another server, or asking to.
abstract class ActivityPubFollowing
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  ActivityPubFollowing._({
    this.id,
    required this.identifier,
    required this.remoteActorId,
    this.remoteActor,
    required this.activity,
    required this.isAccepted,
    required this.createdAt,
  });

  factory ActivityPubFollowing({
    _is.UuidValue? id,
    required String identifier,
    required _is.UuidValue remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor,
    required String activity,
    required bool isAccepted,
    required DateTime createdAt,
  }) = _ActivityPubFollowingImpl;

  factory ActivityPubFollowing.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ActivityPubFollowing(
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

  static final t = ActivityPubFollowingTable();

  static const db = ActivityPubFollowingRepository._();

  @override
  _is.UuidValue? id;

  /// The local actor following.
  String identifier;

  _is.UuidValue remoteActorId;

  _ikh507ji.ActivityPubRemoteActor? remoteActor;

  /// The address of the `Follow` that asked for it.
  String activity;

  bool isAccepted;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ActivityPubFollowing]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ActivityPubFollowing copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? identifier,
    _is.UuidValue? remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor =
        const _UndefinedActivityPubFollowing$remoteActor(),
    String? activity,
    bool? isAccepted,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.ActivityPubFollowing',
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

  static ActivityPubFollowingInclude include({
    _ikh507ji.ActivityPubRemoteActorInclude? remoteActor,
  }) {
    return ActivityPubFollowingInclude._(remoteActor: remoteActor);
  }

  static ActivityPubFollowingIncludeList includeList({
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    ActivityPubFollowingInclude? include,
  }) {
    return ActivityPubFollowingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _UndefinedActivityPubFollowing$remoteActor extends _is.UndefinedSentinel
    implements _ikh507ji.ActivityPubRemoteActor {
  const _UndefinedActivityPubFollowing$remoteActor();
}

class _ActivityPubFollowingImpl extends ActivityPubFollowing {
  _ActivityPubFollowingImpl({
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

  /// Returns a shallow copy of this [ActivityPubFollowing]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ActivityPubFollowing copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? identifier,
    _is.UuidValue? remoteActorId,
    _ikh507ji.ActivityPubRemoteActor? remoteActor =
        const _UndefinedActivityPubFollowing$remoteActor(),
    String? activity,
    bool? isAccepted,
    DateTime? createdAt,
  }) {
    return ActivityPubFollowing(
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

class ActivityPubFollowingUpdateTable
    extends _is.UpdateTable<ActivityPubFollowingTable> {
  ActivityPubFollowingUpdateTable(super.table);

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

class ActivityPubFollowingTable extends _is.Table<_is.UuidValue?> {
  ActivityPubFollowingTable({super.tableRelation})
    : super(tableName: 'activitypub_following') {
    updateTable = ActivityPubFollowingUpdateTable(this);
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

  late final ActivityPubFollowingUpdateTable updateTable;

  /// The local actor following.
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
      field: ActivityPubFollowing.t.remoteActorId,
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

class ActivityPubFollowingInclude extends _is.IncludeObject {
  ActivityPubFollowingInclude._({
    _ikh507ji.ActivityPubRemoteActorInclude? remoteActor,
  }) {
    _remoteActor = remoteActor;
  }

  _ikh507ji.ActivityPubRemoteActorInclude? _remoteActor;

  @override
  Map<String, _is.Include?> get includes => {'remoteActor': _remoteActor};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubFollowing.t;
}

class ActivityPubFollowingIncludeList extends _is.IncludeList {
  ActivityPubFollowingIncludeList._({
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ActivityPubFollowing.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubFollowing.t;
}

class ActivityPubFollowingRepository {
  const ActivityPubFollowingRepository._();

  final attachRow = const ActivityPubFollowingAttachRowRepository._();

  /// Returns a list of [ActivityPubFollowing]s matching the given query parameters.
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
  Future<List<ActivityPubFollowing>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    _is.Transaction? transaction,
    ActivityPubFollowingInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ActivityPubFollowing>(
      where: where?.call(ActivityPubFollowing.t),
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ActivityPubFollowing]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ActivityPubFollowing.t`.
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
  _ida.Stream<List<ActivityPubFollowing>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    ActivityPubFollowingInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ActivityPubFollowing>(
      where: where?.call(ActivityPubFollowing.t),
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ActivityPubFollowing] matching the given query parameters.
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
  Future<ActivityPubFollowing?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? where,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    _is.Transaction? transaction,
    ActivityPubFollowingInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ActivityPubFollowing>(
      where: where?.call(ActivityPubFollowing.t),
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ActivityPubFollowing] by its [id] or null if no such row exists.
  Future<ActivityPubFollowing?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    ActivityPubFollowingInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ActivityPubFollowing>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ActivityPubFollowing]s in the list and returns the inserted rows.
  ///
  /// The returned [ActivityPubFollowing]s will have their `id` fields set.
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
  Future<List<ActivityPubFollowing>> insert(
    _is.DatabaseSession session,
    List<ActivityPubFollowing> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ActivityPubFollowing>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ActivityPubFollowing] and returns the inserted row.
  ///
  /// The returned [ActivityPubFollowing] will have its `id` field set.
  Future<ActivityPubFollowing> insertRow(
    _is.DatabaseSession session,
    ActivityPubFollowing row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ActivityPubFollowing>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ActivityPubFollowing]s in the list and returns the resulting rows.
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
  /// The returned [ActivityPubFollowing]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubFollowing>> upsert(
    _is.DatabaseSession session,
    List<ActivityPubFollowing> rows, {
    required _is.ColumnSelections<ActivityPubFollowingTable> conflictColumns,
    _is.ColumnSelections<ActivityPubFollowingTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ActivityPubFollowing>(
      rows,
      conflictColumns: conflictColumns(ActivityPubFollowing.t),
      updateColumns: updateColumns?.call(ActivityPubFollowing.t),
      updateWhere: updateWhere?.call(ActivityPubFollowing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ActivityPubFollowing] and returns the resulting row.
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
  /// The returned [ActivityPubFollowing] will have its `id` field set.
  Future<ActivityPubFollowing?> upsertRow(
    _is.DatabaseSession session,
    ActivityPubFollowing row, {
    required _is.ColumnSelections<ActivityPubFollowingTable> conflictColumns,
    _is.ColumnSelections<ActivityPubFollowingTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ActivityPubFollowing>(
      row,
      conflictColumns: conflictColumns(ActivityPubFollowing.t),
      updateColumns: updateColumns?.call(ActivityPubFollowing.t),
      updateWhere: updateWhere?.call(ActivityPubFollowing.t),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubFollowing]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubFollowing>> update(
    _is.DatabaseSession session,
    List<ActivityPubFollowing> rows, {
    _is.ColumnSelections<ActivityPubFollowingTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ActivityPubFollowing>(
      rows,
      columns: columns?.call(ActivityPubFollowing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ActivityPubFollowing]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ActivityPubFollowing> updateRow(
    _is.DatabaseSession session,
    ActivityPubFollowing row, {
    _is.ColumnSelections<ActivityPubFollowingTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ActivityPubFollowing>(
      row,
      columns: columns?.call(ActivityPubFollowing.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ActivityPubFollowing] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ActivityPubFollowing?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<ActivityPubFollowingUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ActivityPubFollowing>(
      id,
      columnValues: columnValues(ActivityPubFollowing.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubFollowing]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubFollowing>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ActivityPubFollowingUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ActivityPubFollowingTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ActivityPubFollowing>(
      columnValues: columnValues(ActivityPubFollowing.t.updateTable),
      where: where(ActivityPubFollowing.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ActivityPubFollowing]s in the list and returns the deleted rows.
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
  Future<List<ActivityPubFollowing>> delete(
    _is.DatabaseSession session,
    List<ActivityPubFollowing> rows, {
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ActivityPubFollowing>(
      rows,
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ActivityPubFollowing].
  Future<ActivityPubFollowing> deleteRow(
    _is.DatabaseSession session,
    ActivityPubFollowing row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ActivityPubFollowing>(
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
  Future<List<ActivityPubFollowing>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubFollowingTable> where,
    _is.OrderByBuilder<ActivityPubFollowingTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubFollowingTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ActivityPubFollowing>(
      where: where(ActivityPubFollowing.t),
      orderBy: orderBy?.call(ActivityPubFollowing.t),
      orderByList: orderByList?.call(ActivityPubFollowing.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubFollowingTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ActivityPubFollowing>(
      where: where?.call(ActivityPubFollowing.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ActivityPubFollowing] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubFollowingTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ActivityPubFollowing>(
      where: where(ActivityPubFollowing.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class ActivityPubFollowingAttachRowRepository {
  const ActivityPubFollowingAttachRowRepository._();

  /// Creates a relation between the given [ActivityPubFollowing] and [ActivityPubRemoteActor]
  /// by setting the [ActivityPubFollowing]'s foreign key `remoteActorId` to refer to the [ActivityPubRemoteActor].
  Future<void> remoteActor(
    _is.DatabaseSession session,
    ActivityPubFollowing activityPubFollowing,
    _ikh507ji.ActivityPubRemoteActor remoteActor, {
    _is.Transaction? transaction,
  }) async {
    if (activityPubFollowing.id == null) {
      throw ArgumentError.notNull('activityPubFollowing.id');
    }
    if (remoteActor.id == null) {
      throw ArgumentError.notNull('remoteActor.id');
    }

    var $activityPubFollowing = activityPubFollowing.copyWith(
      remoteActorId: remoteActor.id,
    );
    await session.db.updateRow<ActivityPubFollowing>(
      $activityPubFollowing,
      columns: [ActivityPubFollowing.t.remoteActorId],
      transaction: transaction,
    );
  }
}
