import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kiosk_pos/app/widgets/search_shortcuts.dart';

void main() {
  test('Spanish uses Ctrl+B while other locales use Ctrl+S', () {
    for (final locale in <Locale>[
      const Locale('es'),
      const Locale('es', 'ES'),
    ]) {
      final bindings = searchShortcutBindings(locale, () {});
      final shortcut = bindings.keys.single as SingleActivator;
      expect(shortcut.trigger, LogicalKeyboardKey.keyB);
      expect(shortcut.control, isTrue);
      expect(bindings.length, 1);
    }
    for (final locale in <Locale>[
      const Locale('en'),
      const Locale('pt'),
      const Locale('fr'),
    ]) {
      final bindings = searchShortcutBindings(locale, () {});
      final shortcut = bindings.keys.single as SingleActivator;
      expect(shortcut.trigger, LogicalKeyboardKey.keyS);
      expect(shortcut.control, isTrue);
      expect(bindings.length, 1);
    }
  });
}
