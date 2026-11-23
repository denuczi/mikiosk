# Mikiosk 1A.8 — Localized monetary display

- UI prices display the short symbol from the configured currency; USD and ARS both show `$` in the POS because the store has one configured currency.
- Locale `es` formats `$ 3.000,00`; `en` formats `$ 3,000.00`. For Portuguese, locale symbols are taken from `intl`.
- All price display formatting uses integer minor units and BigInt, with no floating point conversions or currency conversion. Diagnostic `Money.toString()` and canonical `Money.fromDecimal()` remain unchanged.
- Edit product supports grouped decimal values. The display parser converts to canonical decimal input for the existing domain command. Any malformed grouping is rejected, not guessed.
- Percentage formatting and tax calculations remain separate. ISO code remains visible where the configured store currency is explicitly described.
- Tests under `test/` include new monetary display and edit-input cases, and update the existing price display expectations. No database migration, dependencies or changes to stored values.
- This package is not validated until `flutter analyze`, complete `flutter test`, and release build are executed on Flutter 3.50/Dart 3.14.
