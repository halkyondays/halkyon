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

import 'activity_pub_activity.dart' as _i1kzhk0z;

/// An activity still to be delivered to one inbox.
abstract class ActivityPubDelivery
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ActivityPubDelivery._({
    this.id,
    required this.activityId,
    this.activity,
    required this.target,
    required this.isActor,
    required this.host,
    this.orderingKey,
    required this.attempts,
    required this.dueAt,
  });

  factory ActivityPubDelivery({
    int? id,
    required _is.UuidValue activityId,
    _i1kzhk0z.ActivityPubActivity? activity,
    required String target,
    required bool isActor,
    required String host,
    String? orderingKey,
    required int attempts,
    required DateTime dueAt,
  }) = _ActivityPubDeliveryImpl;

  factory ActivityPubDelivery.fromJson(Map<String, dynamic> jsonSerialization) {
    return ActivityPubDelivery(
      id: jsonSerialization['id'] as int?,
      activityId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['activityId'],
      ),
      activity: jsonSerialization['activity'] == null
          ? null
          : _iw7bz8j6.Protocol().deserialize<_i1kzhk0z.ActivityPubActivity>(
              jsonSerialization['activity'],
            ),
      target: jsonSerialization['target'] as String,
      isActor: _is.BoolJsonExtension.fromJson(jsonSerialization['isActor']),
      host: jsonSerialization['host'] as String,
      orderingKey: jsonSerialization['orderingKey'] as String?,
      attempts: jsonSerialization['attempts'] as int,
      dueAt: _is.DateTimeJsonExtension.fromJson(jsonSerialization['dueAt']),
    );
  }

  static final t = ActivityPubDeliveryTable();

  static const db = ActivityPubDeliveryRepository._();

  @override
  int? id;

  _is.UuidValue activityId;

  _i1kzhk0z.ActivityPubActivity? activity;

  /// The address of the inbox, or of the actor whose own inbox it goes to.
  String target;

  bool isActor;

  /// The target's host, by which a server is blocked.
  String host;

  /// SHA-256 of what must reach the target in order; null for whatever may
  /// overtake.
  String? orderingKey;

  /// How often it was tried.
  int attempts;

  /// When it is tried next; while it is being tried, when another worker
  /// may take it over.
  DateTime dueAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ActivityPubDelivery]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ActivityPubDelivery copyWith({
    int? id,
    _is.UuidValue? activityId,
    _i1kzhk0z.ActivityPubActivity? activity =
        const _UndefinedActivityPubDelivery$activity(),
    String? target,
    bool? isActor,
    String? host,
    String? orderingKey,
    int? attempts,
    DateTime? dueAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.ActivityPubDelivery',
      if (id != null) 'id': id,
      'activityId': activityId.toJson(),
      if (activity != null) 'activity': activity?.toJson(),
      'target': target,
      'isActor': isActor,
      'host': host,
      if (orderingKey != null) 'orderingKey': orderingKey,
      'attempts': attempts,
      'dueAt': dueAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ActivityPubDeliveryInclude include({
    _i1kzhk0z.ActivityPubActivityInclude? activity,
  }) {
    return ActivityPubDeliveryInclude._(activity: activity);
  }

  static ActivityPubDeliveryIncludeList includeList({
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    ActivityPubDeliveryInclude? include,
  }) {
    return ActivityPubDeliveryIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedActivityPubDelivery$activity extends _is.UndefinedSentinel
    implements _i1kzhk0z.ActivityPubActivity {
  const _UndefinedActivityPubDelivery$activity();
}

class _ActivityPubDeliveryImpl extends ActivityPubDelivery {
  _ActivityPubDeliveryImpl({
    int? id,
    required _is.UuidValue activityId,
    _i1kzhk0z.ActivityPubActivity? activity,
    required String target,
    required bool isActor,
    required String host,
    String? orderingKey,
    required int attempts,
    required DateTime dueAt,
  }) : super._(
         id: id,
         activityId: activityId,
         activity: activity,
         target: target,
         isActor: isActor,
         host: host,
         orderingKey: orderingKey,
         attempts: attempts,
         dueAt: dueAt,
       );

  /// Returns a shallow copy of this [ActivityPubDelivery]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ActivityPubDelivery copyWith({
    Object? id = _Undefined,
    _is.UuidValue? activityId,
    _i1kzhk0z.ActivityPubActivity? activity =
        const _UndefinedActivityPubDelivery$activity(),
    String? target,
    bool? isActor,
    String? host,
    Object? orderingKey = _Undefined,
    int? attempts,
    DateTime? dueAt,
  }) {
    return ActivityPubDelivery(
      id: id is int? ? id : this.id,
      activityId: activityId ?? this.activityId,
      activity: activity is _is.UndefinedSentinel
          ? this.activity?.copyWith()
          : activity,
      target: target ?? this.target,
      isActor: isActor ?? this.isActor,
      host: host ?? this.host,
      orderingKey: orderingKey is String? ? orderingKey : this.orderingKey,
      attempts: attempts ?? this.attempts,
      dueAt: dueAt ?? this.dueAt,
    );
  }
}

class ActivityPubDeliveryUpdateTable
    extends _is.UpdateTable<ActivityPubDeliveryTable> {
  ActivityPubDeliveryUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> activityId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.activityId,
    value,
  );

  _is.ColumnValue<String, String> target(String value) => _is.ColumnValue(
    table.target,
    value,
  );

  _is.ColumnValue<bool, bool> isActor(bool value) => _is.ColumnValue(
    table.isActor,
    value,
  );

  _is.ColumnValue<String, String> host(String value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> orderingKey(String? value) => _is.ColumnValue(
    table.orderingKey,
    value,
  );

  _is.ColumnValue<int, int> attempts(int value) => _is.ColumnValue(
    table.attempts,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> dueAt(DateTime value) => _is.ColumnValue(
    table.dueAt,
    value,
  );
}

class ActivityPubDeliveryTable extends _is.Table<int?> {
  ActivityPubDeliveryTable({super.tableRelation})
    : super(tableName: 'activitypub_delivery') {
    updateTable = ActivityPubDeliveryUpdateTable(this);
    activityId = _is.ColumnUuid(
      'activityId',
      this,
    );
    target = _is.ColumnString(
      'target',
      this,
    );
    isActor = _is.ColumnBool(
      'isActor',
      this,
    );
    host = _is.ColumnString(
      'host',
      this,
    );
    orderingKey = _is.ColumnString(
      'orderingKey',
      this,
    );
    attempts = _is.ColumnInt(
      'attempts',
      this,
    );
    dueAt = _is.ColumnDateTime(
      'dueAt',
      this,
    );
  }

  late final ActivityPubDeliveryUpdateTable updateTable;

  late final _is.ColumnUuid activityId;

  _i1kzhk0z.ActivityPubActivityTable? _activity;

  /// The address of the inbox, or of the actor whose own inbox it goes to.
  late final _is.ColumnString target;

  late final _is.ColumnBool isActor;

  /// The target's host, by which a server is blocked.
  late final _is.ColumnString host;

  /// SHA-256 of what must reach the target in order; null for whatever may
  /// overtake.
  late final _is.ColumnString orderingKey;

  /// How often it was tried.
  late final _is.ColumnInt attempts;

  /// When it is tried next; while it is being tried, when another worker
  /// may take it over.
  late final _is.ColumnDateTime dueAt;

  _i1kzhk0z.ActivityPubActivityTable get activity {
    if (_activity != null) return _activity!;
    _activity = _is.createRelationTable(
      relationFieldName: 'activity',
      field: ActivityPubDelivery.t.activityId,
      foreignField: _i1kzhk0z.ActivityPubActivity.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) => _i1kzhk0z.ActivityPubActivityTable(
        tableRelation: foreignTableRelation,
      ),
    );
    return _activity!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    activityId,
    target,
    isActor,
    host,
    orderingKey,
    attempts,
    dueAt,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'activity') {
      return activity;
    }
    return null;
  }
}

class ActivityPubDeliveryInclude extends _is.IncludeObject {
  ActivityPubDeliveryInclude._({
    _i1kzhk0z.ActivityPubActivityInclude? activity,
  }) {
    _activity = activity;
  }

  _i1kzhk0z.ActivityPubActivityInclude? _activity;

  @override
  Map<String, _is.Include?> get includes => {'activity': _activity};

  @override
  _is.Table<int?> get table => ActivityPubDelivery.t;
}

class ActivityPubDeliveryIncludeList extends _is.IncludeList {
  ActivityPubDeliveryIncludeList._({
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ActivityPubDelivery.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ActivityPubDelivery.t;
}

class ActivityPubDeliveryRepository {
  const ActivityPubDeliveryRepository._();

  final attachRow = const ActivityPubDeliveryAttachRowRepository._();

  /// Returns a list of [ActivityPubDelivery]s matching the given query parameters.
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
  Future<List<ActivityPubDelivery>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    _is.Transaction? transaction,
    ActivityPubDeliveryInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ActivityPubDelivery>(
      where: where?.call(ActivityPubDelivery.t),
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ActivityPubDelivery]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ActivityPubDelivery.t`.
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
  _ida.Stream<List<ActivityPubDelivery>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    ActivityPubDeliveryInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ActivityPubDelivery>(
      where: where?.call(ActivityPubDelivery.t),
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ActivityPubDelivery] matching the given query parameters.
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
  Future<ActivityPubDelivery?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? where,
    int? offset,
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    _is.Transaction? transaction,
    ActivityPubDeliveryInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ActivityPubDelivery>(
      where: where?.call(ActivityPubDelivery.t),
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ActivityPubDelivery] by its [id] or null if no such row exists.
  Future<ActivityPubDelivery?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    ActivityPubDeliveryInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ActivityPubDelivery>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ActivityPubDelivery]s in the list and returns the inserted rows.
  ///
  /// The returned [ActivityPubDelivery]s will have their `id` fields set.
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
  Future<List<ActivityPubDelivery>> insert(
    _is.DatabaseSession session,
    List<ActivityPubDelivery> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ActivityPubDelivery>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ActivityPubDelivery] and returns the inserted row.
  ///
  /// The returned [ActivityPubDelivery] will have its `id` field set.
  Future<ActivityPubDelivery> insertRow(
    _is.DatabaseSession session,
    ActivityPubDelivery row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ActivityPubDelivery>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ActivityPubDelivery]s in the list and returns the resulting rows.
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
  /// The returned [ActivityPubDelivery]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubDelivery>> upsert(
    _is.DatabaseSession session,
    List<ActivityPubDelivery> rows, {
    required _is.ColumnSelections<ActivityPubDeliveryTable> conflictColumns,
    _is.ColumnSelections<ActivityPubDeliveryTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ActivityPubDelivery>(
      rows,
      conflictColumns: conflictColumns(ActivityPubDelivery.t),
      updateColumns: updateColumns?.call(ActivityPubDelivery.t),
      updateWhere: updateWhere?.call(ActivityPubDelivery.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ActivityPubDelivery] and returns the resulting row.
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
  /// The returned [ActivityPubDelivery] will have its `id` field set.
  Future<ActivityPubDelivery?> upsertRow(
    _is.DatabaseSession session,
    ActivityPubDelivery row, {
    required _is.ColumnSelections<ActivityPubDeliveryTable> conflictColumns,
    _is.ColumnSelections<ActivityPubDeliveryTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ActivityPubDelivery>(
      row,
      conflictColumns: conflictColumns(ActivityPubDelivery.t),
      updateColumns: updateColumns?.call(ActivityPubDelivery.t),
      updateWhere: updateWhere?.call(ActivityPubDelivery.t),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubDelivery]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubDelivery>> update(
    _is.DatabaseSession session,
    List<ActivityPubDelivery> rows, {
    _is.ColumnSelections<ActivityPubDeliveryTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ActivityPubDelivery>(
      rows,
      columns: columns?.call(ActivityPubDelivery.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ActivityPubDelivery]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ActivityPubDelivery> updateRow(
    _is.DatabaseSession session,
    ActivityPubDelivery row, {
    _is.ColumnSelections<ActivityPubDeliveryTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ActivityPubDelivery>(
      row,
      columns: columns?.call(ActivityPubDelivery.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ActivityPubDelivery] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ActivityPubDelivery?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ActivityPubDeliveryUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ActivityPubDelivery>(
      id,
      columnValues: columnValues(ActivityPubDelivery.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubDelivery]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubDelivery>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ActivityPubDeliveryUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ActivityPubDeliveryTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ActivityPubDelivery>(
      columnValues: columnValues(ActivityPubDelivery.t.updateTable),
      where: where(ActivityPubDelivery.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ActivityPubDelivery]s in the list and returns the deleted rows.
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
  Future<List<ActivityPubDelivery>> delete(
    _is.DatabaseSession session,
    List<ActivityPubDelivery> rows, {
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ActivityPubDelivery>(
      rows,
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ActivityPubDelivery].
  Future<ActivityPubDelivery> deleteRow(
    _is.DatabaseSession session,
    ActivityPubDelivery row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ActivityPubDelivery>(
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
  Future<List<ActivityPubDelivery>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubDeliveryTable> where,
    _is.OrderByBuilder<ActivityPubDeliveryTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubDeliveryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ActivityPubDelivery>(
      where: where(ActivityPubDelivery.t),
      orderBy: orderBy?.call(ActivityPubDelivery.t),
      orderByList: orderByList?.call(ActivityPubDelivery.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubDeliveryTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ActivityPubDelivery>(
      where: where?.call(ActivityPubDelivery.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ActivityPubDelivery] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubDeliveryTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ActivityPubDelivery>(
      where: where(ActivityPubDelivery.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class ActivityPubDeliveryAttachRowRepository {
  const ActivityPubDeliveryAttachRowRepository._();

  /// Creates a relation between the given [ActivityPubDelivery] and [ActivityPubActivity]
  /// by setting the [ActivityPubDelivery]'s foreign key `activityId` to refer to the [ActivityPubActivity].
  Future<void> activity(
    _is.DatabaseSession session,
    ActivityPubDelivery activityPubDelivery,
    _i1kzhk0z.ActivityPubActivity activity, {
    _is.Transaction? transaction,
  }) async {
    if (activityPubDelivery.id == null) {
      throw ArgumentError.notNull('activityPubDelivery.id');
    }
    if (activity.id == null) {
      throw ArgumentError.notNull('activity.id');
    }

    var $activityPubDelivery = activityPubDelivery.copyWith(
      activityId: activity.id,
    );
    await session.db.updateRow<ActivityPubDelivery>(
      $activityPubDelivery,
      columns: [ActivityPubDelivery.t.activityId],
      transaction: transaction,
    );
  }
}
