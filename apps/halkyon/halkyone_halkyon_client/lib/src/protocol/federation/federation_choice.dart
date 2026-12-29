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

/// Whether a person and their published studysets can be followed from other
/// servers (ADR 0050), as their settings show it.
abstract class FederationChoice
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FederationChoice._({
    required this.offered,
    required this.isOn,
    this.address,
  });

  factory FederationChoice({
    required bool offered,
    required bool isOn,
    String? address,
  }) = _FederationChoiceImpl;

  factory FederationChoice.fromJson(Map<String, dynamic> jsonSerialization) {
    return FederationChoice(
      offered: _isc.BoolJsonExtension.fromJson(jsonSerialization['offered']),
      isOn: _isc.BoolJsonExtension.fromJson(jsonSerialization['isOn']),
      address: jsonSerialization['address'] as String?,
    );
  }

  /// Whether this instance federates at all, as its operator decides.
  bool offered;

  /// Whether the person switched it on.
  bool isOn;

  /// What others find them by (`@ada@halkyon.li`); null without a profile.
  String? address;

  /// Returns a shallow copy of this [FederationChoice]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FederationChoice copyWith({
    bool? offered,
    bool? isOn,
    String? address,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FederationChoice',
      'offered': offered,
      'isOn': isOn,
      if (address != null) 'address': address,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FederationChoice',
      'offered': offered,
      'isOn': isOn,
      if (address != null) 'address': address,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FederationChoiceImpl extends FederationChoice {
  _FederationChoiceImpl({
    required bool offered,
    required bool isOn,
    String? address,
  }) : super._(
         offered: offered,
         isOn: isOn,
         address: address,
       );

  /// Returns a shallow copy of this [FederationChoice]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FederationChoice copyWith({
    bool? offered,
    bool? isOn,
    Object? address = _Undefined,
  }) {
    return FederationChoice(
      offered: offered ?? this.offered,
      isOn: isOn ?? this.isOn,
      address: address is String? ? address : this.address,
    );
  }
}
