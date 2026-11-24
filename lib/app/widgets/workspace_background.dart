import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/app_preferences.dart';
import '../design/pos_theme.dart';
import '../providers.dart';

/// One static backdrop per full workspace route. Nested scaffolds inherit a
/// transparent canvas in dark mode; actual work surfaces remain opaque.
final class WorkspaceBackground extends ConsumerWidget {
  const WorkspaceBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(appPreferencesControllerProvider);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return ValueListenableBuilder<AppPreferences>(
      valueListenable: controller,
      child: child,
      builder: (context, preferences, content) => ColoredBox(
        color: dark ? PosPalette.darkCanvas : theme.scaffoldBackgroundColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: dark && !preferences.reduceEffects
                      ? const DecoratedBox(
                          key: Key('workspace-radial-background'),
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(0.88, -0.9),
                              radius: 1.05,
                              colors: [Color(0xFF1A2315), Color(0x000C0D0D)],
                            ),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(-0.9, 0.9),
                                radius: 0.85,
                                colors: [Color(0xFF151C12), Color(0x000C0D0D)],
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            Theme(
              data: dark
                  ? theme.copyWith(scaffoldBackgroundColor: Colors.transparent)
                  : theme,
              child: content!,
            ),
          ],
        ),
      ),
    );
  }
}
