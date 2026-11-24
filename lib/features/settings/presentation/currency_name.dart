import '../../../l10n/generated/app_localizations.dart';

String currencyName(AppLocalizations l10n, String code) => switch (code) {
  'ARS' => l10n.currencyArs,
  'BOB' => l10n.currencyBob,
  'BRL' => l10n.currencyBrl,
  'CAD' => l10n.currencyCad,
  'CLP' => l10n.currencyClp,
  'COP' => l10n.currencyCop,
  'EUR' => l10n.currencyEur,
  'GBP' => l10n.currencyGbp,
  'MXN' => l10n.currencyMxn,
  'PEN' => l10n.currencyPen,
  'PYG' => l10n.currencyPyg,
  'USD' => l10n.currencyUsd,
  'UYU' => l10n.currencyUyu,
  _ => code,
};
