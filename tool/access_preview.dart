import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mikiosk/app/design/pos_theme.dart';
import 'package:mikiosk/core/data/system_clock.dart';
import 'package:mikiosk/features/access/data/local_access_service.dart';
import 'package:mikiosk/features/access/presentation/access_controller.dart';
import 'package:mikiosk/features/access/presentation/access_screen.dart';
import 'package:mikiosk/l10n/generated/app_localizations.dart';

/// Development-only entry point. Never opens the commercial storage root.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final directory = Directory.systemTemp.createTempSync(
    'mikiosk-access-preview-',
  );
  final service = LocalAccessService.create(directory, const SystemClock());
  runApp(_Preview(service: service, directory: directory));
}

final class _Preview extends StatefulWidget {
  const _Preview({required this.service, required this.directory});
  final LocalAccessService service;
  final Directory directory;

  @override
  State<_Preview> createState() => _PreviewState();
}

final class _PreviewState extends State<_Preview> {
  late final _controller = AccessController(widget.service);
  ThemeMode _theme = ThemeMode.system;
  Locale? _locale;

  @override
  void dispose() {
    final settled = _controller.settled;
    _controller.dispose();
    unawaited(_cleanup(settled, widget.service, widget.directory));
    super.dispose();
  }

  static Future<void> _cleanup(
    Future<void> settled,
    LocalAccessService service,
    Directory directory,
  ) async {
    await settled;
    try {
      service.close();
      directory.deleteSync(recursive: true);
    } catch (_) {
      // The directory contains test data only. Preserve it if cleanup fails.
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mikiosk — Access preview',
    debugShowCheckedModeBanner: false,
    theme: PosPalette.light(),
    darkTheme: PosPalette.dark(),
    themeMode: _theme,
    locale: _locale,
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => Column(
        children: [
          Material(
            child: SafeArea(
              bottom: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final locale in AppLocalizations.supportedLocales)
                    TextButton(
                      onPressed: () => setState(() => _locale = locale),
                      child: Text(locale.languageCode.toUpperCase()),
                    ),
                  IconButton(
                    tooltip: AppLocalizations.of(context)!.accessPreviewTheme,
                    onPressed: () => setState(
                      () => _theme =
                          Theme.of(context).brightness == Brightness.dark
                          ? ThemeMode.light
                          : ThemeMode.dark,
                    ),
                    icon: const Icon(Icons.brightness_6_outlined),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: AccessScreen(controller: _controller)),
        ],
      ),
    ),
  );
}
