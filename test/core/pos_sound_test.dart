import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/core/presentation/pos_sound.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(PosSound.channel, null));

  test('audio failure does not prevent subsequent feedback', () async {
    var requests = 0;
    messenger.setMockMethodCallHandler(PosSound.channel, (call) async {
      requests++;
      if (requests == 1) {
        throw PlatformException(code: 'audio_unavailable');
      }
      return null;
    });
    final sound = PosSound();
    await sound.play();
    await sound.play();
    expect(requests, 2);
  });

  test('absent native audio handler is harmless', () async {
    await PosSound().play();
  });

  test('concurrent feedback requests do not accumulate', () async {
    final response = Completer<void>();
    var requests = 0;
    messenger.setMockMethodCallHandler(PosSound.channel, (call) async {
      requests++;
      await response.future;
      return null;
    });
    final sound = PosSound();
    final first = sound.play();
    await sound.play();
    expect(requests, 1);
    response.complete();
    await first;
    await sound.play();
    expect(requests, 2);
  });

  testWidgets('disposing the provider cancels a pending sound deadline', (
    tester,
  ) async {
    final response = Completer<void>();
    var requests = 0;
    messenger.setMockMethodCallHandler(PosSound.channel, (call) async {
      requests++;
      await response.future;
      return null;
    });
    final container = ProviderContainer();
    final sound = container.read(posSoundProvider);
    var completed = false;
    unawaited(
      sound.play().then<void>((_) {
        completed = true;
      }),
    );
    await tester.pump();
    expect(requests, 1);
    container.dispose();
    await tester.pump();
    expect(completed, isTrue);
    await sound.play();
    expect(requests, 1);
    // A late native reply after disposal must be harmless.
    response.complete();
    await tester.pump();
  });

  testWidgets('deadline releases the gate and ignores a late reply', (
    tester,
  ) async {
    final firstReply = Completer<void>();
    final secondReply = Completer<void>();
    var requests = 0;
    messenger.setMockMethodCallHandler(PosSound.channel, (call) async {
      requests++;
      if (requests == 1) {
        await firstReply.future;
      } else {
        await secondReply.future;
      }
      return null;
    });
    final sound = PosSound();
    addTearDown(sound.dispose);
    var firstCompleted = false;
    unawaited(
      sound.play().then<void>((_) {
        firstCompleted = true;
      }),
    );
    await tester.pump();
    expect(requests, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(firstCompleted, isTrue);
    final second = sound.play();
    await tester.pump();
    expect(requests, 2);
    firstReply.complete();
    await tester.pump();
    await sound.play();
    expect(requests, 2);
    secondReply.complete();
    await tester.pump();
    await second;
    await sound.play();
    expect(requests, 3);
  });
}
