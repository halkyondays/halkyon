import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_federation_server/federation.dart';
import 'package:halkyone_federation_server/halkyone_federation_server.dart';
import 'package:halkyone_federation_server/src/database_store.dart';
import 'package:halkyone_federation_server/src/key_sealing.dart';
import 'package:test/test.dart';

import 'support/servers.dart';
import 'test_tools/serverpod_test_tools.dart';

final _now = DateTime.utc(2026, 12, 29, 12);

final ActorKeys _keys = (
  rsaPem: '-----BEGIN PRIVATE KEY-----',
  ed25519Seed: Uint8List.fromList(List.filled(32, 7)),
);

RemoteActor _actor(String host, {String name = 'bob', bool isShared = true}) =>
    RemoteActor.parse({
      'id': 'https://$host/users/$name',
      'type': 'Person',
      'inbox': 'https://$host/users/$name/inbox',
      if (isShared) 'endpoints': {'sharedInbox': 'https://$host/inbox'},
    })!;

OutgoingActivity _activity(
  String id, {
  String sender = 'ada',
  bool isPublic = true,
  String? object,
}) => OutgoingActivity(
  id: id,
  sender: sender,
  json: {'id': 'https://one.example/ap/activities/$id'},
  isPublic: isPublic,
  object: object == null ? null : Uri.parse(object),
);

void main() {
  withServerpod(
    'The store in the database',
    // It has transactions of its own, which a test's rollback can't wrap.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, _) {
      late FederationContext context;
      final store = DatabaseFederationStore(KeySealing('a' * 32));

      setUp(() => context = sessionBuilder.build().federation());
      tearDown(() => forgetEverything(context.session));

      /// Saves a follow of [identifier] by [actor].
      Future<void> followedBy(
        String identifier,
        RemoteActor actor, {
        bool isAccepted = true,
      }) async {
        await store.saveRemoteActor(context, actor, fetchedAt: _now);
        await store.saveFollower(
          context,
          Follow(
            identifier: identifier,
            remote: actor.id,
            activity: Uri.parse('${actor.id}/follows/$identifier'),
            isAccepted: isAccepted,
          ),
        );
      }

      Future<List<Delivery>> claim({DateTime? at, int limit = 100}) =>
          store.claimDeliveries(
            context,
            now: at ?? _now,
            lease: const Duration(minutes: 5),
            limit: limit,
          );

      final inbox = ToInbox(Uri.parse('https://two.example/inbox'));

      group('Keys', () {
        test(
          'come back as they were, and are sealed in the database',
          () async {
            await store.addIdentity(context, 'ada', _keys);
            final identity = (await store.identity(context, 'ada'))!;
            expect(identity.isDeleted, isFalse);
            expect(identity.keys?.rsaPem, _keys.rsaPem);
            expect(identity.keys?.ed25519Seed, _keys.ed25519Seed);
            final row = (await FederationIdentity.db.find(context.session))
                .single;
            expect(
              latin1.decode(Uint8List.sublistView(row.rsaKey!)),
              isNot(contains('PRIVATE KEY')),
            );
          },
        );

        test(
          'open neither in another row nor under another password',
          () async {
            await store.addIdentity(context, 'ada', _keys);
            final row = (await FederationIdentity.db.find(context.session))
                .single;
            await FederationIdentity.db.insertRow(
              context.session,
              FederationIdentity(
                identifier: 'eve',
                rsaKey: row.rsaKey,
                ed25519Key: row.ed25519Key,
                createdAt: _now,
              ),
            );
            await expectLater(store.identity(context, 'eve'), throwsStateError);
            await expectLater(
              DatabaseFederationStore(
                KeySealing('b' * 32),
              ).identity(context, 'ada'),
              throwsStateError,
            );
          },
        );

        test('are replaced though the old ones no longer open', () async {
          await store.addIdentity(context, 'ada', _keys);
          final now = DatabaseFederationStore(KeySealing('b' * 32));
          await expectLater(now.identity(context, 'ada'), throwsStateError);
          final ActorKeys keys = (
            rsaPem: 'new',
            ed25519Seed: Uint8List.fromList(List.filled(32, 8)),
          );
          expect(await now.replaceKeys(context, 'ada', keys), isTrue);
          final identity = (await now.identity(context, 'ada'))!;
          expect(identity.keys?.rsaPem, 'new');
          expect(identity.keys?.ed25519Seed, keys.ed25519Seed);
        });

        test('are replaced for nobody else, new or deleted', () async {
          await store.addIdentity(context, 'ada', _keys);
          await store.addIdentity(context, 'bob', _keys);
          await store.addOutgoing(
            context,
            _activity('last', isPublic: false),
            targets: [inbox],
            now: _now,
          );
          await store.deleteIdentity(context, 'ada', last: 'last');
          final ActorKeys keys = (
            rsaPem: 'new',
            ed25519Seed: _keys.ed25519Seed,
          );
          expect(await store.replaceKeys(context, 'ada', keys), isFalse);
          expect(await store.replaceKeys(context, 'eve', keys), isFalse);
          expect(await store.identity(context, 'eve'), isNull);
          for (final other in ['ada', 'bob']) {
            expect(
              (await store.identity(context, other))!.keys?.rsaPem,
              _keys.rsaPem,
            );
          }
          expect(await store.identifiers(context), {'bob'});
        });

        test('made twice at once: the first stay', () async {
          final made = await Future.wait([
            for (var i = 0; i < 5; i++)
              store.addIdentity(context, 'ada', (
                rsaPem: 'key $i',
                ed25519Seed: _keys.ed25519Seed,
              )),
          ]);
          expect({
            for (final identity in made) identity.keys?.rsaPem,
          }, hasLength(1));
        });

        test('go once their actor is deleted and nothing waits', () async {
          await store.addIdentity(context, 'ada', _keys);
          await followedBy('ada', _actor('two.example'));
          await store.addOutgoing(
            context,
            _activity('old'),
            targets: const [],
            now: _now,
          );
          await store.addOutgoing(
            context,
            _activity('last', isPublic: false),
            targets: [inbox],
            now: _now,
          );
          await store.deleteIdentity(context, 'ada', last: 'last');
          expect(await store.followerCount(context, 'ada'), 0);
          expect(await store.publicActivity(context, 'old'), isNull);

          Future<void> prune() => store.prune(
            context,
            receivedBefore: _now,
            actorsBefore: _now,
          );
          await prune();
          expect((await store.identity(context, 'ada'))?.keys, isNotNull);
          await store.finishDelivery(context, (await claim()).single);
          await prune();
          final identity = (await store.identity(context, 'ada'))!;
          expect(identity.keys, isNull);
          expect(identity.isDeleted, isTrue);
          // The identifier isn't given anew.
          expect(
            (await store.addIdentity(context, 'ada', _keys)).isDeleted,
            isTrue,
          );
        });
      });

      group('Follows', () {
        test('are found by who, by the asking and by whether agreed', () async {
          final bob = _actor('two.example');
          final eve = _actor('three.example', name: 'eve', isShared: false);
          final waiting = _actor('four.example');
          await followedBy('ada', bob);
          await followedBy('ada', _actor('two.example', name: 'cem'));
          await followedBy('ada', eve);
          await followedBy('ada', waiting, isAccepted: false);
          await followedBy('grace', bob);

          expect(await store.followerCount(context, 'ada'), 3);
          expect(await store.followerInboxes(context, 'ada'), {
            Uri.parse('https://two.example/inbox'),
            Uri.parse('https://three.example/users/eve/inbox'),
          });
          expect(
            (await store.follower(context, 'ada', waiting.id))?.isAccepted,
            isFalse,
          );
          expect(await store.follower(context, 'grace', eve.id), isNull);
          final asked = Uri.parse('${bob.id}/follows/ada');
          expect(
            (await store.followerByActivity(
              context,
              asked,
              bob.id,
            ))?.identifier,
            'ada',
          );
          expect(
            await store.followerByActivity(context, asked, eve.id),
            isNull,
          );

          final first = await store.followers(
            context,
            'ada',
            isAccepted: true,
            limit: 2,
          );
          final rest = await store.followers(
            context,
            'ada',
            isAccepted: true,
            limit: 2,
            after: first.last.remote,
          );
          expect(
            {...first, ...rest}.map((follow) => follow.remote).toSet(),
            hasLength(3),
          );
        });

        test('of several are listed by who, a page at a time', () async {
          final bob = _actor('two.example');
          final cem = _actor('two.example', name: 'cem');
          await followedBy('ada', bob);
          await followedBy('ada-s-set', bob);
          await followedBy('grace', bob);
          await followedBy('ada-s-set', cem);
          await followedBy('ada', _actor('three.example'), isAccepted: false);
          Future<Map<Uri, Set<String>>> page({
            int limit = 50,
            Uri? after,
          }) async => {
            for (final (:actor, :follows) in await store.followersOfSome(
              context,
              {'ada', 'ada-s-set'},
              limit: limit,
              after: after,
            ))
              actor.id: follows,
          };

          expect(await page(limit: 1), {
            bob.id: {'ada', 'ada-s-set'},
          });
          expect(await page(after: bob.id), {
            cem.id: {'ada-s-set'},
          });
          expect(
            await store.followersOfSome(context, const {}, limit: 50),
            isEmpty,
          );
        });

        test('of a local actor, saved again: replaced', () async {
          final bob = _actor('two.example');
          await store.saveRemoteActor(context, bob, fetchedAt: _now);
          Follow follow(int i, {required bool isAccepted}) => Follow(
            identifier: 'ada',
            remote: bob.id,
            activity: Uri.parse('https://one.example/ap/activities/$i'),
            isAccepted: isAccepted,
          );
          await store.saveFollowing(context, follow(1, isAccepted: false));
          expect(await store.localFollowersOf(context, bob.id), isEmpty);
          expect(await store.followingCount(context, 'ada'), 0);
          expect(await store.followedBy(context, 'ada'), {bob.id});
          await store.saveFollowing(context, follow(2, isAccepted: true));
          expect(await store.localFollowersOf(context, bob.id), {'ada'});
          expect(await store.followingCount(context, 'ada'), 1);
          expect(
            await store.followingByActivity(
              context,
              follow(1, isAccepted: true).activity,
            ),
            isNull,
          );
          await store.removeFollowing(context, 'ada', bob.id);
          expect(await store.following(context, 'ada', bob.id), isNull);
        });

        test('go with the remote actor, and need one', () async {
          final bob = _actor('two.example');
          await followedBy('ada', bob);
          // Read again, it is the same one.
          await store.saveRemoteActor(context, bob, fetchedAt: _now);
          expect(await store.followerCount(context, 'ada'), 1);
          await store.expireRemoteActor(context, bob.id);
          expect(
            (await store.remoteActor(context, bob.id))?.fetchedAt,
            DateTime.utc(1970),
          );
          await store.forgetRemoteActor(context, bob.id);
          expect(await store.followerCount(context, 'ada'), 0);
          await expectLater(
            store.saveFollower(
              context,
              Follow(
                identifier: 'ada',
                remote: bob.id,
                activity: bob.id,
                isAccepted: true,
              ),
            ),
            throwsStateError,
          );
        });
      });

      group('What came in', () {
        final activity = Uri.parse('https://two.example/1');

        test('counts once an inbox, however many take it at once', () async {
          Future<bool> add(String inbox) =>
              store.addReceived(context, activity, inbox: inbox, now: _now);
          final added = await Future.wait([
            for (var i = 0; i < 8; i++) add(''),
          ]);
          expect(added.where((isNew) => isNew), hasLength(1));
          expect(await add('ada'), isTrue);
        });

        test(
          'counts at no inbox any more, passed on, once it did at one',
          () async {
            Future<bool> add(String inbox, {bool isPassedOn = true}) =>
                store.addReceived(
                  context,
                  activity,
                  inbox: inbox,
                  now: _now,
                  isPassedOn: isPassedOn,
                );
            expect(await add('ada', isPassedOn: false), isTrue);
            expect(await add(''), isFalse);
            expect(await add('bella'), isFalse);
            expect(await add('bella', isPassedOn: false), isTrue);
          },
        );

        test('counts again where taking it failed', () async {
          await expectLater(
            store.atomically(context, (context) async {
              await store.addReceived(context, activity, inbox: '', now: _now);
              throw const FormatException('The listener fails.');
            }),
            throwsFormatException,
          );
          expect(
            await store.addReceived(context, activity, inbox: '', now: _now),
            isTrue,
          );
        });
      });

      test("a failure within the host's transaction leaves the rest", () async {
        await context.session.db.transaction((transaction) async {
          final within = context.session.federation(transaction);
          await store.blockDomain(within, 'two.example');
          try {
            await store.atomically(within, (context) async {
              await store.blockDomain(context, 'three.example');
              throw const FormatException('Fails.');
            });
          } on FormatException {
            // The host goes on.
          }
        });
        expect(await store.blockedDomains(context), ['two.example']);
      });

      group('Deliveries', () {
        Future<void> queue(
          String id, {
          List<DeliveryTarget>? targets,
          String? orderingKey,
          String? object,
        }) => store.addOutgoing(
          context,
          _activity(id, object: object),
          targets: targets ?? [inbox],
          now: _now,
          orderingKey: orderingKey,
        );

        test('due are claimed once, though many claim', () async {
          for (var i = 0; i < 40; i++) {
            await queue('$i');
          }
          final claims = await Future.wait([
            for (var i = 0; i < 8; i++) claim(limit: 5),
          ]);
          final ids = [
            for (final claimed in claims)
              for (final delivery in claimed) delivery.id,
          ];
          expect(ids.toSet(), hasLength(ids.length));
          expect((await claim()).length + ids.length, 40);
          expect(await claim(), isEmpty);
        });

        test('are claimed anew once the lease is over', () async {
          await queue('1');
          expect(await claim(), hasLength(1));
          expect(
            await claim(at: _now.add(const Duration(minutes: 4))),
            isEmpty,
          );
          expect(
            await claim(at: _now.add(const Duration(minutes: 5))),
            hasLength(1),
          );
        });

        test('know what goes where, and how often it was tried', () async {
          final bob = Uri.parse('https://two.example/users/bob');
          await queue('1', targets: [ToActor(bob)]);
          final delivery = (await claim()).single;
          expect(delivery.sender, 'ada');
          expect(delivery.json, _activity('1').json);
          expect(
            delivery.target,
            isA<ToActor>().having((to) => to.actor, 'actor', bob),
          );
          expect(delivery.attempts, 0);
          final later = _now.add(const Duration(hours: 1));
          await store.retryDelivery(context, delivery, later);
          expect(
            await claim(at: _now.add(const Duration(minutes: 59))),
            isEmpty,
          );
          expect((await claim(at: later)).single.attempts, 1);
        });

        test('about one thing go to an inbox one after the other', () async {
          final other = ToInbox(Uri.parse('https://three.example/inbox'));
          await queue('1', orderingKey: 'note', targets: [inbox, other]);
          await queue('2', orderingKey: 'note', targets: [inbox]);
          await queue('3', orderingKey: 'another');
          await queue('4');
          List<Object?> idsOf(List<Delivery> deliveries) => [
            for (final delivery in deliveries)
              (delivery.json['id']! as String).split('/').last,
          ]..sort();
          final first = await claim();
          expect(idsOf(first), ['1', '1', '3', '4']);
          for (final delivery in first) {
            await store.finishDelivery(context, delivery);
          }
          expect(idsOf(await claim()), ['2']);
        });

        test('go with an activity taken back', () async {
          const note = 'https://one.example/ap/objects/1';
          await queue('1', object: note);
          await queue('2');
          await queue('3');
          await store.forgetActivities(context, 'eve', object: Uri.parse(note));
          expect(await store.outboxCount(context, 'ada'), 3);
          await store.forgetActivities(context, 'ada');
          expect(await store.outboxCount(context, 'ada'), 3);
          await store.forgetActivities(
            context,
            'ada',
            object: Uri.parse(note),
            id: '2',
          );
          expect(await claim(), hasLength(1));
        });
      });

      test('the outbox has what is public, the newest first', () async {
        for (var i = 0; i < 5; i++) {
          await store.addOutgoing(
            context,
            _activity('$i', isPublic: i != 2),
            targets: const [],
            now: _now,
          );
        }
        final first = await store.outbox(context, 'ada', limit: 2);
        expect([for (final activity in first) activity.id], ['4', '3']);
        final rest = await store.outbox(context, 'ada', limit: 5, before: '3');
        expect([for (final activity in rest) activity.id], ['1', '0']);
        expect(await store.publicActivity(context, '2'), isNull);
        expect(await store.publicActivity(context, '1'), isNotNull);
      });

      test('a block forgets a server and those below it, no other', () async {
        final hosts = ['two.example', 'a.two.example', 'nottwo.example'];
        for (final host in hosts) {
          await followedBy('ada', _actor(host));
        }
        await store.addOutgoing(
          context,
          _activity('1'),
          targets: [
            for (final host in hosts) ToInbox(Uri.parse('https://$host/inbox')),
          ],
          now: _now,
        );
        await store.blockDomain(context, 'two.example');
        await store.blockDomain(context, 'two.example');
        expect(await store.blockedDomains(context), ['two.example']);
        expect(
          await store.blockedAmong(context, {'a.two.example', 'two.example'}),
          {'two.example'},
        );
        expect(await store.followerInboxes(context, 'ada'), {
          Uri.parse('https://nottwo.example/inbox'),
        });
        expect(await claim(), hasLength(1));
        await store.unblockDomain(context, 'two.example');
        expect(await store.blockedDomains(context), isEmpty);
      });

      test('pruning keeps what is of use', () async {
        final (followed, unknown) = (
          _actor('two.example'),
          _actor('x.example'),
        );
        await followedBy('ada', followed);
        await store.saveRemoteActor(context, unknown, fetchedAt: _now);
        final received = Uri.parse('https://two.example/1');
        await store.addReceived(context, received, inbox: '', now: _now);
        for (final (id, isPublic, targets) in [
          ('delivered', false, const <DeliveryTarget>[]),
          ('waiting', false, [inbox]),
          ('public', true, const <DeliveryTarget>[]),
        ]) {
          await store.addOutgoing(
            context,
            _activity(id, isPublic: isPublic),
            targets: targets,
            now: _now,
          );
        }

        await store.prune(context, receivedBefore: _now, actorsBefore: _now);
        expect(await store.remoteActor(context, unknown.id), isNotNull);
        expect(
          await store.addReceived(context, received, inbox: '', now: _now),
          isFalse,
        );

        final later = _now.add(const Duration(seconds: 1));
        await store.prune(context, receivedBefore: later, actorsBefore: later);
        expect(await store.remoteActor(context, unknown.id), isNull);
        expect(await store.remoteActor(context, followed.id), isNotNull);
        expect(
          await store.addReceived(context, received, inbox: '', now: _now),
          isTrue,
        );
        expect(
          {
            for (final row in await ActivityPubActivity.db.find(
              context.session,
            ))
              row.name,
          },
          {'waiting', 'public'},
        );
      });
    },
  );
}
