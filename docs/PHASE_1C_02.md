# Mikiosk 1C.2 — Administrative tax definitions

**Product:** Mikiosk  
**Author:** Ignacio Sanguina

## Implemented scope

- Local-only administrative tax definitions with scope: whole order, category,
  or product. Values are integer basis points (100 = 1%), limited to 0–100%.
- Included-in-price and added-to-price **configuration**; none of these
  settings are currently used in checkout or draft-cart calculations.
- Searchable, bounded category/product selection. Active status, edit, archive,
  optimistic versions, and soft deletion.
- SQLite schema v4 adds `tax_rule_records` and a scoped partial index without
  destroying v1/v2/v3 merchant, product, or promotion data.
- Native Linux window title is `Mikiosk` (guarded runner edit); Windows title
  and resource metadata are updated only if the platform files are present and
  contain known Flutter template values.

## Safety and future compatibility

- No fiscal calculation, government compliance, invoicing, payment, or live
  tax collection is enabled. The region pack's `non_fiscal` guard remains.
- Overlapping rules are allowed as configuration drafts. A future audited
  tax engine must explicitly define precedence, combination, exemptions,
  rounding allocation and jurisdictions before activating them.
- Project identity is `mikiosk`. Legacy local storage is imported without
  deleting the original database; see README.md.
- A successful full-suite `test/` run, analyzer, formatting, and Linux release
  build on the pinned Flutter SDK are required before acceptance.

## Manual acceptance

1. First launch after installation migrates SQLite schema v3 → v4. Products,
   categories and promotions must remain intact.
2. Create and edit a 21% global rule; archive it. Confirm no cart price changes.
3. Select one category and one product with the bounded pickers. Invalid or
   archived IDs must be rejected.
4. Re-open the app; settings should persist and retain correct active flags.
5. In Linux the window title is `Mikiosk`; the author is credited as
   `Ignacio Sanguina` in project metadata.
