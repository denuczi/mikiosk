# Phase 1A.1 — Flutter 3.50 compatibility and regression audit

## User-reported baseline

- Host: Debian 13, Flutter 3.50.0, Dart 3.14.0.
- Package resolution: succeeded; Drift build_runner generation: succeeded.
- Analyzer: 26 findings, including one blocking `BigInt`/`num` type error.
- `flutter test` was not run, because `flutter analyze && flutter test` stopped at analysis.

## Root causes and changes

1. **Build-blocking:** `RangeError.value` accepts `num`; `BigInt` is not a subtype. `Money` now throws `RangeError` with the exact failed integer value. Unit tests cover both signed 64-bit extremes and overflows.
2. **SDK migration:** Flutter 3.50 deprecates in-framework Material and Cupertino. Manually maintained imports use the separately pinned `material_ui` package. Localization delegate registration now uses `GlobalMaterialLocalizations.delegates`. `go_router` 18.x already migrated to the decoupled libraries.
3. **Generated localization warnings:** Flutter 3.50's `gen-l10n` generator can still emit deprecated delegate references. Never edit these generated files; `tool/configure_analyzer.py` adds narrowly scoped exclusions without deleting Flutter's platform-specific exclusions. Generated files are still compiled through imports and exercised by widget tests.
4. **Removed tool options:** `synthetic-package` and `build_runner --delete-conflicting-outputs` are removed from source and build instructions.
5. **Lints:** Simplified callback tearoffs; the two domain use-case constructors retain public named parameters while their private dependencies remain encapsulated, with targeted lint exemptions.
6. **Data integrity:** New migration regression test creates an actual legacy v1 SQLite database, migrates it to v2 and confirms the original store record plus catalog tables and the barcode index.
7. **Release gates:** Both Ubuntu and Windows CI jobs resolve exact locked dependencies, regenerate source, enforce formatting, analyze, run tests and build a desktop binary. The added compatibility check prevents old SDK imports and flags from coming back.

## Verification and limits

- Performed in the artifact workspace: patch applied to pristine phase 1A source, the Python module boundary check, localization-key parity check, SDK compatibility check and YAML syntax validation.
- Also simulated Flutter's automatic `analysis_options.yaml` migration and confirmed the merge script preserves existing exclusions and is idempotent.
- **Not performed:** actual `dart format`, `flutter analyze`, `flutter test`, full SQLite migration test execution, Linux run or Windows build. These require Flutter 3.50.0 and the native runtime, which are not present in the artifact environment.
- `pubspec.lock` must be regenerated with `flutter pub get` and retained in version control. New direct versions match packages the user's previous `pub get` already resolved.

## Acceptance gates before continuing feature development

1. `flutter pub get` resolves without conflicts and version 3.50.0 remains selected.
2. `flutter gen-l10n` and `dart run build_runner build` complete without removed-flag warnings.
3. `flutter analyze` reports zero errors and lints in owned source.
4. `flutter test` passes the original tests plus the new real v1 → v2 migration test.
5. `flutter run -d linux` starts the store setup/catalog screens without exceptions, and creates a product without an image.
6. Existing local SQLite data remains present and can be read after migration.

## Known future risks (out of scope for this compatibility patch)

- Multi-barcode editing, negative/fractional stock, tax strategies, and sale/payment atomicity are not yet implemented.
- The generic country pack is USD and non-fiscal; do not process real taxable sales.
- Product search currently filters in memory. Run performance tests with representative catalogs before scaling up.
- CI will reject missing `pubspec.lock` and unformatted Dart; this is intentional, not a reason to disable checks.
