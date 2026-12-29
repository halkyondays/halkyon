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

/// Somebody on another server the caller blocked.
abstract class FediverseBlock
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FediverseBlock._({
    required this.remote,
    required this.name,
  });

  factory FediverseBlock({
    required String remote,
    required String name,
  }) = _FediverseBlockImpl;

  factory FediverseBlock.fromJson(Map<String, dynamic> jsonSerialization) {
    return FediverseBlock(
      remote: jsonSerialization['remote'] as String,
      name: jsonSerialization['name'] as String,
    );
  }

  /// The address other servers know them by, which names them here.
  String remote;

  /// What people know them by (`@bob@mastodon.example`).
  String name;

  /// Returns a shallow copy of this [FediverseBlock]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FediverseBlock copyWith({
    String? remote,
    String? name,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FediverseBlock',
      'remote': remote,
      'name': name,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FediverseBlock',
      'remote': remote,
      'name': name,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FediverseBlockImpl extends FediverseBlock {
  _FediverseBlockImpl({
    required String remote,
    required String name,
  }) : super._(
         remote: remote,
         name: name,
       );

  /// Returns a shallow copy of this [FediverseBlock]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FediverseBlock copyWith({
    String? remote,
    String? name,
  }) {
    return FediverseBlock(
      remote: remote ?? this.remote,
      name: name ?? this.name,
    );
  }
}
