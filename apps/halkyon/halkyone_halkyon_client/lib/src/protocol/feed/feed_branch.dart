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

/// A studyset inside one the caller follows.
abstract class FeedBranch
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedBranch._({
    required this.topic,
    required this.title,
    required this.depth,
    required this.shown,
  });

  factory FeedBranch({
    required String topic,
    required String title,
    required int depth,
    required bool shown,
  }) = _FeedBranchImpl;

  factory FeedBranch.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedBranch(
      topic: jsonSerialization['topic'] as String,
      title: jsonSerialization['title'] as String,
      depth: jsonSerialization['depth'] as int,
      shown: _isc.BoolJsonExtension.fromJson(jsonSerialization['shown']),
    );
  }

  /// The address other servers know it by, which names it here.
  String topic;

  String title;

  /// How deep it is: 1 right inside the one followed.
  int depth;

  /// Whether its questions are shown to the caller.
  bool shown;

  /// Returns a shallow copy of this [FeedBranch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedBranch copyWith({
    String? topic,
    String? title,
    int? depth,
    bool? shown,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedBranch',
      'topic': topic,
      'title': title,
      'depth': depth,
      'shown': shown,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedBranch',
      'topic': topic,
      'title': title,
      'depth': depth,
      'shown': shown,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FeedBranchImpl extends FeedBranch {
  _FeedBranchImpl({
    required String topic,
    required String title,
    required int depth,
    required bool shown,
  }) : super._(
         topic: topic,
         title: title,
         depth: depth,
         shown: shown,
       );

  /// Returns a shallow copy of this [FeedBranch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedBranch copyWith({
    String? topic,
    String? title,
    int? depth,
    bool? shown,
  }) {
    return FeedBranch(
      topic: topic ?? this.topic,
      title: title ?? this.title,
      depth: depth ?? this.depth,
      shown: shown ?? this.shown,
    );
  }
}
