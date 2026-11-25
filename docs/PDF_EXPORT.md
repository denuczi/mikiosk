# Local PDF export

Stage 12 reuses the local commercial repositories, filters, money display and
store profile. `pdf` and `printing` are bundled dependencies, not remote document
services. Package resolution and the native printing build may require network
access at development/build time. No runtime API or remote font is needed.

## Document scopes

- Products: matching search/category/status or all records in the current
  live/archive directory; exact stock value at list price and known cost.
- Customers: filtered or all records in the current active/archive directory;
  current receivables by currency. Contact details are opt-in; identification
  numbers are omitted.
- Sales history: filtered or all matching the current customer context; totals
  use the original sales cohort and all completed returns attached to it.
- Sale detail: original lines, payment and return summary, current shop identity
  and receipt footer. This is a non-fiscal commercial record, not an invoice.
- Expenses: filtered or all in the selected currency; net and gross totals.
- Cash session detail: selected session, payment breakdown and movements.
- Reports: selected currency/date scope, current position and independent trend
  period; exact values in a table, most recent 12 periods in the vector chart.

## Layout and safety

A4 portrait or landscape, monochrome print-friendly hierarchy, constrained
logo, store details, date/scope, repeating headers, wrapped cells, continuation
rows, page numbers and generation time. Standard Helvetica avoids runtime font
fetching. Unsupported characters outside its Latin repertoire are explicitly
represented by Unicode codes rather than silently dropped. Embedded Unicode
fonts are a possible later enhancement; review the resulting documents before
release. The preview is intentionally first-page-only; save or print the full
identical bytes to inspect all pages. No fiscal certification is implied.

Each source rejects more than 2,000 logical records instead of truncating.
Long rows are split into bounded physical rows; a second physical-row limit
protects memory. Narrow the filters for larger exports. No schema change. The
current store profile is not a historical identity snapshot. Sale detail lists
only the available recent return events and discloses that scope. Exported files
may contain sensitive business data; choose the destination carefully.

## Verification

Run Flutter analyze, document rendering/source tests and the full suite with the
pinned SDK. Resolve and commit pubspec.lock using the real SDK. Inspect actual
PDFs on Linux and Windows for long names, missing logo, non-ASCII names, large
amounts, many pages, repeated table headers and print/save cancellation. Test
PDFium availability and native printer behavior. The source patch itself does
not establish visual or printer verification.

References: Odoo 19 document layouts (https://www.odoo.com/documentation/19.0/applications/studio/pdf_reports.html),
Square reporting documentation (https://squareup.com/help/), and the package
APIs at https://pub.dev/packages/pdf and https://pub.dev/packages/printing.
