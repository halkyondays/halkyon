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
import 'dart:typed_data' as _idt;

import 'package:serverpod/serverpod.dart' as _is;

/// A local actor's place in the federation: its keys, whatever the protocol,
/// and whether it is gone. The row outlives the person or thing it stood
/// for, so that its address keeps answering that it is gone and nobody else
/// is given it.
abstract class FederationIdentity
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  FederationIdentity._({
    this.id,
    required this.identifier,
    this.rsaKey,
    this.ed25519Key,
    required this.createdAt,
    this.deletedAt,
  });

  factory FederationIdentity({
    _is.UuidValue? id,
    required String identifier,
    _idt.ByteData? rsaKey,
    _idt.ByteData? ed25519Key,
    required DateTime createdAt,
    DateTime? deletedAt,
  }) = _FederationIdentityImpl;

  factory FederationIdentity.fromJson(Map<String, dynamic> jsonSerialization) {
    return FederationIdentity(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      identifier: jsonSerialization['identifier'] as String,
      rsaKey: jsonSerialization['rsaKey'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['rsaKey']),
      ed25519Key: jsonSerialization['ed25519Key'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['ed25519Key']),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      deletedAt: jsonSerialization['deletedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['deletedAt']),
    );
  }

  static final t = FederationIdentityTable();

  static const db = FederationIdentityRepository._();

  @override
  _is.UuidValue? id;

  /// The host's own ID of the actor, which its address is made of.
  String identifier;

  /// The RSA key, which signs requests, as PEM, sealed under the instance's
  /// `federationKey`; null once the actor is gone and nothing is left to sign.
  _idt.ByteData? rsaKey;

  /// The Ed25519 seed, which signs what the actor says, sealed likewise.
  _idt.ByteData? ed25519Key;

  DateTime createdAt;

  DateTime? deletedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [FederationIdentity]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FederationIdentity copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? identifier,
    _idt.ByteData? rsaKey,
    _idt.ByteData? ed25519Key,
    DateTime? createdAt,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_federation.FederationIdentity',
      if (id != null) 'id': id?.toJson(),
      'identifier': identifier,
      if (rsaKey != null) 'rsaKey': rsaKey?.toJson(),
      if (ed25519Key != null) 'ed25519Key': ed25519Key?.toJson(),
      'createdAt': createdAt.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FederationIdentityInclude include() {
    return FederationIdentityInclude._();
  }

  static FederationIdentityIncludeList includeList({
    _is.WhereExpressionBuilder<FederationIdentityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    FederationIdentityInclude? include,
  }) {
    return FederationIdentityIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FederationIdentityImpl extends FederationIdentity {
  _FederationIdentityImpl({
    _is.UuidValue? id,
    required String identifier,
    _idt.ByteData? rsaKey,
    _idt.ByteData? ed25519Key,
    required DateTime createdAt,
    DateTime? deletedAt,
  }) : super._(
         id: id,
         identifier: identifier,
         rsaKey: rsaKey,
         ed25519Key: ed25519Key,
         createdAt: createdAt,
         deletedAt: deletedAt,
       );

  /// Returns a shallow copy of this [FederationIdentity]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FederationIdentity copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? identifier,
    Object? rsaKey = _Undefined,
    Object? ed25519Key = _Undefined,
    DateTime? createdAt,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
  }) {
    return FederationIdentity(
      id: id is _is.UndefinedSentinel ? this.id : id,
      identifier: identifier ?? this.identifier,
      rsaKey: rsaKey is _idt.ByteData? ? rsaKey : this.rsaKey?.clone(),
      ed25519Key: ed25519Key is _idt.ByteData?
          ? ed25519Key
          : this.ed25519Key?.clone(),
      createdAt: createdAt ?? this.createdAt,
      deletedAt: deletedAt is _is.UndefinedSentinel
          ? this.deletedAt
          : deletedAt,
    );
  }
}

class FederationIdentityUpdateTable
    extends _is.UpdateTable<FederationIdentityTable> {
  FederationIdentityUpdateTable(super.table);

  _is.ColumnValue<String, String> identifier(String value) => _is.ColumnValue(
    table.identifier,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> rsaKey(_idt.ByteData? value) =>
      _is.ColumnValue(
        table.rsaKey,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> ed25519Key(
    _idt.ByteData? value,
  ) => _is.ColumnValue(
    table.ed25519Key,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> deletedAt(DateTime? value) =>
      _is.ColumnValue(
        table.deletedAt,
        value,
      );
}

class FederationIdentityTable extends _is.Table<_is.UuidValue?> {
  FederationIdentityTable({super.tableRelation})
    : super(tableName: 'federation_identity') {
    updateTable = FederationIdentityUpdateTable(this);
    identifier = _is.ColumnString(
      'identifier',
      this,
    );
    rsaKey = _is.ColumnByteData(
      'rsaKey',
      this,
    );
    ed25519Key = _is.ColumnByteData(
      'ed25519Key',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    deletedAt = _is.ColumnDateTime(
      'deletedAt',
      this,
    );
  }

  late final FederationIdentityUpdateTable updateTable;

  /// The host's own ID of the actor, which its address is made of.
  late final _is.ColumnString identifier;

  /// The RSA key, which signs requests, as PEM, sealed under the instance's
  /// `federationKey`; null once the actor is gone and nothing is left to sign.
  late final _is.ColumnByteData rsaKey;

  /// The Ed25519 seed, which signs what the actor says, sealed likewise.
  late final _is.ColumnByteData ed25519Key;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime deletedAt;

  @override
  List<_is.Column> get columns => [
    id,
    identifier,
    rsaKey,
    ed25519Key,
    createdAt,
    deletedAt,
  ];
}

class FederationIdentityInclude extends _is.IncludeObject {
  FederationIdentityInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => FederationIdentity.t;
}

class FederationIdentityIncludeList extends _is.IncludeList {
  FederationIdentityIncludeList._({
    _is.WhereExpressionBuilder<FederationIdentityTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FederationIdentity.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => FederationIdentity.t;
}

class FederationIdentityRepository {
  const FederationIdentityRepository._();

  /// Returns a list of [FederationIdentity]s matching the given query parameters.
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
  Future<List<FederationIdentity>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationIdentityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FederationIdentity>(
      where: where?.call(FederationIdentity.t),
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FederationIdentity]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FederationIdentity.t`.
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
  _ida.Stream<List<FederationIdentity>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationIdentityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FederationIdentity>(
      where: where?.call(FederationIdentity.t),
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FederationIdentity] matching the given query parameters.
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
  Future<FederationIdentity?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationIdentityTable>? where,
    int? offset,
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FederationIdentity>(
      where: where?.call(FederationIdentity.t),
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FederationIdentity] by its [id] or null if no such row exists.
  Future<FederationIdentity?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FederationIdentity>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FederationIdentity]s in the list and returns the inserted rows.
  ///
  /// The returned [FederationIdentity]s will have their `id` fields set.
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
  Future<List<FederationIdentity>> insert(
    _is.DatabaseSession session,
    List<FederationIdentity> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FederationIdentity>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FederationIdentity] and returns the inserted row.
  ///
  /// The returned [FederationIdentity] will have its `id` field set.
  Future<FederationIdentity> insertRow(
    _is.DatabaseSession session,
    FederationIdentity row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FederationIdentity>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FederationIdentity]s in the list and returns the resulting rows.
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
  /// The returned [FederationIdentity]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationIdentity>> upsert(
    _is.DatabaseSession session,
    List<FederationIdentity> rows, {
    required _is.ColumnSelections<FederationIdentityTable> conflictColumns,
    _is.ColumnSelections<FederationIdentityTable>? updateColumns,
    _is.WhereExpressionBuilder<FederationIdentityTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FederationIdentity>(
      rows,
      conflictColumns: conflictColumns(FederationIdentity.t),
      updateColumns: updateColumns?.call(FederationIdentity.t),
      updateWhere: updateWhere?.call(FederationIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FederationIdentity] and returns the resulting row.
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
  /// The returned [FederationIdentity] will have its `id` field set.
  Future<FederationIdentity?> upsertRow(
    _is.DatabaseSession session,
    FederationIdentity row, {
    required _is.ColumnSelections<FederationIdentityTable> conflictColumns,
    _is.ColumnSelections<FederationIdentityTable>? updateColumns,
    _is.WhereExpressionBuilder<FederationIdentityTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FederationIdentity>(
      row,
      conflictColumns: conflictColumns(FederationIdentity.t),
      updateColumns: updateColumns?.call(FederationIdentity.t),
      updateWhere: updateWhere?.call(FederationIdentity.t),
      transaction: transaction,
    );
  }

  /// Updates all [FederationIdentity]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationIdentity>> update(
    _is.DatabaseSession session,
    List<FederationIdentity> rows, {
    _is.ColumnSelections<FederationIdentityTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FederationIdentity>(
      rows,
      columns: columns?.call(FederationIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FederationIdentity]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FederationIdentity> updateRow(
    _is.DatabaseSession session,
    FederationIdentity row, {
    _is.ColumnSelections<FederationIdentityTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FederationIdentity>(
      row,
      columns: columns?.call(FederationIdentity.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FederationIdentity] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FederationIdentity?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<FederationIdentityUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FederationIdentity>(
      id,
      columnValues: columnValues(FederationIdentity.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FederationIdentity]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FederationIdentity>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FederationIdentityUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<FederationIdentityTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FederationIdentity>(
      columnValues: columnValues(FederationIdentity.t.updateTable),
      where: where(FederationIdentity.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FederationIdentity]s in the list and returns the deleted rows.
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
  Future<List<FederationIdentity>> delete(
    _is.DatabaseSession session,
    List<FederationIdentity> rows, {
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FederationIdentity>(
      rows,
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FederationIdentity].
  Future<FederationIdentity> deleteRow(
    _is.DatabaseSession session,
    FederationIdentity row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FederationIdentity>(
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
  Future<List<FederationIdentity>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederationIdentityTable> where,
    _is.OrderByBuilder<FederationIdentityTable>? orderBy,
    _is.OrderByListBuilder<FederationIdentityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FederationIdentity>(
      where: where(FederationIdentity.t),
      orderBy: orderBy?.call(FederationIdentity.t),
      orderByList: orderByList?.call(FederationIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FederationIdentityTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FederationIdentity>(
      where: where?.call(FederationIdentity.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FederationIdentity] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FederationIdentityTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FederationIdentity>(
      where: where(FederationIdentity.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
