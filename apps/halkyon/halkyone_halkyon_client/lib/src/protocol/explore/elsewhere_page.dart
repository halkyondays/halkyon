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

import '../explore/explore_entry.dart' as _io2uzu5a;

/// Some of the published studysets of other instances that an index lists.
abstract class ElsewherePage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ElsewherePage._({
    required this.studysets,
    this.next,
  });

  factory ElsewherePage({
    required List<_io2uzu5a.ExploreEntry> studysets,
    int? next,
  }) = _ElsewherePageImpl;

  factory ElsewherePage.fromJson(Map<String, dynamic> jsonSerialization) {
    return ElsewherePage(
      studysets: _it1aqsy8.Protocol().deserialize<List<_io2uzu5a.ExploreEntry>>(
        jsonSerialization['studysets'],
      ),
      next: jsonSerialization['next'] as int?,
    );
  }

  /// Without their descriptions, which `find` gives with the rest.
  List<_io2uzu5a.ExploreEntry> studysets;

  /// The offset the next ones are at; null for no more.
  int? next;

  /// Returns a shallow copy of this [ElsewherePage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ElsewherePage copyWith({
    List<_io2uzu5a.ExploreEntry>? studysets,
    int? next,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ElsewherePage',
      'studysets': studysets.toJson(valueToJson: (v) => v.toJson()),
      if (next != null) 'next': next,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ElsewherePage',
      'studysets': studysets.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (next != null) 'next': next,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ElsewherePageImpl extends ElsewherePage {
  _ElsewherePageImpl({
    required List<_io2uzu5a.ExploreEntry> studysets,
    int? next,
  }) : super._(
         studysets: studysets,
         next: next,
       );

  /// Returns a shallow copy of this [ElsewherePage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ElsewherePage copyWith({
    List<_io2uzu5a.ExploreEntry>? studysets,
    Object? next = _Undefined,
  }) {
    return ElsewherePage(
      studysets:
          studysets ?? this.studysets.map((e0) => e0.copyWith()).toList(),
      next: next is int? ? next : this.next,
    );
  }
}
