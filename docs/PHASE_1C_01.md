# Mikiosk 1C.1 — Discounts and coupons (non-fiscal)

This increment introduces a locally persisted administrative workspace for promotional rules. It does not register sales, charge payments, calculate taxes, or issue receipts.

## Rules and behavior

- Promotions can target the order, one product category, or one product. Product and category targets are selected from the live local catalog; product search is paginated.
- Rules are either automatic (empty coupon code) or require an explicit coupon code (case-insensitive, four to 32 characters, `[A-Z0-9_-]`). The database enforces uniqueness across live coupons.
- Percentage values use basis points and fixed values use exact minor units. Negative or greater-than-100% percentages are rejected; promotions cannot make a cart total negative.
- Minimum purchase applies to the pre-discount subtotal. Start and end dates are optional UTC calendar dates; the ending date is inclusive in the editor and exclusive internally.
- **One promotion applies per draft.** When no coupon is provided, the highest-value eligible automatic discount wins; ties use rule ID ordering. When a coupon is entered, automatic rules are suppressed. Promotions do not stack with one another.
- Existing manual line and cart discounts remain available. A promotion applies *after* these manual discounts, on the remaining eligible amount for the selected scope, and is capped at the remaining cart total. The promotional amount is separately displayed and is not included in `DraftCart.priceBreakdown` because that type describes the original manual draft. The promotional `PromotionQuote` provides the displayed final draft estimate.
- Category IDs are snapshotted when an item is first added to a draft. Promotions are recalculated with the current saved rule stream; coupon codes are not persisted in drafts.
- Archiving a rule is soft deletion with optimistic row version checks. Existing data is preserved.

## Database migration

Schema version 3 introduces `discount_rules`, a partial case-insensitive unique index for active coupon codes, and an index for active rules. On upgrade from v1, catalog tables are added first; v2 upgrades only add promotion tables. No existing table is dropped or rewritten. Generated Drift code must be regenerated using the pinned project toolchain before analysis and tests.

**Database migration caveat:** The installer does not open or migrate the merchant's production SQLite file; the schema is upgraded the first time the new application opens it. Take an independent application-data backup prior to running a new schema version in production. Downgrading an already migrated database to an older app is not supported.

## Acceptance and QA

1. Create active automatic and coupon rules for all three scopes; test percentage and fixed amount modes, optional validity, activation and editing.
2. Verify case-insensitive duplicate coupon codes are rejected, stale edits do not overwrite later changes, and archived records are retained but no longer applied.
3. Add matching and non-matching products, apply and clear a coupon, and verify discount and total at narrow window sizes.
4. Verify non-stacking, fixed discount caps, existing manual discounts, and currency checks using pure-domain tests.
5. Execute localization and import checks, format, analyzer, **every test in `test/`**, and Linux release build. Relevant integration tests should be run separately when present. No successful test result is claimed until executed on Flutter 3.50.0.

## Intentional limits

- No automatic cross-rule stacking, usage limits, customer-specific coupons, redemption counters, or promotion audit tied to a completed sale. Those require transactionally finalized sales.
- No fiscal tax calculation. The total is a non-fiscal draft estimate.
- The UI uses a short temporary rule picker rather than trying to load the entire product catalog.
