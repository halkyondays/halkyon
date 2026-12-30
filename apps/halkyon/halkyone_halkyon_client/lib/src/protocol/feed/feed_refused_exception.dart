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

import '../feed/feed_refusal.dart' as _it52kpr6;

/// Somebody can't be followed; nothing changed.
abstract class FeedRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  FeedRefusedException._({required this.reason});

  factory FeedRefusedException({required _it52kpr6.FeedRefusal reason}) =
      _FeedRefusedExceptionImpl;

  factory FeedRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return FeedRefusedException(
      reason: _it52kpr6.FeedRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why.
  _it52kpr6.FeedRefusal reason;

  /// Returns a shallow copy of this [FeedRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedRefusedException copyWith({_it52kpr6.FeedRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'FeedRefusedException(reason: $reason)';
  }
}

class _FeedRefusedExceptionImpl extends FeedRefusedException {
  _FeedRefusedExceptionImpl({required _it52kpr6.FeedRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [FeedRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedRefusedException copyWith({_it52kpr6.FeedRefusal? reason}) {
    return FeedRefusedException(reason: reason ?? this.reason);
  }
}
