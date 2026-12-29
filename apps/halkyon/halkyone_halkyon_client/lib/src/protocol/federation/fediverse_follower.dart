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

/// Somebody on another server who follows the caller or studysets of theirs,
/// shown to the caller alone.
abstract class FediverseFollower
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FediverseFollower._({
    required this.remote,
    required this.name,
    this.displayName,
    required this.followsPerson,
    required this.studysets,
  });

  factory FediverseFollower({
    required String remote,
    required String name,
    String? displayName,
    required bool followsPerson,
    required List<String> studysets,
  }) = _FediverseFollowerImpl;

  factory FediverseFollower.fromJson(Map<String, dynamic> jsonSerialization) {
    return FediverseFollower(
      remote: jsonSerialization['remote'] as String,
      name: jsonSerialization['name'] as String,
      displayName: jsonSerialization['displayName'] as String?,
      followsPerson: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['followsPerson'],
      ),
      studysets: _it1aqsy8.Protocol().deserialize<List<String>>(
        jsonSerialization['studysets'],
      ),
    );
  }

  /// The address other servers know them by, which names them here.
  String remote;

  /// What people know them by (`@bob@mastodon.example`).
  String name;

  /// What they call themselves; null for nothing.
  String? displayName;

  /// Whether they follow the caller.
  bool followsPerson;

  /// The titles of the caller's studysets they follow.
  List<String> studysets;

  /// Returns a shallow copy of this [FediverseFollower]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FediverseFollower copyWith({
    String? remote,
    String? name,
    String? displayName,
    bool? followsPerson,
    List<String>? studysets,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FediverseFollower',
      'remote': remote,
      'name': name,
      if (displayName != null) 'displayName': displayName,
      'followsPerson': followsPerson,
      'studysets': studysets.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FediverseFollower',
      'remote': remote,
      'name': name,
      if (displayName != null) 'displayName': displayName,
      'followsPerson': followsPerson,
      'studysets': studysets.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FediverseFollowerImpl extends FediverseFollower {
  _FediverseFollowerImpl({
    required String remote,
    required String name,
    String? displayName,
    required bool followsPerson,
    required List<String> studysets,
  }) : super._(
         remote: remote,
         name: name,
         displayName: displayName,
         followsPerson: followsPerson,
         studysets: studysets,
       );

  /// Returns a shallow copy of this [FediverseFollower]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FediverseFollower copyWith({
    String? remote,
    String? name,
    Object? displayName = _Undefined,
    bool? followsPerson,
    List<String>? studysets,
  }) {
    return FediverseFollower(
      remote: remote ?? this.remote,
      name: name ?? this.name,
      displayName: displayName is String? ? displayName : this.displayName,
      followsPerson: followsPerson ?? this.followsPerson,
      studysets: studysets ?? this.studysets.map((e0) => e0).toList(),
    );
  }
}
