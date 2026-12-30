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

import '../feedback/feedback_refusal.dart' as _idg9vlx2;

/// Nothing was written to an author on another instance.
abstract class FeedbackRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  FeedbackRefusedException._({required this.reason});

  factory FeedbackRefusedException({
    required _idg9vlx2.FeedbackRefusal reason,
  }) = _FeedbackRefusedExceptionImpl;

  factory FeedbackRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return FeedbackRefusedException(
      reason: _idg9vlx2.FeedbackRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why.
  _idg9vlx2.FeedbackRefusal reason;

  /// Returns a shallow copy of this [FeedbackRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedbackRefusedException copyWith({_idg9vlx2.FeedbackRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'FeedbackRefusedException(reason: $reason)';
  }
}

class _FeedbackRefusedExceptionImpl extends FeedbackRefusedException {
  _FeedbackRefusedExceptionImpl({required _idg9vlx2.FeedbackRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [FeedbackRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedbackRefusedException copyWith({_idg9vlx2.FeedbackRefusal? reason}) {
    return FeedbackRefusedException(reason: reason ?? this.reason);
  }
}
