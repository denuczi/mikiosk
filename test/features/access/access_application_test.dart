import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/access_application.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/app/store_entry_screen.dart';
import 'package:mikiosk/app/widgets/workspace_session_menu.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';
import 'package:mikiosk/core/data/app_database.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/core/domain/app_preferences.dart';
import 'package:mikiosk/core/domain/money.dart';
import 'package:mikiosk/features/access/data/access_credentials.dart';
import 'package:mikiosk/features/access/data/access_installation.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/features/access/presentation/access_screen.dart';
import 'package:mikiosk/features/catalog/data/product_image_store.dart';
import 'package:mikiosk/features/app_settings/presentation/app_preferences_controller.dart';
import 'package:mikiosk/features/regional/domain/country_pack.dart';
import 'package:mikiosk/features/regional/domain/country_pack_catalog.dart';

void main() {
  testWidgets(
    'enabling protection replaces the workspace container and revokes legacy access',
    (tester) async {
      final root = Directory.systemTemp.createTempSync('mikiosk-access-host-');
      final service = openAccessInstallation(root, const SystemClock());
      final database = AppDatabase(NativeDatabase.memory());
      final preferences = AppPreferencesController(
        initial: const AppPreferences(language: AppLanguagePreference.en),
      );
      final catalog = CountryPackCatalog(
        CountryPack(
          id: 'generic',
          version: 1,
          locale: 'en',
          currency: Currency('USD', 2),
          cashRoundingMinorUnits: 1,
          fiscalMode: 'non_fiscal',
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await Future<void>.delayed(Duration.zero);
        });
        preferences.dispose();
        root.deleteSync(recursive: true);
      });
      var imagePreparations = 0;
      await tester.pumpWidget(
        AccessApplication(
          service: service,
          database: database,
          preferences: preferences,
          catalog: catalog,
          startedAt: 0,
          prepareImages: (_) async {
            imagePreparations++;
            return ProductImageStore(baseDirectory: root);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StoreEntryScreen), findsOneWidget);
      final legacy = ProviderScope.containerOf(
        tester.element(find.byType(StoreEntryScreen)),
        listen: false,
      );
      final oldScope = legacy.read(commercialAccessProvider);
      expect(imagePreparations, 0);
      final imageStore = await legacy.read(productImageStoreProvider.future);
      expect(imagePreparations, 1);
      final controls = legacy.read(workspaceAccessControlsProvider)!;
      final controller = legacy.read(ownerApprovalControllerProvider)!;
      expect(oldScope.allows(AccessAction.sell), isTrue);
      expect(await controls.openAccount(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(StoreEntryScreen), findsNothing);
      expect(find.byType(AccessScreen), findsOneWidget);
      expect(
        tester.widget<AccessScreen>(find.byType(AccessScreen)).production,
        isTrue,
      );
      expect(oldScope.allows(AccessAction.sell), isFalse);
      expect(
        await tester.runAsync(
          () => controller.enroll('Owner', 'Tienda42', RecoveryKey.generate()),
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(find.text('Unlock Mikiosk'), findsOneWidget);
      expect(
        await tester.runAsync(
          () => controller.unlock(controller.profiles.single.id, 'Tienda42'),
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      final ownerContainer = ProviderScope.containerOf(
        tester.element(find.byType(StoreEntryScreen)),
        listen: false,
      );
      final ownerScope = ownerContainer.read(commercialAccessProvider);
      expect(
        await ownerContainer.read(productImageStoreProvider.future),
        same(imageStore),
      );
      expect(imagePreparations, 1);
      expect(identical(legacy, ownerContainer), isFalse);
      expect(ownerScope.allows(AccessAction.manageAccess), isTrue);
      expect(await controls.lock(), isTrue);
      await tester.pumpAndSettle();
      expect(ownerScope.allows(AccessAction.sell), isFalse);
      expect(find.byType(StoreEntryScreen), findsNothing);
      expect(find.text('Unlock Mikiosk'), findsOneWidget);
      // When protection is disabled, account management remains accessible only
      // after owner authentication. An idle request must not poison the next login.
      final owner = controller.profiles.single;
      expect(
        await tester.runAsync(() => controller.unlock(owner.id, 'Tienda42')),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(await controls.openAccount(), isTrue);
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(
          () => controller.setProtection('Tienda42', enabled: false),
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(await controls.openAccount(), isTrue);
      await tester.pumpAndSettle();
      expect(
        await tester.runAsync(() => controller.unlock(owner.id, 'Tienda42')),
        isTrue,
      );
      await tester.pumpAndSettle();
      controller.onIdle!();
      await tester.pumpAndSettle();
      expect(controller.operator, isNull);
      expect(
        await tester.runAsync(() => controller.unlock(owner.id, 'Tienda42')),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(controller.operator?.id, owner.id);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact session menu exposes owner account only to the owner', (
    tester,
  ) async {
    Future<void> show(OperatorRole role) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 88,
              child: WorkspaceSessionMenu(
                operator: OperatorProfile(
                  id: role.name,
                  name: 'Operator with a long display name',
                  role: role,
                  active: true,
                ),
                expanded: false,
                onAccount: () {},
                onLock: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await show(OperatorRole.cashier);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('workspace-account-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Users and security'), findsNothing);
    expect(find.text('Lock'), findsOneWidget);
    await tester.tap(find.text('Lock'));
    await tester.pumpAndSettle();
    await show(OperatorRole.owner);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('workspace-account-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Users and security'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
