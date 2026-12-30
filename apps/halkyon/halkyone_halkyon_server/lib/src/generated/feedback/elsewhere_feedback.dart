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

/// A report or a suggestion between instances (ADR 0005, rule 6): by somebody
/// here on a studyset of another one, or by somebody there on one published
/// here. Each side keeps the whole thread and tells the other what its own
/// person said. Server only.
abstract class ElsewhereFeedback
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  ElsewhereFeedback._({
    this.id,
    required this.authUserId,
    required this.isMine,
    required this.uri,
    required this.publicId,
    required this.address,
    required this.title,
    required this.remote,
    required this.host,
    required this.name,
    this.displayName,
    required this.kind,
    required this.payload,
    required this.createdAt,
    required this.replies,
    required this.status,
    required this.hidden,
    this.decidedAt,
    required this.said,
    required this.heard,
    required this.activeAt,
    this.newsAt,
  });

  factory ElsewhereFeedback({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required bool isMine,
    required String uri,
    required _is.UuidValue publicId,
    required String address,
    required String title,
    required String remote,
    required String host,
    required String name,
    String? displayName,
    required String kind,
    required String payload,
    required DateTime createdAt,
    required String replies,
    required String status,
    required bool hidden,
    DateTime? decidedAt,
    required int said,
    required int heard,
    required DateTime activeAt,
    DateTime? newsAt,
  }) = _ElsewhereFeedbackImpl;

  factory ElsewhereFeedback.fromJson(Map<String, dynamic> jsonSerialization) {
    return ElsewhereFeedback(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      isMine: _is.BoolJsonExtension.fromJson(jsonSerialization['isMine']),
      uri: jsonSerialization['uri'] as String,
      publicId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      address: jsonSerialization['address'] as String,
      title: jsonSerialization['title'] as String,
      remote: jsonSerialization['remote'] as String,
      host: jsonSerialization['host'] as String,
      name: jsonSerialization['name'] as String,
      displayName: jsonSerialization['displayName'] as String?,
      kind: jsonSerialization['kind'] as String,
      payload: jsonSerialization['payload'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      replies: jsonSerialization['replies'] as String,
      status: jsonSerialization['status'] as String,
      hidden: _is.BoolJsonExtension.fromJson(jsonSerialization['hidden']),
      decidedAt: jsonSerialization['decidedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['decidedAt']),
      said: jsonSerialization['said'] as int,
      heard: jsonSerialization['heard'] as int,
      activeAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['activeAt'],
      ),
      newsAt: jsonSerialization['newsAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['newsAt']),
    );
  }

  static final t = ElsewhereFeedbackTable();

  static const db = ElsewhereFeedbackRepository._();

  @override
  _is.UuidValue? id;

  /// Whom of here it is of: who wrote it ([isMine]), else the author of the
  /// studyset.
  _is.UuidValue authUserId;

  bool isMine;

  /// Its address, for good, on its writer's instance.
  String uri;

  /// The published studyset, as it is known here (its public id), where it
  /// is (`halkyon.li/s/japanese-x7k2`), and its title then.
  _is.UuidValue publicId;

  String address;

  String title;

  /// Who is at the other end: their actor's address, its server's domain,
  /// what people know them by (`@emi@halkyon.li`) and what they call
  /// themselves.
  String remote;

  String host;

  String name;

  String? displayName;

  /// 'report' or 'suggestion', and what it says, as `FeedbackThread` has it.
  String kind;

  String payload;

  DateTime createdAt;

  /// What was replied, the oldest first, as JSON: each its `id`, whether
  /// `fromAuthor`, its `payload` and when (`at`).
  String replies;

  /// What the author decided: 'open', 'closed', 'accepted' or 'declined';
  /// whether they hid it; and when they decided last, known to their own
  /// instance alone. In UTC.
  String status;

  bool hidden;

  DateTime? decidedAt;

  /// How often who is here said something, which is sent along, and the last
  /// of the other side's that arrived: an older one arriving later is
  /// nothing new.
  int said;

  int heard;

  /// When something last happened, and when the other side last said something,
  /// as it arrived here, null for never; in UTC.
  DateTime activeAt;

  DateTime? newsAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ElsewhereFeedback]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ElsewhereFeedback copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    bool? isMine,
    String? uri,
    _is.UuidValue? publicId,
    String? address,
    String? title,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? kind,
    String? payload,
    DateTime? createdAt,
    String? replies,
    String? status,
    bool? hidden,
    DateTime? decidedAt = const _is.$UndefinedDateTime(),
    int? said,
    int? heard,
    DateTime? activeAt,
    DateTime? newsAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ElsewhereFeedback',
      if (id != null) 'id': id?.toJson(),
      'authUserId': authUserId.toJson(),
      'isMine': isMine,
      'uri': uri,
      'publicId': publicId.toJson(),
      'address': address,
      'title': title,
      'remote': remote,
      'host': host,
      'name': name,
      if (displayName != null) 'displayName': displayName,
      'kind': kind,
      'payload': payload,
      'createdAt': createdAt.toJson(),
      'replies': replies,
      'status': status,
      'hidden': hidden,
      if (decidedAt != null) 'decidedAt': decidedAt?.toJson(),
      'said': said,
      'heard': heard,
      'activeAt': activeAt.toJson(),
      if (newsAt != null) 'newsAt': newsAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ElsewhereFeedbackInclude include() {
    return ElsewhereFeedbackInclude._();
  }

  static ElsewhereFeedbackIncludeList includeList({
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    ElsewhereFeedbackInclude? include,
  }) {
    return ElsewhereFeedbackIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ElsewhereFeedbackImpl extends ElsewhereFeedback {
  _ElsewhereFeedbackImpl({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required bool isMine,
    required String uri,
    required _is.UuidValue publicId,
    required String address,
    required String title,
    required String remote,
    required String host,
    required String name,
    String? displayName,
    required String kind,
    required String payload,
    required DateTime createdAt,
    required String replies,
    required String status,
    required bool hidden,
    DateTime? decidedAt,
    required int said,
    required int heard,
    required DateTime activeAt,
    DateTime? newsAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         isMine: isMine,
         uri: uri,
         publicId: publicId,
         address: address,
         title: title,
         remote: remote,
         host: host,
         name: name,
         displayName: displayName,
         kind: kind,
         payload: payload,
         createdAt: createdAt,
         replies: replies,
         status: status,
         hidden: hidden,
         decidedAt: decidedAt,
         said: said,
         heard: heard,
         activeAt: activeAt,
         newsAt: newsAt,
       );

  /// Returns a shallow copy of this [ElsewhereFeedback]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ElsewhereFeedback copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    bool? isMine,
    String? uri,
    _is.UuidValue? publicId,
    String? address,
    String? title,
    String? remote,
    String? host,
    String? name,
    Object? displayName = _Undefined,
    String? kind,
    String? payload,
    DateTime? createdAt,
    String? replies,
    String? status,
    bool? hidden,
    DateTime? decidedAt = const _is.$UndefinedDateTime(),
    int? said,
    int? heard,
    DateTime? activeAt,
    DateTime? newsAt = const _is.$UndefinedDateTime(),
  }) {
    return ElsewhereFeedback(
      id: id is _is.UndefinedSentinel ? this.id : id,
      authUserId: authUserId ?? this.authUserId,
      isMine: isMine ?? this.isMine,
      uri: uri ?? this.uri,
      publicId: publicId ?? this.publicId,
      address: address ?? this.address,
      title: title ?? this.title,
      remote: remote ?? this.remote,
      host: host ?? this.host,
      name: name ?? this.name,
      displayName: displayName is String? ? displayName : this.displayName,
      kind: kind ?? this.kind,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      replies: replies ?? this.replies,
      status: status ?? this.status,
      hidden: hidden ?? this.hidden,
      decidedAt: decidedAt is _is.UndefinedSentinel
          ? this.decidedAt
          : decidedAt,
      said: said ?? this.said,
      heard: heard ?? this.heard,
      activeAt: activeAt ?? this.activeAt,
      newsAt: newsAt is _is.UndefinedSentinel ? this.newsAt : newsAt,
    );
  }
}

class ElsewhereFeedbackUpdateTable
    extends _is.UpdateTable<ElsewhereFeedbackTable> {
  ElsewhereFeedbackUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<bool, bool> isMine(bool value) => _is.ColumnValue(
    table.isMine,
    value,
  );

  _is.ColumnValue<String, String> uri(String value) => _is.ColumnValue(
    table.uri,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> publicId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.publicId,
        value,
      );

  _is.ColumnValue<String, String> address(String value) => _is.ColumnValue(
    table.address,
    value,
  );

  _is.ColumnValue<String, String> title(String value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> remote(String value) => _is.ColumnValue(
    table.remote,
    value,
  );

  _is.ColumnValue<String, String> host(String value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> displayName(String? value) => _is.ColumnValue(
    table.displayName,
    value,
  );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<String, String> payload(String value) => _is.ColumnValue(
    table.payload,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<String, String> replies(String value) => _is.ColumnValue(
    table.replies,
    value,
  );

  _is.ColumnValue<String, String> status(String value) => _is.ColumnValue(
    table.status,
    value,
  );

  _is.ColumnValue<bool, bool> hidden(bool value) => _is.ColumnValue(
    table.hidden,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> decidedAt(DateTime? value) =>
      _is.ColumnValue(
        table.decidedAt,
        value,
      );

  _is.ColumnValue<int, int> said(int value) => _is.ColumnValue(
    table.said,
    value,
  );

  _is.ColumnValue<int, int> heard(int value) => _is.ColumnValue(
    table.heard,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> activeAt(DateTime value) =>
      _is.ColumnValue(
        table.activeAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> newsAt(DateTime? value) =>
      _is.ColumnValue(
        table.newsAt,
        value,
      );
}

class ElsewhereFeedbackTable extends _is.Table<_is.UuidValue?> {
  ElsewhereFeedbackTable({super.tableRelation})
    : super(tableName: 'elsewhere_feedback') {
    updateTable = ElsewhereFeedbackUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    isMine = _is.ColumnBool(
      'isMine',
      this,
    );
    uri = _is.ColumnString(
      'uri',
      this,
    );
    publicId = _is.ColumnUuid(
      'publicId',
      this,
    );
    address = _is.ColumnString(
      'address',
      this,
    );
    title = _is.ColumnString(
      'title',
      this,
    );
    remote = _is.ColumnString(
      'remote',
      this,
    );
    host = _is.ColumnString(
      'host',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    displayName = _is.ColumnString(
      'displayName',
      this,
    );
    kind = _is.ColumnString(
      'kind',
      this,
    );
    payload = _is.ColumnString(
      'payload',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    replies = _is.ColumnString(
      'replies',
      this,
    );
    status = _is.ColumnString(
      'status',
      this,
    );
    hidden = _is.ColumnBool(
      'hidden',
      this,
    );
    decidedAt = _is.ColumnDateTime(
      'decidedAt',
      this,
    );
    said = _is.ColumnInt(
      'said',
      this,
    );
    heard = _is.ColumnInt(
      'heard',
      this,
    );
    activeAt = _is.ColumnDateTime(
      'activeAt',
      this,
    );
    newsAt = _is.ColumnDateTime(
      'newsAt',
      this,
    );
  }

  late final ElsewhereFeedbackUpdateTable updateTable;

  /// Whom of here it is of: who wrote it ([isMine]), else the author of the
  /// studyset.
  late final _is.ColumnUuid authUserId;

  late final _is.ColumnBool isMine;

  /// Its address, for good, on its writer's instance.
  late final _is.ColumnString uri;

  /// The published studyset, as it is known here (its public id), where it
  /// is (`halkyon.li/s/japanese-x7k2`), and its title then.
  late final _is.ColumnUuid publicId;

  late final _is.ColumnString address;

  late final _is.ColumnString title;

  /// Who is at the other end: their actor's address, its server's domain,
  /// what people know them by (`@emi@halkyon.li`) and what they call
  /// themselves.
  late final _is.ColumnString remote;

  late final _is.ColumnString host;

  late final _is.ColumnString name;

  late final _is.ColumnString displayName;

  /// 'report' or 'suggestion', and what it says, as `FeedbackThread` has it.
  late final _is.ColumnString kind;

  late final _is.ColumnString payload;

  late final _is.ColumnDateTime createdAt;

  /// What was replied, the oldest first, as JSON: each its `id`, whether
  /// `fromAuthor`, its `payload` and when (`at`).
  late final _is.ColumnString replies;

  /// What the author decided: 'open', 'closed', 'accepted' or 'declined';
  /// whether they hid it; and when they decided last, known to their own
  /// instance alone. In UTC.
  late final _is.ColumnString status;

  late final _is.ColumnBool hidden;

  late final _is.ColumnDateTime decidedAt;

  /// How often who is here said something, which is sent along, and the last
  /// of the other side's that arrived: an older one arriving later is
  /// nothing new.
  late final _is.ColumnInt said;

  late final _is.ColumnInt heard;

  /// When something last happened, and when the other side last said something,
  /// as it arrived here, null for never; in UTC.
  late final _is.ColumnDateTime activeAt;

  late final _is.ColumnDateTime newsAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    isMine,
    uri,
    publicId,
    address,
    title,
    remote,
    host,
    name,
    displayName,
    kind,
    payload,
    createdAt,
    replies,
    status,
    hidden,
    decidedAt,
    said,
    heard,
    activeAt,
    newsAt,
  ];
}

class ElsewhereFeedbackInclude extends _is.IncludeObject {
  ElsewhereFeedbackInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => ElsewhereFeedback.t;
}

class ElsewhereFeedbackIncludeList extends _is.IncludeList {
  ElsewhereFeedbackIncludeList._({
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ElsewhereFeedback.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => ElsewhereFeedback.t;
}

class ElsewhereFeedbackRepository {
  const ElsewhereFeedbackRepository._();

  /// Returns a list of [ElsewhereFeedback]s matching the given query parameters.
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
  Future<List<ElsewhereFeedback>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ElsewhereFeedback>(
      where: where?.call(ElsewhereFeedback.t),
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ElsewhereFeedback]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ElsewhereFeedback.t`.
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
  _ida.Stream<List<ElsewhereFeedback>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ElsewhereFeedback>(
      where: where?.call(ElsewhereFeedback.t),
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ElsewhereFeedback] matching the given query parameters.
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
  Future<ElsewhereFeedback?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? where,
    int? offset,
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ElsewhereFeedback>(
      where: where?.call(ElsewhereFeedback.t),
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ElsewhereFeedback] by its [id] or null if no such row exists.
  Future<ElsewhereFeedback?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ElsewhereFeedback>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ElsewhereFeedback]s in the list and returns the inserted rows.
  ///
  /// The returned [ElsewhereFeedback]s will have their `id` fields set.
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
  Future<List<ElsewhereFeedback>> insert(
    _is.DatabaseSession session,
    List<ElsewhereFeedback> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ElsewhereFeedback>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ElsewhereFeedback] and returns the inserted row.
  ///
  /// The returned [ElsewhereFeedback] will have its `id` field set.
  Future<ElsewhereFeedback> insertRow(
    _is.DatabaseSession session,
    ElsewhereFeedback row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ElsewhereFeedback>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ElsewhereFeedback]s in the list and returns the resulting rows.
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
  /// The returned [ElsewhereFeedback]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereFeedback>> upsert(
    _is.DatabaseSession session,
    List<ElsewhereFeedback> rows, {
    required _is.ColumnSelections<ElsewhereFeedbackTable> conflictColumns,
    _is.ColumnSelections<ElsewhereFeedbackTable>? updateColumns,
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ElsewhereFeedback>(
      rows,
      conflictColumns: conflictColumns(ElsewhereFeedback.t),
      updateColumns: updateColumns?.call(ElsewhereFeedback.t),
      updateWhere: updateWhere?.call(ElsewhereFeedback.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ElsewhereFeedback] and returns the resulting row.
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
  /// The returned [ElsewhereFeedback] will have its `id` field set.
  Future<ElsewhereFeedback?> upsertRow(
    _is.DatabaseSession session,
    ElsewhereFeedback row, {
    required _is.ColumnSelections<ElsewhereFeedbackTable> conflictColumns,
    _is.ColumnSelections<ElsewhereFeedbackTable>? updateColumns,
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ElsewhereFeedback>(
      row,
      conflictColumns: conflictColumns(ElsewhereFeedback.t),
      updateColumns: updateColumns?.call(ElsewhereFeedback.t),
      updateWhere: updateWhere?.call(ElsewhereFeedback.t),
      transaction: transaction,
    );
  }

  /// Updates all [ElsewhereFeedback]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereFeedback>> update(
    _is.DatabaseSession session,
    List<ElsewhereFeedback> rows, {
    _is.ColumnSelections<ElsewhereFeedbackTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ElsewhereFeedback>(
      rows,
      columns: columns?.call(ElsewhereFeedback.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ElsewhereFeedback]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ElsewhereFeedback> updateRow(
    _is.DatabaseSession session,
    ElsewhereFeedback row, {
    _is.ColumnSelections<ElsewhereFeedbackTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ElsewhereFeedback>(
      row,
      columns: columns?.call(ElsewhereFeedback.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ElsewhereFeedback] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ElsewhereFeedback?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<ElsewhereFeedbackUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ElsewhereFeedback>(
      id,
      columnValues: columnValues(ElsewhereFeedback.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ElsewhereFeedback]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ElsewhereFeedback>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ElsewhereFeedbackUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<ElsewhereFeedbackTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ElsewhereFeedback>(
      columnValues: columnValues(ElsewhereFeedback.t.updateTable),
      where: where(ElsewhereFeedback.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ElsewhereFeedback]s in the list and returns the deleted rows.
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
  Future<List<ElsewhereFeedback>> delete(
    _is.DatabaseSession session,
    List<ElsewhereFeedback> rows, {
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ElsewhereFeedback>(
      rows,
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ElsewhereFeedback].
  Future<ElsewhereFeedback> deleteRow(
    _is.DatabaseSession session,
    ElsewhereFeedback row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ElsewhereFeedback>(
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
  Future<List<ElsewhereFeedback>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ElsewhereFeedbackTable> where,
    _is.OrderByBuilder<ElsewhereFeedbackTable>? orderBy,
    _is.OrderByListBuilder<ElsewhereFeedbackTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ElsewhereFeedback>(
      where: where(ElsewhereFeedback.t),
      orderBy: orderBy?.call(ElsewhereFeedback.t),
      orderByList: orderByList?.call(ElsewhereFeedback.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ElsewhereFeedbackTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ElsewhereFeedback>(
      where: where?.call(ElsewhereFeedback.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ElsewhereFeedback] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ElsewhereFeedbackTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ElsewhereFeedback>(
      where: where(ElsewhereFeedback.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
