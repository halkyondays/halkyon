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

/// Why a studyset of another instance can't be had; nothing changed.
enum ElsewhereRefusal implements _isc.SerializableModel {
  /// This instance fetches none from others.
  notOffered,

  /// What was given is no studyset's address, there is none, or it isn't
  /// given out (withdrawn, or its author isn't visible).
  notFound,

  /// Its instance doesn't answer now.
  notReached,

  /// The same version holds something else than when it was first fetched.
  changed,

  /// This instance doesn't take it: it can't be read, is too large, or its
  /// licence doesn't allow passing it on.
  notTaken,

  /// The caller asked for more in the last hour than they may.
  tooOften;

  static ElsewhereRefusal fromJson(String name) {
    switch (name) {
      case 'notOffered':
        return ElsewhereRefusal.notOffered;
      case 'notFound':
        return ElsewhereRefusal.notFound;
      case 'notReached':
        return ElsewhereRefusal.notReached;
      case 'changed':
        return ElsewhereRefusal.changed;
      case 'notTaken':
        return ElsewhereRefusal.notTaken;
      case 'tooOften':
        return ElsewhereRefusal.tooOften;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "ElsewhereRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
