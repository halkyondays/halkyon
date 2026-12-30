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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// What the caller answered to a post of another server.
abstract class FeedReply
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedReply._({
    required this.id,
    required this.text,
    required this.to,
    required this.post,
    required this.writtenAt,
  });

  factory FeedReply({
    required _isc.UuidValue id,
    required String text,
    required String to,
    required String post,
    required DateTime writtenAt,
  }) = _FeedReplyImpl;

  factory FeedReply.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedReply(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      text: jsonSerialization['text'] as String,
      to: jsonSerialization['to'] as String,
      post: jsonSerialization['post'] as String,
      writtenAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['writtenAt'],
      ),
    );
  }

  _isc.UuidValue id;

  /// What it says, as plain text.
  String text;

  /// Whom it answers (`@bob@mastodon.example`), and where their post is.
  String to;

  String post;

  /// When it was written, in UTC.
  DateTime writtenAt;

  /// Returns a shallow copy of this [FeedReply]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedReply copyWith({
    _isc.UuidValue? id,
    String? text,
    String? to,
    String? post,
    DateTime? writtenAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedReply',
      'id': id.toJson(),
      'text': text,
      'to': to,
      'post': post,
      'writtenAt': writtenAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedReply',
      'id': id.toJson(),
      'text': text,
      'to': to,
      'post': post,
      'writtenAt': writtenAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FeedReplyImpl extends FeedReply {
  _FeedReplyImpl({
    required _isc.UuidValue id,
    required String text,
    required String to,
    required String post,
    required DateTime writtenAt,
  }) : super._(
         id: id,
         text: text,
         to: to,
         post: post,
         writtenAt: writtenAt,
       );

  /// Returns a shallow copy of this [FeedReply]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedReply copyWith({
    _isc.UuidValue? id,
    String? text,
    String? to,
    String? post,
    DateTime? writtenAt,
  }) {
    return FeedReply(
      id: id ?? this.id,
      text: text ?? this.text,
      to: to ?? this.to,
      post: post ?? this.post,
      writtenAt: writtenAt ?? this.writtenAt,
    );
  }
}
