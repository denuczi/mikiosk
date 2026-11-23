# Mikiosk — Phase 1B.1: draft pricing and discounts

A desktop-first, offline Flutter application for small retailers.
This archive **contains implementation source, not a certified or functional
checkout application**. Existing catalog/data behavior is preserved, and the
non-fiscal draft now supports explicit quantities and exact discounts.

## Design direction

- Neutral light surfaces, crisp typography and a single lime emphasis color.
- Product cards show name and price without requiring an image. There are no
  misleading stock photos or fake saved products.
- A wide window has a navigation rail, live product grid and right-hand cart.
  At under 920 logical pixels the cart opens in a modal sheet.
- Ctrl+K focuses search, Ctrl+N creates a product, and scanner + Enter adds
  an exact barcode match. The catalog uses `GridView.builder` and a 140 ms
  filter debounce. Live SQLite streams notify the UI when products change.
- The cart is a non-persistent **draft** and cannot complete a sale.

## Pinned dependencies and build prerequisites

The Dart/Flutter direct dependencies are exact versions in `pubspec.yaml`.
Flutter **3.50.0** is selected in `.fvmrc` and `.github/workflows/quality.yml`.
`pubspec.lock`, generated localization/Drift source and Flutter's Windows
runner **must still be generated** using that SDK. These artifacts could not
be produced here because Flutter/Dart is absent and the runtime has no
outbound connection to its SDK download host.

From `~/Descargas/mikiosk` on Debian, with Flutter 3.50.0 activated:

```bash
flutter --version
flutter create --platforms=linux --project-name mikiosk --org io.github.denuczi --no-pub .
flutter pub get
flutter gen-l10n
dart run build_runner build
python3 tool/configure_analyzer.py
dart format lib test
python3 tool/check_import_boundaries.py
python3 tool/check_localizations.py
python3 tool/check_neutral_spanish.py
python3 tool/check_sdk_compatibility.py
flutter analyze
flutter test
flutter run -d linux
```

Windows runner/packaging must still be built and hardware-tested on Windows.
`flutter create` must not overwrite supplied tracked files.
After dependency resolution, **version `pubspec.lock` and the native runner**
before enabling the enforced-lockfile CI. Localization/Drift generated Dart is
ignored and regenerated automatically during CI.
Avoid `flutter pub upgrade` without a planned dependency review.

## Scope of implemented source

- `core/domain/money.dart`: exact minor-unit money and guarded integer bounds.
- `features/regional`: generic JSON non-fiscal Country Pack only.
- `core/data/app_database.dart`: additive v1 → v2 Drift schema and indexes;
  v1 store profile data remains part of the same database.
- `features/catalog/domain`: product/category contracts and validators,
  EAN check digits, decimal price handling, optimistic revision commands.
- `features/catalog/data`: local product/category/barcode repository; atomic
  writes, unique active barcode index and reference checks.
- `features/catalog/presentation`: responsive workspace and edit/create dialogs.
- `features/sales/domain/draft_cart.dart`: local in-memory draft, integer
  quantities, line/order discounts and exact totals with item snapshots.
- `features/sales/domain/price_calculation.dart`: pure integer-based pricing
  calculations. Tax examples are not connected to the generic country pack.
- `app/design/pos_theme.dart`: centralized colors, components and spacing.
- `lib/l10n`: complete English, Spanish and Portuguese screen translations.
- `test`: new domain, SQLite repository and widget test sources.

## Constraints and risks

- **Not ready for real sales.** No tax, payment, stock movement, cash shift,
  receipt or fiscal authorization is implemented. Checkout stays disabled.
- The initial generic pack is USD and non-fiscal. This is *not* a validated
  Argentina/ARS or other national pack; do not use it as legal POS software.
- Catalog UI currently edits one barcode per product; persistence is designed
  for one-to-many barcodes, to be completed in the catalog extension.
- Product images are optional by design; image upload/storage is deferred.
- Search currently filters the loaded store catalog in memory. This is an
  intentional bounded-scope decision, not proven to scale to 50k SKUs.
- A real-file v1 → v2 migration regression test is included. It must pass
  before we can consider the migration verified; performance benchmarks remain
  required. Avoid testing migration on the only copy of live data.
- CI currently rejects missing `pubspec.lock`; this is deliberate and remains
  a blocking release gate until the lockfile is generated and versioned.

See `docs/ADR/0002-catalog-workspace-and-draft-cart.md` and
`docs/PHASE_1A_ACCEPTANCE.md` for rationale and acceptance criteria.

## Flutter 3.50 compatibility remediation (phase 1A.1)

- `Money` now throws `RangeError` without passing `BigInt` into a `num` API.
- App and widget imports use the separately pinned `material_ui` package;
  Material localization delegates are loaded from that package as well.
- The `cupertino_ui` package is pinned because material localizations include
  Cupertino delegates. Flutter's generated localizations may still reference
  deprecated compatibility APIs, so generated files are excluded from lint;
  they are still compiled and tested.
- The obsolete l10n option and build_runner flag were removed, and a static
  compatibility guard now blocks those regressions during CI.
- `tool/configure_analyzer.py` merges generated-code exclusions without
  erasing platform excludes added to `analysis_options.yaml` by Flutter.
- **`pubspec.lock` must be regenerated deliberately** with `flutter pub get`
  after applying this patch, then versioned. Avoid `flutter pub upgrade`.
- The test suite adds signed 64-bit monetary boundary coverage and a real-file
  SQLite v1 → v2 migration case.

The source package was inspected and static scripts were run in the artifact
workspace; Flutter/Dart tests still require execution with the real SDK.

See `docs/FIX_001_AUDIT.md` for diagnosis, regression coverage and release gates.

## Phase 1B.1: non-fiscal draft pricing

- UI brand **Mikiosk** and neutral Spanish localization. See project identity below for package and storage migration.
- Edit whole-unit quantity (1–99999) and percentage discount (0–100) in one
  modal dialog without changing the product itself.
- Add/remove cart-level discount; calculate subtotal, combined discount and
  provisional total with fixed-point integer arithmetic.
- Checkout stays disabled. Tax computation is a pure, isolated prototype
  pending audited country-pack rules; no silent tax assumptions.
- `tool/check_neutral_spanish.py` guards es ARB copy in Linux/Windows CI.
- Requires regeneration of localizations, not Drift or SQLite migrations.

See `docs/PHASE_1B_01.md` for detailed behavior, QA and outstanding scope.

## Project identity and legacy storage

The Dart package, Linux executable and database name are `mikiosk`.
The Linux application ID is `io.github.denuczi.mikiosk`. Tests import `package:mikiosk/`.

On first launch, storage initialization looks for the legacy `kiosk_pos.sqlite`
in the current support directory and, on Linux, in the sibling
`org.kioskpos.kiosk_pos` or `kiosk_pos` directory under the same XDG data home.
It creates a consistent SQLite backup, including committed WAL transactions,
and imports local preferences if none exist yet. The backup is staged before
publication as `mikiosk.sqlite`; existing destination data is never replaced.
The original database is retained. Close the old app before launching the
renamed app and use only the new app afterward: the two databases do not sync.
Migration errors stop initialization instead of silently opening an empty store.
No SQLite schema version change is needed for a filename or application ID rename.
Windows packaging has not been generated; its future identifiers must use Mikiosk.
