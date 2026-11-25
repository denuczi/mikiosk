import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'workspace_shell.dart';
import 'widgets/workspace_background.dart';
import '../features/settings/presentation/store_home_screen.dart';
import '../l10n/generated/app_localizations.dart';
import 'providers.dart';

/// The composition root is the only layer allowed to couple feature UIs.
final class StoreEntryScreen extends ConsumerWidget {
  const StoreEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return ref
        .watch(storeConfigurationProvider)
        .when(
          loading: () => Scaffold(
            body: Center(
              child: CircularProgressIndicator(semanticsLabel: l10n.loading),
            ),
          ),
          error: (error, stackTrace) => Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.setupFailure),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(storeConfigurationProvider),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (store) {
            if (store == null) {
              return const WorkspaceBackground(child: StoreHomeScreen());
            }
            try {
              ref.watch(countryPackProvider);
            } catch (_) {
              // Refuse to open a store under an unrelated currency profile.
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l10n.storeCurrencyMismatch),
                  ),
                ),
              );
            }
            return WorkspaceShell(
              key: ValueKey((
                store.id,
                store.currencyCode,
                store.currencyEpoch,
              )),
              store: store,
            );
          },
        );
  }
}
