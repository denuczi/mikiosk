import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/widgets/workspace_navigation.dart';
import 'package:mikiosk/app/workspace_section.dart';
import 'package:mikiosk/features/access/domain/access_policy.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

void main() {
  for (final compact in [false, true]) {
    testWidgets(
      'cashier destinations agree in ${compact ? 'compact' : 'rail'} navigation',
      (tester) async {
        final allowed = WorkspaceSection.values
            .where(
              (section) =>
                  accessDecision(
                    OperatorRole.cashier,
                    workspaceSectionAction(section),
                  ) ==
                  AccessDecision.allowed,
            )
            .toSet();
        WorkspaceSection? selected;
        void select(WorkspaceSection section) => selected = section;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: compact
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: CompactWorkspaceNavigation(
                        selected: WorkspaceSection.sale,
                        allowed: allowed,
                        onSelect: select,
                      ),
                    )
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: WorkspaceRail(
                        expanded: true,
                        selected: WorkspaceSection.sale,
                        allowed: allowed,
                        onSelect: select,
                      ),
                    ),
            ),
          ),
        );
        expect(find.byKey(const Key('nav-pos')), findsOneWidget);
        expect(find.byKey(const Key('nav-products')), findsNothing);
        expect(find.byKey(const Key('nav-reports')), findsNothing);
        expect(find.byKey(const Key('nav-app-settings')), findsNothing);
        await tester.tap(find.byKey(const Key('nav-cash')));
        expect(selected, WorkspaceSection.cash);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
