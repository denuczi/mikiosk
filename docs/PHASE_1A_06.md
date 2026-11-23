# Mikiosk 1A.6 — Paged SQLite catalog

## Goal

Keep the product catalog bounded in memory on 4 GB desktop systems without changing
SQLite tables, the cart monetary model, the archive semantics, or stable product IDs.

## Architecture

- `CatalogPageQuery`: immutable value object with value-based equality for Riverpod family keys.
- `CatalogRepository.watchPage`: database-filtered pages (`limit <= 100`, UI uses 60),
  case-insensitive name search, literal substring matching for barcodes, category and
  availability scopes, deterministic ordering (`name COLLATE NOCASE`, then ID), total count.
- `CatalogRepository.findSellableByBarcode`: exact lookup through the existing
  `idx_active_catalog_barcodes` index. Never requires an in-memory barcode map.
- `catalogPageProvider`: Riverpod `StreamProvider.autoDispose.family`; subscriptions
  for obsolete searches or pages are automatically disposed.
- The POS and management screens request one bounded page and render lazily.
- `CatalogPager` is a small shared widget with accessible previous/next buttons.
- The cart retains selected product-price snapshots independently of page navigation.

## Operational behavior

1. Search and category changes reset the page to the first 60 results.
2. The page index changes without loading previous pages into application memory.
3. Deleting the last item on a page brings the user to the final available page.
4. Archived and inactive items are excluded from the sellable POS catalog.
5. The source repository retains the old unbounded `watchItems` contract for older
   domain tests and future migrations, but production catalog screens no longer use it.
6. Searching `%` or `_` treats characters literally, not as SQL wildcards.
7. Barcode scanner submissions use exact lookup; an unknown code becomes a name/
   barcode search instead of adding a wrong item.

## Performance caveats

- Offset pagination bounds RAM but large offsets may require SQLite to scan earlier
  index entries. For very large datasets, consider keyset navigation.
- Substring searches (`LIKE '%term%'`) do not use a simple B-tree name index
  efficiently. Add FTS5 only after measuring and planning a safe migration.
- The category picker still watches all categories; approximately 500 names is
  modest, but this is not a virtualized category-database query for millions of categories.
- No 4 GB RAM benchmark has been run. This delivery reduces the memory complexity
  of product results from O(total products) to O(page size), not total app memory.

## Acceptance on Debian

1. `flutter analyze` reports no issues on Flutter 3.50.0 / Dart 3.14.0.
2. `flutter test --concurrency=1` passes, including `catalog_pagination_test.dart`.
3. Manual test: 120+ items, pages 1/2, category and search filters, scanner code,
   inactive products, Deleted, restore, and cart retained during pagination.
4. On device with 4 GB RAM, profile startup, search response, memory and scroll
   frame times before treating low-memory support as validated.

No schema migration or destructive database operation occurs in this patch.
