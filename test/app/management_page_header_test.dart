import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/app/widgets/management_page_header.dart';
import 'package:mikiosk/features/promotions/domain/promotion_rule.dart';
import 'package:mikiosk/features/promotions/presentation/promotion_management_screen.dart';
import 'package:mikiosk/features/taxes/domain/tax_rule.dart';
import 'package:mikiosk/features/taxes/presentation/tax_management_screen.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  testWidgets(
    'tax and discount management share responsive header and empty state',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final entry in <(Widget, Key)>[
        (const TaxManagementScreen(), const Key('tax-add')),
        (const PromotionManagementScreen(), const Key('promotion-add')),
      ]) {
        for (final size in [const Size(1280, 720), const Size(440, 650)]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                taxRulesProvider.overrideWith(
                  (ref) => Stream.value(<TaxRule>[]),
                ),
                promotionRulesProvider.overrideWith(
                  (ref) => Stream.value(<PromotionRule>[]),
                ),
              ],
              child: MaterialApp(
                theme: PosPalette.dark(),
                locale: const Locale('pt'),
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: child!,
                ),
                home: Scaffold(body: entry.$1),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(ManagementPageHeader), findsOneWidget);
          expect(find.byType(ManagementEmptyState), findsOneWidget);
          expect(find.byKey(entry.$2).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      }
    },
  );
}
