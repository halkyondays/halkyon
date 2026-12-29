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

/// An activity of a local actor: a public one stays, to be read at its
/// address and in the actor's outbox; any other goes once delivered.
abstract class ActivityPubActivity
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  ActivityPubActivity._({
    this.id,
    required this.name,
    required this.sender,
    required this.document,
    required this.isPublic,
    this.object,
    required this.createdAt,
  });

  factory ActivityPubActivity({
    _is.UuidValue? id,
    required String name,
    required String sender,
    required String document,
    required bool isPublic,
    String? object,
    required DateTime createdAt,
  }) = _ActivityPubActivityImpl;

  factory ActivityPubActivity.fromJson(Map<String, dynamic> jsonSerialization) {
    return ActivityPubActivity(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      name: jsonSerialization['name'] as String,
      sender: jsonSerialization['sender'] as String,
      document: jsonSerialization['document'] as String,
      isPublic: _is.BoolJsonExtension.fromJson(jsonSerialization['isPublic']),
      object: jsonSerialization['object'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = ActivityPubActivityTable();

  static const db = ActivityPubActivityRepository._();

  @override
  _is.UuidValue? id;

  /// The last part of its address; later ones sort after earlier ones.
  String name;

  /// The local actor.
  String sender;

  /// The activity as it goes out, signed, as JSON.
  String document;

  bool isPublic;

  /// The address of what it is about; null for none.
  String? object;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ActivityPubActivity]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ActivityPubActivity copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? name,
    String? sender,
    String? document,
    bool? isPublic,
    String? object,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.ActivityPubActivity',
      if (id != null) 'id': id?.toJson(),
      'name': name,
      'sender': sender,
      'document': document,
      'isPublic': isPublic,
      if (object != null) 'object': object,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ActivityPubActivityInclude include() {
    return ActivityPubActivityInclude._();
  }

  static ActivityPubActivityIncludeList includeList({
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    ActivityPubActivityInclude? include,
  }) {
    return ActivityPubActivityIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ActivityPubActivityImpl extends ActivityPubActivity {
  _ActivityPubActivityImpl({
    _is.UuidValue? id,
    required String name,
    required String sender,
    required String document,
    required bool isPublic,
    String? object,
    required DateTime createdAt,
  }) : super._(
         id: id,
         name: name,
         sender: sender,
         document: document,
         isPublic: isPublic,
         object: object,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ActivityPubActivity]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ActivityPubActivity copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? name,
    String? sender,
    String? document,
    bool? isPublic,
    Object? object = _Undefined,
    DateTime? createdAt,
  }) {
    return ActivityPubActivity(
      id: id is _is.UndefinedSentinel ? this.id : id,
      name: name ?? this.name,
      sender: sender ?? this.sender,
      document: document ?? this.document,
      isPublic: isPublic ?? this.isPublic,
      object: object is String? ? object : this.object,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ActivityPubActivityUpdateTable
    extends _is.UpdateTable<ActivityPubActivityTable> {
  ActivityPubActivityUpdateTable(super.table);

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> sender(String value) => _is.ColumnValue(
    table.sender,
    value,
  );

  _is.ColumnValue<String, String> document(String value) => _is.ColumnValue(
    table.document,
    value,
  );

  _is.ColumnValue<bool, bool> isPublic(bool value) => _is.ColumnValue(
    table.isPublic,
    value,
  );

  _is.ColumnValue<String, String> object(String? value) => _is.ColumnValue(
    table.object,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ActivityPubActivityTable extends _is.Table<_is.UuidValue?> {
  ActivityPubActivityTable({super.tableRelation})
    : super(tableName: 'activitypub_activity') {
    updateTable = ActivityPubActivityUpdateTable(this);
    name = _is.ColumnString(
      'name',
      this,
    );
    sender = _is.ColumnString(
      'sender',
      this,
    );
    document = _is.ColumnString(
      'document',
      this,
    );
    isPublic = _is.ColumnBool(
      'isPublic',
      this,
    );
    object = _is.ColumnString(
      'object',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final ActivityPubActivityUpdateTable updateTable;

  /// The last part of its address; later ones sort after earlier ones.
  late final _is.ColumnString name;

  /// The local actor.
  late final _is.ColumnString sender;

  /// The activity as it goes out, signed, as JSON.
  late final _is.ColumnString document;

  late final _is.ColumnBool isPublic;

  /// The address of what it is about; null for none.
  late final _is.ColumnString object;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    name,
    sender,
    document,
    isPublic,
    object,
    createdAt,
  ];
}

class ActivityPubActivityInclude extends _is.IncludeObject {
  ActivityPubActivityInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubActivity.t;
}

class ActivityPubActivityIncludeList extends _is.IncludeList {
  ActivityPubActivityIncludeList._({
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ActivityPubActivity.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => ActivityPubActivity.t;
}

class ActivityPubActivityRepository {
  const ActivityPubActivityRepository._();

  /// Returns a list of [ActivityPubActivity]s matching the given query parameters.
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
  Future<List<ActivityPubActivity>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ActivityPubActivity>(
      where: where?.call(ActivityPubActivity.t),
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ActivityPubActivity]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ActivityPubActivity.t`.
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
  _ida.Stream<List<ActivityPubActivity>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ActivityPubActivity>(
      where: where?.call(ActivityPubActivity.t),
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ActivityPubActivity] matching the given query parameters.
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
  Future<ActivityPubActivity?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? where,
    int? offset,
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ActivityPubActivity>(
      where: where?.call(ActivityPubActivity.t),
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ActivityPubActivity] by its [id] or null if no such row exists.
  Future<ActivityPubActivity?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ActivityPubActivity>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ActivityPubActivity]s in the list and returns the inserted rows.
  ///
  /// The returned [ActivityPubActivity]s will have their `id` fields set.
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
  Future<List<ActivityPubActivity>> insert(
    _is.DatabaseSession session,
    List<ActivityPubActivity> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ActivityPubActivity>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ActivityPubActivity] and returns the inserted row.
  ///
  /// The returned [ActivityPubActivity] will have its `id` field set.
  Future<ActivityPubActivity> insertRow(
    _is.DatabaseSession session,
    ActivityPubActivity row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ActivityPubActivity>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ActivityPubActivity]s in the list and returns the resulting rows.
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
  /// The returned [ActivityPubActivity]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubActivity>> upsert(
    _is.DatabaseSession session,
    List<ActivityPubActivity> rows, {
    required _is.ColumnSelections<ActivityPubActivityTable> conflictColumns,
    _is.ColumnSelections<ActivityPubActivityTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ActivityPubActivity>(
      rows,
      conflictColumns: conflictColumns(ActivityPubActivity.t),
      updateColumns: updateColumns?.call(ActivityPubActivity.t),
      updateWhere: updateWhere?.call(ActivityPubActivity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ActivityPubActivity] and returns the resulting row.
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
  /// The returned [ActivityPubActivity] will have its `id` field set.
  Future<ActivityPubActivity?> upsertRow(
    _is.DatabaseSession session,
    ActivityPubActivity row, {
    required _is.ColumnSelections<ActivityPubActivityTable> conflictColumns,
    _is.ColumnSelections<ActivityPubActivityTable>? updateColumns,
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ActivityPubActivity>(
      row,
      conflictColumns: conflictColumns(ActivityPubActivity.t),
      updateColumns: updateColumns?.call(ActivityPubActivity.t),
      updateWhere: updateWhere?.call(ActivityPubActivity.t),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubActivity]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubActivity>> update(
    _is.DatabaseSession session,
    List<ActivityPubActivity> rows, {
    _is.ColumnSelections<ActivityPubActivityTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ActivityPubActivity>(
      rows,
      columns: columns?.call(ActivityPubActivity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ActivityPubActivity]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ActivityPubActivity> updateRow(
    _is.DatabaseSession session,
    ActivityPubActivity row, {
    _is.ColumnSelections<ActivityPubActivityTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ActivityPubActivity>(
      row,
      columns: columns?.call(ActivityPubActivity.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ActivityPubActivity] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ActivityPubActivity?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<ActivityPubActivityUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ActivityPubActivity>(
      id,
      columnValues: columnValues(ActivityPubActivity.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ActivityPubActivity]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ActivityPubActivity>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ActivityPubActivityUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ActivityPubActivityTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ActivityPubActivity>(
      columnValues: columnValues(ActivityPubActivity.t.updateTable),
      where: where(ActivityPubActivity.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ActivityPubActivity]s in the list and returns the deleted rows.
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
  Future<List<ActivityPubActivity>> delete(
    _is.DatabaseSession session,
    List<ActivityPubActivity> rows, {
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ActivityPubActivity>(
      rows,
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ActivityPubActivity].
  Future<ActivityPubActivity> deleteRow(
    _is.DatabaseSession session,
    ActivityPubActivity row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ActivityPubActivity>(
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
  Future<List<ActivityPubActivity>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubActivityTable> where,
    _is.OrderByBuilder<ActivityPubActivityTable>? orderBy,
    _is.OrderByListBuilder<ActivityPubActivityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ActivityPubActivity>(
      where: where(ActivityPubActivity.t),
      orderBy: orderBy?.call(ActivityPubActivity.t),
      orderByList: orderByList?.call(ActivityPubActivity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ActivityPubActivityTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ActivityPubActivity>(
      where: where?.call(ActivityPubActivity.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ActivityPubActivity] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ActivityPubActivityTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ActivityPubActivity>(
      where: where(ActivityPubActivity.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
