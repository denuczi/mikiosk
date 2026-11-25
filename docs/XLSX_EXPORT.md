# XLSX exports (stage 13 — initial implementation)

The existing export action offers PDF and XLSX. The scope and privacy choice,
query, read transaction, store identity and file-writing flow are shared.
`DocumentValue` retains typed domain data and the existing PDF label. XLSX
never parses localized amounts. Use explicit text cells for identifiers and
user content. Money is guarded against Excel's 15-digit limit; currencies
and quantity units are separate columns. Unknown amounts remain blank.

Simple XLSX exports (products, customers, sales and expenses histories,
inventory movements and customer accounts) contain only the detail worksheet.
Headers begin on row 1. Excel customer exports include contact fields by default,
with an opt-out; PDF retains its opt-in. Personal identification numbers are not
exported. Complex documents open on their first data table, with store identity,
logo, scope and document-specific notes on a final context worksheet. PDF retains
its original tables and layout. Business trends have an editable chart
for the most recent 12 periods; the table retains all selected periods.
The existing 2,000-record ceiling is retained until device benchmarks exist.
No database migrations or network calls at runtime. Excel and PDF output
represent a snapshot, not an automatically recalculated accounting model.

The workspace symbol is cropped from the owner-supplied Mikiosk logo and
resized to 128px. The desktop rail uses equal gutters for an aligned navigation
axis, and the thumb is visible only during scroll interaction. See
[desktop branding](DESKTOP_BRANDING.md) for native icons and Linux registration.

Pending: real SDK resolution/analyze/tests, Excel and Calc interoperability,
large-export benchmarks, detailed history line/payment/return sheets, advanced tax/promotion exports. The dedicated inventory ledger and customer account history are included. No claims of passing these
checks should be made before running them.
