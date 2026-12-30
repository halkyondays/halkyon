import 'dart:async';

import 'package:halkyone_halkyon_server/src/distribution/read_slots.dart';
import 'package:test/test.dart';

void main() {
  /// Has [network] read until what is returned completes.
  ({Completer<void> done, Future<bool> isGiven}) reading(
    ReadSlots slots,
    String network,
    List<String> begun,
  ) {
    final done = Completer<void>();
    return (
      done: done,
      isGiven: slots
          .read(network, () async {
            begun.add(network);
            await done.future;
            return true;
          })
          .then((given) => given ?? false),
    );
  }

  test('one network leaves the others room, and waits for its own', () async {
    final slots = ReadSlots(atOnce: 3, ofOne: 2);
    final begun = <String>[];
    final greedy = [
      for (var i = 0; i < 4; i++) reading(slots, 'greedy', begun),
    ];
    final other = reading(slots, 'other', begun);
    await pumpEventQueue();
    expect(begun, ['greedy', 'greedy', 'other']);

    // One's place goes to who waited, though somebody else came before them
    // who has all they may.
    final third = reading(slots, 'third', begun);
    other.done.complete();
    expect(await other.isGiven, isTrue);
    await pumpEventQueue();
    expect(begun, ['greedy', 'greedy', 'other', 'third']);

    greedy.first.done.complete();
    await pumpEventQueue();
    expect(begun.where((each) => each == 'greedy'), hasLength(3));

    for (final each in [...greedy.skip(1), third]) {
      each.done.complete();
    }
    expect(
      await [
        for (final each in [...greedy, third]) each.isGiven,
      ].wait,
      everyElement(isTrue),
    );
  });

  test('a read that fails gives its place back', () async {
    final slots = ReadSlots(atOnce: 1);
    await expectLater(
      slots.read('a', () async => throw StateError('No repository')),
      throwsStateError,
    );
    expect(await slots.read('a', () async => 1), 1);
  });

  test('who waits too long, or behind too many, is refused, and holds up '
      'nobody', () async {
    final slots = ReadSlots(
      atOnce: 1,
      waitingOfOne: 1,
      waitingInAll: 2,
      patience: const Duration(milliseconds: 100),
    );
    final begun = <String>[];
    final first = reading(slots, 'a', begun);
    final waiting = [
      for (final network in ['a', 'a', 'b', 'c'])
        reading(slots, network, begun).isGiven,
    ];
    expect(await waiting.wait, [false, false, false, false]);
    first.done.complete();
    expect(await first.isGiven, isTrue);
    expect(await slots.read('b', () async => 1), 1);
    expect(begun, ['a']);
  });
}
