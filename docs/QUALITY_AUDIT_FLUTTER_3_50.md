# Flutter 3.50 / Dart 3.14 quality audit — Mikiosk

Reviewed baseline: phase 1A.5, with patch 003 for guarded notifications
and patch 004 for widget-test provider isolation; prior archive UI fix 007
is an independent test-file change. This is an artifact-source audit, not a
read of the user's current live checkout.

| Topic | Finding | Action |
| --- | --- | --- |
| SDK | `pubspec.yaml` requires Dart >=3.14 and Flutter >=3.50. | Respect the pinned Flutter 3.50.0 SDK. |
| Dependency policy | Versions are exact; no upgrade needed. | Retain lockfile. |
| Flutter UI imports | Existing production screens use `material_ui`. | New UI follows same package. |
| Imports | Some existing files have unordered imports. | Order modified files; address project-wide lint separately. |
| Static analysis | `strict-casts`, `strict-raw-types` enabled, not `strict-inference`. | Baseline the project before enabling additional lints. |
| Architecture | Riverpod, domain models, repository interface and Drift implementation already separated. | Extend contracts rather than query SQL from widgets. |
| Composition | Screens use reusable widgets, but screen state is substantial. | Extract reusable `CatalogPager`; avoid wholesale rewrite. |
| Resource lifecycle | Text controllers, focus nodes, timers disposed in relevant screens. | Continue to dispose and use `autoDispose` for pages. |
| Performance | Previous `watchItems` materialized all products for both catalog screens. | Switch screens to a 60-item page. |
| Barcode | Previous POS maintained a map for all barcodes. | Use indexed SQLite exact lookup. |
| Testing | Prior archive widget tests combined fake-clock UI with real async Drift and hung. | Keep new SQL tests separate from UI fixtures. |
| SQL safety | Existing writes are parameterized and versioned in transactions. | New reads are parameterized with bounded limits. |
| Memory target | 4 GB performance was unmeasured. | Benchmark in profile mode; no claims of validation. |

## Code review policy for subsequent phases

- Keep all source identifiers and developer comments in English, UI in localized neutral Spanish/English/Portuguese.
- Use typed models and explicit public API signatures; avoid `dynamic` and unsafe casts.
- Use relative imports inside `lib/`, `package:` imports in tests; no third-party `src/` imports.
- Prefer `const`, `final`, private helpers and small widgets where meaningful.
- Keep IO, writes and business rules out of `build`; do not open SQLite in widget tests.
- Validate empty/error/loading, boundaries, concurrent updates and restoration cases.
- Run `dart format`, `flutter analyze`, tests and Linux build on the user's pinned SDK.
- Avoid blanket `dart fix --apply`, project-wide renames or dependency upgrades.

Official references:
- https://docs.flutter.dev/app-architecture/recommendations
- https://dart.dev/effective-dart
- https://docs.flutter.dev/perf/best-practices
- https://drift.simonbinder.eu/dart_api/select/
- https://riverpod.dev/docs/concepts2/auto_dispose
