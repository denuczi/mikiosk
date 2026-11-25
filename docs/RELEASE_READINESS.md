# Stage 15 — focused release-readiness audit

Baseline: source archive of commit `0e8a5c9fa6cfe932e30c15e9109e67ad2b9e8aed`. This is a targeted source review, not a completed penetration test, performance benchmark, or certification. No business database schema or Dart dependency changes are introduced.

## Cash continuity

A cash session is an accounting entity, not a UI or process lifetime. Keep it open after a normal close, a crash, or a power loss. Closing requires the operator's actual counted amount and the existing transaction checks. Pending checkout and return recovery retain precedence. A session opened before this process started displays its original opening date and time in POS, with explicit Review cash and Continue selling actions. Continuing only acknowledges the reminder in memory; it does not mutate the ledger. A newly opened session does not show the reminder. The clock comparison is for UX only, never authorization or accounting. Clock changes can affect whether a reminder appears; the database remains authoritative. Existing restart regression now checks the same session ID, opening date, open state and null counted amount.

## Source findings addressed

| Priority | Finding | Change |
|---|---|---|
| High | Native runner resolves Flutter `data` against the current directory, which is not guaranteed for Store activation. | Resolve the executable's absolute directory using Win32 Unicode APIs. |
| High | Windows preference replacement could lose the primary if interrupted after removing it; prior timestamped recovery files were not recovered. | Use a stable recovery file, restore a valid recovery only when primary is missing, preserve corrupt primary until explicit reset. Existing timestamped recovery files from earlier versions are not automatically selected. |
| Medium | Preferences load used an unbounded `readAsString`. | Check file size before bounded reading (1 MiB maximum), close handles in finally; fail closed for invalid input. |
| Medium | Preference writes could notify a disposed controller. | Reject operations queued after disposal and do not notify after an in-flight disk write completes. |
| Medium | Backup staging could copy a database and all images before enforcing the aggregate size cap. | Check SQLite page count and size before backup; enforce existing aggregate limit during snapshot. Keep 256 KiB streaming, WAL consistency, and final validation. |
| Medium | Foreign-key check materialized every violation; unbounded distinct image path queries in backup. | Use a limited existence query for FK violations and bound manifest-derived path count/length. |
| Medium | Windows `WM_FONTCHANGE` could dereference a missing controller; message loop ignored `GetMessage` error. | Guard engine access, handle Win32 error result and balance COM lifetime. |
| Low | Image sweep fetched duplicate and null image references. | Query only distinct non-null paths, including archived products. |

## Existing protections verified by source inspection

- Catalog pages are bounded; POS uses 60 per page and hidden POS catalog is not watched. Product image input has byte/pixel guards; thumbnails use bounded decode dimensions; app image cache is capped at 300 entries and 64 MiB. These limits do not bound overall process RSS or all native/GPU allocations.
- PDF/XLSX document source enforces a 2,000-record limit per table; rendering is isolated. Backup file content streams in blocks; SQL reporting uses bounded cost calculation pages and exact arithmetic. Sound service cancels its deadline on disposal.
- Existing migrations and checkout/return persistence preserve transactions and historical snapshots. No automatic cash closing or new schema migration is introduced.

## Remaining risks / required QA

- Medium: `DriftDraftRepository.listParked` loads and decodes all parked cart payloads, including at POS startup. Paging and lazy summaries need a separate feature-safe change; do not silently truncate drafts. Large category lists, high-cardinality report groups, and individual exceptionally large drafts also need measurements. No performance improvement percentage can be claimed without benchmarks.
- Medium: backups are not encrypted or authenticated. The schema comparison checks columns/FKs and non-table object definitions, not every CHECK/UNIQUE table constraint. Only restore files from trusted sources; strengthening canonical schema validation across migrated layouts remains pending. Backups cannot be treated as arbitrary untrusted import files.
- Medium: generation cleanup can take time and restoration requires adequate disk space for staging, preventive backup and verification. The 16 GiB payload limit is not a disk reservation or proof of performance at that size. Test disk-full, interrupted cleanup, forced termination, and pending financial operations using disposable data.
- Medium: no real Windows desktop launch, Store update, install/uninstall, print, or barcode/peripheral evidence is provided by source inspection. Complete the Store gates in WINDOWS_STORE.md. Linux `.deb` distribution and Store automatic publication are separate work and are not included here.

## Profiling protocol on 4 GB test hardware

Use a release/profile build for performance measurements rather than Debug. On Linux, `flutter run -d linux --profile` can be used separately from ordinary QA. Record process RSS (not just Dart heap), UI frame timings and SQLite latency after startup and warmup. Use DevTools Memory to inspect retained Dart objects and external/native memory. Take repeated snapshots rather than expecting RSS to return exactly to its initial value after a GC.

Use a disposable dataset representative of a small shop: e.g. 10,000 products, thousands of sales, 100 parked carts, customer records and images. Exercise 30 minutes of navigation, search, barcode entry, cart changes, cash review, reports, PDF/XLSX and backups. After warmup, repeat the same cycles and check that retained memory stabilizes, no timers/subscriptions leak, no process is killed, and no transaction is duplicated/lost. Include empty stores, unavailable audio/printing, corrupt preferences, a full disk, interrupted restore, and force-close with open cash. Compare results to the previous commit using identical data and OS; do not treat unmeasured target values as verified capacity.

## Verification

Local source checks: module boundaries, localization parity, neutral Spanish and pinned SDK compatibility. Python packaging unit tests validate manifest rules, exact identity, staging and archive payload checks with fixtures; actual SDK schema validation and package generation run on Windows Actions. Flutter analyzer/tests and native builds must be executed with the real pinned SDK before release.
