import 'dart:io';

import 'package:flutter/services.dart' show PlatformException, SystemChannels;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/features/access/data/local_access_service.dart';
import 'package:mikiosk/features/access/data/access_credentials.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/presentation/access_controller.dart';
import 'package:mikiosk/features/access/presentation/access_fields.dart';
import 'package:mikiosk/features/access/presentation/access_screen.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('secret fields reject invalid edits without truncating', (
    tester,
  ) async {
    final password = TextEditingController();
    final pin = TextEditingController();
    addTearDown(password.dispose);
    addTearDown(pin.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AccessSecretField(
                controller: password,
                label: 'Password',
                enabled: true,
              ),
              AccessSecretField(
                controller: pin,
                label: 'PIN',
                enabled: true,
                pin: true,
              ),
            ],
          ),
        ),
      ),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'valid password');
    await tester.enterText(fields.at(0), 'a' * 257);
    expect(password.text, 'valid password');
    await tester.enterText(fields.at(1), '048295');
    await tester.enterText(fields.at(1), '048295a');
    expect(pin.text, '048295');
    await tester.enterText(fields.at(1), '012345678');
    expect(pin.text, '048295');
    await tester.enterText(fields.at(1), '04829573');
    expect(pin.text, '04829573');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('setup requires recovery confirmation and fits narrow viewport', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('mikiosk-access-ui-');
    final service = LocalAccessService.create(directory, const SystemClock());
    final controller = AccessController(service);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      service.close();
      directory.deleteSync(recursive: true);
    });
    tester.view.physicalSize = const Size(520, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: PosPalette.light(),
        locale: const Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AccessScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Set up owner access'), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, 'Confirm');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    final copy = find.text('Copy recovery key');
    final expectedKey = tester
        .widget<SelectableText>(find.byType(SelectableText))
        .data;
    expect(expectedKey, isNotNull);
    final messenger = tester.binding.defaultBinaryMessenger;
    Object? copiedText;
    var failCopy = true;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        if (failCopy) {
          throw PlatformException(code: 'clipboard-unavailable');
        }
        copiedText = (call.arguments as Map<Object?, Object?>)['text'];
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not copy the key. Select and copy it manually.'),
      findsOneWidget,
    );
    expect(copiedText, isNull);
    failCopy = false;
    await tester.ensureVisible(copy);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copiedText, expectedKey);
    expect(
      find.text(
        'Key copied. Save it in a safe place and clear any clipboard history.',
      ),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    final saved = find.byType(CheckboxListTile);
    await tester.ensureVisible(saved);
    await tester.tap(saved);
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump();
    expect(
      find.text('Check the fields, credential requirements and confirmation.'),
      findsOneWidget,
    );
    expect(controller.configured, isFalse);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'cashier panel excludes administration and lock removes the session',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'mikiosk-access-ui-',
      );
      final service = LocalAccessService.create(directory, const SystemClock());
      final controller = AccessController(service);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
        await controller.settled;
        service.close();
        directory.deleteSync(recursive: true);
      });
      await tester.runAsync(() async {
        const password = 'a memorable owner passphrase';
        expect(
          await controller.enroll('Owner', password, RecoveryKey.generate()),
          isTrue,
        );
        expect(
          await controller.unlock(controller.profiles.single.id, password),
          isTrue,
        );
        expect(
          await controller.addCashier(password, 'Cashier profile', '048295'),
          isTrue,
        );
        final cashier = controller.profiles.singleWhere(
          (profile) => profile.role == OperatorRole.cashier,
        );
        expect(await controller.unlock(cashier.id, '048295'), isTrue);
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: PosPalette.dark(),
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: AccessScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Session unlocked'), findsOneWidget);
      expect(find.text('Add cashier'), findsNothing);
      await tester.tap(find.byTooltip('Lock'));
      await tester.pumpAndSettle();
      expect(find.text('Unlock Mikiosk'), findsOneWidget);
      expect(controller.operator, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
