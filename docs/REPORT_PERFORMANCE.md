# Report and query performance (20F.2)

## Reports

- Each UI report, trend and history request has its own cooperative cancellation token. Superseded requests stop at the next checkpoint; SQLite statements already executing are not forcibly interrupted.
- Current inventory valuation and customer debt totals can be reused by standalone UI report loads when their transactional catalog/customer revisions and relevant currency still match. Only completed reads populate the cache. Manual refresh and document exports use fresh reads. Caches belong to the authorized repository/session, not the application globally.
- Period-dependent sales, returns, costs and cash figures remain fresh. Monetary rounding, currency isolation and date boundaries are unchanged.
- Schema v27 adds four nonunique indexes for the report sale scope, return date, cash movement date and debt scope. Existing data is preserved. See BACKUP_RESTORE.md for older backup compatibility.

## Catalog and documents

- Broad active-catalog text search uses an uncorrelated barcode match set; selective category searches and archived searches retain the existing correlated lookup. Literal wildcard escaping and partial matching are preserved.
- Bounded product exports and bulk previews count once, then retrieve page items in the same read transaction without repeating count/revision queries. The UI still retrieves exact pagination metadata.
- Document tables retain one immutable typed row matrix; PDF string conversion occurs during rendering. XLSX reuses date/integer styles and does not load the logo. Existing export limits remain in force. Checkpoints prevent delivery from an obsolete or revoked context, but cannot interrupt already executing native operations or isolate rendering.

## Verification

Compare report totals, costs, returns and currency scopes against the previous version; change periods rapidly; refresh after a stock/customer mutation; export after such mutations; test partial and exact barcode searches, literal `%`/`_`, categories, archived items and later pages. Restore v23–v26 backups and check v27 indexes and historical audit records.

For representative performance tests use 50,000 products, 100,000 sales and bounded 2,000-row exports. Record median and p95 latency and peak RSS in profile/release mode on Debian and Windows, including a 4 GB machine. Synthetic SQLite tests do not replace these measurements. Full-text search, cursor pagination for the interactive catalog and streaming export remain candidates only if measurements justify them.
