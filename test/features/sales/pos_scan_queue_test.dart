import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/features/sales/presentation/pos_scan_queue.dart';

void main() {
  test(
    'queue preserves FIFO order and repeated codes with a bounded backlog',
    () async {
      final queue = PosScanQueue(capacity: 2);
      final gate = Completer<void>();
      final seen = <String>[];
      final first = queue.submit((current) async {
        seen.add('001');
        await gate.future;
        expect(current(), isTrue);
      })!;
      final second = queue.submit((_) async {
        seen.add('001');
      })!;
      expect(queue.busy, isTrue);
      expect(queue.submit((_) async => fail('Queue is full')), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(seen, ['001']);
      gate.complete();
      await first;
      await second;
      await queue.settled;
      expect(seen, ['001', '001']);
      expect(queue.busy, isFalse);
      queue.dispose();
      expect(queue.submit((_) async => fail('Queue is disposed')), isNull);
    },
  );

  test('a failed task does not poison later work', () async {
    final queue = PosScanQueue();
    final failed = queue.submit(
      (_) async => throw StateError('lookup failed'),
    )!;
    final assertion = expectLater(failed, throwsStateError);
    var ran = false;
    final next = queue.submit((_) async {
      ran = true;
    })!;
    await assertion;
    await next;
    expect(ran, isTrue);
    expect(queue.busy, isFalse);
  });

  test(
    'revocation skips queued work and invalidates an in-flight lookup',
    () async {
      final queue = PosScanQueue();
      final gate = Completer<void>();
      final first = queue.submit((current) async {
        await gate.future;
        expect(current(), isFalse);
      })!;
      final next = queue.submit((_) async => fail('Revoked task executed'))!;
      await Future<void>.delayed(Duration.zero);
      queue.cancelPending();
      gate.complete();
      await first;
      await next;
      expect(queue.busy, isFalse);
      var ran = false;
      await queue.submit((current) async {
        ran = current();
      })!;
      expect(ran, isTrue);
    },
  );
}
