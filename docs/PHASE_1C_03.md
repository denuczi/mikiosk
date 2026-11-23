# Mikiosk 1C.3 — Non-fiscal tax preview and cart count

This increment reads the persisted SQLite v4 tax rules and produces a **non-fiscal, read-only estimate**. It does not implement checkout, legal fiscal receipts, stock movements, or payment processing.

## Pricing contract

- Existing manual line discounts, manual order discounts and the selected promotion are applied before computing taxes.
- All values use integer minor units and rational rounding through `PricingMath.tax`; no binary floating point.
- For each product line, exactly one applicable tax rule is selected: product overrides category, category overrides order.
- Two active rules of equal scope applying to the same line are a configuration conflict: the preview displays an error instead of an invented total.
- Included tax is disclosed but does not increase the total. Added tax increases the estimate.
- Percentage calculations round half-up per cart line. Invoice-level discounts are allocated across eligible lines with largest remainders in stable product-ID order. This is a declared preview policy, **not** an assertion about any jurisdiction's legal tax calculation.
- Rule changes flow from the tax repository to the POS via `taxRulesProvider`.
- The docked cart shows the number of **units** (sum of quantities) next to its title; the narrow-screen button already displays that number.

## Acceptance criteria

1. With a single active, order-wide 21% **added** IVA and a $1.000,00 cart (no discounts), the estimated tax is $210,00 and the total is $1.210,00.
2. With 21% **included** in $1.210,00, show $210,00 tax while total stays $1.210,00.
3. Rules for product/category/order follow specificity without stacking. Zero-rate exemptions override broader rules.
4. Manual discounts and one selected promotion change the taxable base; exact allocations reconcile to the cart's post-discount total.
5. Ambiguous rules, malformed data or a failed tax stream **never** generate a silent zero-tax total. Display an explicit error and no estimated total.
6. Count updates with quantity changes, deletions and clearing. Narrow screens remain scrollable without overflow.
7. Existing non-fiscal language remains explicit and checkout is disabled.
8. Full `test/` suite, analyzer, l10n checks, Dart formatting and Linux release build pass in the pinned Flutter SDK.

## Rollback and migration

No database migration or destructive operation is introduced. The guarded installer stores rollback state and verification logs temporarily, restores files if a stage fails and does not write logs or backups to Downloads. This patch does not alter application data.

## Out of scope

Actual taxes on a committed sale, country-specific fiscal compliance, multi-tax stacking, compound taxes, fiscal reporting, tax-inclusive discounts mandated by local law, and credit notes. Those require explicit regional contracts and separate tests before checkout can be enabled.
