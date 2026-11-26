# Bulk product operations — stage 19

Entry point: Products → Update prices / Import products. Both operations run
locally, without a new schema or dependency. No sales or accounting records are
rewritten. Existing cart pricing semantics are unchanged.

## Prices

Select all non-archived products (including inactive products) or a single
category. Enter a signed percentage (up to two decimals, e.g. `10.5` or `-5`)
or a signed amount in the active currency. The preview lists all changed
products with the old and new selling price. Unchanged products are omitted.
Percentage arithmetic uses basis points and BigInt, rounded half-up once to
minor units. Negative resulting prices and signed 64-bit overflow are rejected;
zero is permitted, matching the catalog contract. Acquisition costs, stock,
barcodes, prices in completed sales and existing cart snapshots are unchanged.

The preview is read-only and bound to a global catalog revision and currency
epoch. The write transaction checks those and each product's row version,
current price and currency before updating. A concurrent change (including
ordinary stock changes) requires a new preview. Existing database triggers
record price history. A maximum of 2,000 matching products per batch is a
conservative initial limit, not a benchmark. Select smaller categories for
larger catalogs; do not split a job invisibly or apply a partial batch.

## File import

Create-only import. There is no automatic update/merge, category creation,
image import or supplier association. A category can be assigned to the entire
batch (or no category). Download the blank XLSX template or create a UTF-8 CSV.
CSV supports BOM, comma/semicolon delimiters, escaped quotes and CRLF/LF.
XLSX supports one worksheet; format barcode cells as **text** before entering
codes. Numeric barcodes are rejected because leading zeros cannot be recovered.

Use these stable, language-independent column headers, in any order:

```csv
name,price,barcode,cost,stock,unit
Coffee,4.50,00123,2.00,12,each
Rice,3.20,,1.50,2.250,kilogram
```

Only `name` and `price` are required. Missing barcode/cost are null, stock is
zero, and unit defaults to `each`. Unit codes: `each`, `kilogram`, `liter`,
`gram`, `pound`, `ounce`, `milliliter`, `us_gallon`, `meter`, `centimeter`.
Use ungrouped decimal amounts in the current currency, without currency
symbols. Comma decimals can be quoted or used in semicolon-separated CSV.
Excel numeric values are subject to its inherent precision; use text cells
for exact large monetary values. Formula cells, unsupported types and unknown
headers are rejected. No formula evaluation or external service is used.

The catalog validator checks price, barcode, cost, unit and stock. Duplicate
names (trimmed, case-insensitive, not fuzzy/Unicode-normalized) and exact
barcodes are checked both inside the file and against existing/archived
records, including retired codes. A conservative policy blocks same-name
products even with different barcodes. Resolve those cases manually in the
ordinary product editor. All rows must be valid before confirmation; there
is no silent skipping. Preview and commit recheck catalog consistency.

Limits: 2 MiB input, 2,000 data rows, 16 worksheet columns, 512 characters per
cell; XLSX accepts ordinary ZIP32 containers, preflights actual decompression
against 12 MiB total, and rejects certain unsafe XML/coordinate constructs.
File decoding runs in an isolate. This is a defensive limit, not a general
security certification of the third-party XLSX decoder. Database duplicate
checks use bounded keyset scans and retain only matching names/codes. The
preview uses a lazily built list. All inserts share one transaction, using
existing product creation constraints and triggers.

## Acceptance

- Verify percentage increases/decreases, fixed amounts, zero and rounding.
- Verify a category-only update and unaffected price, cost, stock and sales.
- Verify history records and stale-plan rejection after editing a product.
- Import a real XLSX and CSV from LibreOffice/Excel, with leading zeros and
  fractional quantities. Confirm the blank template is accepted after filling it.
- Test duplicate names/barcodes, archived records, invalid values, formulas,
  oversized files and rollback when one row fails.
- Confirm cancel/close does not change records, and confirm cannot be repeated.
- Test narrow windows, dark/light theme, ES/EN/PT, and a large batch on 4 GB RAM.
- Run the full Flutter suite and static checks. Do not claim import performance
  or Windows compatibility until measured on actual installations.
