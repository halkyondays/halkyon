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

/// Why somebody can't be followed; nothing changed.
enum FeedRefusal implements _isc.SerializableModel {
  /// The instance doesn't federate.
  notOffered,

  /// The caller isn't visible in the fediverse, where whom they follow has to
  /// see who follows.
  notVisible,

  /// Nobody is found there, or nobody who can be followed.
  notFound,

  /// Their server doesn't answer now.
  notReached,

  /// It is the caller, or a studyset of theirs.
  own,

  /// The caller follows as many as they may.
  tooMany,

  /// The caller looked for more in the last hour than they may.
  tooOften;

  static FeedRefusal fromJson(String name) {
    switch (name) {
      case 'notOffered':
        return FeedRefusal.notOffered;
      case 'notVisible':
        return FeedRefusal.notVisible;
      case 'notFound':
        return FeedRefusal.notFound;
      case 'notReached':
        return FeedRefusal.notReached;
      case 'own':
        return FeedRefusal.own;
      case 'tooMany':
        return FeedRefusal.tooMany;
      case 'tooOften':
        return FeedRefusal.tooOften;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "FeedRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
