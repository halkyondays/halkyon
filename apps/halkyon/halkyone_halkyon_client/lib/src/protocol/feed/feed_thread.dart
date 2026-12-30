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

import '../feed/feed_item.dart' as _iuwzm5n6;
import '../feed/feed_thread_comment.dart' as _i7mksp2n;

/// A post of another server with what was replied to it.
abstract class FeedThread
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedThread._({
    required this.post,
    required this.comments,
  });

  factory FeedThread({
    required _iuwzm5n6.FeedItem post,
    required List<_i7mksp2n.FeedThreadComment> comments,
  }) = _FeedThreadImpl;

  factory FeedThread.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedThread(
      post: _it1aqsy8.Protocol().deserialize<_iuwzm5n6.FeedItem>(
        jsonSerialization['post'],
      ),
      comments: _it1aqsy8.Protocol()
          .deserialize<List<_i7mksp2n.FeedThreadComment>>(
            jsonSerialization['comments'],
          ),
    );
  }

  _iuwzm5n6.FeedItem post;

  /// The oldest first, whomever they answer.
  List<_i7mksp2n.FeedThreadComment> comments;

  /// Returns a shallow copy of this [FeedThread]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedThread copyWith({
    _iuwzm5n6.FeedItem? post,
    List<_i7mksp2n.FeedThreadComment>? comments,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedThread',
      'post': post.toJson(),
      'comments': comments.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedThread',
      'post': post.toJsonForProtocol(),
      'comments': comments.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FeedThreadImpl extends FeedThread {
  _FeedThreadImpl({
    required _iuwzm5n6.FeedItem post,
    required List<_i7mksp2n.FeedThreadComment> comments,
  }) : super._(
         post: post,
         comments: comments,
       );

  /// Returns a shallow copy of this [FeedThread]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedThread copyWith({
    _iuwzm5n6.FeedItem? post,
    List<_i7mksp2n.FeedThreadComment>? comments,
  }) {
    return FeedThread(
      post: post ?? this.post.copyWith(),
      comments: comments ?? this.comments.map((e0) => e0.copyWith()).toList(),
    );
  }
}
