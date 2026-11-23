# Phase 1A — Acceptance criteria and verification

## Implemented in source

- A store can add a catalog product using name and exact selling price only.
- Category and barcode are optional; no product photo is required.
- Decimal input accepts one comma or dot as separator; ambiguous thousand
  separators and negative prices are rejected.
- EAN-8 / UPC-A / EAN-13 check digits are validated. Other printable Code 128
  or internal-code labels can be entered without forcing a GS1 prefix.
- Barcodes are unique among active codes in SQLite; rejected insertions do not
  leave a product row behind.
- Product updates use optimistic row versions; stale saves fail.
- The search field can be focused with Ctrl+K; Ctrl+N opens product creation.
  Exact barcode + Enter adds an item to an unsaved draft.
- Quantity changes keep integer money exact. Invalid totals cannot be exposed
  as new drafts. Clearing the draft requires confirmation.
- The responsive catalog works without pictures; checkout is disabled.

## Required verification on an SDK-equipped workstation

1. Generate the Windows runner and package lockfile with Flutter 3.50.0.
2. Generate Drift and ARB code and ensure imports/analyzer/build all pass.
3. Execute all domain, repository and widget tests.
4. Migrate a copy of a **real phase-0 schema v1** database to schema v2;
   compare store profile rows before/after. Back up before migrating.
5. Verify scanner input, keyboard shortcuts, editing, duplicate barcode errors
   and draft-cart behavior on Windows with a physical scanner.
6. Check 800, 1024, 1366, 1920 logical pixel widths at 100%, 125% and 150%
   Windows text scaling. Check text truncation and touch targets.
7. Benchmark first catalog load and search for 1k, 10k and 50k products.
8. Test keyboard-only form operation and screen-reader descriptions.

## Explicitly deferred

- Real checkout, sales history, tax engine, stock deduction, receipt printing,
  refunds, cash shifts and card payments.
- Image upload/caching, barcode labels, multiple editable codes per product,
  CSV import/export, supplier inventory and product variants/packs.
- Fiscal documents and compliant production Country Packs for each country.

**The code has not been compiled or executed in this authoring environment.**
No claim of passing Flutter tests, a working Windows executable, measured
performance or a verified migration is made here.
