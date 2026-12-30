import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/news/news.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../support/news_due.dart';
import '../support/sync_database.dart';
import '../test_tools/serverpod_test_tools.dart';

ByteData _json(Map<String, Object?> json) =>
    ByteData.sublistView(utf8.encode(jsonEncode(json)));

String _rich(String text) => jsonEncode({
  'formatVersion': 1,
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {'insert': text},
          ],
        },
      },
    ],
  },
});

/// Whom the instance wakes for news (ADR 0054, D13): only devices that asked
/// for it, for what is new in their person's inbox, never for what they did
/// themselves.
void main() {
  withServerpod(
    'News',
    (sessionBuilder, endpoints) {
      late Session session;
      late UuidValue alice;
      late UuidValue bob;
      late UuidValue carol;
      late UuidValue bobsPhone;
      late UuidValue studyset;
      late UuidValue publication;
      final people = <UuidValue>[];

      TestSessionBuilder on(
        UuidValue person, {
        UuidValue? device,
        Set<Scope>? scopes,
      }) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          person.uuid,
          scopes ?? {identified},
          authId: device?.uuid,
        ),
      );

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        session = sessionBuilder.build();
        repositoriesFolder = await Directory.systemTemp.createTemp('repos-');
        Future<UuidValue> person(String handle) async {
          final id = (await AuthServices.instance.authUsers.create(
            session,
            scopes: {identified},
          )).id;
          people.add(id);
          await saveProfile(session, id, handle: handle);
          return id;
        }

        alice = await person('alice');
        bob = await person('bob');
        carol = await person('carol');
        studyset = await asPerson(
          session,
          alice,
          (transaction) async => (await Studyset.db.insertRow(
            session,
            Studyset(
              payload: _json({
                'schemaVersion': 5,
                'title': 'Japanese',
                'license': 'CC-BY-SA-4.0',
              }),
            ),
            transaction: transaction,
          )).id!,
        );
        publication = (await endpoints.publish.publish(
          on(alice),
          studyset,
          'japanese',
          '',
        )).publicId;
        bobsPhone = await signInNotified(
          session,
          sessionBuilder,
          endpoints,
          bob,
        );
        for (final person in [alice, carol]) {
          await signInNotified(session, sessionBuilder, endpoints, person);
        }
      });

      tearDown(() async {
        for (final person in people) {
          await deletePerson(session, person);
        }
        people.clear();
        await newsDue(session);
        await repositoriesFolder.delete(recursive: true);
        repositoriesFolder = null;
      });

      Future<UuidValue> ask(UuidValue by) => endpoints.discussion.ask(
        on(by),
        publication,
        DiscussionTarget(kind: 'studyset', item: studyset.uuid, version: 1),
        'Meaning of は here?',
        _rich('Why は and not が?'),
      );

      group('a device', () {
        Future<List<NewsDevice>> devicesOf(UuidValue person) =>
            NewsDevice.db.find(
              session,
              where: (t) => t.authUserId.equals(person),
            );

        test('is woken once it asks for it, and not once it asks no '
            'more', () async {
          await endpoints.news.wake(on(bob, device: bobsPhone), on: true);
          expect((await devicesOf(bob)).single.sessionId, bobsPhone);

          await endpoints.news.wake(on(bob, device: bobsPhone), on: false);
          expect(await devicesOf(bob), isEmpty);
          await ask(alice);
          await ask(bob);
          expect(await newsDue(session), {alice});
        });

        test("doesn't switch another's off, nor without an "
            'identity', () async {
          await endpoints.news.wake(
            on(carol, device: await signInNewDevice(session, carol)),
            on: false,
          );
          expect(await devicesOf(bob), hasLength(1));
          expect(await devicesOf(carol), hasLength(1));
          for (final caller in [
            sessionBuilder,
            on(bob, device: bobsPhone, scopes: const {}),
          ]) {
            await expectLater(
              () => endpoints.news.wake(caller, on: false),
              throwsA(anything),
            );
            await expectLater(
              () => endpoints.news.posts(caller),
              throwsA(anything),
            );
          }
          expect(await devicesOf(bob), hasLength(1));
        });

        test('is forgotten with its session, and with its person', () async {
          await AuthServices.instance.tokenManager.revokeToken(
            session,
            tokenId: bobsPhone.uuid,
          );
          await forgetEndedNewsDevices(session);
          expect(await devicesOf(bob), isEmpty);
          expect(await devicesOf(carol), hasLength(1));

          await deletePerson(session, carol);
          people.remove(carol);
          expect(await devicesOf(carol), isEmpty);
        });
      });

      test('a question, answers, comments and an accepted answer are news to '
          'everybody in the discussion but who wrote', () async {
        final question = await ask(bob);
        expect(await newsDue(session), {alice});

        final answer = await endpoints.discussion.answer(
          on(alice),
          question,
          _rich('It marks the topic.'),
        );
        expect(await newsDue(session), {bob});

        await endpoints.discussion.comment(
          on(carol),
          answer,
          _rich('Thank you!'),
        );
        expect(await newsDue(session), {alice, bob});

        await endpoints.discussion.accept(on(bob), question, answer);
        expect(await newsDue(session), {alice, carol});
        await endpoints.discussion.accept(on(bob), question, null);
        expect(await newsDue(session), isEmpty, reason: 'Taken back quietly.');
      });

      group('after a sync', () {
        OfflineSyncReceivedMerge merge(
          UuidValue by, {
          Set<String> tables = const {'feedback_thread'},
        }) => OfflineSyncReceivedMerge(
          syncingUserId: by,
          spaceUuid: by,
          peerNodeId: const Uuid().v7obj(),
          syncedHlc: Hlc.zero(by),
          batchHlc: Hlc.zero(by),
          affectedTables: tables,
        );

        test('a report is news to the author, their reply and decision to who '
            'wrote it', () async {
          final thread = await asPerson(
            session,
            bob,
            (transaction) async => (await FeedbackThread.db.insertRow(
              session,
              FeedbackThread(
                publicationId: publication,
                kind: 'report',
                payload: _json({'schemaVersion': 1, 'body': 'A typo.'}),
              ),
              transaction: transaction,
            )).id!,
          );
          await noteFeedbackNews(session, merge(bob));
          expect(await newsDue(session), {alice});
          await noteFeedbackNews(session, merge(bob, tables: {'card_review'}));
          await noteFeedbackNews(session, merge(carol));
          expect(await newsDue(session), isEmpty);

          await asPerson(
            session,
            alice,
            (transaction) => FeedbackMessage.db.insertRow(
              session,
              FeedbackMessage(
                threadId: thread,
                payload: _json({'schemaVersion': 1, 'body': 'Thanks!'}),
              ),
              transaction: transaction,
            ),
          );
          await noteFeedbackNews(
            session,
            merge(alice, tables: {'feedback_message'}),
          );
          expect(await newsDue(session), {bob});

          await asPerson(
            session,
            alice,
            (transaction) => FeedbackDecision.db.insertRow(
              session,
              FeedbackDecision(threadId: thread, decision: 'closed'),
              transaction: transaction,
            ),
          );
          await noteFeedbackNews(
            session,
            merge(alice, tables: {'feedback_decision'}),
          );
          expect(await newsDue(session), {bob});
        });
      });

      test('who is due is told once', () async {
        await ask(bob);
        await ask(carol);

        expect(await tellDueNews(session), 1);
        expect(await tellDueNews(session), 0);
      });
    },
    rollbackDatabase: RollbackDatabase.disabled,
    databaseInterceptor: syncDatabaseInterceptor,
  );
}
