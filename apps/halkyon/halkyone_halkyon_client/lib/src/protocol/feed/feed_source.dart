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

/// Somebody or something the caller follows.
abstract class FeedSource
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedSource._({
    required this.source,
    required this.kind,
    required this.name,
    this.displayName,
    this.url,
    required this.here,
    required this.accepted,
    bool? notifies,
  }) : notifies = notifies ?? false;

  factory FeedSource({
    required String source,
    required String kind,
    required String name,
    String? displayName,
    String? url,
    required bool here,
    required bool accepted,
    bool? notifies,
  }) = _FeedSourceImpl;

  factory FeedSource.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedSource(
      source: jsonSerialization['source'] as String,
      kind: jsonSerialization['kind'] as String,
      name: jsonSerialization['name'] as String,
      displayName: jsonSerialization['displayName'] as String?,
      url: jsonSerialization['url'] as String?,
      here: _isc.BoolJsonExtension.fromJson(jsonSerialization['here']),
      accepted: _isc.BoolJsonExtension.fromJson(jsonSerialization['accepted']),
      notifies: jsonSerialization['notifies'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['notifies']),
    );
  }

  /// The address other servers know them by, which names them here.
  String source;

  /// `person`, `studyset`, or `group` for a community elsewhere.
  String kind;

  /// What people know them by (`@bob@mastodon.example`).
  String name;

  /// What they call themselves; null for nothing.
  String? displayName;

  /// Where people read about them.
  String? url;

  /// Whether they are on this instance.
  bool here;

  /// Whether they agreed; one elsewhere may take a while, or never do.
  bool accepted;

  /// Whether the caller wants to be notified of what comes from there.
  bool notifies;

  /// Returns a shallow copy of this [FeedSource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedSource copyWith({
    String? source,
    String? kind,
    String? name,
    String? displayName,
    String? url,
    bool? here,
    bool? accepted,
    bool? notifies,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedSource',
      'source': source,
      'kind': kind,
      'name': name,
      if (displayName != null) 'displayName': displayName,
      if (url != null) 'url': url,
      'here': here,
      'accepted': accepted,
      'notifies': notifies,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedSource',
      'source': source,
      'kind': kind,
      'name': name,
      if (displayName != null) 'displayName': displayName,
      if (url != null) 'url': url,
      'here': here,
      'accepted': accepted,
      'notifies': notifies,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedSourceImpl extends FeedSource {
  _FeedSourceImpl({
    required String source,
    required String kind,
    required String name,
    String? displayName,
    String? url,
    required bool here,
    required bool accepted,
    bool? notifies,
  }) : super._(
         source: source,
         kind: kind,
         name: name,
         displayName: displayName,
         url: url,
         here: here,
         accepted: accepted,
         notifies: notifies,
       );

  /// Returns a shallow copy of this [FeedSource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedSource copyWith({
    String? source,
    String? kind,
    String? name,
    Object? displayName = _Undefined,
    Object? url = _Undefined,
    bool? here,
    bool? accepted,
    bool? notifies,
  }) {
    return FeedSource(
      source: source ?? this.source,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      displayName: displayName is String? ? displayName : this.displayName,
      url: url is String? ? url : this.url,
      here: here ?? this.here,
      accepted: accepted ?? this.accepted,
      notifies: notifies ?? this.notifies,
    );
  }
}
