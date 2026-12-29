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

import '../federation/reported_studyset.dart' as _i5wyot6a;

/// What another server reported of somebody here, as an operator reads it.
abstract class FederationReportView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FederationReportView._({
    required this.id,
    required this.receivedAt,
    required this.host,
    required this.text,
    required this.account,
    this.handle,
    required this.about,
  });

  factory FederationReportView({
    required int id,
    required DateTime receivedAt,
    required String host,
    required String text,
    required _isc.UuidValue account,
    String? handle,
    required List<_i5wyot6a.ReportedStudyset> about,
  }) = _FederationReportViewImpl;

  factory FederationReportView.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return FederationReportView(
      id: jsonSerialization['id'] as int,
      receivedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['receivedAt'],
      ),
      host: jsonSerialization['host'] as String,
      text: jsonSerialization['text'] as String,
      account: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      handle: jsonSerialization['handle'] as String?,
      about: _it1aqsy8.Protocol().deserialize<List<_i5wyot6a.ReportedStudyset>>(
        jsonSerialization['about'],
      ),
    );
  }

  int id;

  /// When it came, in UTC.
  DateTime receivedAt;

  /// The server it came from.
  String host;

  /// Why, as plain text, in the words of whoever reported it.
  String text;

  /// Who is reported, by their account and their handle.
  _isc.UuidValue account;

  String? handle;

  /// Which of their studysets, and which releases of them; empty where only
  /// they themselves are.
  List<_i5wyot6a.ReportedStudyset> about;

  /// Returns a shallow copy of this [FederationReportView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FederationReportView copyWith({
    int? id,
    DateTime? receivedAt,
    String? host,
    String? text,
    _isc.UuidValue? account,
    String? handle,
    List<_i5wyot6a.ReportedStudyset>? about,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FederationReportView',
      'id': id,
      'receivedAt': receivedAt.toJson(),
      'host': host,
      'text': text,
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'about': about.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FederationReportView',
      'id': id,
      'receivedAt': receivedAt.toJson(),
      'host': host,
      'text': text,
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'about': about.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FederationReportViewImpl extends FederationReportView {
  _FederationReportViewImpl({
    required int id,
    required DateTime receivedAt,
    required String host,
    required String text,
    required _isc.UuidValue account,
    String? handle,
    required List<_i5wyot6a.ReportedStudyset> about,
  }) : super._(
         id: id,
         receivedAt: receivedAt,
         host: host,
         text: text,
         account: account,
         handle: handle,
         about: about,
       );

  /// Returns a shallow copy of this [FederationReportView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FederationReportView copyWith({
    int? id,
    DateTime? receivedAt,
    String? host,
    String? text,
    _isc.UuidValue? account,
    Object? handle = _Undefined,
    List<_i5wyot6a.ReportedStudyset>? about,
  }) {
    return FederationReportView(
      id: id ?? this.id,
      receivedAt: receivedAt ?? this.receivedAt,
      host: host ?? this.host,
      text: text ?? this.text,
      account: account ?? this.account,
      handle: handle is String? ? handle : this.handle,
      about: about ?? this.about.map((e0) => e0.copyWith()).toList(),
    );
  }
}
