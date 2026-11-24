import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/store_profile.dart';
import 'store_profile_editor.dart';

/// Opened from Settings, independently of the device preference editor.
final class StoreProfileScreen extends StatefulWidget {
  const StoreProfileScreen({
    required this.repository,
    required this.pickLogo,
    required this.onSaved,
    super.key,
  });

  final StoreProfileRepository repository;
  final StoreLogoPicker pickLogo;
  final VoidCallback onSaved;

  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

final class _StoreProfileScreenState extends State<StoreProfileScreen> {
  late Future<StoreBusinessProfile> _profile = widget.repository.load();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<StoreBusinessProfile>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData) {
          return StoreProfileEditor(
            profile: snapshot.requireData,
            repository: widget.repository,
            pickLogo: widget.pickLogo,
            onSaved: widget.onSaved,
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(l10n.storeProfileTitle)),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.storeProfileLoadFailed,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () => setState(
                            () => _profile = widget.repository.load(),
                          ),
                          child: Text(l10n.retry),
                        ),
                      ],
                    )
                  : CircularProgressIndicator(semanticsLabel: l10n.loading),
            ),
          ),
        );
      },
    );
  }
}
