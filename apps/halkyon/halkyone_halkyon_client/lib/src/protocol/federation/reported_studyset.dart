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

/// A studyset another server reported, or a release of it, or what was
/// written in a discussion of it.
abstract class ReportedStudyset
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ReportedStudyset._({
    required this.title,
    this.version,
    this.pageUrl,
  });

  factory ReportedStudyset({
    required String title,
    int? version,
    String? pageUrl,
  }) = _ReportedStudysetImpl;

  factory ReportedStudyset.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReportedStudyset(
      title: jsonSerialization['title'] as String,
      version: jsonSerialization['version'] as int?,
      pageUrl: jsonSerialization['pageUrl'] as String?,
    );
  }

  /// Its title, or how what was written begins.
  String title;

  /// Which release's post; null for anything else.
  int? version;

  /// Its page; null while nobody may see it.
  String? pageUrl;

  /// Returns a shallow copy of this [ReportedStudyset]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReportedStudyset copyWith({
    String? title,
    int? version,
    String? pageUrl,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReportedStudyset',
      'title': title,
      if (version != null) 'version': version,
      if (pageUrl != null) 'pageUrl': pageUrl,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReportedStudyset',
      'title': title,
      if (version != null) 'version': version,
      if (pageUrl != null) 'pageUrl': pageUrl,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReportedStudysetImpl extends ReportedStudyset {
  _ReportedStudysetImpl({
    required String title,
    int? version,
    String? pageUrl,
  }) : super._(
         title: title,
         version: version,
         pageUrl: pageUrl,
       );

  /// Returns a shallow copy of this [ReportedStudyset]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReportedStudyset copyWith({
    String? title,
    Object? version = _Undefined,
    Object? pageUrl = _Undefined,
  }) {
    return ReportedStudyset(
      title: title ?? this.title,
      version: version is int? ? version : this.version,
      pageUrl: pageUrl is String? ? pageUrl : this.pageUrl,
    );
  }
}
