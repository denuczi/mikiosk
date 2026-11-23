# Mikiosk · Phase 1B / delivery 01 — exact draft pricing

## Purpose

Deliver a usable, non-fiscal draft pricing workflow without prematurely writing
sales, modifying stock, inventing tax policies, or migrating persistent data.

## User journeys

1. Add a product without a photograph or barcode.
2. Tap/click its quantity or **Edit quantity and discount** to change the quantity
   directly (1–99999 whole units) and optionally enter a line discount (0–100%).
3. Add a cart-level discount (0–100%) independently of the line discount.
4. Review subtotal, combined discount, and provisional total.
5. Change or remove discounts (enter 0). Discarding the dialog preserves the
   draft. Removing a line does not alter the saved product.
6. Attempt checkout: the action is **disabled** until transactional sales,
   inventory, payments, and country-specific tax rules have been verified.

## Price contract

- Monetary storage and arithmetic use `Money` / signed 64-bit minor units.
- Discounts use whole **basis points**, never floating point.
- For each line, `gross = unit price * quantity`, `line discount = round(gross *
  rate / 10000)`.
- Cart discount is applied **after** summed line discounts and rounded once:
  `order discount = round((subtotal - line discounts) * cart rate / 10000)`.
- Default rounding is half-up. Half-even support exists in pure pricing functions.
- `total = subtotal - line discounts - cart discount`. It must never be negative.
- `TaxTreatment.included` and `TaxTreatment.added` are a **pure calculation
  prototype**; tax is **not applied** to the current generic non-fiscal pack.
- The draft never persists completed sales or affects inventory. The user sees
  an explicit non-fiscal notice.

## Existing data compatibility

No schema migration, no dependency upgrades, no package name changes. The
public-facing name is **Mikiosk** while internal package `kiosk_pos`, local file
`kiosk_pos.sqlite` and bundle identification remain unchanged. Renaming those
requires a separately planned data migration and Windows packaging review.

## Acceptance / regression tests

- Zero, fractional (two-decimal), and 100% discounts; reject negative and >100.
- Half-up and half-even tie behavior; arithmetic rejects int64 overflow.
- Included/excluded 21% tax math and zero-tax math remain pure unit tests.
- Editing a product in the catalog does not affect a draft line's price snapshot.
- Applying and clearing discounts updates the provisional total predictably.
- Quantity must remain an **integer** until unit-of-measure metadata and stock
  conversion are implemented. Do not silently accept fractional quantities.
- The no-photo catalog, current narrow-panel regression tests and disabled
  checkout tests must continue passing.
- Manually verify keyboard scanner search after dialogs, long prices/names,
  widths 700/920/1440 logical px, text scaling, and a 720px-height window.

## Unfinished Phase 1B work

- Add measured-product units (weight/volume), 1/1000 quantity scale and a
  versioned migration. Without unit metadata, allowing 0.5 of a packaged item
  would be an invalid workflow.
- Introduce per-country tax policies with an auditable pack schema, rules for
  included/excluded rates and rounding per line/invoice. The generic pack must
  continue to reject unvalidated tax configuration.
- Promotions, cost snapshots, and transactional persistence belong to later
  planned milestones, not this non-fiscal draft.
