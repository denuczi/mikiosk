import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/app/providers.dart';
import 'package:mikiosk/app/widgets/workspace_background.dart';
import 'package:mikiosk/features/app_settings/presentation/app_preferences_controller.dart';

void main() {
  test('dark surfaces are neutral and text has high contrast', () {
    final theme = PosPalette.dark();
    final colors = theme.colorScheme;
    double contrast(Color first, Color second) {
      final a = first.computeLuminance();
      final b = second.computeLuminance();
      return a >= b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
    }

    expect(theme.scaffoldBackgroundColor, PosPalette.darkCanvas);
    expect(colors.primary, PosPalette.darkAccent);
    expect(contrast(colors.onSurface, colors.surface), greaterThan(4.5));
    expect(
      contrast(colors.onSurfaceVariant, colors.surfaceContainerHigh),
      greaterThan(4.5),
    );
    expect(contrast(colors.onPrimary, colors.primary), greaterThan(4.5));
    expect(PosPalette.light().colorScheme.primary, PosPalette.ink);
  });

  testWidgets('reducing effects keeps nested scaffold and editor state', (
    tester,
  ) async {
    final controller = AppPreferencesController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPreferencesControllerProvider.overrideWithValue(controller),
        ],
        child: MaterialApp(
          theme: PosPalette.dark(),
          home: const WorkspaceBackground(
            child: Scaffold(
              body: Scaffold(body: TextField(key: Key('draft-field'))),
            ),
          ),
        ),
      ),
    );
    final glow = find.byKey(const Key('workspace-radial-background'));
    final field = find.byKey(const Key('draft-field'));
    expect(glow, findsOneWidget);
    expect(
      Theme.of(tester.element(field)).scaffoldBackgroundColor,
      Colors.transparent,
    );
    await tester.enterText(field, 'Unsaved draft');
    final state = tester.state(field);
    await controller.update((p) => p.copyWith(reduceEffects: true));
    await tester.pumpAndSettle();
    expect(glow, findsNothing);
    expect(tester.state(field), same(state));
    expect(find.text('Unsaved draft'), findsOneWidget);
    await controller.update((p) => p.copyWith(reduceEffects: false));
    await tester.pumpAndSettle();
    expect(glow, findsOneWidget);
    expect(tester.state(field), same(state));
    expect(tester.takeException(), isNull);
  });

  testWidgets('light workspace never paints dark gradients', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: PosPalette.light(),
          home: const WorkspaceBackground(
            child: Scaffold(body: Text('Workspace')),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('workspace-radial-background')), findsNothing);
    expect(
      Theme.of(tester.element(find.text('Workspace'))).scaffoldBackgroundColor,
      PosPalette.background,
    );
  });
}
