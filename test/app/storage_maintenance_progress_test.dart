import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/widgets/storage_maintenance_dialogs.dart';
import 'package:mikiosk/core/data/backup_service.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => child,
        ),
        child: const Text('Start'),
      ),
    ),
  ),
);

void main() {
  for (final operation in [StorageOperation.reset, StorageOperation.restore]) {
    testWidgets('$operation closes once after staging without rerunning work', (
      tester,
    ) async {
      var calls = 0;
      var closes = 0;
      var exits = 0;
      final closing = Completer<void>();
      await tester.pumpWidget(
        _host(
          StorageMaintenanceProgress(
            operation: operation,
            work: () async {
              calls++;
              return null;
            },
            closeDatabase: () {
              closes++;
              return closing.future;
            },
            terminate: () {
              exits++;
            },
          ),
        ),
      );
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      final close = find.byKey(const Key('storage-close-app'));
      await tester.tap(close);
      await tester.pump();
      expect(closes, 1);
      expect(exits, 0);
      expect(close, findsNothing);
      expect(find.text('Closing Mikiosk'), findsOneWidget);
      expect(
        find.text('Creating and verifying the backup. Do not close Mikiosk.'),
        findsNothing,
      );
      closing.complete();
      await tester.pump();
      expect(exits, 1);
      expect(calls, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('a stalled database close has a bounded wait', (tester) async {
    final closing = Completer<void>();
    var exits = 0;
    var calls = 0;
    await tester.pumpWidget(
      _host(
        StorageMaintenanceProgress(
          operation: StorageOperation.reset,
          work: () async {
            calls++;
            return null;
          },
          closeDatabase: () => closing.future,
          terminate: () {
            exits++;
          },
          closeTimeout: const Duration(milliseconds: 100),
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('storage-close-app')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(exits, 1);
    expect(calls, 1);
    closing.complete();
    await tester.pump();
    expect(exits, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('successful backup closes only the dialog', (tester) async {
    var closes = 0;
    var exits = 0;
    var calls = 0;
    await tester.pumpWidget(
      _host(
        StorageMaintenanceProgress(
          operation: StorageOperation.backup,
          work: () async {
            calls++;
            return '/example.mikiosk-backup';
          },
          closeDatabase: () async {
            closes++;
          },
          terminate: () {
            exits++;
          },
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Backup saved and verified.'), findsOneWidget);
    expect(find.byKey(const Key('storage-close-app')), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Close'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(closes, 0);
    expect(exits, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed staging never exposes the application close action', (
    tester,
  ) async {
    var closes = 0;
    var exits = 0;
    await tester.pumpWidget(
      _host(
        StorageMaintenanceProgress(
          operation: StorageOperation.reset,
          work: () async => throw const BackupException(BackupIssue.pending),
          closeDatabase: () async {
            closes++;
          },
          terminate: () {
            exits++;
          },
        ),
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('storage-close-app')), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Close'));
    await tester.pumpAndSettle();
    expect(closes, 0);
    expect(exits, 0);
    expect(tester.takeException(), isNull);
  });
}
