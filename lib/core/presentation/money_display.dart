import 'package:intl/intl.dart';
import 'package:flutter/widgets.dart';

import '../domain/app_preferences.dart';

import '../domain/money.dart';

/// Formats money for people without changing its exact minor-unit storage.
///
/// The ISO code remains part of [Currency], and [Money.toString] deliberately
/// remains diagnostic. Display symbols are appropriate only when the active
/// store currency is already known.
final class MoneyDisplay {
  MoneyDisplay._(
    this.locale,
    this.groupSeparator,
    this.decimalSeparator,
    this.currencySymbolPreference,
  );

  /// Uses the inherited app preference only for presentation; values are unchanged.
  static MoneyDisplay of(BuildContext context) {
    final settings = MoneyDisplayScope.maybeOf(context);
    final language = Localizations.localeOf(context).toString();
    if (settings == null) return forLocale(language);
    final numberLocale = switch (settings.numbers) {
      AppNumberPreference.followLanguage => language,
      AppNumberPreference.decimalComma => 'es',
      AppNumberPreference.decimalPoint => 'en',
    };
    final symbols = NumberFormat.decimalPattern(numberLocale).symbols;
    return MoneyDisplay._(
      numberLocale,
      symbols.GROUP_SEP,
      symbols.DECIMAL_SEP,
      settings.currencySymbol,
    );
  }

  static final Map<String, MoneyDisplay> _byLocale = <String, MoneyDisplay>{};

  static MoneyDisplay forLocale(String locale) =>
      _byLocale.putIfAbsent(locale, () {
        final symbols = NumberFormat.decimalPattern(locale).symbols;
        return MoneyDisplay._(
          locale,
          symbols.GROUP_SEP,
          symbols.DECIMAL_SEP,
          AppCurrencySymbolPreference.compact,
        );
      });

  final String locale;
  final String groupSeparator;
  final String decimalSeparator;
  final AppCurrencySymbolPreference currencySymbolPreference;

  /// Currency symbol is selected from ISO metadata; no conversion occurs.
  String symbol(Currency currency) {
    if (currencySymbolPreference == AppCurrencySymbolPreference.distinctive) {
      switch (currency.code) {
        case 'USD':
          return r'US$';
        case 'ARS':
          return r'AR$';
        case 'BRL':
          return r'R$';
        default:
          return currency.code;
      }
    }
    if (currency.code == 'USD' || currency.code == 'ARS') return r'$';
    if (currency.code == 'BRL') return r'R$';
    if (currency.code == 'PEN') return 'S/';
    if (currency.code == 'PYG') return '₲';
    if (currency.code == 'EUR') return '€';
    return NumberFormat.simpleCurrency(
      locale: locale,
      name: currency.code,
      decimalDigits: currency.fractionDigits,
    ).currencySymbol;
  }

  /// Groups integer digits using locale separators, never floating-point.
  String formatNumber(Money money) {
    final magnitude = BigInt.from(money.minorUnits).abs();
    final scale = BigInt.from(10).pow(money.currency.fractionDigits);
    final whole = (magnitude ~/ scale).toString();
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => groupSeparator,
    );
    final sign = money.minorUnits < 0 ? '-' : '';
    if (money.currency.fractionDigits == 0) {
      return '$sign$grouped';
    }
    final cents = magnitude
        .remainder(scale)
        .toString()
        .padLeft(money.currency.fractionDigits, '0');
    return '$sign$grouped$decimalSeparator$cents';
  }

  /// Shows only the short symbol, because the POS already has one currency.
  String format(Money money) {
    final value = formatNumber(money);
    if (money.minorUnits < 0) {
      return '-${symbol(money.currency)} ${value.substring(1)}';
    }
    return '${symbol(money.currency)} $value';
  }

  /// Historical records may belong to any currency, even with the same symbol.
  String formatWithCode(Money money) =>
      '${money.currency.code} ${formatNumber(money)}';

  /// Maps a localized price entered in a form to the canonical domain value.
  ///
  /// Valid grouping is required for values such as 1.234,56. For backwards
  /// compatibility, a lone non-locale separator with one or two trailing
  /// digits is also accepted as a decimal separator (e.g. 3.49 in Spanish).
  /// Ambiguous three-digit groups follow the selected locale.
  String canonicalPrice(String raw, Currency currency) {
    final value = raw.trim();
    if (value.isEmpty || !RegExp(r'^\d[\d.,]*$').hasMatch(value)) {
      throw const FormatException('Invalid price');
    }
    final separator = decimalSeparator;
    final grouping = groupSeparator;
    final decimalIndex = value.lastIndexOf(separator);
    String whole;
    String fraction = '';
    if (decimalIndex >= 0) {
      whole = value.substring(0, decimalIndex);
      fraction = value.substring(decimalIndex + separator.length);
      if (currency.fractionDigits == 0 ||
          fraction.isEmpty ||
          fraction.length > currency.fractionDigits ||
          !RegExp(r'^\d+$').hasMatch(fraction)) {
        throw const FormatException('Invalid fractional price');
      }
    } else {
      whole = value;
    }
    if (whole.contains(grouping)) {
      final grouped = RegExp(
        '^\\d{1,3}(?:${RegExp.escape(grouping)}\\d{3})+\$',
      );
      if (!grouped.hasMatch(whole)) {
        // Old canonical form may use a single dot in Spanish input.
        final parts = whole.split(grouping);
        if (parts.length == 2 &&
            fraction.isEmpty &&
            parts[0].isNotEmpty &&
            parts[1].isNotEmpty &&
            parts[1].length <= currency.fractionDigits &&
            RegExp(r'^\d+$').hasMatch(parts[0]) &&
            RegExp(r'^\d+$').hasMatch(parts[1])) {
          return '${parts[0]}.${parts[1]}';
        }
        throw const FormatException('Invalid digit grouping');
      }
      whole = whole.replaceAll(grouping, '');
    }
    if (!RegExp(r'^\d+$').hasMatch(whole)) {
      throw const FormatException('Invalid price digits');
    }
    return fraction.isEmpty ? whole : '$whole.$fraction';
  }
}

/// Propagates display preferences without touching domain or SQLite models.
final class MoneyDisplayScope extends InheritedWidget {
  const MoneyDisplayScope({
    required this.preferences,
    required super.child,
    super.key,
  });

  final AppPreferences preferences;

  static AppPreferences? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<MoneyDisplayScope>()
      ?.preferences;

  @override
  bool updateShouldNotify(MoneyDisplayScope oldWidget) =>
      preferences != oldWidget.preferences;
}
