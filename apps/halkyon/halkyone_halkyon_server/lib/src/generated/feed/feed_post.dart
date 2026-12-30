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

/// Something shown to whoever follows where it came from. A question or a
/// release of here is only named, and read when it is shown, so that it shows
/// as it is then and to whom it may; a post of another server is kept as it
/// was read. Forgotten after a while. Server only.
abstract class FeedPost
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FeedPost._({
    this.id,
    required this.uri,
    this.questionId,
    this.publishedStudysetId,
    this.version,
    this.remote,
    this.host,
    this.name,
    this.displayName,
    this.title,
    String? body,
    this.url,
    this.link,
    String? topics,
    required this.writtenAt,
    this.dueAt,
    int? attempts,
    this.repliesAt,
  }) : body = body ?? '',
       topics = topics ?? '',
       attempts = attempts ?? 0;

  factory FeedPost({
    int? id,
    required String uri,
    _is.UuidValue? questionId,
    int? publishedStudysetId,
    int? version,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? title,
    String? body,
    String? url,
    String? link,
    String? topics,
    required DateTime writtenAt,
    DateTime? dueAt,
    int? attempts,
    DateTime? repliesAt,
  }) = _FeedPostImpl;

  factory FeedPost.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedPost(
      id: jsonSerialization['id'] as int?,
      uri: jsonSerialization['uri'] as String,
      questionId: jsonSerialization['questionId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['questionId'],
            ),
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int?,
      version: jsonSerialization['version'] as int?,
      remote: jsonSerialization['remote'] as String?,
      host: jsonSerialization['host'] as String?,
      name: jsonSerialization['name'] as String?,
      displayName: jsonSerialization['displayName'] as String?,
      title: jsonSerialization['title'] as String?,
      body: jsonSerialization['body'] as String?,
      url: jsonSerialization['url'] as String?,
      link: jsonSerialization['link'] as String?,
      topics: jsonSerialization['topics'] as String?,
      writtenAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['writtenAt'],
      ),
      dueAt: jsonSerialization['dueAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['dueAt']),
      attempts: jsonSerialization['attempts'] as int?,
      repliesAt: jsonSerialization['repliesAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['repliesAt']),
    );
  }

  static final t = FeedPostTable();

  static const db = FeedPostRepository._();

  @override
  int? id;

  /// Its address, here or there.
  String uri;

  /// The question here.
  _is.UuidValue? questionId;

  /// The release here.
  int? publishedStudysetId;

  int? version;

  /// Who wrote it elsewhere; null until it was read.
  String? remote;

  String? host;

  String? name;

  String? displayName;

  /// What it says: its title, if it has one, and its text, the app's rich
  /// text as its JSON.
  String? title;

  String body;

  /// Where people read it, and what it links to first, such as an article.
  String? url;

  String? link;

  /// The studysets it was asked in, the outermost first, by the addresses
  /// other servers know them by, each between `|`; empty for none.
  String topics;

  /// When it was written, in UTC, as its server says.
  DateTime writtenAt;

  /// When it is to be read from its server, and how often that failed; null
  /// for nothing to read.
  DateTime? dueAt;

  int attempts;

  /// When its server was last asked what was replied to it; null for never.
  DateTime? repliesAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FeedPost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedPost copyWith({
    int? id,
    String? uri,
    _is.UuidValue? questionId = const _is.$UndefinedUuidValue(),
    int? publishedStudysetId,
    int? version,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? title,
    String? body,
    String? url,
    String? link,
    String? topics,
    DateTime? writtenAt,
    DateTime? dueAt = const _is.$UndefinedDateTime(),
    int? attempts,
    DateTime? repliesAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedPost',
      if (id != null) 'id': id,
      'uri': uri,
      if (questionId != null) 'questionId': questionId?.toJson(),
      if (publishedStudysetId != null)
        'publishedStudysetId': publishedStudysetId,
      if (version != null) 'version': version,
      if (remote != null) 'remote': remote,
      if (host != null) 'host': host,
      if (name != null) 'name': name,
      if (displayName != null) 'displayName': displayName,
      if (title != null) 'title': title,
      'body': body,
      if (url != null) 'url': url,
      if (link != null) 'link': link,
      'topics': topics,
      'writtenAt': writtenAt.toJson(),
      if (dueAt != null) 'dueAt': dueAt?.toJson(),
      'attempts': attempts,
      if (repliesAt != null) 'repliesAt': repliesAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FeedPostInclude include() {
    return FeedPostInclude._();
  }

  static FeedPostIncludeList includeList({
    _is.WhereExpressionBuilder<FeedPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    FeedPostInclude? include,
  }) {
    return FeedPostIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedPostImpl extends FeedPost {
  _FeedPostImpl({
    int? id,
    required String uri,
    _is.UuidValue? questionId,
    int? publishedStudysetId,
    int? version,
    String? remote,
    String? host,
    String? name,
    String? displayName,
    String? title,
    String? body,
    String? url,
    String? link,
    String? topics,
    required DateTime writtenAt,
    DateTime? dueAt,
    int? attempts,
    DateTime? repliesAt,
  }) : super._(
         id: id,
         uri: uri,
         questionId: questionId,
         publishedStudysetId: publishedStudysetId,
         version: version,
         remote: remote,
         host: host,
         name: name,
         displayName: displayName,
         title: title,
         body: body,
         url: url,
         link: link,
         topics: topics,
         writtenAt: writtenAt,
         dueAt: dueAt,
         attempts: attempts,
         repliesAt: repliesAt,
       );

  /// Returns a shallow copy of this [FeedPost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedPost copyWith({
    Object? id = _Undefined,
    String? uri,
    _is.UuidValue? questionId = const _is.$UndefinedUuidValue(),
    Object? publishedStudysetId = _Undefined,
    Object? version = _Undefined,
    Object? remote = _Undefined,
    Object? host = _Undefined,
    Object? name = _Undefined,
    Object? displayName = _Undefined,
    Object? title = _Undefined,
    String? body,
    Object? url = _Undefined,
    Object? link = _Undefined,
    String? topics,
    DateTime? writtenAt,
    DateTime? dueAt = const _is.$UndefinedDateTime(),
    int? attempts,
    DateTime? repliesAt = const _is.$UndefinedDateTime(),
  }) {
    return FeedPost(
      id: id is int? ? id : this.id,
      uri: uri ?? this.uri,
      questionId: questionId is _is.UndefinedSentinel
          ? this.questionId
          : questionId,
      publishedStudysetId: publishedStudysetId is int?
          ? publishedStudysetId
          : this.publishedStudysetId,
      version: version is int? ? version : this.version,
      remote: remote is String? ? remote : this.remote,
      host: host is String? ? host : this.host,
      name: name is String? ? name : this.name,
      displayName: displayName is String? ? displayName : this.displayName,
      title: title is String? ? title : this.title,
      body: body ?? this.body,
      url: url is String? ? url : this.url,
      link: link is String? ? link : this.link,
      topics: topics ?? this.topics,
      writtenAt: writtenAt ?? this.writtenAt,
      dueAt: dueAt is _is.UndefinedSentinel ? this.dueAt : dueAt,
      attempts: attempts ?? this.attempts,
      repliesAt: repliesAt is _is.UndefinedSentinel
          ? this.repliesAt
          : repliesAt,
    );
  }
}

class FeedPostUpdateTable extends _is.UpdateTable<FeedPostTable> {
  FeedPostUpdateTable(super.table);

  _is.ColumnValue<String, String> uri(String value) => _is.ColumnValue(
    table.uri,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> questionId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.questionId,
    value,
  );

  _is.ColumnValue<int, int> publishedStudysetId(int? value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<int, int> version(int? value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<String, String> remote(String? value) => _is.ColumnValue(
    table.remote,
    value,
  );

  _is.ColumnValue<String, String> host(String? value) => _is.ColumnValue(
    table.host,
    value,
  );

  _is.ColumnValue<String, String> name(String? value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> displayName(String? value) => _is.ColumnValue(
    table.displayName,
    value,
  );

  _is.ColumnValue<String, String> title(String? value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> body(String value) => _is.ColumnValue(
    table.body,
    value,
  );

  _is.ColumnValue<String, String> url(String? value) => _is.ColumnValue(
    table.url,
    value,
  );

  _is.ColumnValue<String, String> link(String? value) => _is.ColumnValue(
    table.link,
    value,
  );

  _is.ColumnValue<String, String> topics(String value) => _is.ColumnValue(
    table.topics,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> writtenAt(DateTime value) =>
      _is.ColumnValue(
        table.writtenAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> dueAt(DateTime? value) => _is.ColumnValue(
    table.dueAt,
    value,
  );

  _is.ColumnValue<int, int> attempts(int value) => _is.ColumnValue(
    table.attempts,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> repliesAt(DateTime? value) =>
      _is.ColumnValue(
        table.repliesAt,
        value,
      );
}

class FeedPostTable extends _is.Table<int?> {
  FeedPostTable({super.tableRelation}) : super(tableName: 'feed_post') {
    updateTable = FeedPostUpdateTable(this);
    uri = _is.ColumnString(
      'uri',
      this,
    );
    questionId = _is.ColumnUuid(
      'questionId',
      this,
    );
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    version = _is.ColumnInt(
      'version',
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
    title = _is.ColumnString(
      'title',
      this,
    );
    body = _is.ColumnString(
      'body',
      this,
      hasDefault: true,
    );
    url = _is.ColumnString(
      'url',
      this,
    );
    link = _is.ColumnString(
      'link',
      this,
    );
    topics = _is.ColumnString(
      'topics',
      this,
      hasDefault: true,
    );
    writtenAt = _is.ColumnDateTime(
      'writtenAt',
      this,
    );
    dueAt = _is.ColumnDateTime(
      'dueAt',
      this,
    );
    attempts = _is.ColumnInt(
      'attempts',
      this,
      hasDefault: true,
    );
    repliesAt = _is.ColumnDateTime(
      'repliesAt',
      this,
    );
  }

  late final FeedPostUpdateTable updateTable;

  /// Its address, here or there.
  late final _is.ColumnString uri;

  /// The question here.
  late final _is.ColumnUuid questionId;

  /// The release here.
  late final _is.ColumnInt publishedStudysetId;

  late final _is.ColumnInt version;

  /// Who wrote it elsewhere; null until it was read.
  late final _is.ColumnString remote;

  late final _is.ColumnString host;

  late final _is.ColumnString name;

  late final _is.ColumnString displayName;

  /// What it says: its title, if it has one, and its text, the app's rich
  /// text as its JSON.
  late final _is.ColumnString title;

  late final _is.ColumnString body;

  /// Where people read it, and what it links to first, such as an article.
  late final _is.ColumnString url;

  late final _is.ColumnString link;

  /// The studysets it was asked in, the outermost first, by the addresses
  /// other servers know them by, each between `|`; empty for none.
  late final _is.ColumnString topics;

  /// When it was written, in UTC, as its server says.
  late final _is.ColumnDateTime writtenAt;

  /// When it is to be read from its server, and how often that failed; null
  /// for nothing to read.
  late final _is.ColumnDateTime dueAt;

  late final _is.ColumnInt attempts;

  /// When its server was last asked what was replied to it; null for never.
  late final _is.ColumnDateTime repliesAt;

  @override
  List<_is.Column> get columns => [
    id,
    uri,
    questionId,
    publishedStudysetId,
    version,
    remote,
    host,
    name,
    displayName,
    title,
    body,
    url,
    link,
    topics,
    writtenAt,
    dueAt,
    attempts,
    repliesAt,
  ];
}

class FeedPostInclude extends _is.IncludeObject {
  FeedPostInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FeedPost.t;
}

class FeedPostIncludeList extends _is.IncludeList {
  FeedPostIncludeList._({
    _is.WhereExpressionBuilder<FeedPostTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedPost.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FeedPost.t;
}

class FeedPostRepository {
  const FeedPostRepository._();

  /// Returns a list of [FeedPost]s matching the given query parameters.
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
  Future<List<FeedPost>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedPost>(
      where: where?.call(FeedPost.t),
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedPost]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedPost.t`.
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
  _ida.Stream<List<FeedPost>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedPost>(
      where: where?.call(FeedPost.t),
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedPost] matching the given query parameters.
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
  Future<FeedPost?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedPostTable>? where,
    int? offset,
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedPost>(
      where: where?.call(FeedPost.t),
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedPost] by its [id] or null if no such row exists.
  Future<FeedPost?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedPost>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedPost]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedPost]s will have their `id` fields set.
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
  Future<List<FeedPost>> insert(
    _is.DatabaseSession session,
    List<FeedPost> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedPost>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedPost] and returns the inserted row.
  ///
  /// The returned [FeedPost] will have its `id` field set.
  Future<FeedPost> insertRow(
    _is.DatabaseSession session,
    FeedPost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedPost>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedPost]s in the list and returns the resulting rows.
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
  /// The returned [FeedPost]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedPost>> upsert(
    _is.DatabaseSession session,
    List<FeedPost> rows, {
    required _is.ColumnSelections<FeedPostTable> conflictColumns,
    _is.ColumnSelections<FeedPostTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedPostTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedPost>(
      rows,
      conflictColumns: conflictColumns(FeedPost.t),
      updateColumns: updateColumns?.call(FeedPost.t),
      updateWhere: updateWhere?.call(FeedPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedPost] and returns the resulting row.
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
  /// The returned [FeedPost] will have its `id` field set.
  Future<FeedPost?> upsertRow(
    _is.DatabaseSession session,
    FeedPost row, {
    required _is.ColumnSelections<FeedPostTable> conflictColumns,
    _is.ColumnSelections<FeedPostTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedPostTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedPost>(
      row,
      conflictColumns: conflictColumns(FeedPost.t),
      updateColumns: updateColumns?.call(FeedPost.t),
      updateWhere: updateWhere?.call(FeedPost.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedPost]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedPost>> update(
    _is.DatabaseSession session,
    List<FeedPost> rows, {
    _is.ColumnSelections<FeedPostTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedPost>(
      rows,
      columns: columns?.call(FeedPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedPost]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedPost> updateRow(
    _is.DatabaseSession session,
    FeedPost row, {
    _is.ColumnSelections<FeedPostTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedPost>(
      row,
      columns: columns?.call(FeedPost.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedPost] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedPost?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FeedPostUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedPost>(
      id,
      columnValues: columnValues(FeedPost.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedPost]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedPost>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FeedPostUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FeedPostTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedPost>(
      columnValues: columnValues(FeedPost.t.updateTable),
      where: where(FeedPost.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedPost]s in the list and returns the deleted rows.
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
  Future<List<FeedPost>> delete(
    _is.DatabaseSession session,
    List<FeedPost> rows, {
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedPost>(
      rows,
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedPost].
  Future<FeedPost> deleteRow(
    _is.DatabaseSession session,
    FeedPost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedPost>(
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
  Future<List<FeedPost>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedPostTable> where,
    _is.OrderByBuilder<FeedPostTable>? orderBy,
    _is.OrderByListBuilder<FeedPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedPost>(
      where: where(FeedPost.t),
      orderBy: orderBy?.call(FeedPost.t),
      orderByList: orderByList?.call(FeedPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedPostTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FeedPost>(
      where: where?.call(FeedPost.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedPost] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedPostTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedPost>(
      where: where(FeedPost.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
