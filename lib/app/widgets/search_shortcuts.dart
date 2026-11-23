import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Uses the search mnemonic in Spanish and the English mnemonic elsewhere.
/// Keeping this mapping in one place prevents shortcuts and hints from drifting.
Map<ShortcutActivator, VoidCallback> searchShortcutBindings(
  Locale locale,
  VoidCallback onSearch,
) => <ShortcutActivator, VoidCallback>{
  SingleActivator(
    locale.languageCode == 'es'
        ? LogicalKeyboardKey.keyB
        : LogicalKeyboardKey.keyS,
    control: true,
  ): onSearch,
};
