import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/sales/presentation/pos_write_queue.dart';

void main() {
  test('bounded FIFO survives a failed write and reports idle', () async {
    final queue = PosWriteQueue(capacity: 2);
    addTearDown(queue.dispose);
    final started = Completer<void>();
    final gate = Completer<void>();
    final events = <String>[];
    final busy = <bool>[];
    Future<bool>? submit(Future<void> Function() work) => queue.submit(
      work,
      canStart: () => true,
      onError: () => events.add('error'),
      onBusyChanged: () => busy.add(queue.busy),
    );
    final first = submit(() async {
      events.add('first');
      started.complete();
      await gate.future;
      throw StateError('disk');
    })!;
    final second = submit(() async => events.add('second'))!;
    expect(submit(() async => events.add('overflow')), isNull);
    await started.future;
    gate.complete();
    expect(await first, isFalse);
    expect(await second, isTrue);
    await queue.settled;
    expect(events, ['first', 'error', 'second']);
    expect(busy, [true, false]);
    expect(queue.busy, isFalse);
  });

  for (final dispose in [false, true]) {
    test(
      'queued work is rejected after ${dispose ? 'dispose' : 'revocation'}',
      () async {
        final queue = PosWriteQueue();
        addTearDown(queue.dispose);
        final started = Completer<void>();
        final gate = Completer<void>();
        var allowed = true;
        var ran = false;
        Future<bool>? submit(Future<void> Function() work) => queue.submit(
          work,
          canStart: () => allowed,
          onError: () => fail('Unexpected failure'),
          onBusyChanged: () {},
        );
        final first = submit(() async {
          started.complete();
          await gate.future;
        })!;
        final second = submit(() async {
          ran = true;
        })!;
        await started.future;
        if (dispose) {
          queue.dispose();
        } else {
          allowed = false;
        }
        gate.complete();
        expect(await first, isTrue);
        expect(await second, isFalse);
        await queue.settled;
        expect(ran, isFalse);
        expect(queue.busy, isFalse);
      },
    );
  }
}
