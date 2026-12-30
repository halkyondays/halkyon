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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../feed/feed_reply.dart' as _i4yrip7g;
import '../feedback/feedback_person.dart' as _i4q3oto5;

/// A reply under a post of another server, by somebody there or here.
abstract class FeedThreadComment
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedThreadComment._({
    this.id,
    required this.by,
    this.to,
    required this.body,
    this.url,
    required this.writtenAt,
    this.mine,
  });

  factory FeedThreadComment({
    int? id,
    required _i4q3oto5.FeedbackPerson by,
    String? to,
    required String body,
    String? url,
    required DateTime writtenAt,
    _i4yrip7g.FeedReply? mine,
  }) = _FeedThreadCommentImpl;

  factory FeedThreadComment.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedThreadComment(
      id: jsonSerialization['id'] as int?,
      by: _it1aqsy8.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
        jsonSerialization['by'],
      ),
      to: jsonSerialization['to'] as String?,
      body: jsonSerialization['body'] as String,
      url: jsonSerialization['url'] as String?,
      writtenAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['writtenAt'],
      ),
      mine: jsonSerialization['mine'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_i4yrip7g.FeedReply>(
              jsonSerialization['mine'],
            ),
    );
  }

  /// Names it, to answer it or block who wrote it; null for one of here.
  int? id;

  _i4q3oto5.FeedbackPerson by;

  /// Whom it answers, where that isn't the post's writer.
  String? to;

  /// Its text: rich text, as its JSON.
  String body;

  /// Where it is read on the web; null for nowhere of its own.
  String? url;

  /// When it was written, in UTC.
  DateTime writtenAt;

  /// The caller's own, which they can take back.
  _i4yrip7g.FeedReply? mine;

  /// Returns a shallow copy of this [FeedThreadComment]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedThreadComment copyWith({
    int? id,
    _i4q3oto5.FeedbackPerson? by,
    String? to,
    String? body,
    String? url,
    DateTime? writtenAt,
    _i4yrip7g.FeedReply? mine = const _UndefinedFeedThreadComment$mine(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedThreadComment',
      if (id != null) 'id': id,
      'by': by.toJson(),
      if (to != null) 'to': to,
      'body': body,
      if (url != null) 'url': url,
      'writtenAt': writtenAt.toJson(),
      if (mine != null) 'mine': mine?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedThreadComment',
      if (id != null) 'id': id,
      'by': by.toJsonForProtocol(),
      if (to != null) 'to': to,
      'body': body,
      if (url != null) 'url': url,
      'writtenAt': writtenAt.toJson(),
      if (mine != null) 'mine': mine?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedFeedThreadComment$mine extends _isc.UndefinedSentinel
    implements _i4yrip7g.FeedReply {
  const _UndefinedFeedThreadComment$mine();
}

class _FeedThreadCommentImpl extends FeedThreadComment {
  _FeedThreadCommentImpl({
    int? id,
    required _i4q3oto5.FeedbackPerson by,
    String? to,
    required String body,
    String? url,
    required DateTime writtenAt,
    _i4yrip7g.FeedReply? mine,
  }) : super._(
         id: id,
         by: by,
         to: to,
         body: body,
         url: url,
         writtenAt: writtenAt,
         mine: mine,
       );

  /// Returns a shallow copy of this [FeedThreadComment]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedThreadComment copyWith({
    Object? id = _Undefined,
    _i4q3oto5.FeedbackPerson? by,
    Object? to = _Undefined,
    String? body,
    Object? url = _Undefined,
    DateTime? writtenAt,
    _i4yrip7g.FeedReply? mine = const _UndefinedFeedThreadComment$mine(),
  }) {
    return FeedThreadComment(
      id: id is int? ? id : this.id,
      by: by ?? this.by.copyWith(),
      to: to is String? ? to : this.to,
      body: body ?? this.body,
      url: url is String? ? url : this.url,
      writtenAt: writtenAt ?? this.writtenAt,
      mine: mine is _isc.UndefinedSentinel ? this.mine?.copyWith() : mine,
    );
  }
}
