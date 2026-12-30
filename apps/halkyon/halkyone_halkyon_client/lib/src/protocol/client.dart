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
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;

import 'package:halkyone_base_client/halkyone_base_client.dart' as _i4gzqx1y;
import 'package:halkyone_federation_client/halkyone_federation_client.dart'
    as _icj1q64o;
import 'package:halkyone_halkyon_client/src/protocol/asset/file_usage.dart'
    as _i6tcistr;
import 'package:halkyone_halkyon_client/src/protocol/auth/device.dart'
    as _ioon5cqa;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/device_dictionary_file.dart'
    as _i4odgtp4;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/dictionary_hit.dart'
    as _ibllxbdu;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/dictionary_key_hit.dart'
    as _ipxemzxg;
import 'package:halkyone_halkyon_client/src/protocol/dictionary/dictionary_source.dart'
    as _i0fom4tk;
import 'package:halkyone_halkyon_client/src/protocol/discussion/discussion_refusal.dart'
    as _iiphkych;
import 'package:halkyone_halkyon_client/src/protocol/discussion/discussion_summary.dart'
    as _ia4utzz1;
import 'package:halkyone_halkyon_client/src/protocol/discussion/discussion_target.dart'
    as _irh9bdkn;
import 'package:halkyone_halkyon_client/src/protocol/discussion/discussion_view.dart'
    as _i75udtzj;
import 'package:halkyone_halkyon_client/src/protocol/explore/copy_report.dart'
    as _icfsdxz3;
import 'package:halkyone_halkyon_client/src/protocol/explore/elsewhere_page.dart'
    as _iqkrzqfk;
import 'package:halkyone_halkyon_client/src/protocol/explore/explore_entry.dart'
    as _ixtbgulh;
import 'package:halkyone_halkyon_client/src/protocol/explore/explore_query.dart'
    as _i4nfswco;
import 'package:halkyone_halkyon_client/src/protocol/explore/published_file_match.dart'
    as _iykn60do;
import 'package:halkyone_halkyon_client/src/protocol/explore/release_content.dart'
    as _iru5rglj;
import 'package:halkyone_halkyon_client/src/protocol/explore/release_part.dart'
    as _iyj0dtd0;
import 'package:halkyone_halkyon_client/src/protocol/federation/federation_choice.dart'
    as _iepyqjcc;
import 'package:halkyone_halkyon_client/src/protocol/federation/federation_overview.dart'
    as _iq4vgvpd;
import 'package:halkyone_halkyon_client/src/protocol/federation/federation_report_view.dart'
    as _iumk9owd;
import 'package:halkyone_halkyon_client/src/protocol/federation/fediverse_block.dart'
    as _ijknxafg;
import 'package:halkyone_halkyon_client/src/protocol/federation/fediverse_follower.dart'
    as _ilij59lj;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_branch.dart'
    as _iqr9d1ck;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_item.dart'
    as _ixmt6e2g;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_link.dart'
    as _iarxjg9b;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_page.dart'
    as _ibi0c9m9;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_reply.dart'
    as _igr7d6ax;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_source.dart'
    as _imxmztxo;
import 'package:halkyone_halkyon_client/src/protocol/feed/feed_thread.dart'
    as _i85kkbut;
import 'package:halkyone_halkyon_client/src/protocol/feedback/feedback_view.dart'
    as _iu9rhxob;
import 'package:halkyone_halkyon_client/src/protocol/grammar/grammar_check.dart'
    as _i09j6msr;
import 'package:halkyone_halkyon_client/src/protocol/instance/instance_info.dart'
    as _inoi3ahs;
import 'package:halkyone_halkyon_client/src/protocol/publish/publication.dart'
    as _ikgjci57;
import 'package:halkyone_halkyon_client/src/protocol/publish/release_info.dart'
    as _iw7ebm5j;
import 'package:http/http.dart' as _i85jenna;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'protocol.dart' as _il2as5qe;
import 'sync_tables.dart' as _ii3f3u05;

import 'package:halkyone_halkyon_client/migrations/migration_registry.dart';

/// The files of people's content (ADR 0004, rule 5), kept by halkyone_base
/// since Halkyon's ADR 0043 (its `files` endpoint, Learn's rows named by
/// `halkyonFiles`). This endpoint stays for Learn's released apps alone (D7):
/// each call is the module's, its refusals and room in Learn's own models,
/// whose names are on the wire. Dropped once `minimumAppBuild` passes the
/// first build calling the module.
/// {@category Endpoint}
class EndpointAsset extends _isc.EndpointRef {
  EndpointAsset(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'asset';

  /// How to upload the caller's file with [sha256] of [byteSize] bytes,
  /// [encrypted] where a private studyset's; null when the server has it
  /// already. Throws a [FileLimitExceededException] when it doesn't fit.
  _ida.Future<String?> startUpload(
    String sha256,
    int byteSize, {
    bool? encrypted,
  }) => caller.callServerEndpoint<String?>(
    'asset',
    'startUpload',
    {
      'sha256': sha256,
      'byteSize': byteSize,
      'encrypted': encrypted,
    },
  );

  /// Completes the upload of the caller's file with [sha256]; whether it is
  /// stored now.
  _ida.Future<bool> finishUpload(
    String sha256, {
    bool? encrypted,
  }) => caller.callServerEndpoint<bool>(
    'asset',
    'finishUpload',
    {
      'sha256': sha256,
      'encrypted': encrypted,
    },
  );

  /// How much room the caller's files take, and may take.
  _ida.Future<_i6tcistr.FileUsage> usage() =>
      caller.callServerEndpoint<_i6tcistr.FileUsage>(
        'asset',
        'usage',
        {},
      );

  /// The file of the asset [assetId]. Throws a [NotFoundException] when the
  /// asset isn't in a space the caller may read, or its file isn't uploaded
  /// yet.
  _ida.Future<_idt.ByteData> download(_isc.UuidValue assetId) =>
      caller.callServerEndpoint<_idt.ByteData>(
        'asset',
        'download',
        {'assetId': assetId},
      );
}

/// Your devices: the sessions you're signed in with, and signing one of them
/// out, for example a lost phone.
///
/// Serverpod has no row-level security, so this endpoint enforces access
/// itself, like every endpoint: the person always comes from the session,
/// never from the client; every query filters by them; and someone else's
/// device answers exactly like a missing one.
/// {@category Endpoint}
class EndpointDevices extends _isc.EndpointRef {
  EndpointDevices(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'devices';

  /// Your devices, the most recently used first.
  _ida.Future<List<_ioon5cqa.Device>> list() =>
      caller.callServerEndpoint<List<_ioon5cqa.Device>>(
        'devices',
        'list',
        {},
      );

  /// Signs out one of your devices. Throws [NotFoundException] when it isn't
  /// yours, exactly as when it doesn't exist.
  _ida.Future<void> signOut(_isc.UuidValue sessionId) =>
      caller.callServerEndpoint<void>(
        'devices',
        'signOut',
        {'sessionId': sessionId},
      );
}

/// The dictionaries the instance holds, to look words up in and to take
/// words from by a label (all JLPT N5 words). A dictionary is one source
/// in one meaning language (`jmdict` in `en`). Reference data: any
/// signed-in person may read all of it.
/// {@category Endpoint}
class EndpointDictionary extends _isc.EndpointRef {
  EndpointDictionary(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'dictionary';

  /// The files a device studying [language] downloads to cut its text into
  /// words and look them up by itself (ADR 0012): for Japanese MeCab's
  /// IPADIC and JMdict as this instance holds it; none while one of them is
  /// being made, and none for other languages.
  _ida.Future<List<_i4odgtp4.DeviceDictionaryFile>> deviceFiles(
    String language,
  ) => caller.callServerEndpoint<List<_i4odgtp4.DeviceDictionaryFile>>(
    'dictionary',
    'deviceFiles',
    {'language': language},
  );

  /// The dictionaries there are, with whose work they are.
  _ida.Future<List<_i0fom4tk.DictionarySource>> dictionaries() =>
      caller.callServerEndpoint<List<_i0fom4tk.DictionarySource>>(
        'dictionary',
        'dictionaries',
        {},
      );

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] that [query] finds, best first: those with a key that
  /// is the query, then a loose key that is (`sushi` for すうし), then a key
  /// starting with it, then a loose key; each in the dictionary's order. At
  /// most [limit] (30 unless given). None for a dictionary the instance
  /// doesn't hold.
  _ida.Future<List<_ibllxbdu.DictionaryHit>> search(
    String source,
    String glossLanguage,
    String query, {
    int? limit,
  }) => caller.callServerEndpoint<List<_ibllxbdu.DictionaryHit>>(
    'dictionary',
    'search',
    {
      'source': source,
      'glossLanguage': glossLanguage,
      'query': query,
      'limit': limit,
    },
  );

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] that have a key that is one of [keys] (at most
  /// [maxKeys]), each with that key; for each key its first [maxPerKey]
  /// entries in the dictionary's order. The app asks for every part of a
  /// sentence that may be a word (`食べられなかった`, and `食べる`, which
  /// that is a form of), to cut it into words with one request. Keys are
  /// compared as written, without the variants a search tries: they come
  /// from text, not from typing; a key with a space is never one.
  _ida.Future<List<_ipxemzxg.DictionaryKeyHit>> withKeys(
    String source,
    String glossLanguage,
    List<String> keys,
  ) => caller.callServerEndpoint<List<_ipxemzxg.DictionaryKeyHit>>(
    'dictionary',
    'withKeys',
    {
      'source': source,
      'glossLanguage': glossLanguage,
      'keys': keys,
    },
  );

  /// How many entries of the dictionary of [source] with meanings in
  /// [glossLanguage] carry [label].
  _ida.Future<int> countLabelled(
    String source,
    String glossLanguage,
    String label,
  ) => caller.callServerEndpoint<int>(
    'dictionary',
    'countLabelled',
    {
      'source': source,
      'glossLanguage': glossLanguage,
      'label': label,
    },
  );

  /// The entries that carry [label], in the dictionary's order: [limit] of
  /// them (100 unless given, at most [maxPage]) after the first [offset].
  _ida.Future<List<_ibllxbdu.DictionaryHit>> labelled(
    String source,
    String glossLanguage,
    String label, {
    int? offset,
    int? limit,
  }) => caller.callServerEndpoint<List<_ibllxbdu.DictionaryHit>>(
    'dictionary',
    'labelled',
    {
      'source': source,
      'glossLanguage': glossLanguage,
      'label': label,
      'offset': offset,
      'limit': limit,
    },
  );

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] that changed since cards were made from them: of
  /// [versions] (an entry's id and the version a card keeps of it, at most
  /// [maxCompared]), those whose version is another now. An entry gone
  /// from the source isn't among them; nor is one loaded before versions,
  /// until its source is loaded again.
  _ida.Future<List<_ibllxbdu.DictionaryHit>> changed(
    String source,
    String glossLanguage,
    Map<String, String> versions,
  ) => caller.callServerEndpoint<List<_ibllxbdu.DictionaryHit>>(
    'dictionary',
    'changed',
    {
      'source': source,
      'glossLanguage': glossLanguage,
      'versions': versions,
    },
  );

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] by their ids ([sourceIds], at most [maxCompared]), in
  /// the order named: for cards an archive names by their entry, made as
  /// they would be from the dictionary. An entry gone from the source isn't
  /// among them.
  _ida.Future<List<_ibllxbdu.DictionaryHit>> entries(
    String source,
    String glossLanguage,
    List<String> sourceIds,
  ) => caller.callServerEndpoint<List<_ibllxbdu.DictionaryHit>>(
    'dictionary',
    'entries',
    {
      'source': source,
      'glossLanguage': glossLanguage,
      'sourceIds': sourceIds,
    },
  );
}

/// A published studyset's discussions (ADR 0013), for everyone signed in to
/// read: questions about it, a topic in it or one of its items, with their
/// answers and comments; but for what its author hid, and what people the
/// author blocked wrote.
/// {@category Endpoint}
class EndpointDiscussions extends _isc.EndpointRef {
  EndpointDiscussions(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'discussions';

  /// The questions on the published studyset [publicId], those last active
  /// first, [discussionPage] to a [page] (the first without): within [topic] (a studyset of
  /// the release, by its id: questions about it and what is inside it),
  /// about [item] alone, or with [query] in their titles. A page may hold
  /// fewer than it could, when the caller may not see some. Throws
  /// [NotFoundException] for a studyset never published.
  _ida.Future<List<_ia4utzz1.DiscussionSummary>> list(
    _isc.UuidValue publicId, {
    String? topic,
    _irh9bdkn.DiscussionTarget? item,
    String? query,
    int? page,
  }) => caller.callServerEndpoint<List<_ia4utzz1.DiscussionSummary>>(
    'discussions',
    'list',
    {
      'publicId': publicId,
      'topic': topic,
      'item': item,
      'query': query,
      'page': page,
    },
  );

  /// The question [questionId] with its answers and comments, as the caller
  /// may see them. Throws [NotFoundException] for one they may not see.
  _ida.Future<_i75udtzj.DiscussionView> read(_isc.UuidValue questionId) =>
      caller.callServerEndpoint<_i75udtzj.DiscussionView>(
        'discussions',
        'read',
        {'questionId': questionId},
      );

  /// Why the caller may not ask about the published studyset [publicId];
  /// null when they may. Throws [NotFoundException] for one never
  /// published.
  _ida.Future<_iiphkych.DiscussionRefusal?> askRefusal(
    _isc.UuidValue publicId,
  ) => caller.callServerEndpoint<_iiphkych.DiscussionRefusal?>(
    'discussions',
    'askRefusal',
    {'publicId': publicId},
  );
}

/// Writing in published studysets' discussions (ADR 0013), and the inbox
/// of those a person follows. For people with an identity and a public
/// profile, whom the studyset's author hasn't blocked: posts name their
/// writer.
/// {@category Endpoint}
class EndpointDiscussion extends _isc.EndpointRef {
  EndpointDiscussion(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'discussion';

  /// Asks [title], with [body] (rich text), about [target] of the published
  /// studyset [publicId] (the studyset as a whole when it names no item);
  /// returns the question's id. Throws
  /// [DiscussionRefusedException] when the caller may not, the text won't
  /// do, the release lacks the target or the studyset was withdrawn, and
  /// [NotFoundException] for a studyset never published.
  _ida.Future<_isc.UuidValue> ask(
    _isc.UuidValue publicId,
    _irh9bdkn.DiscussionTarget target,
    String title,
    String body,
  ) => caller.callServerEndpoint<_isc.UuidValue>(
    'discussion',
    'ask',
    {
      'publicId': publicId,
      'target': target,
      'title': title,
      'body': body,
    },
  );

  /// Answers the question [questionId] with [body] (rich text); returns the
  /// answer's id. Throws [NotFoundException] for a question the caller
  /// can't see, or one deleted, and [DiscussionRefusedException] when they
  /// may not write or the text won't do.
  _ida.Future<_isc.UuidValue> answer(
    _isc.UuidValue questionId,
    String body,
  ) => caller.callServerEndpoint<_isc.UuidValue>(
    'discussion',
    'answer',
    {
      'questionId': questionId,
      'body': body,
    },
  );

  /// Comments [text] (plain text) on [onId], a question or an answer;
  /// returns the comment's id. Throws [NotFoundException] for something the
  /// caller can't see, a comment, or something deleted, and
  /// [DiscussionRefusedException] when they may not write or the text won't
  /// do.
  _ida.Future<_isc.UuidValue> comment(
    _isc.UuidValue onId,
    String text,
  ) => caller.callServerEndpoint<_isc.UuidValue>(
    'discussion',
    'comment',
    {
      'onId': onId,
      'text': text,
    },
  );

  /// Changes what the caller's post [postId] says to [body] (rich text, a
  /// comment's plain text), a question's title to [title] where given.
  /// Throws [NotFoundException] for a post that isn't theirs, or one
  /// deleted, and [DiscussionRefusedException] when the text won't do.
  _ida.Future<void> edit(
    _isc.UuidValue postId,
    String body, {
    String? title,
  }) => caller.callServerEndpoint<void>(
    'discussion',
    'edit',
    {
      'postId': postId,
      'body': body,
      'title': title,
    },
  );

  /// Deletes the caller's post [postId]: for good when nobody else replied
  /// under it, else its title, text and writer go and it stays for the
  /// replies. Throws [NotFoundException] for a post that isn't theirs.
  _ida.Future<void> delete(_isc.UuidValue postId) =>
      caller.callServerEndpoint<void>(
        'discussion',
        'delete',
        {'postId': postId},
      );

  /// Accepts [answerId] as the answer to the caller's question
  /// [questionId], in place of any before; null accepts none. Throws
  /// [NotFoundException] for a question that isn't theirs, or an answer
  /// that isn't one of its own.
  _ida.Future<void> accept(
    _isc.UuidValue questionId,
    _isc.UuidValue? answerId,
  ) => caller.callServerEndpoint<void>(
    'discussion',
    'accept',
    {
      'questionId': questionId,
      'answerId': answerId,
    },
  );

  /// Hides the post [postId] on one of the caller's published studysets
  /// ([hidden]), or shows it again: hidden, only its writer and the author
  /// see it. Throws [NotFoundException] for a post on anyone else's.
  _ida.Future<void> hide(
    _isc.UuidValue postId,
    bool hidden,
  ) => caller.callServerEndpoint<void>(
    'discussion',
    'hide',
    {
      'postId': postId,
      'hidden': hidden,
    },
  );

  /// The discussions the caller follows, those last active first: those on
  /// their published studysets, and those they asked, answered or commented
  /// in; each saying whether others wrote in it since they last read it.
  _ida.Future<List<_ia4utzz1.DiscussionSummary>> inbox() =>
      caller.callServerEndpoint<List<_ia4utzz1.DiscussionSummary>>(
        'discussion',
        'inbox',
        {},
      );

  /// How many discussions of the caller's inbox have something new.
  _ida.Future<int> unseen() => caller.callServerEndpoint<int>(
    'discussion',
    'unseen',
    {},
  );

  /// Records that the caller has read the discussion [questionId] as it is
  /// now. Throws [NotFoundException] for a question there isn't.
  _ida.Future<void> markSeen(_isc.UuidValue questionId) =>
      caller.callServerEndpoint<void>(
        'discussion',
        'markSeen',
        {'questionId': questionId},
      );
}

/// Explore (ADR 0005, rule 4): the studysets published on this instance,
/// found by fit (search, languages, kinds of content, what the licence
/// allows), never by popularity,
/// the newest release first; and their releases, to learn from as a copy.
/// For everyone signed in: published content is public, and what a person
/// takes from it stays theirs alone. A studyset its author withdrew is
/// neither listed nor given out.
///
/// Studysets of other instances are never among them: that somebody here
/// learns one is nobody else's business. They are found by their address
/// ([find]), and in the index the operator names, which says what it knows
/// whoever learns it ([elsewhere]).
/// {@category Endpoint}
class EndpointExplore extends _isc.EndpointRef {
  EndpointExplore(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'explore';

  /// A page of published studysets answering [query], the newest release
  /// first.
  _ida.Future<List<_ixtbgulh.ExploreEntry>> list(
    _i4nfswco.ExploreQuery query,
  ) => caller.callServerEndpoint<List<_ixtbgulh.ExploreEntry>>(
    'explore',
    'list',
    {'query': query},
  );

  /// The licences of what Explore lists, each once, in order: the latest
  /// release's of every published studyset not withdrawn whose author has
  /// a profile, as [list] finds them, so a licence offered always finds
  /// something (the developer's decision of 17 Nov 2026). An older
  /// release's licence counts no more once a newer one has another.
  _ida.Future<List<String>> licenses() =>
      caller.callServerEndpoint<List<String>>(
        'explore',
        'licenses',
        {},
      );

  /// The files of the latest releases of the studysets on Explore whose
  /// SHA-256 starts with [prefix] (Halkyon's ADR 0048, D9), each with the
  /// studyset holding it: a device asks by five characters of a file's hash
  /// and matches the rest itself, so the instance never learns which file.
  /// A [prefix] other than five lowercase hexadecimal characters finds
  /// nothing. Withdrawn studysets and earlier releases are never in it, nor
  /// is anything unpublished, private or shared, which the index never holds.
  _ida.Future<List<_iykn60do.PublishedFileMatch>> filesWithPrefix(
    String prefix,
  ) => caller.callServerEndpoint<List<_iykn60do.PublishedFileMatch>>(
    'explore',
    'filesWithPrefix',
    {'prefix': prefix},
  );

  /// The published studysets [publicIds] as Explore lists them, those
  /// withdrawn or unknown left out: what a learner's copies follow, to see
  /// whether a newer release is out.
  _ida.Future<List<_ixtbgulh.ExploreEntry>> entries(
    List<_isc.UuidValue> publicIds,
  ) => caller.callServerEndpoint<List<_ixtbgulh.ExploreEntry>>(
    'explore',
    'entries',
    {'publicIds': publicIds},
  );

  /// The published studyset at [address] (`halkyon.li/s/japanese-x7k2`, or
  /// its page's URL), here or on another instance, which this one asks; for
  /// a studyset inside a published one, that one. Its releases are then given
  /// out here as those published here are. [fresh] asks its instance again
  /// where that was more than a moment ago, else more than some hours. Throws
  /// an [ElsewhereRefusedException].
  _ida.Future<_ixtbgulh.ExploreEntry> find(
    String address, {
    required bool fresh,
  }) => caller.callServerEndpoint<_ixtbgulh.ExploreEntry>(
    'explore',
    'find',
    {
      'address': address,
      'fresh': fresh,
    },
  );

  /// The index [elsewhere] searches (`index.example.org`); null for none.
  _ida.Future<String?> index() => caller.callServerEndpoint<String?>(
    'explore',
    'index',
    {},
  );

  /// A page of the studysets of other instances answering [query] that the
  /// index knows, the newest release first. This instance asks it, which
  /// learns what is looked for but not by whom. Each is only the index's
  /// word: [find] asks its own instance, and has to before it is given out
  /// here. Throws an [ElsewhereRefusedException].
  _ida.Future<_iqkrzqfk.ElsewherePage> elsewhere(
    _i4nfswco.ExploreQuery query,
  ) => caller.callServerEndpoint<_iqkrzqfk.ElsewherePage>(
    'explore',
    'elsewhere',
    {'query': query},
  );

  /// Release [version] of the published studyset [publicId], else its
  /// latest: to make a copy of, or to take into one from the release it
  /// last took. Throws [NotFoundException] for a release that doesn't
  /// exist, or a studyset withdrawn or never published.
  _ida.Future<_iru5rglj.ReleaseContent> release(
    _isc.UuidValue publicId, {
    int? version,
  }) => caller.callServerEndpoint<_iru5rglj.ReleaseContent>(
    'explore',
    'release',
    {
      'publicId': publicId,
      'version': version,
    },
  );

  /// Every release of the published studyset [publicId], the newest first,
  /// each with its author's tags (the developer's, 27 Nov 2026): to pick
  /// the one to add. Throws [NotFoundException] for a studyset withdrawn or
  /// never published.
  _ida.Future<List<_iw7ebm5j.ReleaseInfo>> releases(_isc.UuidValue publicId) =>
      caller.callServerEndpoint<List<_iw7ebm5j.ReleaseInfo>>(
        'explore',
        'releases',
        {'publicId': publicId},
      );

  /// [count] of the JSON files of release [version] of the published
  /// studyset [publicId], else of its latest, from the [offset]th in the
  /// order of their paths (decided 2026-10-16): a large release in parts,
  /// each within a request's time on a phone, the first naming the version
  /// the others ask for; at most [releasePartMost] files a part. Throws
  /// [NotFoundException] for a release that doesn't exist, a studyset
  /// withdrawn or never published, or a part before the first file or of
  /// none.
  _ida.Future<_iyj0dtd0.ReleasePart> releasePart(
    _isc.UuidValue publicId, {
    int? version,
    required int offset,
    required int count,
  }) => caller.callServerEndpoint<_iyj0dtd0.ReleasePart>(
    'explore',
    'releasePart',
    {
      'publicId': publicId,
      'version': version,
      'offset': offset,
      'count': count,
    },
  );

  /// The file [sha256] of release [version] of the published studyset
  /// [publicId]. Throws [NotFoundException] for a file the release doesn't
  /// hold, or a studyset withdrawn or never published.
  _ida.Future<_idt.ByteData> file(
    _isc.UuidValue publicId,
    int version,
    String sha256,
  ) => caller.callServerEndpoint<_idt.ByteData>(
    'explore',
    'file',
    {
      'publicId': publicId,
      'version': version,
      'sha256': sha256,
    },
  );
}

/// Whether the caller is counted as learning what their copies come from
/// ("Learn this here", ADR 0005, rule 8), and which publications those are
/// (ADR 0019, D3): their settings and private copies are encrypted, so their
/// device says so here, and only while they chose to be counted. Only
/// people with an identity are counted.
/// {@category Endpoint}
class EndpointLearningCount extends _isc.EndpointRef {
  EndpointLearningCount(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'learningCount';

  /// Whether the caller chose to be counted.
  _ida.Future<bool> counted() => caller.callServerEndpoint<bool>(
    'learningCount',
    'counted',
    {},
  );

  /// Counts the caller from now on, or no longer ([counted] false), which
  /// also forgets the copies their device reported.
  _ida.Future<void> setCounted(bool counted) => caller.callServerEndpoint<void>(
    'learningCount',
    'setCounted',
    {'counted': counted},
  );

  /// Replaces the copies the caller's device reported before with
  /// [copies]; whether they were kept, which they are only while the
  /// caller chose to be counted, and for at most [copyReportsPerHour]
  /// reports an hour. Which of them are really the caller's, and still
  /// there, the count works out from their own rows.
  _ida.Future<bool> reportCopies(List<_icfsdxz3.CopyReport> copies) =>
      caller.callServerEndpoint<bool>(
        'learningCount',
        'reportCopies',
        {'copies': copies},
      );
}

/// Whether the caller and the studysets they published can be followed from
/// other servers and have pages everyone can read (ADR 0050). Off until
/// they switch it on, and only where the instance federates.
/// {@category Endpoint}
class EndpointFederation extends _isc.EndpointRef {
  EndpointFederation(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'federation';

  /// Whether the instance offers it, and whether the caller switched it on.
  _ida.Future<_iepyqjcc.FederationChoice> choice() =>
      caller.callServerEndpoint<_iepyqjcc.FederationChoice>(
        'federation',
        'choice',
        {},
      );

  /// Switches it on ([isOn]) or off. On fixes the caller's handle, as other
  /// servers know them by it. Off hides them and their studysets from the
  /// web and from other servers, and keeps their followers for when it is
  /// switched on again; what other servers have already, they keep. Throws
  /// [NotFoundException] where the instance doesn't federate (`federation`)
  /// and where the caller has no profile (`profile`); switching it off
  /// always goes.
  _ida.Future<_iepyqjcc.FederationChoice> choose(bool isOn) =>
      caller.callServerEndpoint<_iepyqjcc.FederationChoice>(
        'federation',
        'choose',
        {'isOn': isOn},
      );

  /// Who on other servers follows the caller or studysets of theirs, 50 by
  /// address after [after]; nobody where the instance doesn't federate.
  /// Told to nobody else, nor how many they are.
  _ida.Future<List<_ilij59lj.FediverseFollower>> followers({String? after}) =>
      caller.callServerEndpoint<List<_ilij59lj.FediverseFollower>>(
        'federation',
        'followers',
        {'after': after},
      );

  /// Has [remote], one of [followers], follow neither the caller nor a
  /// studyset of theirs any more. They may follow again: [block] keeps them
  /// from it. Throws a [NotFoundException] (`federation`) where the instance
  /// doesn't federate.
  _ida.Future<void> removeFollower(String remote) =>
      caller.callServerEndpoint<void>(
        'federation',
        'removeFollower',
        {'remote': remote},
      );

  /// Has [remote], one of [followers], follow neither the caller nor a
  /// studyset of theirs any more, and never again until [unblock]. What
  /// everyone can see, they still can. Throws a [NotFoundException] where
  /// the instance doesn't federate (`federation`) or doesn't know them
  /// (`follower`).
  _ida.Future<void> block(String remote) => caller.callServerEndpoint<void>(
    'federation',
    'block',
    {'remote': remote},
  );

  /// Lets [remote] follow the caller and their studysets again, should they
  /// ask to.
  _ida.Future<void> unblock(String remote) => caller.callServerEndpoint<void>(
    'federation',
    'unblock',
    {'remote': remote},
  );

  /// Whom the caller blocked on other servers, by name.
  _ida.Future<List<_ijknxafg.FediverseBlock>> blocked() =>
      caller.callServerEndpoint<List<_ijknxafg.FediverseBlock>>(
        'federation',
        'blocked',
        {},
      );
}

/// What the instance's operators do about other servers (ADR 0050): the
/// reports they sent, and the servers this one has nothing to do with. An
/// account reported is suspended as any other
/// (`InstanceOperatorEndpoint.suspend`), which hides it and its studysets
/// from other servers as well (`federates`). All but [overview] throw a [NotFoundException] (`federation`) where
/// the instance doesn't federate.
/// {@category Endpoint}
class EndpointFederationOperator extends _isc.EndpointRef {
  EndpointFederationOperator(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'federationOperator';

  /// How many reports wait and how many servers are blocked.
  _ida.Future<_iq4vgvpd.FederationOverview> overview() =>
      caller.callServerEndpoint<_iq4vgvpd.FederationOverview>(
        'federationOperator',
        'overview',
        {},
      );

  /// The reports that wait, the longest waiting first, 50 from [offset] on.
  _ida.Future<List<_iumk9owd.FederationReportView>> reports({
    required int offset,
  }) => caller.callServerEndpoint<List<_iumk9owd.FederationReportView>>(
    'federationOperator',
    'reports',
    {'offset': offset},
  );

  /// Takes the report [id] off the list, for good, whatever was done about
  /// it; one another operator settled already is as well.
  _ida.Future<void> settle({required int id}) =>
      caller.callServerEndpoint<void>(
        'federationOperator',
        'settle',
        {'id': id},
      );

  /// The servers blocked, in order.
  _ida.Future<List<String>> blockedServers() =>
      caller.callServerEndpoint<List<String>>(
        'federationOperator',
        'blockedServers',
        {},
      );

  /// Blocks [server], named by its domain, an address on it or somebody
  /// there, and every server below its domain: nothing is taken from it or
  /// sent to it any more, its people follow nobody here and are followed by
  /// nobody, and what it reported goes. Returns the domain; null where [server] names none, or
  /// this instance.
  _ida.Future<String?> blockServer(String server) =>
      caller.callServerEndpoint<String?>(
        'federationOperator',
        'blockServer',
        {'server': server},
      );

  /// Has to do with [server] again; who followed somebody here from there
  /// has to ask anew.
  _ida.Future<void> unblockServer(String server) =>
      caller.callServerEndpoint<void>(
        'federationOperator',
        'unblockServer',
        {'server': server},
      );
}

/// Whom and what the caller follows, here and on other servers, and what
/// those post (ADR 0050). It is the caller's alone: nobody here is told whom
/// they follow, but whoever is followed elsewhere sees that they do, as
/// everywhere in the fediverse.
/// {@category Endpoint}
class EndpointFeed extends _isc.EndpointRef {
  EndpointFeed(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'feed';

  /// Has the caller follow who or what [address] names: `@bob@example.org`,
  /// a profile's or studyset's web address, or what stands before the
  /// instance's own domain (`@ada`, `japanese-x7k2`). Somebody followed
  /// already stays so. Throws a [FeedRefusedException].
  _ida.Future<_imxmztxo.FeedSource> follow(String address) =>
      caller.callServerEndpoint<_imxmztxo.FeedSource>(
        'feed',
        'follow',
        {'address': address},
      );

  /// Has the caller follow the studyset published as [publicId], likewise.
  _ida.Future<_imxmztxo.FeedSource> followStudyset(_isc.UuidValue publicId) =>
      caller.callServerEndpoint<_imxmztxo.FeedSource>(
        'feed',
        'followStudyset',
        {'publicId': publicId},
      );

  /// Has the caller follow [source], one of [sources], no longer.
  _ida.Future<void> unfollow(String source) => caller.callServerEndpoint<void>(
    'feed',
    'unfollow',
    {'source': source},
  );

  /// Whom and what the caller follows, by name.
  _ida.Future<List<_imxmztxo.FeedSource>> sources() =>
      caller.callServerEndpoint<List<_imxmztxo.FeedSource>>(
        'feed',
        'sources',
        {},
      );

  /// The studysets inside [source], a studyset the caller follows, each
  /// before what is inside of it; none for anybody else.
  _ida.Future<List<_iqr9d1ck.FeedBranch>> branches(String source) =>
      caller.callServerEndpoint<List<_iqr9d1ck.FeedBranch>>(
        'feed',
        'branches',
        {'source': source},
      );

  /// Shows the caller the questions asked in [topic], one of the [branches]
  /// of [source], and in what is inside of it, or with [shown] false no
  /// longer. Throws a [NotFoundException] (`source`) for one the caller
  /// doesn't follow.
  _ida.Future<void> showBranch(
    String source,
    String topic, {
    required bool shown,
  }) => caller.callServerEndpoint<void>(
    'feed',
    'showBranch',
    {
      'source': source,
      'topic': topic,
      'shown': shown,
    },
  );

  /// Has the caller notified, on the devices where they want to be, of what
  /// comes from [source], which they follow, from now on, or with [on] false
  /// no longer. Throws a [NotFoundException] (`source`) for one the caller
  /// doesn't follow.
  _ida.Future<void> notify(
    String source, {
    required bool on,
  }) => caller.callServerEndpoint<void>(
    'feed',
    'notify',
    {
      'source': source,
      'on': on,
    },
  );

  /// What those the caller follows posted, the latest first, 20 after
  /// [after], a page's `next`; with [source], what came from that one alone.
  /// Replies aren't in it.
  _ida.Future<_ibi0c9m9.FeedPage> posts({
    String? after,
    String? source,
  }) => caller.callServerEndpoint<_ibi0c9m9.FeedPage>(
    'feed',
    'posts',
    {
      'after': after,
      'source': source,
    },
  );

  /// Has the caller answer [post], the `FeedItem.id` of another server's
  /// post, with [text], plain text of at most 600 characters. Everyone can
  /// read it. With [comment], the `FeedThreadComment.id` of a reply to it,
  /// that is answered instead. Throws a [FeedRefusedException], or a
  /// [DiscussionRefusedException] for an empty or too long [text].
  _ida.Future<_igr7d6ax.FeedReply> reply(
    int post,
    String text, {
    int? comment,
  }) => caller.callServerEndpoint<_igr7d6ax.FeedReply>(
    'feed',
    'reply',
    {
      'post': post,
      'text': text,
      'comment': comment,
    },
  );

  /// The [post], the `FeedItem.id` of another server's post, and what was
  /// replied to it there and here, asking the other servers for it unless
  /// they were a moment ago. Throws a [NotFoundException] (`post`) for one
  /// the caller isn't shown.
  _ida.Future<_i85kkbut.FeedThread> thread(int post) =>
      caller.callServerEndpoint<_i85kkbut.FeedThread>(
        'feed',
        'thread',
        {'post': post},
      );

  /// Which web pages the posts of other servers the caller is shown are
  /// about, the latest first. The app finds the page they read among them
  /// itself, so that the instance isn't told what they read.
  _ida.Future<List<_iarxjg9b.FeedLink>> links() =>
      caller.callServerEndpoint<List<_iarxjg9b.FeedLink>>(
        'feed',
        'links',
        {},
      );

  /// Blocks for the caller who wrote [comment], the `FeedThreadComment.id` of
  /// a reply to [post], as [block] does who wrote that. Throws a
  /// [NotFoundException] (`comment`) for one the caller isn't shown.
  _ida.Future<void> blockCommenter(
    int post,
    int comment,
  ) => caller.callServerEndpoint<void>(
    'feed',
    'blockCommenter',
    {
      'post': post,
      'comment': comment,
    },
  );

  /// Blocks for the caller who wrote [post], the `FeedItem.id` of another
  /// server's post: the caller follows them no longer and is shown nothing of
  /// theirs, and what `FederationEndpoint.block` says. Throws a
  /// [NotFoundException] (`post`) for one the caller isn't shown.
  _ida.Future<void> block(int post) => caller.callServerEndpoint<void>(
    'feed',
    'block',
    {'post': post},
  );

  /// What the caller answered to other servers' posts, the latest first, 50
  /// after the one named [after]; kept until they delete it.
  _ida.Future<List<_igr7d6ax.FeedReply>> replies({_isc.UuidValue? after}) =>
      caller.callServerEndpoint<List<_igr7d6ax.FeedReply>>(
        'feed',
        'replies',
        {'after': after},
      );

  /// Takes back [reply], one of the caller's: here, and on the servers it
  /// was sent to as far as they heed it. Throws a [NotFoundException]
  /// (`reply`) for any other.
  _ida.Future<void> deleteReply(_isc.UuidValue reply) =>
      caller.callServerEndpoint<void>(
        'feed',
        'deleteReply',
        {'reply': reply},
      );
}

/// Reports and suggestions between instances: the caller's on studysets of
/// others, and what people there wrote on the caller's (ADR 0005, rule 6).
/// Apart from [FeedbackEndpoint] and [InboxEndpoint], as both sides are told
/// at once, not with a sync: an app that doesn't know so is shown none.
/// Reading one is marked by [InboxEndpoint.markSeen], as any; those on one
/// studyset are in [FeedbackEndpoint.threadsElsewhere].
/// {@category Endpoint}
class EndpointElsewhereFeedback extends _isc.EndpointRef {
  EndpointElsewhereFeedback(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'elsewhereFeedback';

  /// Whether the caller can write to the author of the studyset of another
  /// instance known here as [publicId]: throws a [FeedRefusedException] where
  /// not, before they have written anything.
  _ida.Future<void> check(_isc.UuidValue publicId) =>
      caller.callServerEndpoint<void>(
        'elsewhereFeedback',
        'check',
        {'publicId': publicId},
      );

  /// Sends a thread of [kind] ('report' or 'suggestion') saying [payload], as
  /// a `FeedbackThread` has it, to the author of the studyset known here as
  /// [publicId]; returns its id. Throws a [FeedRefusedException].
  _ida.Future<_isc.UuidValue> write(
    _isc.UuidValue publicId,
    String kind,
    String payload,
  ) => caller.callServerEndpoint<_isc.UuidValue>(
    'elsewhereFeedback',
    'write',
    {
      'publicId': publicId,
      'kind': kind,
      'payload': payload,
    },
  );

  /// Replies [payload], as a `FeedbackMessage` has it, in the caller's thread
  /// [threadId]. Throws a [NotFoundException] for one that isn't, or a
  /// [FeedRefusedException].
  _ida.Future<void> reply(
    _isc.UuidValue threadId,
    String payload,
  ) => caller.callServerEndpoint<void>(
    'elsewhereFeedback',
    'reply',
    {
      'threadId': threadId,
      'payload': payload,
    },
  );

  /// Decides [decision], as a `FeedbackDecision` has it, on the thread
  /// [threadId] on a studyset of the caller's; throws as [reply] does.
  _ida.Future<void> decide(
    _isc.UuidValue threadId,
    String decision,
  ) => caller.callServerEndpoint<void>(
    'elsewhereFeedback',
    'decide',
    {
      'threadId': threadId,
      'decision': decision,
    },
  );

  /// The threads the caller wrote and those on their studysets, the most
  /// recently active first.
  _ida.Future<List<_iu9rhxob.FeedbackView>> inbox() =>
      caller.callServerEndpoint<List<_iu9rhxob.FeedbackView>>(
        'elsewhereFeedback',
        'inbox',
        {},
      );

  /// How many of them have something new.
  _ida.Future<int> unseen() => caller.callServerEndpoint<int>(
    'elsewhereFeedback',
    'unseen',
    {},
  );

  /// The file [sha256] that the suggestion [threadId] on a studyset of the
  /// caller's names, from its writer's instance. Throws a
  /// [NotFoundException].
  _ida.Future<_idt.ByteData> file(
    _isc.UuidValue threadId,
    String sha256,
  ) => caller.callServerEndpoint<_idt.ByteData>(
    'elsewhereFeedback',
    'file',
    {
      'threadId': threadId,
      'sha256': sha256,
    },
  );
}

/// The reports and suggestions on a published studyset (ADR 0005, rule 6),
/// for everyone signed in to read: they are public, but for those its author
/// hid. Writing them is the sync engine's: each person writes in their own
/// space.
/// {@category Endpoint}
class EndpointFeedback extends _isc.EndpointRef {
  EndpointFeedback(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'feedback';

  /// The threads on the published studyset [publicId] the caller may see,
  /// the most recently active first.
  _ida.Future<List<_iu9rhxob.FeedbackView>> threadsOf(
    _isc.UuidValue publicId,
  ) => caller.callServerEndpoint<List<_iu9rhxob.FeedbackView>>(
    'feedback',
    'threadsOf',
    {'publicId': publicId},
  );

  /// The threads between instances on the studyset known here as [publicId]
  /// the caller may see, likewise: what people elsewhere wrote on one
  /// published here, or the caller on one of another instance. Apart from
  /// [threadsOf], as `ElsewhereFeedbackEndpoint` says.
  _ida.Future<List<_iu9rhxob.FeedbackView>> threadsElsewhere(
    _isc.UuidValue publicId,
  ) => caller.callServerEndpoint<List<_iu9rhxob.FeedbackView>>(
    'feedback',
    'threadsElsewhere',
    {'publicId': publicId},
  );

  /// The suggestions and reports within the shared space [space] (Halkyon's
  /// ADR 0044, D46, D47), for its members alone, the most recently active
  /// first. Throws [NotFoundException] for anyone else, as for a space that
  /// doesn't exist.
  _ida.Future<List<_iu9rhxob.FeedbackView>> threadsInSpace(
    _isc.UuidValue space,
  ) => caller.callServerEndpoint<List<_iu9rhxob.FeedbackView>>(
    'feedback',
    'threadsInSpace',
    {'space': space},
  );

  /// The file [assetId] that the draft [threadId] brings, its pack or a
  /// file of its own (Halkyon's ADR 0065, D15), for a member of the shared
  /// space it is in: an asset row in its writer's own space, the writer
  /// still a member, sealed with one of the space's keys where the draft is
  /// sealed, else named by its readable payload. Throws [NotFoundException]
  /// for anyone else, any other thread or file, and a file not uploaded.
  _ida.Future<_idt.ByteData> draftFile(
    _isc.UuidValue threadId,
    _isc.UuidValue assetId,
  ) => caller.callServerEndpoint<_idt.ByteData>(
    'feedback',
    'draftFile',
    {
      'threadId': threadId,
      'assetId': assetId,
    },
  );
}

/// The person's inbox of reports and suggestions: those on their published
/// studysets and those they wrote, and what an author does about the people
/// who write. For people with an identity: anything involving other people
/// needs it.
/// {@category Endpoint}
class EndpointInbox extends _isc.EndpointRef {
  EndpointInbox(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'inbox';

  /// The threads on the caller's published studysets and those they wrote,
  /// and within the shared spaces they decide in, as an Owner or Editor,
  /// and those they wrote there (Halkyon's ADR 0044, D46), the most
  /// recently active first.
  _ida.Future<List<_iu9rhxob.FeedbackView>> inbox() =>
      caller.callServerEndpoint<List<_iu9rhxob.FeedbackView>>(
        'inbox',
        'inbox',
        {},
      );

  /// How many threads of the inbox have something new.
  _ida.Future<int> unseen() => caller.callServerEndpoint<int>(
    'inbox',
    'unseen',
    {},
  );

  /// Records that the caller has read the thread [threadId] as it is now.
  _ida.Future<void> markSeen(_isc.UuidValue threadId) =>
      caller.callServerEndpoint<void>(
        'inbox',
        'markSeen',
        {'threadId': threadId},
      );

  /// Keeps the person with [handle] from writing on the caller's published
  /// studysets: what they wrote there, and write, shows to them alone.
  /// Throws [NotFoundException] for a handle nobody has; at most 30 an hour
  /// with the caller's other answers about handles, as checking one
  /// (`ProfileRefusal.tooManyHandleChecks`). Somebody on another server
  /// (`bob@mastodon.example`) who wrote in a discussion, or to them, is blocked as a
  /// follower is, so doesn't follow the caller or their studysets either.
  _ida.Future<void> block(String handle) => caller.callServerEndpoint<void>(
    'inbox',
    'block',
    {'handle': handle},
  );

  /// Lets the person with [handle] write on the caller's published
  /// studysets again; counted as [block] is.
  _ida.Future<void> unblock(String handle) => caller.callServerEndpoint<void>(
    'inbox',
    'unblock',
    {'handle': handle},
  );

  /// The handles of the people the caller blocked.
  _ida.Future<List<String>> blockedPeople() =>
      caller.callServerEndpoint<List<String>>(
        'inbox',
        'blockedPeople',
        {},
      );

  /// The file [sha256] that the suggestion [threadId] names, for the author
  /// of the studyset it is on, to take it into their own: from its writer's
  /// files. Throws [NotFoundException] for anyone else, a thread that names
  /// no such file, or a file not uploaded.
  _ida.Future<_idt.ByteData> file(
    _isc.UuidValue threadId,
    String sha256,
  ) => caller.callServerEndpoint<_idt.ByteData>(
    'inbox',
    'file',
    {
      'threadId': threadId,
      'sha256': sha256,
    },
  );
}

/// Spelling and grammar checked by the instance's LanguageTool (ADR 0024),
/// for those signed in: LanguageTool has no sign-in of its own, so the
/// server alone reaches it. Neither the text nor what was found is kept or
/// logged. Refusals are `GrammarRefusedException`s.
/// {@category Endpoint}
class EndpointGrammar extends _isc.EndpointRef {
  EndpointGrammar(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'grammar';

  /// What LanguageTool finds in [text], checked in [language] (a language
  /// tag, `de` or `en-GB`; none: the one it recognises). Refused where the
  /// instance checks nothing or its LanguageTool fails, for a language it
  /// lacks, a text longer than `GrammarChecking.maxText`, and beyond
  /// `GrammarChecking.perMinute` checks a minute.
  _ida.Future<_i09j6msr.GrammarCheck> check({
    required String text,
    String? language,
  }) => caller.callServerEndpoint<_i09j6msr.GrammarCheck>(
    'grammar',
    'check',
    {
      'text': text,
      'language': language,
    },
  );
}

/// What this instance offers. Public: the app asks before anyone is signed in.
/// Released apps read the oldest build the server works with here, so it
/// keeps every field they need: halkyone_base's own basics fill those it
/// shares. A nullable one may go, as an older app reads it as none (the
/// connector's address, ADR 0022).
/// {@category Endpoint}
class EndpointInstance extends _isc.EndpointRef {
  EndpointInstance(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'instance';

  /// This instance's offer: email sign-in only where it can mail codes,
  /// where its source is, the oldest app build it works with, the domain its
  /// people's handles are on, the Jellyfin server it suggests, the languages
  /// it checks writing in, where it keeps people's data and its backups, and
  /// its web app.
  _ida.Future<_inoi3ahs.InstanceInfo> info() =>
      caller.callServerEndpoint<_inoi3ahs.InstanceInfo>(
        'instance',
        'info',
        {},
      );
}

/// Being notified of news on the caller's device (ADR 0054, D13).
/// {@category Endpoint}
class EndpointNews extends _isc.EndpointRef {
  EndpointNews(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'news';

  /// Has the caller's device woken when there is news for them, or with [on]
  /// false no longer. The device names none but its own: the session comes
  /// from the call.
  _ida.Future<void> wake({required bool on}) => caller.callServerEndpoint<void>(
    'news',
    'wake',
    {'on': on},
  );

  /// What those the caller switched the bell on for posted since, within the
  /// last [newsLifetime], the latest first; nothing the caller wrote.
  _ida.Future<List<_ixmt6e2g.FeedItem>> posts() =>
      caller.callServerEndpoint<List<_ixmt6e2g.FeedItem>>(
        'news',
        'posts',
        {},
      );
}

/// Publishing your studysets (ADR 0005, rule 3): each release a commit and
/// a tag in a git repository of the studyset's own, which the server builds
/// from your synced rows. Only for people with an identity and a public
/// profile: a release names its author.
///
/// The person always comes from the session, never from the client: a
/// studyset that isn't the caller's can't be told from one that doesn't
/// exist.
/// {@category Endpoint}
class EndpointPublish extends _isc.EndpointRef {
  EndpointPublish(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'publish';

  /// Your studyset [studysetId] as published, with its releases, the newest
  /// first; null while it never was.
  _ida.Future<_ikgjci57.Publication?> publication(_isc.UuidValue studysetId) =>
      caller.callServerEndpoint<_ikgjci57.Publication?>(
        'publish',
        'publication',
        {'studysetId': studysetId},
      );

  /// The notes, PDFs and other files your studyset [studysetId]'s latest
  /// release holds, by id, which the next release's confirmation ticks
  /// from the start (ADR 0044, D9); none while it was never published, as
  /// for a studyset that isn't yours.
  _ida.Future<List<_isc.UuidValue>> releasedMaterial(
    _isc.UuidValue studysetId,
  ) => caller.callServerEndpoint<List<_isc.UuidValue>>(
    'publish',
    'releasedMaterial',
    {'studysetId': studysetId},
  );

  /// Your studysets out on Explore: published and not withdrawn, which the
  /// library marks as public.
  _ida.Future<List<_isc.UuidValue>> published() =>
      caller.callServerEndpoint<List<_isc.UuidValue>>(
        'publish',
        'published',
        {},
      );

  /// Publishes your studyset [studysetId] with everything inside it as its
  /// next release, [notes] saying what changed; at the first, under the
  /// name [slug] in its location, which stays its name from then on.
  /// [description] (rich text, as its JSON) is what Explore shows of it,
  /// when given: a studyset may introduce itself to strangers otherwise
  /// than in the library (decided 2026-10-14); without, the studyset's
  /// own description. One that isn't rich text, or is larger than
  /// [maxExploreDescription], counts as not given. [tagNames] names the
  /// tags its items carry (tag id to name), as the device reads them: the
  /// person's tags are encrypted (ADR 0019, D2). The notes, PDFs and
  /// other files in [leftOut] stay out of it (ADR 0044, D9), as the person
  /// confirmed before; null, as from apps before that step, leaves nothing
  /// out.
  ///
  /// Only a top-level studyset is published: a topic goes with its
  /// studyset ([PublishRefusal.topic], the developer's, 17 Nov 2026), and a
  /// topic published before gets no new release, nor comes back once
  /// withdrawn; [withdraw] still takes it off Explore.
  ///
  /// Throws [PublishRefusedException] when it can't be published (see
  /// [PublishRefusal]), and [NotFoundException] for a studyset that isn't
  /// yours.
  _ida.Future<_ikgjci57.Publication> publish(
    _isc.UuidValue studysetId,
    String slug,
    String notes, {
    String? description,
    Map<String, String>? tagNames,
    List<_isc.UuidValue>? leftOut,
    List<String>? releaseTags,
  }) => caller.callServerEndpoint<_ikgjci57.Publication>(
    'publish',
    'publish',
    {
      'studysetId': studysetId,
      'slug': slug,
      'notes': notes,
      'description': description,
      'tagNames': tagNames,
      'leftOut': leftOut,
      'releaseTags': releaseTags,
    },
  );

  /// Takes your published studyset [studysetId] off Explore: nobody can
  /// add it any more, and copies get no updates; its releases stay as they
  /// are. Publishing it again brings it back. Throws [NotFoundException]
  /// for a studyset you haven't published.
  _ida.Future<_ikgjci57.Publication> withdraw(_isc.UuidValue studysetId) =>
      caller.callServerEndpoint<_ikgjci57.Publication>(
        'publish',
        'withdraw',
        {'studysetId': studysetId},
      );

  /// Gives release [version] of your published studyset [studysetId]
  /// exactly [tags], its author's names for it (the developer's, 27 Nov
  /// 2026): each names one release at a time, whatever its case, so one
  /// another release carried moves here. Throws [PublishRefusedException]
  /// for a tag empty or longer than 60 characters or more than 5, and
  /// [NotFoundException] for a studyset you haven't published or a release
  /// it doesn't have.
  _ida.Future<_ikgjci57.Publication> tagRelease(
    _isc.UuidValue studysetId,
    int version,
    List<String> tags,
  ) => caller.callServerEndpoint<_ikgjci57.Publication>(
    'publish',
    'tagRelease',
    {
      'studysetId': studysetId,
      'version': version,
      'tags': tags,
    },
  );
}

class Modules {
  Modules(Client client) : _client = client;

  final Client _client;

  late final _i4gzqx1y.Caller base = _i4gzqx1y.Caller(_client);

  late final _icj1q64o.Caller federation = _icj1q64o.Caller(_client);

  late final _iaic.Caller serverpod_auth_idp = _iaic.Caller(_client);

  late final _ipulbpi2.Caller offline_sync = _ipulbpi2.Caller(_client);

  late final _iacc.Caller serverpod_auth_core = _iacc.Caller(_client);
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointAsset asset = EndpointAsset(this);

  late final EndpointDevices devices = EndpointDevices(this);

  late final EndpointDictionary dictionary = EndpointDictionary(this);

  late final EndpointDiscussions discussions = EndpointDiscussions(this);

  late final EndpointDiscussion discussion = EndpointDiscussion(this);

  late final EndpointExplore explore = EndpointExplore(this);

  late final EndpointLearningCount learningCount = EndpointLearningCount(this);

  late final EndpointFederation federation = EndpointFederation(this);

  late final EndpointFederationOperator federationOperator =
      EndpointFederationOperator(this);

  late final EndpointFeed feed = EndpointFeed(this);

  late final EndpointElsewhereFeedback elsewhereFeedback =
      EndpointElsewhereFeedback(this);

  late final EndpointFeedback feedback = EndpointFeedback(this);

  late final EndpointInbox inbox = EndpointInbox(this);

  late final EndpointGrammar grammar = EndpointGrammar(this);

  late final EndpointInstance instance = EndpointInstance(this);

  late final EndpointNews news = EndpointNews(this);

  late final EndpointPublish publish = EndpointPublish(this);

  late final Modules modules = Modules(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'asset': asset,
    'devices': devices,
    'dictionary': dictionary,
    'discussions': discussions,
    'discussion': discussion,
    'explore': explore,
    'learningCount': learningCount,
    'federation': federation,
    'federationOperator': federationOperator,
    'feed': feed,
    'elsewhereFeedback': elsewhereFeedback,
    'feedback': feedback,
    'inbox': inbox,
    'grammar': grammar,
    'instance': instance,
    'news': news,
    'publish': publish,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'base': modules.base,
    'federation': modules.federation,
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'offline_sync': modules.offline_sync,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };

  /// Creates a new client-side database session for the given path.
  ///
  /// The [path] is the file path to the SQLite database file. Since SQLite uses
  /// WAL mode, note that `[path]-shm` and `[path]-wal` files might also exist
  /// transiently for the database while the session is open.
  ///
  /// If [runMigrations] is true, pending migrations will be applied when
  /// opening the database. Be careful when setting this to false, as it might
  /// lead to inconsistencies between the models and the database.
  ///
  /// If [isDebugMode] is true, the database integrity will be verified after
  /// the migrations are applied to provide feedback of possible issues. On a
  /// Flutter application, this should be set to [kDebugMode].
  _ida.Future<_isd.ClientDatabaseSession> createSession(
    String path, {
    bool runMigrations = true,
    bool isDebugMode = false,
  }) async {
    return await _isd.ClientDatabaseSession.open(
      path,
      _il2as5qe.Protocol(),
      clientMigrations: MigrationRegistry.migrations,
      runMigrations: runMigrations,
      isDebugMode: isDebugMode,
    );
  }

  /// Creates a new client-side database session for the given path, wrapped
  /// with the `serverpod_offline_sync` engine for the tables declared with
  /// `database: sync`. See [createSession] for the [path], [runMigrations] and
  /// [isDebugMode] parameters.
  ///
  /// The [persistentUserId] is the user all local operations belong to. When
  /// omitted, the user must be passed through the transaction.
  _ida.Future<_ipulbpi2.OfflineSyncDatabaseSession> createSyncSession(
    String path, {
    bool runMigrations = true,
    bool isDebugMode = false,
    _isc.UuidValue? persistentUserId,
  }) async {
    final session = _ipulbpi2.OfflineSyncDatabaseSession.wraps(
      await createSession(
        path,
        runMigrations: runMigrations,
        isDebugMode: isDebugMode,
      ),
      syncTables: _ii3f3u05.syncTables,
      persistentUserId: persistentUserId,
    );
    await session.db.initialize();
    return session;
  }
}
