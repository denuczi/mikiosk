# Mikiosk — Phase 1A.3: scalable categories

## Scope

- One searchable, virtualized category picker used by POS filters and product editing.
- A dedicated category-management view nested under Products, with create and rename.
- Category renames preserve stable category IDs and product associations.
- SQLite optimistic concurrency using `row_version`; conflicting names are rejected.
- Existing SQLite schema v2, products, barcodes and cart remain unchanged.

## Limitations and next milestones

- No category deletion or reparenting: linked products must not be orphaned.
- No stock quantities yet. Inventory requires precise quantity units and an append-only movement ledger; it must not be simulated with a mutable product-stock field.
- The product catalog is still loaded into memory via `watchItems()`. Category choices use lazy rendering and search, suitable for 500 categories; a future larger-catalog milestone should introduce SQL pagination and query-level filtering.
- The checkout remains disabled, as before.

## Acceptance criteria

1. Five hundred categories do not produce five hundred horizontal tabs or eager menu widgets.
2. Category search selects an item at the end of the catalog.
3. A product can be saved without any category.
4. Category renaming preserves a product's `category_id` and increments its row version.
5. Duplicate and stale category renames are rejected without partial writes.
6. POS can filter by category without showing catalog administration.
7. Switching between POS, Products and Categories retains the draft cart.
8. No database migration and no dependency upgrade.

## Debian verification

`flutter pub get --enforce-lockfile && flutter gen-l10n && dart run build_runner build && dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test && flutter build linux --debug`

Review `flutter run -d linux` manually at narrow and wide widths, including long category names and keyboard focus after closing the picker.
