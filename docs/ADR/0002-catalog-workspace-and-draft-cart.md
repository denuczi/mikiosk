# ADR 0002 — Text-first catalog workspace and isolated draft cart

Status: accepted for phase 1A (2026-11-22)

## Context

The product references show large picture-driven restaurant interfaces, but
small-store merchants often do not have photographs, time or product metadata.
A desktop cash register must be fast with a keyboard and barcode scanner and
remain usable on a narrow window.

## Decision

- Show product name, exact selling price and barcode without reserving image
  space. Category labels and action buttons remain visible without pictures.
- Use a three-region desktop layout, a narrow navigation rail when practical,
  and a cart sheet below 920 logical pixels.
- Use a virtualized `GridView.builder`; filter local catalog after 140 ms of
  idle keyboard input; treat Enter as an exact barcode lookup when possible.
- Use Riverpod for storage streams and dependency injection, and a single
  screen-owned `ValueNotifier<DraftCart>` for ephemeral, unsaved checkout state.
- Keep `DraftCart` as immutable Dart-only domain logic and retain unit-price and
  product-name snapshots when a product is first added.
- Disable checkout. No sale, inventory decrement, tax collection, payment or
  audit entry can be inferred from a draft cart.
- Keep a single theme palette and ARB translations for all visible UI copy.
- Keep database writes inside a repository; use optimistic row versions for
  editing and a single transaction for product/barcode consistency.

## Alternatives rejected

- Photo-first cards with obligatory images: introduces busywork and ambiguous
  placeholders for small retailers.
- Saving drafts as sales: risks false revenue, incorrect stock and incomplete
  transaction boundaries before sales, cash and tax engines are ready.
- Adding FTS/remote searches immediately: unnecessary dependency and migration
  risk for the initial catalog size. Reevaluate with measured 10k/50k SKU data.

## Next work

- Run all Flutter quality checks and verify desktop layouts at 800, 1024, 1366
  and 1920 logical pixels.
- Implement quantities/units, variant and pack controls, optional images,
  multiple editable barcodes, price history and business-specific Country Packs.
- Benchmark search latency and SQLite migration on real representative data.
