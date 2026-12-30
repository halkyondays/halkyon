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

import '../distribution/elsewhere_refusal.dart' as _iah4sor1;

/// A studyset of another instance can't be had; nothing changed.
abstract class ElsewhereRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  ElsewhereRefusedException._({required this.reason});

  factory ElsewhereRefusedException({
    required _iah4sor1.ElsewhereRefusal reason,
  }) = _ElsewhereRefusedExceptionImpl;

  factory ElsewhereRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ElsewhereRefusedException(
      reason: _iah4sor1.ElsewhereRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why.
  _iah4sor1.ElsewhereRefusal reason;

  /// Returns a shallow copy of this [ElsewhereRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ElsewhereRefusedException copyWith({_iah4sor1.ElsewhereRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ElsewhereRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ElsewhereRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'ElsewhereRefusedException(reason: $reason)';
  }
}

class _ElsewhereRefusedExceptionImpl extends ElsewhereRefusedException {
  _ElsewhereRefusedExceptionImpl({required _iah4sor1.ElsewhereRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [ElsewhereRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ElsewhereRefusedException copyWith({_iah4sor1.ElsewhereRefusal? reason}) {
    return ElsewhereRefusedException(reason: reason ?? this.reason);
  }
}
