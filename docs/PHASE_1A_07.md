# Mikiosk 1A.7 — Draft cart layout and summary

## Scope

This increment restructures the existing **non-persistent** draft cart. It does not create completed sales, apply fiscal taxes, add coupon rules, or modify the schema. Existing quick edits (line quantity, per-line discount, order percentage discount) remain functional and use the same domain calculation.

## Design

- `DraftCartPanel` is a reusable presentation component for the desktop dock and modal sheet. It receives only a typed `ValueNotifier<DraftCart>` and callbacks; it does not know repositories, Riverpod, SQLite or pricing formulae.
- `CustomScrollView` renders line items through `SliverList.builder` and places the summary in a `SliverFillRemaining(hasScrollBody: false)` child. On short screens the summary scrolls with the lines rather than overflowing.
- The summary displays Subtotal, Discounts, Taxes (not configured), and Provisional total as **separate labeled values**. The currency and amount are kept together. No fabricated tax amount is displayed.
- The non-fiscal / disabled-checkout state remains explicit.
- Money stays in signed 64-bit minor units using `DraftCart.priceBreakdown`. All amounts are read from the existing domain model.
- All visible new text is localized to English, Spanish, and Portuguese.
- Existing keys `cart-line-net-*`, `edit-line-*`, `cart-gross-subtotal-amount`, `cart-estimated-total-amount`, `order-discount-button` are preserved for regression tests and keyboard-accessible edit actions.

## Next iteration: Discounts and coupons

Design the administration module separately from POS. Before any schema migrations, define immutable rules with explicit scope (order, category, product), value (fixed minor-unit amount or basis points), precedence, currency, active dates, usage limits, stacking policy and conflict resolution. Evaluation must be deterministic and versioned, and must snapshot the applied rule on completed sales. Use a schema migration with tests and localized CRUD, then surface a lightweight *apply coupon* action in the cart; do not show an inert button before the module works.

## Acceptance and QA

1. `flutter analyze` passes without info/warning/error.
2. Focused tests including `draft_cart_panel_test.dart` and `cart_adjustment_test.dart` pass.
3. The right panel fits width 334 px; at height 420 px the summary remains reachable by scrolling and there are no overflow exceptions.
4. At desktop width 1440 and mobile/modal widths the cart remains reachable; clicking quantity and discount actions opens the existing dialogs.
5. Positive and zero discounts produce the expected monetary results; checkout remains disabled.
6. No SQLite migration, dependency upgrade or product data changes.

### Environment limitation

The bundle was assembled without Flutter/Dart executables in the packaging environment. The installer formats with the user's pinned Dart 3.14.0, regenerates ARB sources, runs `flutter analyze --no-pub`, and runs focused tests. On failure it rolls back all source files and generated l10n output. Passing checks must be verified on Debian; no assertion of test success is made here.
