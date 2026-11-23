# Phase 1A.4 — Operator efficiency and keyboard access

## Scope

- Category management search and create action share a row when space permits; small screens stack them without overflow.
- The point-of-sale category filter is identified by name and shares the catalog header row instead of consuming a separate toolbar.
- Spanish locale uses Ctrl+B for search; English, Portuguese, and other languages use Ctrl+S. Ctrl+N remains the new-product shortcut only in Products.
- Search regains keyboard focus on entry to the POS, return from Products, and after adding a product. Shortcut activation selects the current query for immediate replacement.
- Barcode lookup in the **already loaded** catalog uses an index keyed by barcode instead of linearly scanning the list for each scan.

## Performance limitation and next milestone

The current `catalogItemsProvider` still watches **all products** and maps them into `CatalogItem` objects. `GridView.builder` and `ListView.builder` are lazy in widget construction, **not SQL result loading**. Therefore this release does **not** certify memory usage on a 4 GB machine or support an arbitrary number of products efficiently.

Before production rollout to large catalogs, add **SQL-side search and category filtering**, a **bounded `LIMIT` and cursor/offset paging API**, a **dedicated barcode lookup query**, and aggregate category counts (`GROUP BY`) without loading every product. Query logic should remain in catalog repository/data adapters rather than presentation. Index and concurrency tests, long-name stress cases, and actual Linux profile-mode RSS/frame-time measurements must precede claims of adequate performance on 4 GB RAM.

No changes to SQLite schema, packages, currency or draft-cart persistence are required by this UI-focused increment.

## Acceptance gates

1. Category search and creation align horizontally at 920 px and reflow without RenderFlex errors at 430 px.
2. POS filter is discoverable and shows the selected category, including long names with ellipsis.
3. Search receives focus on entering POS and returning from Products.
4. Ctrl+B searches in Spanish; Ctrl+S searches in other locales, without overriding Ctrl+N in Products.
5. Barcode scan followed by Enter adds the matching active item and readies the next scan.
6. All source passes formatting, localization checks, `flutter analyze`, `flutter test`, and Linux build. These last Flutter gates must be run using the pinned Flutter 3.50.0 SDK on Debian.
