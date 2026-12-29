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

/// What the operator's row for the fediverse says.
abstract class FederationOverview
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FederationOverview._({
    required this.federates,
    required this.reports,
    required this.blockedServers,
  });

  factory FederationOverview({
    required bool federates,
    required int reports,
    required int blockedServers,
  }) = _FederationOverviewImpl;

  factory FederationOverview.fromJson(Map<String, dynamic> jsonSerialization) {
    return FederationOverview(
      federates: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['federates'],
      ),
      reports: jsonSerialization['reports'] as int,
      blockedServers: jsonSerialization['blockedServers'] as int,
    );
  }

  /// Whether the instance federates (`FEDERATION`).
  bool federates;

  /// How many reports wait for an operator.
  int reports;

  /// How many servers are blocked.
  int blockedServers;

  /// Returns a shallow copy of this [FederationOverview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FederationOverview copyWith({
    bool? federates,
    int? reports,
    int? blockedServers,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FederationOverview',
      'federates': federates,
      'reports': reports,
      'blockedServers': blockedServers,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FederationOverview',
      'federates': federates,
      'reports': reports,
      'blockedServers': blockedServers,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FederationOverviewImpl extends FederationOverview {
  _FederationOverviewImpl({
    required bool federates,
    required int reports,
    required int blockedServers,
  }) : super._(
         federates: federates,
         reports: reports,
         blockedServers: blockedServers,
       );

  /// Returns a shallow copy of this [FederationOverview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FederationOverview copyWith({
    bool? federates,
    int? reports,
    int? blockedServers,
  }) {
    return FederationOverview(
      federates: federates ?? this.federates,
      reports: reports ?? this.reports,
      blockedServers: blockedServers ?? this.blockedServers,
    );
  }
}
