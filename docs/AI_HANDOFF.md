# Mikiosk — Engineering handoff

This is the technical continuation reference. Read the current source and tests
for the requested change; this document does not replace them. Keep it current
instead of adding phase reports, duplicate roadmaps, or session transcripts.
Use deliverable names rather than historical phase numbers.

## Product and scope

Mikiosk is a local-first desktop point of sale for kiosks and small retailers.
The local application is intended to be free and usable without an account or
internet connection. Optional paid multi-store synchronization is future work;
its availability or subscription status must never block local operation.

Windows is the primary distribution target, with MSIX/Microsoft Store planned.
Linux is the current development platform. There is one store profile per
installation. Concurrent local multiuser operation, e-commerce, in-app payment
processing, and full accounting/ERP are outside v1. Recording a payment is
separate from processing it through a provider.

## Identity and toolchain

| Item | Source / value |
| --- | --- |
| Product | Mikiosk |
| Dart package and Linux executable | `mikiosk` |
| Linux application ID | `io.github.denuczi.mikiosk` |
| Windows resource identity | CompanyName `io.github.denuczi`, ProductName `Mikiosk` |
| SQLite filename | `mikiosk.sqlite` |
| Preferences filename | `mikiosk-preferences-v1.json` |
| Flutter | `3.50.0`, pinned in `.fvmrc` and CI |
| Dart constraint | `>=3.14.0 <4.0.0` in `pubspec.yaml` |
| App version and direct dependencies | `pubspec.yaml` |
| Resolved dependencies | Tracked `pubspec.lock` |

Keep the exact dependency pins unless the task requires a deliberate update.
`sqlite3` is a runtime dependency used by the legacy storage migration as well
as tests. Do not duplicate the dependency table here. Read installed version
metadata through `package_info_plus` for About/version UI.

Owned Material UI uses `package:material_ui/material_ui.dart`; Cupertino uses
`cupertino_ui`. Preserve the existing localization delegates. Do not reintroduce
`synthetic-package` in l10n configuration or the removed build_runner
`--delete-conflicting-outputs` flag. Do not edit generated files to hide warnings.

## Source map and architecture

- `lib/app/`: startup, routing, Riverpod composition, workspace, theme, shared widgets.
- `lib/core/domain/`: exact money, decimal quantities/units, currency, clock, IDs, application preferences.
- `lib/core/data/`: Drift schema, storage initialization, legacy migration, adapters.
- `lib/core/presentation/`: money display and formatting preferences.
- `lib/features/`: `catalog`, `sales`, `promotions`, `taxes`, `regional`,
  `settings` (store setup and commercial profile), and `app_settings` (user preferences).
- `lib/l10n/app_{en,es,pt}.arb`: English, neutral Spanish, Portuguese.
- `assets/country_packs/`: bundled regional configuration.
- `test/`: domain, repository, migration, and widget tests.
- `tool/`: import, localization, Spanish-copy, SDK, and analyzer guards.
- `.github/workflows/quality.yml`: configured quality checks.

Use the existing feature-level `domain/data/presentation` structure. Domain
logic must not depend on Flutter, Drift, filesystem APIs, or UI context. Data
adapters implement domain contracts; Riverpod composes them. The import guard
rejects cross-feature persistence/presentation imports, not every possible
architectural violation. Extend existing contracts rather than creating a
parallel architecture or speculative interfaces.

## Implemented behavior and limits

| Area | Current behavior | Limit |
| --- | --- | --- |
| Store setup and profile | Editable commercial identity, optional contact/address/tax details, bounded logo, receipt footer, currency and Country Pack | 51 selectable monetary profiles; explicit audited base-currency conversion |
| Money | Exact minor units, currency precision, checked arithmetic and rounding | No implicit conversion between currencies |
| Catalog | Products and categories, product selling unit (piece/kg/L), optional primary product image, SQL pagination/filtering, exact barcode lookup | UI edits one barcode per product; images are application-managed and validated by content |
| Archives | Soft deletion, restoration, optimistic row versions, transactional product/barcode changes | Barcode/name collisions require resolution; no permanent purge |
| Draft cart | Exact piece/kg/L quantities, line/order discounts, price snapshots, SQLite autosave, park/resume/discard, coupon recovery, explicit repricing | Not a finalized sale; no stock or payment effects |
| Promotions | Persisted automatic discounts and coupons, scoped rules and validity dates | One promotion per draft; no redemption ledger or arbitrary stacking |
| Taxes | Persisted rules and non-fiscal included/added tax estimates in the cart | No fiscal authorization or compound taxes |
| Preferences | Live theme/language/number-format/currency-display options, reduced effects, JSON persistence, About/version | No arbitrary custom currency-symbol text or before/after position option |

Local checkout is implemented for the supported non-fiscal monetary profiles,
pending SDK and manual acceptance. The saved store identifies its profile by
ID, version and ISO currency code; a mismatch blocks startup rather than
substituting USD. New stores choose a currency explicitly. The legacy generic
USD profile stays unchanged. ARS, BOB, BRL, CAD, CLP, COP, EUR, GBP, MXN,
PEN, PYG and UYU are additional monetary profiles. CLP/PYG have zero fractional
digits. No country-specific cash rounding, fiscal rules or exchange rates are
implied. An existing store can change currency only through the audited v18
conversion workflow; never reinterpret historical amounts.

The payment plan editor defaults to one method covering the total. Split
payment is an explicit secondary action; only split rows expose allocations.
Cash input accepts valid local grouping and decimal separators, and change is
computed by the exact money model. The larger dialog keeps the durable plan,
per-payment confirmation and reconciliation steps intact. The final received
payment automatically finalizes the sale, closes checkout and returns to the POS.
A fully confirmed attempt is finalized on recovery without asking for another
payment. It records externally received payments rather than
processing them. Durable checkout plans freeze the quote, lock the active draft,
and preserve per-payment confirmation progress. Cash-shift, receipt, and
outbox tables do not yet exist. A draft estimate
is not a sale or fiscal receipt. Do not describe the application as ready for
operation.

### Behavior to preserve

- Saved carts replace the catalog area with a scrollable list; the active cart
  stays docked on wide windows. Entries show a name, product count and subtotal.
  Product inspection opens a scrollable detail dialog. Deletion requires a
  separate modal confirmation naming the cart; cancellation never deletes it.
  The subtotal is the stored gross line sum, not a recalculated tax/coupon total.
  Saved-carts access is a compact, count-aware action in the page header (a
  badged icon button on narrow or heavily scaled headers). Parking the active
  cart is triggered from the cart header and confirmed in a transient name
  dialog; clearing stays a separate, error-colored confirmed action. Search
  shortcuts and autosave guidance are exposed through tooltips and that dialog
  rather than permanent instructional paragraphs.

- Selling and product administration are separate workspaces. Categories live
  under Products. The router has `/`; section navigation uses an `IndexedStack`,
  preserving draft lifetime. Separate `/pos` and `/products` routes do not exist.
- Catalog paging/filtering belongs in SQLite. UI pages contain 60 items; legacy
  unbounded repository APIs must not replace bounded screen queries.
- Product archival archives active barcodes atomically. Category archival does
  not delete products; unassigning linked products requires explicit approval.
  Restoration checks collisions and dependencies instead of silently discarding them.
- Draft product names, unit, prices and discount rates are snapshots. Catalog
  edits never silently reprice existing lines. Repricing is explicit and only
  allowed when the sellable product has the same currency and selling unit.
- Quantities use integer increments (1 piece or 0.001 kg/L), capped at
  99,999 whole units. Line extension multiplies price per piece/kg/L by exact
  increments using BigInt, then rounds half-up to a currency minor unit.
  Manual line and order discounts retain their existing precedence.
- Saving a draft is transactional. UI state updates only after SQLite reports
  success; edits are serialized, row-version checked, and cannot overwrite a
  concurrent update. Corrupt/incompatible drafts block POS restoration rather
  than being erased. Parked drafts keep immutable product/price snapshots.
- The active draft is auto-restored after restart; the user can park it, start
  a new cart and explicitly resume an earlier draft only when the current cart
  is empty. Clearing a cart is not a finalized sale or stock movement.
- Manual discounts precede the selected promotion. An explicit coupon suppresses
  automatic promotions; automatic selection uses the greatest eligible discount
  with deterministic ID tie-breaking. Totals must not become negative.
- Tax specificity is product, then category, then order. One rule applies per
  line; equal-specificity conflicts fail visibly. Included tax does not raise
  the total. Current preview rounding is half-up per line with deterministic
  largest-remainder discount allocation.
- `AppPreferences`, `StoreConfiguration`, Country Packs, and `Money` are distinct.
  Language/symbol/separator choices never change accounting currency or prices.
  Preference changes publish after persistence succeeds; corrupt preferences
  expose recovery/reset rather than being silently overwritten.

## Persistence and legacy migration

`app_database.dart` defines SQLite schema v22, with additive migrations from
versions 1–19. It contains store profiles, categories, products (including their
selling unit and optional primary image), barcodes, discount rules, tax rules
and saved draft snapshots. A partial unique index allows only one active draft
per store; parked drafts are independent. Restore and park operations use
optimistic row versions; resuming replaces an empty active draft in one
transaction. Saved drafts store versioned JSON data with exact quantity and
money values, with strict decoding. Preserve foreign keys, indexes,
transactional writes, soft deletion, and optimistic concurrency.

Product images are copied into application-support `product-images/` with
generated identifiers; the database stores only portable relative references.
Primary images are optional and can be added, replaced, removed or cancelled
without changing saved state. Validation is centralized in `ProductImageStore`:
JPEG/PNG/WebP by magic bytes, max 5 MiB, max 20 MP, structural checks and a
bounded 64 px decoder validation. Cleanup of temporaries and orphans is
best-effort.

`#` barcode prefixes are presentation-only in management and POS views and are
never stored, matched or validated. `barcodeLabel` is the single formatter.

POS product cards put optional photography beside the metadata, with a
stable full-width price/action row. Products without images have no reserved
image region or placeholder. Unassigned categories are omitted in the POS.
Cards grow with text scaling; image decoding is bounded by both display
axes and the shared cache remains capped. The sidebar owns the brand mark;
the workspace header shows the store name only. The cart uses separate theme
surfaces for merchandise and adjustments/summary with an explicit separator;
the provisional total uses a restrained tint of the cart surface. The cart
remains visually independent of the catalog canvas within the existing single
scrollable. Product names expose their full text in a hover tooltip; contained
photographs are clipped at their own bounds rather than the letterbox bounds.

Image imports reject animated formats, bound the pixel-count check without
multiplication overflow, and accept only canonical managed references.
Replaced saved images are reclaimed by the reference-aware orphan sweep
rather than deleted by the editor; archived references remain protected.
Temporary files also respect the sweep age guard. These changes require no
schema migration or new dependency. Runtime and visual validation must be
performed with the pinned Flutter SDK.

Database and preference repositories share initialization through
`app_storage.dart`, using platform application-support storage. Do not store
SQLite beside the executable. `legacy_storage_migration.dart` handles the old
project identity:

- Look for `kiosk_pos.sqlite` in current support storage and, on Linux, sibling
  `org.kioskpos.kiosk_pos` and `kiosk_pos` directories under the same data home.
- Preserve an existing `mikiosk.sqlite`. If several legacy stores exist, fail
  rather than choose one arbitrarily.
- Create a SQLite backup including committed WAL data, check it, and publish
  the staged database. Preserve the original; import preferences when absent.
- Initialization errors must not silently create an empty replacement store.

Close the old app before migrating and use the renamed app afterward: old and
new databases do not synchronize. Filename migration does not change the schema
version. This migration is not a user-facing backup/restore feature.

On Windows, `path_provider` derives support storage from the executable's
CompanyName/ProductName resources: `%APPDATA%\io.github.denuczi\Mikiosk` for the
unpackaged runner. Keep these resource values stable; changing them changes the
storage location. Package identity and MSIX data behavior are not configured.

## Local sales foundation

- `sale_payments.dart`: exact single-currency settlement, up to 32 payments,
  one cash leg, tendered/applied/change amounts, optional external reference.
  Stable payment categories: cash, debit/credit card, transfer, digital
  wallet and other. A zero total needs no payment. No outstanding credit,
  electronic overpayment, currency conversion or payment processing.
- `sale_quote.dart`: immutable pricing snapshots using the existing promotion
  and tax engines. The tax engine exposes per-product allocations for manual
  order discounts, promotions and taxes, including zero/no-rule lines.
  Recorded totals reconcile with their lines and payment allocations.
- `DriftSalesRepository`: reads the active persisted draft, validates store and
  pack, checks current product availability/unit/currency, and uses fresh
  rule reads from the same database transaction. Explicit captured prices
  remain unchanged. Finalization re-quotes before writing, rejects stale
  confirmations, and atomically inserts the sale, lines and payments while
  consuming the expected active draft version. No printing or network I/O.
- `sale_records`, `sale_line_records`, `sale_payment_records`: relational
  snapshots, with a unique consumed draft ID and a stable history index
  `(store_id, finalized_at DESC, id DESC)`. No dependency on editable catalog
  or tax rows. History is read-only through the repository and paginated
  with a cursor; individual details and lookup by consumed draft are available.
  Exact replay returns the original committed sale; changed replay is rejected.
  Keep the persisted category/unit/tax-mode codes stable.
- The existing generic non-fiscal pack (cash rounding increment 1) is supported.
  Nontrivial cash-rounding packs fail closed pending a separately defined
  settlement policy. Configurable payment-method definitions, country packs,
  denomination suggestions, and accounting/fiscal integrations remain pending.
- `CheckoutRepository` and `checkout_attempt_records` (v8): persist a
  versioned snapshot of a validated quote and exact payment plan before money
  is accepted. A unique open attempt per store and SQLite UPDATE/DELETE guards
  lock the active draft. Confirmation advances a monotonic payment prefix.
  Completion writes the frozen sale and consumes the draft atomically; replay
  returns the same sale. Confirmed payments cannot be abandoned or modified.
  Changing the unconfirmed remainder requires explicit operator verification;
  the superseded plan remains stored and the replacement retains the prefix.
- `CheckoutDialog` and `PaymentPlanEditor`: support all six payment kinds,
  split payments, exact localized tender input, change/shortfall, zero-total
  sales, explicit external confirmation and recovery after closing/restarting.
  Input rejects ambiguous grouping. Pending checkout blocks POS editing until
  reconciliation. Cash confirmation means money was received and change given.
  Mikiosk cannot know whether an external payment succeeded before a crash:
  unconfirmed payments must be checked, not automatically repeated. If actual
  payment differs from the plan, reconcile externally before recording it;
  partial refunds and cash discrepancies have no automated workflow yet.
- Keep the legacy one-shot `finalize` contract for existing callers/tests;
  the POS uses only `begin`, `confirmPayment` and `complete`. A pending attempt
  blocks one-shot finalization. No cash effects or fiscal receipts
  are issued. History UI, customized methods, region-specific cash rounding,
  receipts and reversal workflows remain separate verified increments.
- New source and tests require Drift regeneration with the pinned SDK. Static
  guards alone do not verify this change; run formatting, analyzer, focused
  sales/migration tests, and the entire suite before accepting it.

## Engineering rules

- Keep code, comments, tests, commit messages, and documentation in English;
  keep user-facing copy in the ARB localizations.
- Calculate money with exact integers and explicit rounding. Use checked
  `BigInt` intermediates where needed; never use `double` for business money.
  Fractional quantities require an exact quantity/unit model.
- Finalized sales atomically persist immutable line/tax/payment snapshots
  and stock deductions. Cash session linkage now joins the same transaction in v19. Future expenses and refunds must preserve that boundary. Corrections use compensating
  events; catalog soft deletion is not a way to erase financial history.
- Keep printing/network calls outside SQLite transactions. Required durable
  jobs must commit with their business event, avoiding a post-commit crash gap.
- Country Packs are versioned configuration; fiscal adapters are separate.
  Language selection does not change the pack. Verify jurisdiction-specific
  requirements when implementing an actual market; generic mode is not fiscal
  compliance.
- Preserve the text-centered catalog, neutral surfaces, restrained lime accent,
  keyboard/scanner operation, and usable narrow/short-window layouts. Images
  are optional. Preserve draft/focus across navigation and preference changes.
- Respect local edits and merchant data. Use isolated databases in tests;
  never reset production data to make a test or migration pass.

## Verification

Use the setup and verification commands in [README.md](../README.md). Source
configuration is authoritative; avoid local absolute paths in shared setup
instructions. Do not regenerate native runners during routine setup.

Generated localizations are ignored. `app_database.g.dart` is tracked; regenerate
and review it when schema inputs change. Merge analyzer exclusions with
`tool/configure_analyzer.py`, without broadly suppressing owned-source checks.
For intentional dependency changes, resolve them and review the lockfile;
ordinary setup and CI enforce the existing lockfile.

Recorded during the identity rename on 2026-11-22:

- Formatting, static project guards, and Flutter analysis passed.
- A Linux release build produced `build/linux/x64/release/bundle/mikiosk`.
- A direct Dart/SQLite check passed for committed WAL data, schema version,
  preferences, retained originals, repeated migration, corrupt input, and cleanup.
- The full Flutter suite was not validated: the restricted environment blocked
  its localhost socket. A later user invocation selected Dart 3.13.7 and failed
  dependency resolution; no successful full-suite result has been recorded here.

These are prior results, not proof for future commits. Report exactly what ran.
Do not repeatedly retry the same environment failure or weaken checks to hide it.
Use the pinned SDK when `PATH` selects an older Flutter. CMake caches are tied to
source paths; regenerate ignored build output after moving the project.

The CI matrix includes Linux and Windows. Both require analysis, tests, and a
native release build. The minimal Windows runner was generated from Flutter
3.50.0 on 2026-11-23. It uses `mikiosk.exe`, the visible name Mikiosk, generated
plugin registration, and version metadata from `pubspec.yaml`. The standard
Flutter icon is a development placeholder. No MSIX, installer, signing, or Store
configuration is included. The runner cannot be compiled on this Linux host;
its first Windows CI build and native startup remain pending. A successful
compile does not validate preferences/restart, data paths, devices, or upgrades.
Windows CMake disables optional JNI discovery: the Android path provider brings
that transitive plugin, but the Windows implementation uses Win32, not a JVM.
Keep generated plugin files generated; do not remove the plugin by editing them.

Manual acceptance still needs coverage for catalog archive/restore collisions,
scanner/focus behavior, draft preservation, restart/preferences recovery, tax
conflicts, dark mode, large text, and narrow/short layouts. Measure performance
on representative hardware before making low-memory or large-catalog claims.

## Remaining work and continuation order

This is a product backlog, not authorization to implement every item at once.
Confirm the requested deliverable against current code and define its acceptance
criteria. Do not infer completion from an old phase number.

1. **Baseline acceptance:** run the complete suite with the pinned SDK and
   complete the manual checks above. Review actual CI results.
2. **Exact quantities and durable drafts:** implementation added. Complete
   CI verification, manually test weight/volume input, scanner focus, parked
   draft UI, restart restoration, and full v1–v4 schema migration before marking
   accepted. The initial market pack remains generic USD (non-fiscal).
3. **Local checkout:** the first relational sales and payment foundation is
   implemented. Durable checkout recovery and checkout UI are added, pending
   pinned-SDK verification and manual acceptance. Next add the history UI,
   configurable payment methods, inventory ledger, cash effects, reversals,
   and non-fiscal receipts. In-app
   payment processing remains out of scope.
4. **Data protection:** user-facing backup/export and restore with integrity,
   compatibility, interruption recovery, and round-trip tests before a real-shop
   pilot. An optional PIN and audit/diagnostic facilities remain future work.
5. **Other local modules:** richer catalog fields, multiple barcodes, images,
   combos, price history, validated CSV import/export, cash shifts/reconciliation,
   reports, customers/credit, suppliers/purchasing, lots/expiry, multi-currency
   with exact exchange-rate snapshots, PDFs/labels, printers and cash drawer.
6. **Windows release:** validate the minimal runner, startup/data paths,
   install/upgrade tests, hardware
   acceptance, packaging, release artifacts, third-party attribution and Store
   materials. The repository already has an MIT license.
7. **Optional services and markets:** durable sync outbox and conflict policies,
   optional synchronization licensing, expanded Country Packs and separately
   validated fiscal integrations; Argentina is the intended first fiscal adapter.

For each change, preserve existing contracts, update this document only where
behavior or constraints changed, and report verification plus unresolved limits.

### Inventory and bulk product archive (schema v9)

- Stock and reserved stock are exact integer steps in each product's selling unit. Existing products migrate to zero (count real stock before selling). Resolve all v8 open checkouts before upgrading; a pending checkout blocks migration rather than inventing a balance.
- Checkout begin reserves stock; replacement keeps it; unpaid abandonment releases it; sale completion consumes it atomically with immutable sale history. One-shot finalization uses the same stock writer. Catalog edits cannot reduce stock below reservations, archive reserved products or reinterpret nonzero stock in a different unit.
- Product management retains 60-item SQLite pages. Bulk selection is page-local or all filtered results; the latter uses a catalog revision and exact count to reject stale selections. Archive operations retain product IDs, images, stock and history.
- Manual stock counts can be edited in the product form; adjustment ledger, returns, purchases, cash management and low-stock alerts remain future work. Generated Drift/localization code and Flutter tests require local SDK validation.

### Customer directory and local accounts (schema v10)

- Customers are scoped to the configured store. The required name and optional identification, address, phone and email are validated before writing. Customer queries are bounded to 50 rows and released when leaving the section. Search treats SQL wildcard characters as literals.
- Manual debt and repayment entries update the balance and append an immutable, ordered ledger entry in the same transaction. Repayments cannot exceed the balance; money uses the store currency and exact minor units. Concurrent stale writes fail rather than overwrite the balance. Manual account entries do not create sales, process payments or record cash movements. Customer archiving is implemented in v11 (see below).
- Customer association and credit checkout are implemented in v11 (see below). Credit is not a tender/payment kind. Manual repayments remain unclassified by payment method; the cash module requires an explicit justified cash deposit for actual cash received.
- POS stays mounted to preserve its draft and queued persistence; it builds no catalog subtree while hidden. Product management and customer management are disposed on section exit. Page transitions clear both explicit selection and the all-results revision token. POS stock labels represent physical stock minus durable checkout reservations (not draft-cart quantities).
- Pending: run Flutter generation, analysis, tests and manual desktop QA. These changes are not approval for real commercial use.

### Linked customers, credit checkout and sales history (schema v11)

- Customer deletion is reversible archival. Active and archived queries remain bounded; bulk archive targets the exact filtered result set with a revision token and count, all-or-nothing. Accounts with an outstanding balance or open linked checkout cannot be archived. Archived accounts are read-only and remain available for history and restoration.
- The checkout can select an active customer or create one with only a name. Cash shortage (including zero tender) or a valid partially allocated split plan exposes an explicit credit action; anonymous underpayments remain invalid. Full payment can optionally associate a customer.
- The durable attempt freezes customer identity/name and the exact credit amount separately from tender. Account mutations are locked until completion/abandonment; replacement of remaining payment methods retains the frozen credit amount. Completion writes the sale, stock consumption, customer receivable (uniquely linked to sale ID), account balance, payments and draft consumption in one transaction. Recovery and replay retain the original customer snapshot. Repayments affect the account, not the original sale amount.
- Sales history is lazy, keyset-paginated (50 visible records plus one lookahead), store-scoped and ordered by finalized UTC timestamp and ID. Detail loads a single recorded sale and displays original products, quantities, unit prices, discounts, taxes, payment allocations, cash received/change, credit and customer; timestamps are rendered in device-local time. History does not reprice catalog rows.
- v11 migrations add nullable columns to v10; older checkouts/sales remain unassociated and fully paid. Regenerate tracked Drift and ignored localization sources with the pinned SDK.
- Limits: no credit reassignment after the payment plan is persisted, no sale-level allocation of subsequent account repayments, no refund/void or fiscal receipt, no history date/payment filters yet. Flutter analyzer, generated code, migration integration tests, desktop accessibility and manual acceptance must be verified locally.

### Customer purchase navigation and history presentation

- Archival remains reversible and atomic for bulk operations. Explicit scoped preflight checks distinguish outstanding debt, pending checkout and stale selection; existing SQLite triggers still enforce the rules. The UI no longer implies that a generic failure is debt.
- Customer account movements link directly to the shared immutable sale detail; the separate purchase list includes fully paid and credit sales scoped by store and customer ID, 50 visible records per cursor page. A supporting index is installed idempotently on database open, including existing v11 databases; no table columns or schema version change.
- Sale summaries omit zero-value optional adjustments and taxes, but retain actual tender, change, paid and total amounts. This is presentation only. Flutter analyzer, tests and desktop QA remain pending.

### Sales history search and calendar filters

- The history screen (including a customer's purchase history) applies an optional canonical UUID prefix or full ID and a half-open UTC millisecond interval to its existing store/customer-scoped keyset query. Invalid ID characters cannot become LIKE wildcards. The UI debounces search by 250 ms and resets the cursor stack when criteria change; it disposes input resources when unmounted. The date selector supports today, this/last Monday-based week, this/last calendar month and an inclusive custom date range. Boundaries are device-local calendar midnights converted to UTC, matching the displayed dates. A dedicated store timezone and payment-method filtering remain future work.
- The page still requests at most 51 records to display 50, and sale details load on demand. No schema changes or new dependencies. Regenerate localization sources and run analyzer, targeted tests and the full suite using the pinned SDK before acceptance.
- Future report exports must use the same filtering criteria, not the displayed page. Produce exact totals from recorded sales and payments, distinguish original credit from collected payments and avoid double counting repayments. Paid expenses are implemented in v20; paid-sale returns are implemented in v22 (see below); cash reconciliation is implemented in v19 (see below); do not call gross sales profit or invent missing costs. Cost snapshots are introduced in v12 (see below). Evaluate offline PDF and XLSX writers with Linux/Windows compatibility, license review, bounded-memory stress tests and safe output publication before adding a dependency.

### Acquisition costs and gross profitability (schema v12)

- Optional `catalog_products.cost_minor` is the merchant-entered acquisition cost per selling unit, excluding recoverable input taxes. Null means unknown; zero is explicit. No weighted-average/FIFO valuation is implied. Existing products and sales are not backfilled. Editing a product without a cost input preserves the same-unit cost; the UI sends an explicit blank to clear it and clears the field when the unit changes.
- SQLite triggers append `product_cost_records` for known initial costs and cost changes, including clearing a value. The ledger is append-only and writes roll back with catalog changes. History is queried by product and keyset cursor, 30 visible rows, opened only on demand.
- `SaleLineSnapshot.unitCost` is captured during checkout quoting, compared before beginning a checkout, persisted in the existing versioned checkout payload and copied to the sale line at completion. Existing v11 checkout payloads without the field decode as unknown. Cost changes after preparation never rewrite a pending or recorded sale.
- `SaleProfitability` derives revenue excluding recorded included/added sales taxes, cost of goods using exact quantity rounding, and gross profit (before expenses), independently of payment collection or credit. If any line lacks cost or the total exceeds supported monetary storage, profitability is unavailable; never assume a zero cost or show partial profit as total.
- Additive v11→v12 migration creates the nullable columns, ledger and triggers; do not recreate v11 guards. Regenerate Drift and localization outputs, run analyzer/tests and verify the historical and in-flight migration cases. Costs are manually maintained; inventory movement accounting, purchase cost layers, operating expenses and net profit remain future work.


### Selling-price ledger and regional settings (schema v13)
- Selling price and acquisition cost are different. The product history dialog opens selling prices by default; the cost tab records only acquisition-cost changes. Price records are append-only, indexed by product and cursor, and are created transactionally on insert or actual price/unit/currency changes. The v12→v13 migration records the current observed price with an explicitly labeled baseline at migration time; it never invents previous prices or change dates. Existing costs and financial snapshots are untouched. Historical fixtures must remove v13 price guards before simulating older layouts.
- Settings reflow from two desktop columns to one narrow column, using semantic theme colors and non-overlapping label/control rows. Contact email is selectable and copyable. 51 monetary profiles are available at store initialization (including 0-, 2- and 3-decimal currencies); v17 adds a separately confirmed base-currency transition. Currency names are localized; the setting for distinctive symbols falls back to the ISO code. These profiles are not fiscal integrations or a promise of legal cash-rounding compliance. No new dependencies.
- Regenerate Drift and ARB output, then run analyzer and tests. Verify price-only edits, cost-only edits, migration from v12, contrast and narrow desktop layout.

### Inventory ledger and administration (schema v15, pending SDK acceptance)
- The additive migration creates `inventory_movements` and snapshots observed physical stock, including archived products and reserved units. Baselines are observations, not inferred purchases. Reservations and releases do not change physical stock.
- New products and stock edits append opening and adjustment entries through SQLite triggers. Finalized sales record their linked deduction and update stock in the existing sale transaction. A unique sale/product index prevents duplicate sale movements; history preserves product name, unit, previous and resulting stock, device, time and source kind. Existing price/cost and checkout rules remain in place.
- The read-only inventory repository supports bounded cursor pages, literal historical-name search, product, kind and UTC date filters. Entries are ordered by append sequence. The SQL table is migration-managed separately from generated Drift tables; access is through a dedicated repository, not a reactive Drift table watch.
- No new dependencies or generated schema files. Do not remove the v14 fixture before testing a v14 database; downgrade fixtures explicitly remove the ledger when recreating older schemas.
- v15 adds `inventory_adjustment_details`, an immutable companion table for explicit receipts and counted-stock corrections. Existing movements and missing historical reasons remain unchanged. The stock repository updates only stock/revision metadata, validates current reservations and stale revisions, and attaches details in the same transaction as the existing adjustment trigger.
- Inventory has separate current-stock and movement-history views. Current stock uses the paginated live catalog (including inactive products); individual history is filtered by stable product ID. History supports name search, type, local date ranges and cursor pagination. Product creation still accepts initial stock, while existing product editing directs stock changes to Inventory. No purchase valuation, supplier record or authenticated operator identity is implied.
- Run localization generation, the pinned SDK formatter, analyzer and complete tests before acceptance; do not open important merchant data without a consistent backup. UI/desktop acceptance and large-history benchmarks remain pending.

- Inventory UI refinement: desktop lists use aligned physical/reserved/available stock columns and previous/change/result movement columns, with compact labeled rows for narrow or scaled-text layouts. Filters use existing database-backed catalog scopes; the out-of-stock scope includes active products only. Migration/opening balances show no implied delta or previous balance; full reasons and linked sale references are available in movement details. No schema change. New widget QA covers both layouts, stock filters and historical quantity semantics; runtime acceptance is pending.


### Editable store profile (schema v16)

- Settings exposes a dedicated My store page with business name, optional legal name and tax ID, phone, email, website, address, city, region, postal code, country, logo and receipt footer. The current currency is shown read-only in the profile editor; use monetary settings for the audited v18 transition.
- `store_profiles.business_name` remains the single source of truth. Optional details reside in `store_profile_details`, linked by the existing store ID. The v15→v16 migration only creates the new table; it must not recreate v14/v15 inventory tables or triggers. Older fixtures must remove the v16 table before simulating older versions.
- `StoreProfileRepository` saves validated details and the business name with optimistic row-version checks in one transaction. Currency, country-pack identity, store/device IDs, creation time, catalog, sales, customer accounts and drafts are not rewritten. Refresh store configuration after success; the mounted POS retains its active cart.
- A logo is optional. The file picker reads at most 5 MiB plus one byte, accepts PNG/JPEG, rejects excessive source dimensions (8 MP), decodes a static image and re-encodes a PNG no larger than 512 px per axis and 2 MiB. The compact BLOB is stored in SQLite; no original file path is persisted. Saving/removing it is atomic with profile changes. Do not expose internal storage errors to users.
- The profile editor reflows to one column at narrow widths or large text scale; the save action remains accessible. Unsaved edits require discard confirmation; stale edits are not overwritten. Failed saves retain the form. All strings use ES/EN/PT localization.
- These details prepare future non-fiscal tickets and reports; neither fiscal invoicing nor historical document snapshots are implemented. When document issuance is introduced, freeze identity/logo and currency on the issued record, not at reprint time. Old sales must not be backfilled with invented identity snapshots.
- Run the pinned SDK formatter, localization generation, analyzer, profile/legacy migration tests and full regression suite before acceptance. Back up important SQLite data before opening v16. No dependency or generated Drift table changes.

### Explicit base-currency change (schema v18)

- Settings → monetary preferences → Change base currency. Select a supported profile, supply destination major units per source major unit (positive decimal, up to 12 whole and 12 fractional digits) or explicitly keep nominal amounts (rate 1). Preview counts, up to eight live product examples and positive amounts rounded to zero; confirmation is required. No network or automatic quote.
- `CurrencyConversionRate` uses BigInt and target-scale half-up rounding with signed 64-bit bounds. Current prices/costs and fixed promotions/minimum thresholds are converted, including archived products but excluding deleted promotions. Unknown costs remain null, percentages and tax rates remain unchanged. Positive selling prices, costs, fixed discounts and minimum thresholds that round to zero block the conversion. Show affected counts and up to eight record names for the first blocking category; keep intentionally zero amounts unchanged. Product price/cost triggers record new entries in the new currency; existing entries and sales are untouched.
- `DriftStoreCurrencyChangeRepository` checks reservations/open checkout, nonempty/parked drafts and outstanding customer balances; only a validated empty active draft may be discarded. The preview is recomputed and compared at apply, within the transaction. Store, catalog, promotions, zero-balance customers and immutable transition audit commit together. No automatic debt conversion, no per-product manual repricing wizard, and no simultaneous multi-currency checkout.
- `customer_entry_currencies` backfills pre-v17 currency metadata from customers and captures the currency of subsequent account entries on insert. Historical display uses ISO codes for unambiguous amounts. Database guards reject obsolete currency writes whenever a store exists, protect deleted promotion amounts, and require an audit detail before the store monetary profile changes. The workspace remounts on store identity or currency epoch change, not rename.
- v16→v18 and v17→v18 preserve previous history. v18 adds a compact commercial mutation token, immutable conversion details, and immutable promotion before/after values. Old v17 conversions intentionally have no fabricated detail. Product and promotion scanning and writes are bounded in 128-row batches within one transaction. Benchmark large catalogs before claiming performance. SDK analysis and full regression suite remain mandatory before using merchant data.


### Currency integrity and schema evolution (7E.1)

- The immutable conversion ID is the monetary epoch; commands composed in `app/providers.dart` bind their catalog, promotion, customer, draft and checkout repositories to that epoch. The guard runs in the transaction, even after a currency changes back to its earlier ISO code. Constructors default to epoch zero for initial-store fixtures and read-only access; after any transition, money writers must bind the current epoch explicitly. An old external binary or raw SQLite writer cannot be fully fenced by the application epoch; do not run two app versions against the same database.
- The preview token is advanced by SQLite triggers on commercial writes, rather than an in-memory hash. Keep trigger coverage updated when new monetary tables are introduced. Currency precision uses a common profile registry for both the regional catalog and v18 guards. Freeze v18 metadata if future profile versions change precision.
- POS drains its queued persistence before opening currency maintenance. The repository still revalidates open checkout, stock reservations, persisted drafts and balances transactionally. Neither a return to a previous currency nor reversing a code patch is an undo of a committed conversion.
- Schema modularization remains a separate architectural task. Preserve one physical SQLite database and its connection lifecycle. Before further financial modules, inventory generated and explicit SQL tables, export versioned schema snapshots (including triggers/indexes), test production-like migration fixtures with foreign keys and data preservation, then move table groups to modular Drift definitions one at a time. Do not regenerate or edit `app_database.g.dart` manually. Add migration, rollback, epoch and multi-currency historical tests for every new monetary writer (cash, expenses, returns and reports). No destructive migration or implicit currency aggregation.

### Cash register and reconciliation (stage 8, schema v19)

- The cash feature has domain, data and presentation layers. One open session per store; first explicit opening activates mandatory drawer sessions for subsequent sales. Legacy sales remain unlinked and readable. No operator authentication or fiscal integration exists; device identity is not a staff identity.
- `cash_sessions`, `cash_session_sales`, `cash_movements` and `cash_session_totals` are explicit SQL. Sale linkage is created atomically by a trigger on the sale header; the existing sale transaction includes its payments, stock, credit and draft consumption. No duplicated tender ledger. Cash equals applied cash, not tendered money. Noncash and credit are displayed separately.
- Opening, closing and manual movements reject pending checkout attempts; a confirmed but unfinalized payment is not counted twice and the session cannot close until it is recovered. Closing requires an explicit count and a note for differences; corrections cannot overwrite historical sessions or movements. Currency conversion is blocked with an open session and opening snapshots ISO/precision/epoch.
- Data reads and writes are store-scoped; history, sales and movements use indexed keyset pages of 30 plus one lookahead. Totals are indexed session-scoped SQL aggregates, not materialized full payment lists. No benchmark yet: exceptionally long sessions can make repeated aggregate queries costly. Profile conversion uses the existing revision trigger path when a session opens/closes.
- Manual customer account entries still do not specify the payment method. A real cash repayment must be separately recorded as a justified cash deposit; do not treat all repayments as cash. Cash transfers/withdrawals are not expenses; Expense writers now link cash movements explicitly; future sale refund writers must preserve this distinction. No denomination counter, staff roles, printer, bank settlement or refund workflow in this stage.
- v18→v19 adds only cash structures, without retroactively assigning sales or modifying previous audit entries. Test fixture downgrades remove cash structures before older currency tables. Test all migrations, checkout recovery, UI and currency transitions with the pinned SDK.


### Paid business expenses (stage 9, schema v20; reporting extension v21)

- `expense_categories`, `expense_records`, `expense_cash_links` are additive SQL objects. Categories have a normalized unique key; since v21 unused categories may be renamed or deleted, while used names remain immutable. Archive or restore without destroying history. Category count is bounded at 200. Expense IDs are generated once per form; repeating the same command is idempotent. Conflicting payloads using the same ID fail. The repository scopes operations to the store and verifies the monetary epoch in the write transaction.
- A paid expense records a positive amount, original ISO code/precision, payment kind, description, optional external reference, UTC recording time, device and category. No bank authorization, scheduled payments, supplier accounts payable, tax deductions, receipt image storage, arbitrary backdating, partial reversals, or inventory updates. Use the explicit financial classification (v21); merchandise purchases recognized through inventory/COGS must not be counted again as operating expenses.
- Cash expenses require an open compatible drawer and available cash. An AFTER INSERT trigger creates exactly one withdrawal and a unique movement link in the same statement/transaction. The existing drawer guard blocks pending checkout, excessive withdrawals and capacity violations. If linkage fails, neither the expense nor movement is committed. Noncash expenses do not affect the physical drawer. Cash history shows the linked expense sequence. Manual cash withdrawals remain independent, not inferred expenses.
- A full reversal is a separate positive amount record with a unique reference to the original expense. Interpret reversals as negative expenses for reports; they are dated when recorded, not retroactively applied to the original period. For an actual cash refund require an open session in the original currency, even when it is a later session. For noncash reversals retain the historical currency, even after changing the base currency; no automatic foreign-exchange conversion. Prior drawer closes never change. The UI requires confirmation that money was actually returned or the charge reversed.
- History uses indexed cursor pages of 30 plus one lookahead, with search, date, currency, state, category and payment filters. No global cross-currency total. Future reports must sum expense events (original positive, reversal negative) once, separately by currency and accounting period; drawer movements linked to expenses are not another expense. Use exact bounded arithmetic or BigInt aggregation to avoid SQLite SUM overflow on long histories. Do not sum drawer withdrawals and expenses together as costs.
- v19→v20 preserves open/closed drawers and all prior commercial data. Upgrade paths before v19 create the drawer schema first. Test downgrade fixtures remove v20 objects before v19 objects. Generated Drift model remains unchanged; schema modularization and benchmarks remain pending.

### Expense analytics and shared filters (stage 9.1, schema v21)

- `HistoryFilterToolbar`, `HistoryOptionFilter` and `history_date_range.dart` are shared UI/domain building blocks. Sales retains its UUID-prefix validation and original test keys. Other modules supply their own predicates. Local calendar dates map to inclusive UTC start / exclusive UTC end; do not add 24-hour durations for days across DST. The search debounce is canceled on dispose and toolbar state is retained when scrolling.
- Expenses defaults to the current month and current base currency; historical currencies are selectable. History and summaries share a parameterized predicate; search treats `%` and `_` literally, folds common Spanish/Portuguese uppercase accents and searches original descriptions/references for reversals. Status/search filters select events (not an accounting restatement). Totals and top-five categories aggregate matching events over all pages. Keep currencies and fraction digits separate. Signed net = payments minus reversals in the period in which each event occurred. SQLite integer overflow fails closed; do not substitute floating point or mix currencies. Large all-time substring searches still need benchmarking; FTS is deferred until justified and verified on both platforms.
- The independent trend uses all events in the selected currency and groups 3, 6 or 12 calendar months (including the current partial month) or all calendar years. Empty buckets are zero; outlying device timestamps spanning more than 200 years are rejected instead of allocating an unbounded chart. Indexed UTC interval aggregates are batched in groups of 64, not downloaded into Dart. Negative buckets are valid. Clicking a bar or an exact accessible period value changes the shared date filter; other filters remain active. FL Chart 1.3.1 is pinned as a local rendering dependency only, with animation disabled; exact amounts are formatted using MoneyDisplay. Conversion to double is limited to plot coordinates. Resolve and commit the actual pubspec.lock with the pinned SDK; no runtime API, telemetry or external chart service is required by this module.
- v20→v21 adds `nature` to categories and expense events. Existing events are `unclassified`; future original events snapshot the category classification, reversals copy the original classification, and updates never rewrite existing events. Used category names cannot change, but classification changes apply prospectively. Unused categories can be deleted transactionally; the SQLite trigger and FK prevent deleting referenced categories even if the UI is stale. Do not treat all disbursements as operating costs in future profit reports. Category limit remains 200; use explicit confirmation for deletion.
- Presentation uses a responsive dashboard, compact ledger rows and details before reversal. The new-expense form can manage categories without losing entered values. Keep drawer and expense atomicity unchanged. The migration, package compatibility, responsive UI and full Flutter test suite must be verified on the pinned SDK. No generated Drift changes. Performance benchmarks and schema modularization remain separate tasks.


### Sale returns and cancellations (stage 10, schema v22)

- Keep finalized sales, original quantities, prices, discounts, taxes, currency, costs and payment snapshots unchanged. `sale_returns`, `sale_return_lines`, `sale_return_payments`, `sale_return_cash_links`, `sale_return_stock_links` and `sale_return_attempts` are additive SQL objects. Partial returns use cumulative exact integer allocation of net revenue and tax, with residual reconciliation when the original quantity is exhausted. A cancellation is a complete compensating return before any earlier return; later returns can exhaust remaining quantities but do not retroactively cancel the original.
- Refund the original applied tender amounts (not cash tendered before change), in original payment position order; never exceed the remaining original tender, line or sale balance. No external money movement is performed by Mikiosk. Credit-funded sales are deliberately blocked: customer account repayments are not allocated to individual sale debts. Do not infer whether a specific historical sale is still unpaid.
- Cash refunds require a currently open drawer with the original currency/precision and sufficient available cash. Link the withdrawal to that drawer; never rewrite a closed historical session. Noncash refunds preserve original currency and require merchant confirmation of the external transaction. No currency substitution or automatic conversion. A refund is not an operating expense.
- For each selected line require explicit restock or no restock. Use original exact quantity steps and reject incompatible/archived products or stock overflow when restocking. Preserve inventory links and recover only the historical cost of returned stock; damaged/non-restocked items do not restore cost. Unknown historical cost stays unknown.
- Persist preparation before delivering funds, one open return per store. The pending operation blocks new checkouts, cash changes, currency transitions and changes to physical stock. Explicit acknowledgement is durable and finalization retries use the same ID without paying again. Abandon only if no money was returned; acknowledged operations cannot be abandoned. A crash between external payment and acknowledgement still requires manual reconciliation; never blindly repeat the payment. Finalization seals details and applies cash and stock atomically, then completes the attempt.
- Reports must subtract return revenue and tax in the return event period, not rewrite past gross sales. Restore cost of goods sold only for recorded restocked quantities with known historical cost. Group by original currency and precision; do not classify refunds as expenses. Keep gross and net sales separately visible. No fiscal notes, automatic bank authorization, amount-only refunds, credit-sale returns, or exchange workflows in this increment.
- Flutter integration, narrow/wide layouts, keyboard interaction, process interruption and real-volume benchmarks need SDK/manual acceptance. The detail currently lists the latest 30 return events; all immutable events and line/tender links are retained in SQLite. Keep one physical database and avoid global warning suppression.


### Cash-first transactional workspace

The POS renders the cash prerequisite before subscribing to the catalog or showing active/parked carts, including stores that have never opened a drawer. Existing locked checkout recovery takes precedence. A pending sale return redirects to history. Drawer navigation invalidates the local availability snapshot; the original draft remains mounted and persisted. Before starting a fresh checkout, recheck the snapshot; existing database transaction guards remain authoritative. Return actions preflight the original tender order and currency, preserving noncash-only refunds and showing the maximum currently reachable refund. Pending attempts bypass UI preflight so recovery remains possible. The historical pre-first-opening compatibility path in the repository is unchanged for legacy recovery; new normal POS flows always require an open drawer. No schema change or remote service is required.

### Commercial reports (stage 11, read-only, schema v22)

- `BusinessReportRepository` is a read-only reporting boundary. A dashboard load runs in a single SQLite transaction to keep totals, current position, rankings and cash details consistent; no schema or dependency change. Reports mount only when selected. The sales history totals dialog is on demand, uses the same date/ID/customer filter and ignores the pagination cursor. It follows the cohort of original sales and all completed returns linked to them, unlike financial period reports, which recognize return events on their own recorded date. Label this distinction explicitly in any export.
- Never combine ISO currencies or fraction digits. Historical sales, returns, expenses, cash and tender reports are scoped by currency/precision and inclusive-start/exclusive-end UTC date bounds. Debt is the sum of positive current customer balances grouped by currency/precision, not the sum of historical credits. Abonos are not tender receipts and lack payment-method classification. Current inventory is not historical valuation: use stock_steps / unit.scale times current price/cost with half-up minor-unit rounding per product, including reserved/archived physical stock, disclose unknown costs and inactive stock. Do not mix quantities of pieces, kilograms and liters. The single-store catalog has no store ID.
- Net billed = original total minus refunds; revenue = net billed minus included/added taxes net of returned taxes. Historical cost = sum of original unit cost extended by exact quantity minus recorded recovered cost on restocked returns. Non-restocked returns restore no cost. A missing sale cost or unknown recovered cost makes gross profit unavailable. Operating estimate subtracts only net classified operating expenses from known gross profit; unclassified expense events make the estimate unavailable. This is not statutory accounting profit, tax advice, a cash flow statement or an inventory costing method such as FIFO. Merchandise purchases, investments and other disbursements are shown separately. No expense or withdrawal is counted twice. Cash withdrawals already include linked refunds/expenses; display the refund subset separately, not as another cash deduction.
- `FinancialBarChart` and shared history date/option controls are reused. Chart periods (3/6/12 months or annual) are independent from the summary until a bar/accessible value sets the date filter. Zero periods and negative returns are retained. SQL uses bounded keyset pages of 256 for exact BigInt cost/stock extension; aggregates stay integer and overflow fails closed. Trend interval queries batch 64 boundaries. Rankings group by historical product/category IDs, using available labels (category name is current catalog metadata, not an immutable snapshot). Ranking is by net revenue, not heterogeneous quantities. No runtime network, polling, report cache or materialized ledger. Benchmark large histories and consider dedicated covering indexes only after measuring query plans; SDK, widget layout and integration verification are required before release.

### Local PDF documents (stage 12, schema v22)

`app/documents` is the composition boundary for the document snapshot, source
adapters, rendering and desktop export workflow. Never recalculate accounting
metrics in a PDF layout. Capture read-only data and current store profile in a
single transaction, release the database before rendering in an isolate, and
reuse the same bytes for first-page preview, save and print. Explicit scope and
currency labels are mandatory. See `docs/PDF_EXPORT.md` for operational limits,
privacy, dependency and regression requirements. Do not claim fiscal validity.

PDF typography uses bundled Noto Sans Regular and Bold with the SIL OFL
license notice and local glyph metrics. No runtime font downloads.

### Selling units and localized XLSX exports (schema v23)

New measured selling units are gram, pound, ounce (mass), milliliter, US gallon, meter and centimeter. Each retains thousandths of the selected unit; no implicit conversion or historical repricing occurs. The v23 ledger migration preserves movement IDs, adjustment details, return links, indexes and immutable triggers. XLSX unit columns use localized names from the active application language. Codes in SQLite are unchanged for existing units. Back up the database before upgrading; older builds cannot open v23.

## Stage 14: complete local backup and restore

See [BACKUP_RESTORE.md](BACKUP_RESTORE.md). The database remains schema v23. A separate storage control database selects a validated generation on restart. The backup includes SQLite, referenced product images and preferences. Factory reset is a destructive operation with two localized confirmations; pending checkout and return attempts block replacement. External backups are not deleted. Verify migration/backup tests and actual desktop restart behavior before release.


## Stage 15 — release readiness (targeted source pass)

- Preserve accounting cash sessions on process exit; show the previous opening date/time and review/continue actions when POS resumes a pre-start session. Pending checkout/return recovery still takes precedence.
- Bound preference reads, recover interrupted Windows replacement with a stable recovery file and prevent notifier updates after disposal. Preserve SQLite v23 and dependency pins.
- Enforce backup size limits during snapshot, limit foreign-key violation materialization and filter distinct image paths for orphan sweep.
- Fix Windows executable-relative Flutter data loading, COM lifetime, message loop error handling and missing-engine font refresh.
- Manual GitHub Actions Windows x64 MSIX packaging uses MakeAppx and the exact Partner Center product identity. Store package version is independent of Dart version until a release decision. No signing secret or automatic publication.
- See `RELEASE_READINESS.md`, `WINDOWS_STORE.md` and the publisher-review `PRIVACY_POLICY.md` draft. Flutter/Windows QA and 4 GB profiling remain release gates.

### Stage 18A: suppliers and received purchases (schema v24)

See [PURCHASES.md](PURCHASES.md). Additive procurement tables link immutable received-purchase lines to existing inventory receipt movements. Purchases do not represent supplier payments or debt. Supplier accounting and reversals are a separate follow-up. Existing v23 backups can be upgraded in the staged restore directory after validation. Flutter and native QA remain required.
