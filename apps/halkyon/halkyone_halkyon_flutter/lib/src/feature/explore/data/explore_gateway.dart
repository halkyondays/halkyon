import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// The instance couldn't be reached: no connection, or no answer in time.
final class const InstanceUnreachable() implements Exception;

/// The instance answered, with an error: it couldn't give out what was
/// asked.
final class const InstanceFailed() implements Exception;

/// Why a studyset can't be had by its address, or one of another instance
/// can't be had now.
enum FindProblem() {
  /// The person's instance gets none from others.
  notOffered,

  /// Nothing is there, or its author doesn't give it out.
  notFound,

  /// Its instance doesn't answer now.
  notReached,

  /// It holds something else than when the person's instance first had it.
  changed,

  /// The person's instance doesn't take it: too large, unreadable, or its
  /// licence doesn't allow it.
  notTaken,

  /// The person looked for too many in the last hour.
  tooOften,
}

/// A studyset can't be had; nothing changed.
final class const FindRefused(final FindProblem problem) implements Exception;

/// The boundary to Explore on the instance, which says what failed as
/// [InstanceUnreachable], [InstanceFailed] or, of a studyset of another
/// instance, [FindRefused]. Tests replace it with a fake.
abstract interface class ExploreGateway() {
  /// How many studysets a page holds at most: a shorter one is the last.
  int get pageSize;

  /// A page of published studysets answering [filter], the newest release
  /// first, [offset] of them skipped.
  Future<List<ExploreStudyset>> list(ExploreFilter filter, {int offset = 0});

  /// The index that finds studysets of other instances
  /// (`index.example.org`); null where the instance asks none.
  Future<String?> index();

  /// Some of the studysets of other instances answering [filter] that the
  /// [index] knows, from [offset] on, without their descriptions, and where
  /// the next ones begin, null for no more. [find] has each whole. Throws a
  /// [FindRefused].
  Future<({List<ExploreStudyset> page, int? next})> searchElsewhere(
    ExploreFilter filter, {
    int offset = 0,
  });

  /// The licences the latest releases of what Explore lists have, each
  /// once, in order (the developer's decision of 17 Nov 2026).
  Future<List<String>> licenses();

  /// The published studysets [publicIds] as listed now, those withdrawn
  /// left out.
  Future<List<ExploreStudyset>> entries(List<String> publicIds);

  /// The published studyset at [address] (`halkyon.li/s/japanese-x7k2`, or
  /// its page's), on the person's instance or another; the whole one for the
  /// address of one inside it. [fresh] has its instance asked again unless
  /// that was a moment ago. Throws a [FindRefused].
  Future<ExploreStudyset> find(String address, {bool fresh = true});

  /// Every release of the published studyset [publicId], the newest
  /// first; none from an instance before it could list them.
  Future<List<ExploreRelease>> releasesOf(String publicId);

  /// Release [version] of the published studyset [publicId], else its
  /// latest, telling [onFetched] how many of its files are here so far: a
  /// large release comes in parts.
  Future<PublishedRelease> release(
    String publicId, {
    int? version,
    void Function(int fetched, int total)? onFetched,
  });

  /// The file [sha256] of release [version] of [publicId].
  Future<Uint8List> file(String publicId, int version, String sha256);

  /// The files of the latest releases on Explore whose SHA-256 starts with
  /// [prefix], five lowercase hexadecimal characters (Halkyon's ADR 0048,
  /// D9).
  Future<List<PublishedFileOnExplore>> filesWithPrefix(String prefix);
}
