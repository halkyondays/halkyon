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

/// Some of what the caller is shown, the latest first.
abstract class FeedPage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedPage._({
    required this.items,
    this.next,
  });

  factory FeedPage({
    required List<_iuwzm5n6.FeedItem> items,
    String? next,
  }) = _FeedPageImpl;

  factory FeedPage.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedPage(
      items: _it1aqsy8.Protocol().deserialize<List<_iuwzm5n6.FeedItem>>(
        jsonSerialization['items'],
      ),
      next: jsonSerialization['next'] as String?,
    );
  }

  List<_iuwzm5n6.FeedItem> items;

  /// What names where the next ones begin; null for no more.
  String? next;

  /// Returns a shallow copy of this [FeedPage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedPage copyWith({
    List<_iuwzm5n6.FeedItem>? items,
    String? next,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedPage',
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      if (next != null) 'next': next,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedPage',
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (next != null) 'next': next,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedPageImpl extends FeedPage {
  _FeedPageImpl({
    required List<_iuwzm5n6.FeedItem> items,
    String? next,
  }) : super._(
         items: items,
         next: next,
       );

  /// Returns a shallow copy of this [FeedPage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedPage copyWith({
    List<_iuwzm5n6.FeedItem>? items,
    Object? next = _Undefined,
  }) {
    return FeedPage(
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      next: next is String? ? next : this.next,
    );
  }
}
