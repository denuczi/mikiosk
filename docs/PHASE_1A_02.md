# Mikiosk — Phase 1A.2: separated checkout and product management

## Scope

- The point of sale owns searching, scanning, draft cart quantities and discounts. POS widgets are in `features/sales/presentation`.
- Product management owns creating/editing products and categories, availability filters and administrative search. Management widgets are in `features/catalog/presentation`.
- A shared application shell switches sections with an `IndexedStack`, keeping the POS mounted and its draft cart intact.
- On narrow windows, navigation appears as compact tabs; on wider windows, as a vertical rail.
- Catalog streams remain sourced from the existing Drift repositories. No new database tables or migrations.
- Checkout remains intentionally disabled; draft lines do not write sales, payments or inventory movements.
- Product photographs remain optional: both screens are usable with names and barcodes alone.
- Locale strings are maintained in Spanish (international), English and Portuguese.

## Acceptance gates

1. `flutter analyze` reports zero issues.
2. `flutter test` passes existing money, migration, cart and catalog regression tests, and new separation tests.
3. Switching POS > Products > POS preserves draft contents, edited quantities and discounts.
4. The POS does not show buttons to create/edit products or categories, except a non-mutating navigation action for an empty or unmatched catalog.
5. Product management can create and edit through the existing validated catalog commands; updates stream to the POS.
6. Navigation works at 920 and 1440 logical pixels with no RenderFlex overflow.
7. Reloading the application does not persist an unfinished cart (existing design); a separate durable draft model is a later milestone.

## Notes

The project still uses its historical `kiosk_pos` Dart package name and `KioskPOS` directory to avoid breaking persisted paths or imports. Mikiosk is the public-facing name.

There is no fiscal checkout or finalized sale in this increment. Do not use with real business transactions.
