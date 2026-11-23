# Mikiosk 1A.5 — Recoverable catalog CRUD

## Product behavior

- **Create:** validate name, exact monetary price, optional barcode/category, and persisted UTC metadata.
- **Read:** active and archived products are separate reactive queries. The POS watches only non-archived products and still excludes inactive products from sale.
- **Update:** requires `row_version` matching and updates price/barcode in one SQLite transaction.
- **Delete:** confirmation is mandatory; soft-delete product and active barcodes atomically. The product disappears from the POS and main catalog, remains recoverable in **Deleted**, and retains its ID and historical metadata. Barcode uniqueness is freed so another product can use that code.
- **Restore:** attempt to reclaim the original barcode atomically. If another product already uses it, ask the operator whether to restore without a barcode. Never steal or silently discard a code. If the original category has been archived, require it to be restored first.

## Category behavior

- Categories with **no non-archived products** can be soft-deleted after confirmation.
- Categories with active or inactive (non-archived) products require explicit confirmation to **unassign those products and delete the category**. No product is deleted. The operation is atomic and advances product versions to invalidate stale editors.
- Verify the linked product count inside the transaction against the count shown in the confirmation. A changed count aborts the operation.
- Archived products keep historical category IDs. Their category must be restored before they can be recovered.
- Category restoration checks for duplicate active names case-insensitively.
- Soft delete does not release UUID identity or historical references.

## Persistence and performance

- No schema migration: existing `deleted_at` and `row_version` columns are used. `PRAGMA foreign_keys=ON` remains in place.
- Barcode uniqueness is enforced by the existing partial unique index on non-archived barcodes.
- SQL updates are parameterized and use transactions; optimistic locking rejects stale versions.
- The category manager obtains grouped product counts with a SQLite `GROUP BY`, not by loading the entire product list.
- Archive-only streams use Riverpod `autoDispose` so they do not stay subscribed after leaving the archive view.
- Full-product pagination, performance measurement on a 4 GB machine, persistent inventory, sales, fiscal snapshots, and permanent data purging are **not yet implemented**.

## Checks before acceptance

1. Activate Flutter 3.50.0 and verify the locked dependencies (`flutter pub get --enforce-lockfile`).
2. `flutter gen-l10n` and `dart format --output=none --set-exit-if-changed lib test`.
3. `flutter analyze`, `flutter test`, and `flutter build linux --release`.
4. Confirm that deleting a product removes it from POS, frees its barcode, and does not mutate open cart snapshots.
5. Confirm cancellation makes no writes; repeat archive/restore with stale versions and barcode collisions.
6. Confirm deletion of a populated category never silently deletes its products; change a product after preview to verify stale-count rollback.
7. Check both narrow and wide desktop layouts, screen-reader tooltips, and Spanish/English/Portuguese copy.

## Safety boundary

No permanent deletion is exposed in this phase. Inventory movements and completed sales are not implemented yet. Once introduced, they must keep immutable snapshots of past transactions, independent of catalog state. Checkout remains disabled.
