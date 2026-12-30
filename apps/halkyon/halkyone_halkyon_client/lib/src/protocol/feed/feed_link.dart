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

import '../feedback/feedback_person.dart' as _i4q3oto5;

/// Which web page a post the caller is shown is about, for the app to tell
/// whether it is the one they read, without asking about that.
abstract class FeedLink
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedLink._({
    required this.id,
    required this.by,
    this.link,
    this.url,
  });

  factory FeedLink({
    required int id,
    required _i4q3oto5.FeedbackPerson by,
    String? link,
    String? url,
  }) = _FeedLinkImpl;

  factory FeedLink.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedLink(
      id: jsonSerialization['id'] as int,
      by: _it1aqsy8.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
        jsonSerialization['by'],
      ),
      link: jsonSerialization['link'] as String?,
      url: jsonSerialization['url'] as String?,
    );
  }

  /// Names the post, as `FeedItem.id` does.
  int id;

  /// Who wrote it.
  _i4q3oto5.FeedbackPerson by;

  /// What it links to first, and where it is read itself, as an article is.
  String? link;

  String? url;

  /// Returns a shallow copy of this [FeedLink]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedLink copyWith({
    int? id,
    _i4q3oto5.FeedbackPerson? by,
    String? link,
    String? url,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedLink',
      'id': id,
      'by': by.toJson(),
      if (link != null) 'link': link,
      if (url != null) 'url': url,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedLink',
      'id': id,
      'by': by.toJsonForProtocol(),
      if (link != null) 'link': link,
      if (url != null) 'url': url,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedLinkImpl extends FeedLink {
  _FeedLinkImpl({
    required int id,
    required _i4q3oto5.FeedbackPerson by,
    String? link,
    String? url,
  }) : super._(
         id: id,
         by: by,
         link: link,
         url: url,
       );

  /// Returns a shallow copy of this [FeedLink]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedLink copyWith({
    int? id,
    _i4q3oto5.FeedbackPerson? by,
    Object? link = _Undefined,
    Object? url = _Undefined,
  }) {
    return FeedLink(
      id: id ?? this.id,
      by: by ?? this.by.copyWith(),
      link: link is String? ? link : this.link,
      url: url is String? ? url : this.url,
    );
  }
}
