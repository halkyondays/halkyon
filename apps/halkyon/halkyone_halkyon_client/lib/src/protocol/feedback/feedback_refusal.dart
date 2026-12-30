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

/// Why nothing was written to an author on another instance; nothing changed.
enum FeedbackRefusal implements _isc.SerializableModel {
  /// The instance doesn't federate, or asks no other for studysets.
  notOffered,

  /// The caller isn't visible in the fediverse, where whom they write to has
  /// to see who writes.
  notVisible,

  /// The studyset isn't published there any more, its author can't be written
  /// to, or its licence allows no changed version.
  notFound,

  /// Their server doesn't answer now.
  notReached,

  /// It says more than can be sent.
  tooLong,

  /// The caller replied as often in this thread as they may.
  tooMany,

  /// The caller wrote more in the last hour than they may.
  tooOften;

  static FeedbackRefusal fromJson(String name) {
    switch (name) {
      case 'notOffered':
        return FeedbackRefusal.notOffered;
      case 'notVisible':
        return FeedbackRefusal.notVisible;
      case 'notFound':
        return FeedbackRefusal.notFound;
      case 'notReached':
        return FeedbackRefusal.notReached;
      case 'tooLong':
        return FeedbackRefusal.tooLong;
      case 'tooMany':
        return FeedbackRefusal.tooMany;
      case 'tooOften':
        return FeedbackRefusal.tooOften;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "FeedbackRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
