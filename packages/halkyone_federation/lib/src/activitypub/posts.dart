import 'dart:convert';

import 'package:halkyone_federation/src/activitypub/addresses.dart';
import 'package:halkyone_federation/src/activitypub/documents.dart';
import 'package:halkyone_federation/src/activitypub/federation_client.dart';
import 'package:halkyone_federation/src/activitypub/local_actors.dart';
import 'package:halkyone_federation/src/activitypub/outbox.dart';
import 'package:halkyone_federation/src/net/http_message.dart';
import 'package:meta/meta.dart';

/// Somebody named in a post, here or elsewhere.
@immutable
final class const Mention({
  required final Uri actor,

  /// How they are named, `@bob@two.example`.
  required final String name,
});

/// What a post says: HTML, with whom and what it names, as other servers
/// want to be told apart from the text. `Posts.compose` makes it of what
/// somebody typed.
@immutable
final class const NoteText({
  /// Sent as it is: whatever somebody typed must be escaped in it.
  required final String html,
  final List<Mention> mentions = const [],

  /// Each hashtag, without its `#`, and the page listing it.
  final Map<String, Uri> hashtags = const {},
});

/// A picture, a video or another file of a post.
@immutable
final class const Attachment({
  required final Uri url,
  required final String mediaType,

  /// What it shows, for those who can't see it.
  final String? description,
  final int? width,
  final int? height,
});

/// What a [Note] is to other software.
enum NoteType(final String name) {
  /// A post or a reply, shown as it is.
  note('Note'),

  /// What begins a thread in a group and has a title, as Lemmy, Mbin and
  /// PieFed list it. Mastodon shows its title and a link to its page.
  page('Page'),
}

/// A post, as most of the fediverse knows it.
@immutable
final class const Note({
  /// What its address is made of (`FederationAddresses.object`), for good.
  required final String id,
  required final NoteText text,
  required final DateTime publishedAt,

  /// When it was last changed; null for never.
  final DateTime? editedAt,

  /// What it answers, and by whom that is, who is sent it. Mastodon tells
  /// them of it only where [text] mentions them too.
  final ({Uri object, Uri author})? inReplyTo,

  /// Shown instead of it until somebody wants to see more; plain text.
  final String? warning,
  final List<Attachment> attachments = const [],

  /// Its page for people.
  final Uri? url,

  /// The language it is in, `en`.
  final String? language,
  final NoteType type = NoteType.note,

  /// Its title, as plain text; a [NoteType.page] needs one.
  final String? title,

  /// The group it is posted in, here or elsewhere, which passes it on to who
  /// follows the group (FEP-1b12, `Posts.passOn`).
  final Uri? group,
}) {
  /// Whom it is sent to for what it says.
  Set<Uri> get _concerned => {
    for (final mention in text.mentions) mention.actor,
    ?inReplyTo?.author,
    ?group,
  };
}

/// The JSON-LD names a [Note] uses that ActivityStreams doesn't have.
const _terms = {'Hashtag': 'as:Hashtag', 'sensitive': 'as:sensitive'};

/// More than this many people named in one text are left as text: each may
/// be a server to ask.
const _maxMentions = 20;

// Each part is bounded, so that no text takes long.
final _named = RegExp(
  r'(?<url>https?://[^\s<>"]{1,2000})'
  r'|(?<![\p{L}\p{N}_/@.])@(?<user>[A-Za-z0-9_](?:[A-Za-z0-9_.-]{0,126}[A-Za-z0-9_])?)'
  '(?:@(?<domain>[A-Za-z0-9](?:[A-Za-z0-9.-]{0,251}[A-Za-z0-9])?(?::[0-9]{1,5})?))?'
  r'|(?<![\p{L}\p{N}_/&#])#(?<tag>[\p{L}\p{M}\p{N}_]{1,100})',
  unicode: true,
);

/// What ends a sentence, not the address before it.
final _trailing = RegExp(r'''[.,;:!?'*]$''');

/// Posts, likes and boosts of this server's actors, in the shape other
/// servers expect. All of it is `FederationServer.publish` underneath, which
/// does whatever this doesn't.
final class Posts<C>({
  required final FederationAddresses _addresses,
  required final LocalActors<C> _actors,
  required final Outbox<C> _outbox,
  required final String _accountDomain,

  /// The actor of another server by its name.
  required final Future<RemoteActor?> Function(C context, String name) _find,
}) {
  /// [text], as somebody typed it, as a post's: escaped, in paragraphs,
  /// web addresses as links, `@ada` and `@bob@two.example` as mentions, and
  /// `#hashtags` as links to [hashtagPage], or as mere text without one.
  ///
  /// Who can't be found stays text. Asks the servers of those named, so
  /// better called outside a transaction.
  Future<NoteText> compose(
    C context,
    String text, {
    Uri Function(String hashtag)? hashtagPage,
  }) async {
    final typed = text.replaceAll(RegExp('\r\n?'), '\n').trim();
    final mentions = <String, ({Mention mention, Uri page, String user})?>{};
    final hashtags = <String, Uri>{};
    final html = StringBuffer();
    var at = 0;
    for (final match in _named.allMatches(typed)) {
      html.write(_escaped(typed.substring(at, match.start)));
      at = match.end;
      final all = match[0]!;
      if (match.namedGroup('url') != null) {
        final address = _addressIn(all);
        html
          ..write(uriOf(address) == null ? _escaped(address) : _link(address))
          ..write(_escaped(all.substring(address.length)));
      } else if (match.namedGroup('user') case final user?) {
        final name = all.toLowerCase();
        if (!mentions.containsKey(name) && mentions.length < _maxMentions) {
          mentions[name] = await _mentioned(
            context,
            user,
            match.namedGroup('domain'),
          );
        }
        html.write(switch (mentions[name]) {
          (:final page, :final user, mention: _) =>
            '<span class="h-card"><a href="${_escaped('$page')}" '
                'class="u-url mention">@<span>${_escaped(user)}</span></a>'
                '</span>',
          null => _escaped(all),
        });
      } else {
        final tag = match.namedGroup('tag')!;
        // `#1` is a number.
        final page = hashtagPage == null || RegExp(r'^[0-9_]+$').hasMatch(tag)
            ? null
            : hashtagPage(tag);
        if (page == null) {
          html.write(_escaped(all));
        } else {
          hashtags[tag] = page;
          html.write(
            '<a href="${_escaped('$page')}" class="mention hashtag" '
            'rel="tag">#<span>${_escaped(tag)}</span></a>',
          );
        }
      }
    }
    html.write(_escaped(typed.substring(at)));
    final byActor = {
      for (final found in mentions.values.nonNulls)
        found.mention.actor: found.mention,
    };
    return NoteText(
      html: [
        for (final paragraph in '$html'.split(RegExp(r'\n{2,}')))
          if (paragraph.isNotEmpty)
            '<p>${paragraph.replaceAll('\n', '<br>')}</p>',
      ].join(),
      mentions: byActor.values.toList(),
      hashtags: hashtags,
    );
  }

  Future<({Mention mention, Uri page, String user})?> _mentioned(
    C context,
    String user,
    String? domain,
  ) async {
    final host = domain?.toLowerCase();
    if (host == null ||
        host == _accountDomain ||
        host == authorityOf(_addresses.origin)) {
      final identifier = await _actors.identifierOf(context, user);
      final actor = identifier == null
          ? null
          : await _actors.byIdentifier(context, identifier);
      if (actor == null) {
        return null;
      }
      final id = _addresses.actor(actor.identifier);
      return (
        mention: Mention(actor: id, name: '@${actor.username}@$_accountDomain'),
        page: actor.url ?? id,
        user: actor.username,
      );
    }
    try {
      final actor = await _find(context, '@$user@$host');
      return actor == null
          ? null
          : (
              mention: Mention(actor: actor.id, name: '@$user@$host'),
              page: actor.uri('url') ?? actor.id,
              user: user,
            );
    } on FetchException {
      return null;
    }
  }

  /// [note] by [sender] for [audience], as others read it: what
  /// `LocalActors.object` answers where the note is public. Keep it, or make
  /// it again of the same three.
  Map<String, Object?> documentOf(
    Note note, {
    required String sender,
    required Audience audience,
  }) {
    final NoteText(:html, :mentions, :hashtags) = note.text;
    return {
      '@context': const [activityStreamsContext, _terms],
      'id': '${_addresses.object(note.id)}',
      'type': note.type.name,
      'attributedTo': '${_addresses.actor(sender)}',
      ..._audienceOf(note, audience).addressing(_addresses.followers(sender)),
      'published': timestamp(note.publishedAt),
      if (note.editedAt case final at?) 'updated': timestamp(at),
      if (note.inReplyTo case (:final object, author: _))
        'inReplyTo': '$object',
      'name': ?note.title,
      if (note.group case final group?) 'audience': '$group',
      'summary': note.warning == null ? null : _escaped(note.warning!),
      'sensitive': note.warning != null,
      'content': html,
      if (note.language case final language?) 'contentMap': {language: html},
      if (note.url case final url?) 'url': '$url',
      'tag': [
        for (final Mention(:actor, :name) in mentions)
          {'type': 'Mention', 'href': '$actor', 'name': name},
        for (final MapEntry(key: tag, value: page) in hashtags.entries)
          {'type': 'Hashtag', 'href': '$page', 'name': '#$tag'},
      ],
      'attachment': [
        for (final attachment in note.attachments)
          {
            'type': 'Document',
            'mediaType': attachment.mediaType,
            'url': '${attachment.url}',
            'name': ?attachment.description,
            'width': ?attachment.width,
            'height': ?attachment.height,
          },
      ],
    };
  }

  static Audience _audienceOf(Note note, Audience audience) =>
      audience.including(note._concerned);

  /// Has [sender] post [note]: to [audience], to whom it mentions and whom
  /// it answers. Returns the activity's address.
  Future<Uri> post(
    C context, {
    required String sender,
    required Note note,
    required Audience audience,
  }) => _say(context, 'Create', sender, note, audience);

  /// Tells who was told of [note] that it says something else now, since
  /// [Note.editedAt].
  Future<Uri> edit(
    C context, {
    required String sender,
    required Note note,
    required Audience audience,
  }) {
    if (note.editedAt == null) {
      throw ArgumentError.value(note, 'note', 'Has no editedAt');
    }
    return _say(context, 'Update', sender, note, audience);
  }

  Future<Uri> _say(
    C context,
    String type,
    String sender,
    Note note,
    Audience audience,
  ) => _outbox.publish(
    context,
    sender: sender,
    type: type,
    object: documentOf(note, sender: sender, audience: audience)
      ..remove('@context'),
    audience: _audienceOf(note, audience),
    terms: const [_terms],
  );

  /// Tells who was told of the post [id] that it is gone; [audience] is
  /// theirs, with whom it mentioned and answered.
  Future<Uri> delete(
    C context, {
    required String sender,
    required String id,
    required Audience audience,
  }) => _outbox.publish(
    context,
    sender: sender,
    type: 'Delete',
    object: {'id': '${_addresses.object(id)}', 'type': 'Tombstone'},
    audience: audience,
  );

  /// Has [sender] like [object], and tells its [author]. Keep the address it
  /// returns: [unlike] needs it.
  Future<Uri> like(
    C context, {
    required String sender,
    required Uri object,
    required Uri author,
  }) => _outbox.publish(
    context,
    sender: sender,
    type: 'Like',
    object: object,
    audience: Audience.only({author}),
  );

  /// Takes back the like of [object] that [like] returned as [activity].
  Future<Uri> unlike(
    C context, {
    required String sender,
    required Uri activity,
    required Uri object,
    required Uri author,
  }) => _undo(
    context,
    'Like',
    sender: sender,
    activity: activity,
    object: object,
    audience: Audience.only({author}),
  );

  /// Has [sender] show [object], which must be public, to their followers,
  /// and tells its [author]. Keep the address it returns: [unboost] needs
  /// it.
  Future<Uri> boost(
    C context, {
    required String sender,
    required Uri object,
    required Uri author,
  }) => _outbox.publish(
    context,
    sender: sender,
    type: 'Announce',
    object: object,
    audience: Audience.public(actors: {author}),
  );

  /// Takes back the boost of [object] that [boost] returned as [activity].
  Future<Uri> unboost(
    C context, {
    required String sender,
    required Uri activity,
    required Uri object,
    required Uri author,
  }) => _undo(
    context,
    'Announce',
    sender: sender,
    activity: activity,
    object: object,
    audience: Audience.public(actors: {author}),
  );

  /// Has the group [sender] pass [activity], another actor's and as that one
  /// sent it, on to its followers: how a thread in a group, its replies and
  /// what becomes of them reach everyone following the group (FEP-1b12, as
  /// Lemmy does). Mastodon looks only at what is [boost]ed, so a group boosts
  /// what begins a thread too. It isn't in the group's outbox: that would show
  /// for good what its writer may delete.
  Future<Uri> passOn(
    C context, {
    required String sender,
    required Map<String, Object?> activity,
  }) => _outbox.publish(
    context,
    sender: sender,
    type: 'Announce',
    object: activity,
    audience: const Audience.public(),
    // In the order it happened to what it is about.
    orderingKey: uriOf(activity['object'])?.toString(),
    isShown: false,
  );

  Future<Uri> _undo(
    C context,
    String type, {
    required String sender,
    required Uri activity,
    required Uri object,
    required Audience audience,
  }) => _outbox.publish(
    context,
    sender: sender,
    type: 'Undo',
    object: {
      'id': '$activity',
      'type': type,
      'actor': '${_addresses.actor(sender)}',
      'object': '$object',
    },
    audience: audience,
    // As what is undone, so that it comes after it.
    orderingKey: '$object',
  );

  /// The local actors that [object], of another server, names: those it is
  /// addressed to or mentions.
  Set<String> addressedHere(ApObject object) => {
    for (final uri in [
      ...object.uris('to'),
      ...object.uris('cc'),
      ...object.uris('audience'),
      ...object.mentions,
    ])
      ?_addresses.identifierAt(uri),
  };

  /// The address [text] begins with, without what ends the sentence: a
  /// closing bracket belongs to it only where it opened one.
  static String _addressIn(String text) {
    var address = text;
    while (true) {
      final isBracketed =
          address.endsWith(')') &&
          ')'.allMatches(address).length > '('.allMatches(address).length;
      if (!isBracketed && !_trailing.hasMatch(address)) {
        return address;
      }
      address = address.substring(0, address.length - 1);
    }
  }

  static String _link(String address) =>
      '<a href="${_escaped(address)}" target="_blank" '
      'rel="nofollow noopener noreferrer">${_escaped(address)}</a>';

  static String _escaped(String text) => const HtmlEscape().convert(text);
}
