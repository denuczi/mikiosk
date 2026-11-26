# Mikiosk

A local-first desktop point of sale for kiosks and small retailers, built with
Flutter and SQLite. Local operation is intended to remain free and independent
of an account or internet connection. Windows is the intended distribution
platform; Linux and a minimal Windows runner are available for development.

The application supports store setup, catalog and category management, a draft
cart with exact piece/weight/volume quantities, automatically saved and
parked drafts, explicit line repricing, discounts, coupons, non-fiscal tax
estimates, and application preferences.
Local checkout records cash and externally received payments, with split
settlement, exact change and recovery of interrupted checkout plans. Sales are
persisted locally. The checkout increment requires SDK and manual acceptance;
no external payment processing or fiscal receipts are implemented. Cash register
sessions (schema v19) support opening cash, linked sales, manual cash movements,
and immutable closing reconciliation. Existing stores activate the requirement
for an open register by explicitly opening their first session.
Paid business expenses (schema v21) have custom categories, payment methods,
immutable currency snapshots and full compensating reversals. Cash expenses
automatically create linked drawer withdrawals; returned cash creates a linked
deposit. Other payment methods do not affect physical cash.
The expense workspace has reusable local calendar filters, literal search,
per-currency exact totals, category management and local FL Chart trends (3/6/12
months or annual history). Classification is snapshotted per movement; older
unclassified expenses are not retroactively assigned accounting meaning. No
chart API, internet connection, account or remote data is used at runtime.
Sale returns and cancellations (schema v22) preserve original paid sales and
record compensating events, exact partial quantities, original tender refunds,
and optional stock recovery. A durable preparation protects interrupted refund
operations. Cash refunds require a compatible open drawer. Credit-funded sales
remain ineligible until repayments can be attributed to individual debts.
External refunds must be verified by the merchant; no fiscal document or
payment-provider API is issued.

## Development setup

Use **Flutter 3.50.0**, pinned in `.fvmrc` and CI, with **Dart 3.14.0 or later**
within the constraints in `pubspec.yaml`. Run `flutter --version` and
`dart --version` first: an older Flutter on `PATH` may use an incompatible Dart
SDK. Select the pinned SDK rather than lowering the project's constraints.

Linux builds require Clang, CMake, Ninja, pkg-config, GTK 3 development headers,
liblzma and libcanberra development headers. The exact Debian/Ubuntu package
names are in [the CI workflow](.github/workflows/quality.yml).

The POS plays an original bundled WAV after successful additions to the cart.
It can be disabled in Settings → Point of sale. Linux uses libcanberra
(with an appropriate audio backend, such as `libcanberra-pulse` on PulseAudio
or PipeWire with PulseAudio compatibility); Windows uses WinMM. Audio is
optional at runtime and never participates in sales or stock transactions.

From the repository root:

```bash
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
python3 tool/configure_analyzer.py
flutter run -d linux
```

The Linux/Windows runners and application lockfile are already tracked. Do not run
`flutter create` as a setup step. Generated localizations are ignored; the Drift
output `lib/core/data/app_database.g.dart` is tracked and must be regenerated
when its inputs change (this milestone extends the Drift schema). Avoid dependency upgrades as part of ordinary setup.

## Verification

After setup and code generation:

```bash
dart format --output=none --set-exit-if-changed lib test
python3 tool/check_import_boundaries.py
python3 tool/check_localizations.py
python3 tool/check_neutral_spanish.py
python3 tool/check_sdk_compatibility.py
flutter analyze --no-pub
flutter test --no-pub
flutter build linux --release --no-pub
```

For Windows development, use the same pinned Flutter SDK on Windows with Visual
Studio's Desktop development with C++ workload and a Windows SDK. After setup,
use `flutter run -d windows` and `flutter build windows --release --no-pub`
instead of the Linux commands. The x64 executable is
`build/windows/x64/runner/Release/mikiosk.exe`; keep its DLLs and `data/` directory
beside it. The manual `Windows Store MSIX` workflow builds an unsigned x64
Store submission package in GitHub Actions. Configure the exact Partner Center
identity and follow [Windows Store distribution](docs/WINDOWS_STORE.md). Store
certification and native desktop QA remain required.

For an installable Linux amd64 `.deb`, see [Linux Debian distribution](docs/LINUX_DEB.md).

CI runs analysis, tests, and native release builds on both Linux and Windows.
A passing build does not establish startup, peripheral, or installation behavior;
those need testing on Windows itself.

## Project context

[AI_HANDOFF.md](docs/AI_HANDOFF.md) contains the architecture, implemented
behavior, storage migration, verification limits, and remaining work. It is the
technical continuation reference; update it when behavior or constraints change.

The focused stage 15 audit and release gates are in
[RELEASE_READINESS.md](docs/RELEASE_READINESS.md).

The project is distributed under the [MIT license](LICENSE).

Stock is counted per product and deducted atomically on sale completion. Existing products require an opening stock count after the schema v9 migration.

The inventory ledger records observed opening balances, stock adjustments, receipts and sale-linked deductions. The Inventory workspace provides current stock, product-specific history, filters and explicit adjustments with reasons (schema v15). Validate migration and checkout regression tests before using merchant data.

The commercial profile in Settings supports editable store identity, optional
contact and address information, tax identification, a compact SQLite-stored
logo and a receipt footer (schema v16). These fields prepare future non-fiscal
receipts and reports; they do not enable fiscal invoicing.

Settings also supports an explicit base-currency change (schema v18). Review a
manual conversion rate or deliberately retain nominal amounts, preview sample
prices and costs, then confirm the atomic conversion. Current products and
non-deleted promotions are converted (archived products are included); deleted promotions retain their original currency. Positive selling prices, acquisition costs, fixed discounts and promotion minima must not round to zero; completed sales and
account history retain their original currency. Resolve pending checkout,
reserved stock, nonempty/parked carts and outstanding customer balances first.
The operation does not fetch exchange rates or enable multi-currency settlement.
Back up the local database before changing currency.

Reports (stage 11, schema v22) provides a local overview of net billed sales,
revenue excluding taxes, historical gross profit, estimated operating results,
expense classifications, payment methods, cash reconciliation, inventory at
current list prices and known acquisition costs, and outstanding customer
balances. Use the period and currency filters for historical activity, and the
separate current-position panels for stock and receivables. Sales history also
offers totals across the full filtered set, including all finalized returns for
those original sales. Missing historical costs or unclassified expenses are
reported rather than treated as zero. Charts are rendered locally; reports do
not contact APIs or change commercial records.

PDF export (stage 12) is available from products, customers, sales history,
sale details, expenses, cash session details and commercial reports. Choose
filtered records or the available full-directory scope when offered. Documents
include the current store identity, repeat table headings and preserve historical
currencies. The local preview displays the first page; saving and printing use
the complete PDF. See [PDF export](docs/PDF_EXPORT.md) for scope and limitations.

PDF typography uses bundled Noto Sans Regular and Bold with the SIL OFL
license notice and local glyph metrics. No runtime font downloads.

- [Local backup, restore and factory reset](docs/BACKUP_RESTORE.md)
