# Implementation plan

Each milestone should be merged only after relevant automated tests, manual UX
review, migrations and regression checks. Planned work is not implemented work.

| Phase | Milestone | Acceptance gate |
| --- | --- | --- |
| 0 | 0A Toolchain, dependency pinning, lint and CI | Fresh checkout resolves using pinned SDK; lockfile committed |
| 0 | 0B Money, currency precision, rounding | Integer-only tests: signs, 0/2/3 digits, ties, overflow |
| 0 | 0C Country Pack contract, ARB localization | Supported JSON validated; invalid fiscal config fails closed; en/es/pt generated |
| 0 | 0D SQLite, schema v1, store setup | Persistent store created once; schema and transaction tests |
| 1 | 1A Catalog/category/units/barcodes | Product validation, duplicate barcodes, soft-deletes, search |
| 1 | 1B Exact quantities, taxes, discounted totals | Property-based rounding/discount/tax acceptance suite |
| 1 | 1C Stock append-only ledger | Conservation, negative-stock policy, reversal tests |
| 1 | 1D POS/cart and atomic cash sale | Atomic sale, payments, stock and snapshots; rollback injection |
| 1 | 1E Non-fiscal receipt and keyboard UX | A11y, barcode-as-keyboard, print snapshot |
| 2 | 2A Cash shifts/adjustments | One open shift per register; no deleted ledger events |
| 2 | 2B Cash close/reporting | Audit differences, payment reconciliation and period filters |
| 3 | 3A Customers and credit | Partial payments and limits never lose account balance |
| 3 | 3B Mixed payments / currency conversion | Exchange-rate snapshot, cash change and rounding tests |
| 4 | 4A Suppliers / purchasing | Cost history and inventory movement are atomic |
| 4 | 4B Batches / expirations / CSV | Invalid imports are previewed; imports are idempotent |
| 4 | 4C Backup, restore, recovery | Backup exported and restored with integrity checks |
| 5 | 5A PDF tickets and labels | Golden tests, paper dimensions, QR and barcode verification |
| 5 | 5B Printer transports and drawer | Error isolation and Windows MSIX device integration tests |
| 6 | 6A Packaging and Store metadata | Clean MSIX installs/upgrades; Store certification prerequisites |
| 6 | 6B Legal market validation and pilot | Explicit non-fiscal notice, pack validated by local expert |
| 7 | 7A Outbox protocol + server contract | Idempotent sync, retries, conflict policies and offline tests |
| 7 | 7B License and optional paid sync | Expiry never blocks local sales; GDPR/compliance checks |
| 8 | 8A Argentina fiscal adapter | ARCA sandbox/production validation with legal expert |
| 8 | 8B Additional country adapters | Independent conformance tests and country-by-country release |

## Release order safeguard

Although the original specification places backup in phase 4 and packaging in
phase 6, a safe backup/restore path is mandatory **before any real shop pilot**.
Likewise, financial features for a jurisdiction must not be enabled merely by
selecting a generic non-fiscal pack if law requires fiscal documents.
