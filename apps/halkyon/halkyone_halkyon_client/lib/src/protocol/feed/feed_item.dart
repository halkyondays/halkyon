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

/// Something the caller is shown by whom and what they follow.
abstract class FeedItem
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedItem._({
    required this.id,
    required this.kind,
    this.by,
    required this.through,
    this.title,
    required this.body,
    this.url,
    this.link,
    this.studysetAddress,
    this.publicId,
    this.studysetTitle,
    this.questionId,
    this.version,
    required this.writtenAt,
    required this.replies,
  });

  factory FeedItem({
    required int id,
    required String kind,
    _i4q3oto5.FeedbackPerson? by,
    required List<String> through,
    String? title,
    required String body,
    String? url,
    String? link,
    String? studysetAddress,
    _isc.UuidValue? publicId,
    String? studysetTitle,
    _isc.UuidValue? questionId,
    int? version,
    required DateTime writtenAt,
    required List<_i4yrip7g.FeedReply> replies,
  }) = _FeedItemImpl;

  factory FeedItem.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedItem(
      id: jsonSerialization['id'] as int,
      kind: jsonSerialization['kind'] as String,
      by: jsonSerialization['by'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
              jsonSerialization['by'],
            ),
      through: _it1aqsy8.Protocol().deserialize<List<String>>(
        jsonSerialization['through'],
      ),
      title: jsonSerialization['title'] as String?,
      body: jsonSerialization['body'] as String,
      url: jsonSerialization['url'] as String?,
      link: jsonSerialization['link'] as String?,
      studysetAddress: jsonSerialization['studysetAddress'] as String?,
      publicId: jsonSerialization['publicId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['publicId']),
      studysetTitle: jsonSerialization['studysetTitle'] as String?,
      questionId: jsonSerialization['questionId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(
              jsonSerialization['questionId'],
            ),
      version: jsonSerialization['version'] as int?,
      writtenAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['writtenAt'],
      ),
      replies: _it1aqsy8.Protocol().deserialize<List<_i4yrip7g.FeedReply>>(
        jsonSerialization['replies'],
      ),
    );
  }

  /// Names it for the caller.
  int id;

  /// `question` or `release` here, or `post` of another server.
  String kind;

  /// Who wrote it.
  _i4q3oto5.FeedbackPerson? by;

  /// The names of those followed that passed it on, but for who wrote it.
  List<String> through;

  String? title;

  /// Its text: rich text, as its JSON; empty for none.
  String body;

  /// Where a post of another server is read there.
  String? url;

  /// What a post links to first, such as an article.
  String? link;

  /// Where the studyset is that a post links to (`halkyon.li/s/japanese-x7k2`),
  /// for `explore.find`; null for none, and where this instance gets none
  /// from others.
  String? studysetAddress;

  /// The published studyset a question or a release here is of, its title,
  /// and which question or release.
  _isc.UuidValue? publicId;

  String? studysetTitle;

  _isc.UuidValue? questionId;

  int? version;

  /// When it was written, in UTC.
  DateTime writtenAt;

  /// What the caller answered to a post of another server, the oldest first.
  List<_i4yrip7g.FeedReply> replies;

  /// Returns a shallow copy of this [FeedItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedItem copyWith({
    int? id,
    String? kind,
    _i4q3oto5.FeedbackPerson? by = const _UndefinedFeedItem$by(),
    List<String>? through,
    String? title,
    String? body,
    String? url,
    String? link,
    String? studysetAddress,
    _isc.UuidValue? publicId = const _isc.$UndefinedUuidValue(),
    String? studysetTitle,
    _isc.UuidValue? questionId = const _isc.$UndefinedUuidValue(),
    int? version,
    DateTime? writtenAt,
    List<_i4yrip7g.FeedReply>? replies,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedItem',
      'id': id,
      'kind': kind,
      if (by != null) 'by': by?.toJson(),
      'through': through.toJson(),
      if (title != null) 'title': title,
      'body': body,
      if (url != null) 'url': url,
      if (link != null) 'link': link,
      if (studysetAddress != null) 'studysetAddress': studysetAddress,
      if (publicId != null) 'publicId': publicId?.toJson(),
      if (studysetTitle != null) 'studysetTitle': studysetTitle,
      if (questionId != null) 'questionId': questionId?.toJson(),
      if (version != null) 'version': version,
      'writtenAt': writtenAt.toJson(),
      'replies': replies.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedItem',
      'id': id,
      'kind': kind,
      if (by != null) 'by': by?.toJsonForProtocol(),
      'through': through.toJson(),
      if (title != null) 'title': title,
      'body': body,
      if (url != null) 'url': url,
      if (link != null) 'link': link,
      if (studysetAddress != null) 'studysetAddress': studysetAddress,
      if (publicId != null) 'publicId': publicId?.toJson(),
      if (studysetTitle != null) 'studysetTitle': studysetTitle,
      if (questionId != null) 'questionId': questionId?.toJson(),
      if (version != null) 'version': version,
      'writtenAt': writtenAt.toJson(),
      'replies': replies.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedFeedItem$by extends _isc.UndefinedSentinel
    implements _i4q3oto5.FeedbackPerson {
  const _UndefinedFeedItem$by();
}

class _FeedItemImpl extends FeedItem {
  _FeedItemImpl({
    required int id,
    required String kind,
    _i4q3oto5.FeedbackPerson? by,
    required List<String> through,
    String? title,
    required String body,
    String? url,
    String? link,
    String? studysetAddress,
    _isc.UuidValue? publicId,
    String? studysetTitle,
    _isc.UuidValue? questionId,
    int? version,
    required DateTime writtenAt,
    required List<_i4yrip7g.FeedReply> replies,
  }) : super._(
         id: id,
         kind: kind,
         by: by,
         through: through,
         title: title,
         body: body,
         url: url,
         link: link,
         studysetAddress: studysetAddress,
         publicId: publicId,
         studysetTitle: studysetTitle,
         questionId: questionId,
         version: version,
         writtenAt: writtenAt,
         replies: replies,
       );

  /// Returns a shallow copy of this [FeedItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedItem copyWith({
    int? id,
    String? kind,
    _i4q3oto5.FeedbackPerson? by = const _UndefinedFeedItem$by(),
    List<String>? through,
    Object? title = _Undefined,
    String? body,
    Object? url = _Undefined,
    Object? link = _Undefined,
    Object? studysetAddress = _Undefined,
    _isc.UuidValue? publicId = const _isc.$UndefinedUuidValue(),
    Object? studysetTitle = _Undefined,
    _isc.UuidValue? questionId = const _isc.$UndefinedUuidValue(),
    Object? version = _Undefined,
    DateTime? writtenAt,
    List<_i4yrip7g.FeedReply>? replies,
  }) {
    return FeedItem(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      by: by is _isc.UndefinedSentinel ? this.by?.copyWith() : by,
      through: through ?? this.through.map((e0) => e0).toList(),
      title: title is String? ? title : this.title,
      body: body ?? this.body,
      url: url is String? ? url : this.url,
      link: link is String? ? link : this.link,
      studysetAddress: studysetAddress is String?
          ? studysetAddress
          : this.studysetAddress,
      publicId: publicId is _isc.UndefinedSentinel ? this.publicId : publicId,
      studysetTitle: studysetTitle is String?
          ? studysetTitle
          : this.studysetTitle,
      questionId: questionId is _isc.UndefinedSentinel
          ? this.questionId
          : questionId,
      version: version is int? ? version : this.version,
      writtenAt: writtenAt ?? this.writtenAt,
      replies: replies ?? this.replies.map((e0) => e0.copyWith()).toList(),
    );
  }
}
