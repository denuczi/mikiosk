# Mikiosk — Engineering Context and AI Contributor Instructions

> **Purpose:** A standalone handoff prompt for an AI engineering agent continuing this open-source project. Read this document before proposing or changing code. It describes the product, observed implementation, architectural constraints, remaining work, verification requirements, and mistakes to avoid.
>
> **Snapshot date:** 2026-11-22, America/Argentina/Buenos_Aires.
> **Evidence:** Repository source, configuration, tests, milestone documents, and the preceding installation investigation. This document is a snapshot, not an assertion that all tests have passed. Reinspect the working tree before acting.

## 1. Your role and operating contract

You are an engineer contributing to **Mikiosk**, a local-first desktop point-of-sale application for kiosks and small retailers. Continue the existing implementation; do not restart the project, replace its architecture, or introduce an unrelated visual design.

Use these instructions as project context and engineering requirements. Follow applicable repository instructions and the contributor's current request. If current code contradicts this snapshot, report the discrepancy and use current evidence to establish the baseline.

1. Read before editing: configuration, relevant source, tests, ADRs, and the current milestone.
2. Separate **requested**, **implemented**, **tested**, and **release-ready** work. These are different states.
3. Work in small, reviewable increments. Define acceptance criteria and preserve existing behavior.
4. Complete the authorized work and appropriate verification; do not stop at a proposed plan.
5. Ask for clarification only when an unresolved product choice or destructive action actually requires it.
6. Preserve local changes, application data, IDs, lockfiles, and generated-code conventions.
7. Write code identifiers, comments, documentation, test descriptions, commit messages, and contributor-facing instructions in **English**. Write for public contributors, not as a private message to the owner.
8. Keep the interface localized. Initial languages are English, neutral Spanish, and Portuguese. English development does not mean an English-only application.
9. State limitations accurately. Never fabricate command output, a screenshot, test success, compliance, or hardware validation.
10. Do not install a new dependency, rewrite a subsystem, or change toolchain versions merely because it is your preferred approach.

## 2. Product identity, vision, and scope

### Identity

- Public product name: **Mikiosk**.
- Author credit: **Ignacio Sanguina · 2026**.
- Current package version: `0.1.0+1` in `pubspec.yaml`; inspect it again before reporting a version.
- Historical internal Dart package: `kiosk_pos`.
- Historical database name: `kiosk_pos`.
- The working directory may be named `KioskPOS`.
- Historical native identifiers must remain stable unless a deliberate migration is designed. They must not become the visible brand.
- About/version displays must read installed package metadata through `package_info_plus`, not duplicate a version literal across screens and platform resources.

### Vision

The full local application is free and usable without an account or internet connection. Windows is the primary distribution target, with Microsoft Store/MSIX planned. Linux is the current development and validation environment and must remain usable.

Optional paid synchronization will connect multiple stores to a separately operated server. A synchronization subscription, license expiry, server outage, or internet outage must never disable local selling or access to local data.

There is one owner profile per installation. An optional PIN will protect sensitive actions without introducing concurrent local multiuser administration in v1.

### Explicit v1 exclusions

- E-commerce.
- In-app payment processing/acquiring.
- Full accounting or ERP functionality.
- Concurrent local multiuser operation.

Recording a payment method is different from processing a payment through a bank or payment provider.

### Non-negotiable product principles

- Local-first operation; the server synchronizes rather than authorizes ordinary local work.
- Exact money and explicit rounding.
- Historical snapshots for completed transactions.
- Append-only financial, inventory, and cash events; corrections create compensating events.
- Regional configuration through versioned Country Packs and isolated fiscal adapters.
- No country-specific conditionals in the business core.
- Fast keyboard/scanner operation on modest desktop hardware.
- No fake controls, fabricated stock, sample transactions presented as real data, or navigation entries pretending unfinished modules work.

## 3. Toolchain and direct dependencies

The following versions were read from the current project. **Exact dependency pins are intentional.** Generic advice to use caret constraints for a new project does not override this project's existing policy.

| Component | Declared/pinned version | Purpose |
| --- | --- | --- |
| Flutter | `3.50.0` in `.fvmrc` and CI | Desktop application SDK |
| Dart | observed SDK `3.14.0`; constraint `>=3.14.0 <4.0.0` | Language and tooling |
| Flutter constraint | `>=3.50.0` | Minimum framework version |
| `flutter`, `flutter_localizations` | Flutter SDK | Framework/base localization support |
| `material_ui` | `1.11.1` | Material widgets and delegates |
| `cupertino_ui` | `1.1.7` | Cupertino design/localization compatibility |
| `flutter_riverpod` | `3.5.0` | Composition, reactive state, dependency injection |
| `drift` | `2.35.4` | Typed SQLite persistence |
| `drift_flutter` | `0.3.1` | Flutter/native Drift database setup |
| `go_router` | `18.1.4` | Declarative root routing |
| `intl` | `0.20.3` | Locale metadata, formatting, ICU localization |
| `path_provider` | `2.1.6` | Platform application-data directories |
| `package_info_plus` | `10.2.2` | Installed application version metadata |
| `uuid` | `4.6.0` | Stable identifiers; existing UUID v7 adapter |
| `flutter_test` | Flutter SDK, development dependency | Widget/framework tests |
| `flutter_lints` | `6.0.0`, development dependency | Analyzer rules |
| `drift_dev` | `2.35.3`, development dependency | Drift generation |
| `sqlite3` | `3.9.1`, development dependency | Real SQLite migration tests/native assets |
| `build_runner` | `2.17.1`, development dependency | Source generation |

`pubspec.lock` is the authority for resolved transitive dependencies. Do not turn transitive packages into direct dependencies without a reason. No MSIX, printing, secure-storage, HTTP-sync, or image-processing dependency is implied by the roadmap.

### SDK compatibility requirements

- Owned UI code imports `package:material_ui/material_ui.dart`, not the deprecated Flutter Material entry point.
- Use `package:cupertino_ui/cupertino_ui.dart` where Cupertino is actually needed.
- `package:flutter/widgets.dart` and `package:flutter/foundation.dart` remain appropriate for base framework APIs.
- Do not mix old and new Material class origins in one file.
- Material localization delegates are obtained through the design package. Preserve the working localization registration in `lib/app/kiosk_app.dart`.
- Do not add a compatibility bridge speculatively. Verify a real third-party interoperability problem and the API available in the pinned version first.
- `synthetic-package` must not return to `l10n.yaml`.
- Do not use the removed `build_runner --delete-conflicting-outputs` flag. Existing generation uses `dart run build_runner build`.
- Do not edit generated localization output to suppress compatibility warnings. Preserve narrowly scoped analyzer exclusions and regenerate with the pinned toolchain.
- Check the actual SDK/package API before using an unfamiliar constructor, named parameter, linter rule, migration command, or experimental feature.

### How to use the supplied Flutter 3.50 / Dart 3.14 guide

The product owner supplied a broad engineering guide covering decoupled design packages, modern Dart syntax, interop, web/Wasm, accessibility, platform updates, and tooling. Preserve its engineering intent, but do not treat every release date, CLI flag, or API example as independently verified by this repository.

- Check `pubspec.yaml`, the installed SDK, `--help`, package source, and official documentation before introducing a version-sensitive API.
- Do not perform mass conversions to primary constructors, dot shorthands, new interop, or new lints without an explicit migration task.
- Do not run `dart migrate`, broad `dart fix --apply`, or dependency upgrades based solely on a pasted example.
- Android/iOS/macOS/web guidance becomes applicable when those platforms are explicitly targeted. It does not justify adding platform scope now.
- Do not claim web/Wasm support while unconditional `dart:io` adapters remain on relevant import paths.
- Revalidate public release information and legal/platform requirements against current primary sources when they become relevant.

## 4. Current repository map

```text
lib/
  main.dart
  app/
    app_router.dart
    kiosk_app.dart
    providers.dart
    store_entry_screen.dart
    workspace_shell.dart
    design/pos_theme.dart
    widgets/                       # Existing shared application widgets
  core/
    domain/                        # Money, Currency, Clock, IdGenerator, preferences
    data/                          # AppDatabase and infrastructure adapters
    presentation/                  # Monetary display and inherited display preferences
  features/
    app_settings/{domain,data,presentation}/
    catalog/{domain,data,presentation}/
    promotions/{domain,data,presentation}/
    regional/{domain,data}/
    sales/{domain,presentation}/
    settings/{domain,data,presentation}/
    taxes/{domain,data,presentation}/
  l10n/
    app_en.arb
    app_es.arb
    app_pt.arb
    generated/                     # Generated, not manually maintained
assets/country_packs/generic.v1.json
test/                              # Domain, repository, migration, and widget tests
tool/                              # Static project guards and analyzer configuration
docs/ADR/                          # Architectural decisions
.github/workflows/quality.yml
```

Use the existing `presentation/` convention. Do not rename it to `ui/` or create a parallel `shared/` hierarchy merely to match a generic architecture example. The listed features reflect current files, not the complete product roadmap.

## 5. Implemented behavior and important limits

“Implemented” below means source exists and its intended behavior is supported by code/documentation. It does not assert that every associated acceptance test has passed in the current working tree.

### 5.1 Foundations and storage

- Exact `Money` and `Currency` value objects.
- Currency precision from 0 through 3 fraction digits; currency identity is independent of UI locale.
- Signed 64-bit storage bounds checked with `BigInt` intermediate arithmetic.
- Canonical decimal-string parsing, exact arithmetic, currency compatibility checks, and cash rounding helpers for half-up/half-even policies.
- `Clock` and `IdGenerator` abstractions with system-clock and UUID v7 implementations.
- Store initialization and persisted store identity/configuration.
- One bundled generic JSON pack: schema 1, pack version 1, locale `en`, USD with two decimals, `non_fiscal`, no default taxes, cash increment one minor unit.
- SQLite/Drift schema **v4** with additive migrations from supported earlier versions.
- Tables: store profiles, catalog categories, catalog products, product barcodes, discount rules, and tax-rule records.
- Foreign keys enabled and a busy timeout configured.
- Metadata, soft deletion, optimistic row versions, transactional catalog mutations, and partial uniqueness indexes are used in existing persistence.

There are no completed-sale, payment, inventory-ledger, cash-shift, customer-account, or outbox tables in the inspected schema.

### 5.2 Catalog and administrative separation

- Separate selling and product-management workspaces.
- Product creation/editing with name, price, optional category/barcode, and active state.
- Category create/rename, search, selection, and management nested under Products.
- Product/category archival and restoration with stable identities.
- Product archival also archives its active barcodes atomically, freeing those codes for reuse.
- Restore detects barcode collisions; restoring without the old barcode requires an explicit operator choice.
- Archiving a populated category requires explicit approval to unassign linked products; it does not delete products. Counts and versions are checked transactionally.
- Archived-category references are preserved; related restore operations respect those dependencies.
- Optimistic locking rejects stale updates instead of silently overwriting them.
- Paginated SQL catalog queries, with 60 items per UI page and a bounded repository query limit.
- SQL-side name/barcode/category/availability filtering, deterministic ordering, and indexed exact barcode lookup.
- `%` and `_` searches are treated as literal user input rather than uncontrolled SQL wildcard patterns.
- Auto-disposed page/archive subscriptions and grouped category counts.
- Legacy unbounded catalog APIs still exist; production screens must not regress to loading every product.

Current editing exposes one barcode per product even though persistence has a one-to-many barcode table. Richer product fields and image storage remain future work.

### 5.3 POS and draft pricing

- An in-memory, immutable draft model with product ID, name, category, and price snapshots.
- Draft preservation while navigating between POS and administration through the mounted workspace shell.
- Integer quantities, line percentage discounts, order percentage discounts, and exact totals.
- Quantity limits are currently whole units up to 99,999; **fractional quantities are not implemented**.
- Responsive docked cart on wide layouts and a modal/sheet presentation on narrower layouts.
- Lazy product/cart rendering, scrollable summaries, search shortcuts, barcode-as-keyboard input, and focus handling.
- The cart shows a sum of units. A distinct-product count is a separate requirement to evaluate rather than something to assume exists.
- The draft does not survive application restart. Durable parked sales are not implemented.
- Checkout remains disabled: no committed sale, payment capture, stock movement, or receipt is created.

Proposed independent `/pos` and `/products` routes have **not** been implemented as separate GoRouter destinations. The inspected router has `/`; the workspace uses internal section state and an `IndexedStack`. Preserve draft lifetime if route handling changes.

### 5.4 Promotions and coupons

- Persisted automatic discounts and explicit coupon rules.
- Order, category, and product scope.
- Percentage values in basis points and fixed values in minor units.
- Optional minimum subtotal, validity dates, active state, editing, and soft deletion.
- Case-insensitive coupon uniqueness and validation.
- One promotion per draft; automatic rules choose the greatest eligible discount with deterministic ID tie-breaking.
- An explicit coupon suppresses automatic promotions.
- Manual discounts apply before the selected promotion; discounts cannot make totals negative.
- Usage limits, redemption accounting, customer-specific rules, and arbitrary stacking are not implemented.

### 5.5 Taxes

- Persisted administrative tax definitions, included/added modes, product/category/order scope, active status, editing, and archival.
- A separate **non-fiscal draft estimate** consumes current rules.
- Specificity: product overrides category, which overrides order.
- One effective tax rule per line; multi-tax stacking is not supported.
- Applicable equal-specificity conflicts produce an explicit failure instead of an invented total.
- Included tax is disclosed without increasing the total; added tax increases the estimate.
- Current preview policy uses half-up per-line rounding and deterministic largest-remainder discount allocation.
- Rate labels include the configured percentage, mode, and exact estimated amount.
- These are preview policies, not certified jurisdictional tax rules or final sale tax snapshots.

Some older comments/documents still say tax rules never affect draft totals. Read the 1C.3 implementation before repeating those older statements.

### 5.6 Application preferences — 1D.1

The current inspection finds the 1D.1 source and `package_info_plus` in the project. Do not assume it is absent because an earlier session restored an installation attempt.

- `AppPreferences` is separate from `StoreConfiguration`.
- Light, dark, and system themes.
- System, English, Spanish, and Portuguese language preferences with live application updates.
- Number formatting follows language or explicitly selects decimal comma/decimal point.
- Compact versus distinctive currency symbols derived from the real currency, such as `$`, `US$`, or `AR$`.
- Reduced decorative effects preference and a restrained settings-screen radial gradient.
- Versioned JSON preferences in application-support storage, separate from SQLite.
- Serialized preference updates; visible changes publish after persistence succeeds.
- Unreadable preferences fall back without silent overwrite; settings expose an explicit reset.
- About information and installed version through `PackageInfo.fromPlatform()`.
- Functional settings navigation replaces the decorative computer icon.

Not implemented by this baseline: arbitrary custom symbol text, before/after symbol position, a comprehensive app-wide design-token migration, and proof that every surface/message updates correctly under every preference combination.

## 6. Validation evidence and uncertainty

### What was actually observed in the installation investigation

The original 1D.1 installer rejected `lib/app/design/pos_theme.dart` with `Unknown local edits`. It expected a baseline older than existing Flutter 3.50 remediation.

Reviewed legitimate differences included:

- `material_ui` imports in the theme and bootstrap.
- Guard braces in category-management error handling.
- Existing direct design-package pins and the SQLite test dependency in `pubspec.yaml`.
- Reordered but semantically equivalent ARB entries.

A corrected package preserved those changes, updated verified baselines/payload hashes, retained strict unknown-edit rejection, and added an optional offline dependency-resolution mode.

| Check | Recorded result | Scope/limit |
| --- | --- | --- |
| Corrected payload hashes and ZIP integrity | Passed | Inspected corrected artifact |
| Installer compatibility check | Passed, 29 changes ready | At the reviewed pre-install state |
| Idempotent reapplication simulation | Passed | Temporary fixture |
| Rejection of an unknown theme edit without writes | Passed | Temporary fixture |
| Import/localization/neutral-Spanish/SDK guards | Passed | Corrected installation attempt |
| Dart formatting | Passed | Corrected installation attempt |
| `flutter analyze` | Passed with no issues | Corrected installation attempt using Flutter 3.50.0 |
| Full Flutter test suite | **Not validated** | Runner could not bind `127.0.0.1`; environment returned `Operation not permitted` |
| Linux release build | Passed | Corrected source in an isolated copy, using the existing cached SQLite native library |
| Current working-tree full validation | Unknown | Source has since been observed present; rerun gates |
| Windows build/MSIX/real devices | Not validated here | Requires the relevant platform and hardware |

Do not convert a build pass in an isolated copy into a claim that the current installation passed its full acceptance suite. Do not infer test success from the presence of test files or an installer success message from an unrelated run.

Temporary package locations used during investigation included `/tmp/mikiosk_1d1_package/` and `/tmp/mikiosk_phase1d1_flutter350_corregido.zip`. These are ephemeral local artifacts, not a release channel or repository dependency. Recheck their existence before referencing them.

## 7. Architecture and dependency rules

### Modular monolith with feature-level Clean Architecture

- Domain: entities, value objects, repository contracts, pure calculations, and business commands/use cases.
- Data: Drift tables/adapters, persistence mapping, files, platform/network implementations.
- Presentation: views, UI state, interaction controllers, and typed callbacks.
- Application composition: Riverpod providers, startup, routing, and themes in `app/`.

The domain must not import Flutter widgets, Drift, native device APIs, file-system implementations, or UI context. Existing shared domain-to-domain feature imports are not the same as importing another feature's data layer.

The current import guard rejects cross-feature `data/` and `presentation/` imports. It is lightweight and does not prove a completely acyclic dependency graph or every domain invariant. Improve it deliberately when needed; do not claim stricter enforcement than it implements.

### SOLID and DRY applied with judgment

- Single responsibility: keep presentation, calculation, persistence, and device work distinct.
- Open/closed: extend regional and device behavior through contracts/strategies rather than modifying central switches.
- Liskov substitution: repository/device fakes and production adapters must honor the same invariants and failure semantics.
- Interface segregation: use small contracts matching real consumers, not a universal service object.
- Dependency inversion: domain contracts are implemented by infrastructure and composed at the application boundary.
- DRY: extract repeated business rules and demonstrated shared behavior. Avoid speculative universal abstractions or an interface for every one-line helper.
- Favor composition over inheritance; apply KISS and YAGNI.
- Use cases are justified by business behavior, shared orchestration, or transaction boundaries, not by a desire to add layers.
- Keep Riverpod as the existing composition/reactivity approach. Existing `ValueNotifier` use for local draft/preferences is not authorization to introduce a second state-management framework.

### Planned ports

Introduce these when their feature requires them, not as empty scaffolding: `ReceiptPrinter`, `CashDrawer`, `PdfRenderer`, `BarcodeScanner`, `FiscalAuthority`, `ImageStorage`, `SyncGateway`, `LicenseService`, and `ExchangeRateProvider`. Reuse existing `Clock` and `IdGenerator` contracts.

### Transaction and history requirements

- Future sale completion must atomically create sale, line snapshots, taxes, payment records, inventory movements, cash movement, and required local event/outbox records.
- Inject failures to prove all-or-nothing behavior. Do not replace database transactions with sequential awaited writes.
- Do not perform network authorization or printing inside the SQLite transaction.
- Queue fiscal work as a durable post-commit consequence according to jurisdiction policy; avoid a crash gap between the committed sale and its required job record.
- Completed transactions keep names, prices, costs, quantities, currency precision, tax rules/rates/results, discounts, payment details, and exchange rates as appropriate snapshots.
- Catalog changes must not rewrite history or silently reprice existing drafts.
- Immutable ledger entries are corrected by reversals/compensations. Soft deletion is for mutable configuration/catalog entities, not a mechanism to erase financial facts.

## 8. Money, quantity, taxes, and regional contracts

1. Never calculate business money with `double`, binary floating-point parsing, or formatted strings.
2. Keep `Money` in exact minor units with currency metadata; use checked `BigInt` intermediate operations where overflow is possible.
3. Never mix currencies or precision scales implicitly.
4. Use integer basis points for percentage rates unless a new explicit exact-rate model is required.
5. Keep formatting and localized input parsing at the presentation boundary. ISO currency, display symbol, numeric separators, and symbol placement are distinct concepts.
6. A display preference must never convert prices, change store currency, modify taxes, or migrate monetary data.
7. Fractional quantities require a separate exact `Quantity`/unit model and explicit rounding/allocation rules. Do not implement them with `double quantity`.
8. Specify policies for discounts, tax base allocation, rounding ties, exemptions, zero rates, tax precedence, and cash rounding before expanding the engine.
9. Test zero-, two-, and three-decimal currencies, negatives where valid, maximum bounds, ties, overflow, and reconciliation identities.
10. An unavailable/malformed/conflicting tax configuration must not silently become a trustworthy zero-tax estimate.

### Country Pack direction

- Versioned Level A JSON data: locale defaults, currency metadata, taxes, rounding, identifiers, receipt text/numbering, barcode conventions, and restrictions.
- Level B fiscal adapters: `prepare`, `authorize`, `cancel`, and `status`, with durable retries, idempotency, authorization metadata/QR, and explicit contingency rules.
- Selecting an interface language must not silently replace the store's Country Pack or accounting currency.
- Selecting a pack must not imply its fiscal integration is implemented or legally approved.
- Generic non-fiscal mode does not automatically make commercial operation lawful in every market.
- Validate jurisdiction rules, certification requirements, offline exceptions, dates, and launch eligibility with current primary sources and appropriate local expertise before activation.
- Argentina is the intended first fiscal integration, followed by independently validated country adapters. Do not copy unverified legal deadlines from prior prompts into executable rules.

## 9. UX, visual identity, and accessibility

### Text-centered catalog

- Product name, price, and barcode/code must identify an item without photographs.
- Images are entirely optional. Do not require an upload to create or sell a product.
- When present, photographs should look polished: stable thumbnail area, appropriate fit/crop, restrained framing, consistent spacing, loading/error handling, and no layout jumps.
- Missing images should produce an intentional text-led layout, not a broken-image icon or mandatory stock-photo substitute.
- Store originals outside SQLite with relative paths and generated/cached thumbnails. Plan file cleanup and backup integration before enabling uploads.

### Preserve the existing direction

- Neutral surfaces, clear typography, restrained lime accent, and a distinctive but practical desktop layout.
- Dark mode must use deliberate readable surfaces and semantic tokens, not global color inversion.
- Subtle radial gradients are acceptable; heavy blur and continuous decorative animation are not.
- Reduced-effects settings should remove unnecessary decoration. Respect platform reduced-motion preferences separately from the application decoration setting.
- Use `ColorScheme`, `TextTheme`, and deliberate spacing/radius tokens. Existing literals are migration debt, not a reason for an unrelated visual rewrite.
- Test hover, focus, selected, disabled, error, and high-contrast states; target WCAG AA contrast where applicable.

### Navigation and operation

- Selling is distinct from catalog administration. Do not put management CRUD controls back into the main selling flow.
- Contextual quick registration after an unknown barcode is a planned exception; retain the draft and prefill the code.
- Categories currently live under Products. A dedicated navigation entry is a product decision, not an already implemented fact.
- Settings belongs in secondary/lower navigation; store setup/configuration remains a distinct concept.
- Preserve the active draft, snapshots, discounts, and focus when changing sections, language, theme, or display format.
- Keyboard and scanner users must be able to operate efficiently without a mouse. Avoid shortcuts firing in hidden sections or the wrong text field.
- Localized shortcut behavior already exists; inspect tests instead of trusting old README shortcuts.
- Cover narrow and short windows, long names/translations, text scaling, and cart summary reachability.
- Interactive controls need appropriate semantics/tooltips, visible focus, logical traversal, and sufficient target sizes, ordinarily 48 logical pixels for primary touch interactions.
- Use directional layout APIs where appropriate so future RTL support does not require a complete redesign.

## 10. Dart and Flutter coding requirements

### Language and modeling

- Use Effective Dart naming: `UpperCamelCase` types, `lowerCamelCase` members, `snake_case.dart` files.
- Prefer immutable models, `final`, and meaningful `const` construction.
- Declare public parameter and return types. Avoid `dynamic`, unchecked casts, and unnecessary null assertions.
- Use sealed result/state hierarchies and exhaustive switches when they clarify actual state transitions.
- Records, patterns, enhanced enums, extension types, and class modifiers are tools, not mandatory rewrites.
- Validate domain value objects at boundaries. Keep DTOs separate when infrastructure and domain shapes differ.
- Preserve established equality and `hashCode` semantics. In particular, Riverpod family query keys require value equality.
- Avoid using `late` to conceal nullable or invalid initialization.
- Prefer typed expected failures; do not silently swallow errors. Do not introduce a global Result migration unrelated to the requested feature.
- Await futures; use `unawaited` only deliberately. Dispose timers, controllers, focus nodes, subscriptions, and listeners.
- Keep CPU-heavy parsing/image work off the UI isolate when measurements justify it.

### Widget design

- Keep `build` fast and free of I/O, writes, business calculations, controller creation, and newly created network/platform futures.
- Extract cohesive reusable widgets as classes rather than growing `_buildX()` methods.
- Use `const` constructors and `super.key` where applicable.
- Container screens connect state; reusable visual widgets receive typed data and callbacks rather than repositories or SQL handles.
- Do not pass `BuildContext` into domain/data code.
- After an async gap, check the relevant `mounted`/`context.mounted` state before using disposed UI context or calling `setState`.
- Use stable item keys; do not use list positions as identity for mutable lists.
- Prefer granular state subscriptions; do not rebuild the entire catalog for an unrelated preference field when avoidable.
- Use lazy builders and bounded database queries. Lazy widget construction alone does not bound database memory.
- Use focused MediaQuery accessors and centralized responsive policies where useful.
- Optimize based on profile measurements. Do not add `RepaintBoundary`, isolates, clipping, or caching everywhere without evidence.

### Imports and generation

- Relative imports inside `lib/`; `package:kiosk_pos/...` from tests.
- Do not import through paths crossing `lib/`, another package's `src/`, or another feature's infrastructure/presentation.
- Order `dart:`, package, relative imports, and exports consistently; remove unused imports.
- Keep public barrels small; never import a feature's barrel from its own internals or create giant re-export hubs.
- Avoid dependency cycles; invert dependencies or extract a genuinely shared contract.
- Reserve `part` for generated code or an explicitly justified library structure.
- Do not edit `*.g.dart` or generated localization source by hand.
- Preserve platform-specific analyzer exclusions when updating generated-code exclusions.
- For future web work, isolate platform adapters with conditional imports; verify current interop APIs and Wasm compatibility rather than claiming support from a build flag alone.

### Security and open-source hygiene

- No credentials, signing material, customer data, production databases, private paths, or tokens in the repository or release artifacts.
- `--dart-define` is configuration, not a secure place to hide client secrets; bundled values can be recovered.
- Future credentials/PIN material need suitable secure storage and threat modeling. Do not store a PIN as plaintext.
- Validate external input and use parameterized SQL. Never bypass TLS certificate validation.
- Telemetry must be opt-in; provide local diagnostic export without leaking sensitive information.
- Audit the actual open-source license, third-party notices, contribution/security guidance, and reproducible setup before public release. Do not assume these files exist or choose a license without owner authorization.

## 11. Remaining work — implementation backlog

This is a gap inventory against the product vision, not permission to implement everything in one change. Audit current source before declaring an item missing; classify it as absent, partial, implemented/unverified, or accepted.

### A. Immediate stabilization and handoff debt

- Run the full suite on the actual current tree and record results.
- Validate preference persistence/restart, live language/theme/format changes, failure/reset behavior, and unchanged store currency.
- Validate About/version on Linux and Windows.
- Review dark mode across onboarding, management, dialogs, POS, cart, archives, pickers, and all interaction states.
- Test compact navigation, short windows, long translations, accessibility, focus recovery, and reduced motion/effects.
- Reconcile README, older milestone comments, implementation plan, and current source. Old “no taxes”, “all catalog in memory”, and “SDK unavailable” statements are historical, not universal current facts.
- Reconcile conflicting phase labels: the original roadmap used 1C for inventory and 1D for atomic sales; delivered increments used 1C for promotions/taxes and 1D.1 for app settings. Create explicit milestone names and acceptance criteria rather than treating matching numbers as matching functionality.
- Decide whether arbitrary currency symbols and symbol position are still required, then implement separately from currency identity if approved.
- Distinguish unit count from distinct-product count and localize labels/plurals.
- Establish reliable version control/review status. A `.git` path is not proof that this workspace is a usable Git checkout; Git commands failed during inspection.

### B. Catalog completion

- Description, cost price, unit of measure, minimum stock, expiration tracking flag, age restriction, and applicable tax metadata as appropriate.
- Full multi-barcode management and validated EAN-13/EAN-8/UPC-A/Code 128 handling.
- Weight/price-embedded barcode interpretation through configured rules.
- Internal barcode generation with a correct check digit and deliberate non-collision convention.
- Optional image storage, thumbnail pipeline, cleanup, import/export, and backup coverage.
- Category hierarchy/order/color/default-tax behavior.
- Packs/combos and component quantities with inventory effects.
- Price history and bulk price/cost changes with preview, audit, and safe reversal.
- CSV import/export with validation previews, duplicate policies, transactional/idempotent behavior, and actionable errors.
- Contextual unknown-barcode product registration without losing the active sale.

### C. Exact quantities and durable drafts

- Exact unit/weight/volume/pack quantities and precision rules.
- Price-per-unit calculation, discount allocation, and rounding for fractional quantities.
- Durable parked sales, resume/discard flows, crash recovery, and explicit snapshot/repricing policies.
- Miscellaneous/free-entry sale lines, clearly identified and without fictional product inventory.
- Age verification and restricted-item flows.
- Optional touch layout and customer-facing second display.

### D. Finalized sales, payments, returns, and inventory

- Atomic, idempotent sale finalization with immutable historical snapshots.
- Payment recording, mixed tender, change calculation, voids, refunds, and partial/full returns.
- Configurable payment methods: cash, debit, credit, transfer, QR, voucher/store credit, and custom methods.
- Explicit payment-method surcharge/discount rules.
- Inventory ledger for purchase, sale, return, adjustment, waste, and physical count.
- Derived/cached stock with reconciliation; configurable negative-stock policy.
- Minimum-stock alerts, optional lots/expiry, and component stock for combos.
- Return/restock and reversal policies that preserve audit history.
- Recovery and fault-injection tests for transaction boundaries.

### E. Production tax/pricing contracts

- Country-defined rounding/allocation and exemption semantics beyond the current preview.
- Explicit support for multiple/compound taxes only after a deterministic regional contract exists.
- Immutable sale-tax snapshots and reconciliation with receipts/reports.
- Expanded promotion policies only when required: usage limits, redemption records, customer scope, and stacking/conflict rules.
- Time-based promotion reevaluation, clock boundaries, and timezone/date semantics audit.
- Property/invariant tests for interacting discounts, taxes, and exact quantities.

### F. Cash management and reports

- Opening balance, shifts, manual cash in/out, count, close, and discrepancy audit.
- Reconciliation by payment method and printable close summary.
- Sales reports by period/product/category/payment; profit from cost snapshots.
- Best sellers, low stock, expiring stock, customer/supplier debt, and cash reports.
- CSV/PDF exports with consistent currency/date semantics.

### G. Customers, credit, suppliers, and purchasing

- Optional customer, consumer-final default, country-specific tax identity/condition.
- Customer account ledger, partial payments, credit limits, statements, and corrections.
- Suppliers, purchase intake, cost updates, supplier debt, and atomic inventory effects.
- Privacy, access, export, retention, and deletion policies compatible with immutable financial records.

### H. Multi-currency

- Base and secondary currencies, exact exchange-rate representation and snapshots.
- Manual rates locally; optional automatic rates as part of paid services.
- Secondary-currency tender and change in base currency.
- Explicit conversion rounding, precision, reporting, and cash-denomination policies.
- Currency changes after transactions require a designed migration policy, not a settings toggle.

### I. Documents and hardware

- Non-fiscal receipt snapshots and reprinting.
- ESC/POS 58/80 mm, Windows print queues, and supported USB/network/Bluetooth transports.
- Cash drawer interface and failure isolation.
- PDF ticket/A5/A4 output, editable templates, logos, legal text, and numbering.
- Product/barcode labels and physical scanability tests.
- Real hardware and Windows packaged-app validation; simulated adapters do not establish device compatibility.

### J. Data protection and operational safety

- Single-file backup/export and restore, integrity checks, schema compatibility, and optional encryption.
- Consistent SQLite/image backup strategy; do not copy a live database without handling transaction/WAL consistency.
- Restore preview, explicit replacement safeguards, recovery from interrupted restore, and round-trip tests.
- Optional PIN with scoped sensitive actions and secure verification.
- Audit log, exportable local diagnostics, retention rules, and consent-based telemetry.
- Backup/restore is a gate **before a real-shop pilot**, regardless of its later position in the original roadmap.

### K. Windows release and open-source readiness

- Generate/audit the Windows runner deliberately; do not overwrite customized native files.
- Native title, resources, executable metadata, version/build metadata, and application identity audit.
- Windows build, clean install/upgrade, data-path behavior, and uninstall/data-loss recovery tests.
- MSIX packaging and Microsoft Store certification requirements.
- Printer/device permissions and real packaged hardware tests.
- Store privacy policy, age rating, localized listings/screenshots, supported markets, and support information.
- Recheck current Store billing, commission, packaging, and data-lifecycle policies before decisions; do not freeze old policy claims into documentation.
- Choose/verify the open-source license and third-party attribution; add contributor setup, architecture, testing, security/reporting, and release documentation.
- Reproducible clean-checkout setup, lockfile policy, CI evidence, and release artifact provenance.

### L. Optional synchronization and licensing

- Durable outbox, server contract, authentication, retries/backoff, idempotency, and observability.
- Immutable transaction sync and an explicit mutable-catalog conflict policy; do not silently choose last-write-wins.
- Stable store/device identity, multi-store isolation, export, consent, and applicable data protection.
- Paid license checks with offline grace and local-first guarantees.
- Subscription expiry must affect synchronization entitlements only, never local selling or ownership of data.

### M. Country Packs and fiscal integrations

- Extend/validate the pack schema and onboarding selection rather than hardcoding country branches.
- Pack compatibility/version upgrades and safe store overrides.
- Localized identifiers, address formats, restrictions, receipt text, numbering, currencies, rounding, and tax defaults.
- Fiscal adapter contract and durable pending-document workflows.
- Argentina integration: authentication/certificates, authorization, status, cancellation/credit-note semantics, retries, and legal test/production validation as applicable.
- Additional countries require independent regulatory and technical acceptance.
- Never market a generic non-fiscal build as automatically compliant in all markets.

## 12. Testing and release gates

### Existing test areas

The repository contains tests for Money/formatting, Country Packs, store setup, database creation/migrations, catalog commands/pagination/archive/restore, workspace separation, keyboard shortcuts, cart pricing/layout, promotions, tax administration/preview, and preferences/live UI updates.

Test existence is not evidence of execution. Review assertions and fixtures before relying on coverage.

### Required testing approach

- Pure domain tests for deterministic arithmetic and policies.
- Repository tests against isolated in-memory/temporary real SQLite, never the merchant's production database.
- Real-file legacy migration fixtures that verify preserved records, constraints, and indexes.
- Widget tests with in-memory fakes/provider overrides, including loading/empty/error/stale states.
- Integration tests for sale completion, recovery, backup/restore, and devices once implemented.
- Golden or equivalent layout tests for receipts/PDFs where appropriate; real output verification for barcode readability and printer dimensions.
- Meaningful invariants/property tests for money allocation, stock conservation, returns, and payment reconciliation.
- Failure injection for disk writes, database steps, corrupt preferences, unavailable dependencies, and restart/crash boundaries.

Avoid implementation-mirroring tests for trivial reversible changes. Preserve regression tests that encode actual failures.

### Standard verification commands

Use the pinned SDK and run from the project root. Use `python3` or the platform's appropriate Python executable. Do not append flags absent from the installed tool's help.

```bash
flutter --version
dart --version
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run build_runner build
python3 tool/configure_analyzer.py
python3 tool/check_import_boundaries.py
python3 tool/check_localizations.py
python3 tool/check_neutral_spanish.py
python3 tool/check_sdk_compatibility.py
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --concurrency=1 --reporter expanded
flutter build linux --release --no-pub
```

Run source generation when inputs change or when validating a clean checkout. When an approved dependency is added, resolve it deliberately with `flutter pub get`, review the lockfile diff, and then enforce it in CI. Offline resolution is appropriate only when all required packages are cached.

On Windows, run the corresponding Windows release build and platform acceptance tests. Linux success is not Windows validation. Run relevant `integration_test/` flows separately when present; `flutter test` over `test/` does not establish physical-device integration coverage.

The existing GitHub workflow defines Linux/Windows jobs, pinned action revisions and SDK, enforced lockfile, generators, static guards, analysis, tests, and native builds. A workflow file is not a passing CI run.

### Manual acceptance priorities

- Create, edit, archive, restore, and collide barcodes/categories without losing data.
- POS → Products → POS preserves draft snapshots and discounts.
- Scanner submissions, unknown codes, focus recovery, shortcuts, and dialog dismissal work.
- Paging/search stays bounded; no inactive/archived products are sold accidentally.
- Theme/language/format updates preserve store identity, accounting currency, totals, and draft contents.
- Preferences survive restart; corrupt/write-protected preferences give recoverable errors.
- Included/added/fractional-percent tax labels and totals reconcile; ambiguous rules fail visibly.
- Wide/narrow/short windows, large text, and long localized names remain usable.
- Measure startup, search, RSS, and frame times in profile mode on representative low-memory hardware before claiming 4 GB suitability.

## 13. Mistakes and failure modes that must not recur

| Previous mistake or observed failure | Required prevention |
| --- | --- |
| A generated update expected pre-remediation files and rejected legitimate `material_ui`, dependency, and brace fixes as unknown edits. | Compare actual current baselines before packaging. Preserve reviewed changes with a three-way/semantic merge; retain unknown-edit rejection. Never “fix” it by reverting correct SDK imports. |
| A package was described as implemented before real Flutter analysis, tests, and builds had run. | Publish an explicit evidence matrix. “Source prepared” is not “accepted release.” |
| Broad release/API advice risked overriding exact pins and existing conventions. | Inspect the installed SDK and current packages. Verify unfamiliar APIs/flags; preserve exact pins and lockfile unless a dependency change is requested. |
| `RangeError.value` was used with `BigInt`, which is not `num`. | Check actual API types. Preserve the corrected Money overflow exception and boundary tests. |
| Deprecated design imports and removed generation flags reappeared in patches. | Run `check_sdk_compatibility.py`; use decoupled design packages and current generation commands. |
| Generated localization warnings tempted manual generated-file edits or broad analyzer suppression. | Fix generator configuration or narrow exclusions; never disable meaningful owned-source diagnostics. |
| Widget tests mixed fake-clock UI with real asynchronous Drift work and hung. | Keep widget fakes separate from repository integration tests. Override all providers that can open SQLite or subscribe unexpectedly. |
| Hidden sections and unrelated providers could trigger real database access during UI tests. | Gate subscriptions/lifecycles intentionally and supply explicit test overrides. |
| Lazy grids were mistaken for bounded catalog loading. | Bound/filter queries in SQLite and verify repository behavior, not only widget construction. |
| An unmeasured design was discussed as appropriate for 4 GB machines. | Profile real representative hardware and report measured limits. |
| Currency presentation was at risk of being conflated with accounting currency. | Keep AppPreferences, StoreConfiguration, Country Pack metadata, and Money separate. |
| Old documentation described superseded behavior as current. | Reconcile affected docs with source and label historical milestones clearly. |
| Phase numbers acquired conflicting meanings over time. | Name deliverables by actual behavior and acceptance criteria; do not infer completion from a phase label. |
| Draft tax estimates risked being described as fiscal checkout. | Keep non-fiscal wording and disabled checkout until atomic sales and jurisdictional requirements are implemented and accepted. |
| Financial values risked conversion through floating point during formatting. | Format integer digits exactly and parse localized input into canonical exact values. |
| Changes to persisted names/IDs were considered branding fixes. | Change visible branding separately; design explicit migrations before renaming storage/package/native identities. |
| Sandbox writes failed because Dart analytics tried to touch the real home directory. | Diagnose tool-environment failures separately from code. Use a writable temporary tool home/cache when appropriate, without modifying business configuration. |
| Flutter tests could not bind localhost in the restricted execution environment. | Report the environment block. Run the normal suite in a permitted local/CI environment; never claim those tests passed or disable assertions to make a green report. |
| SQLite native assets attempted a network download even though Dart dependencies were cached. | Account for native-asset caches in offline/reproducible builds. Reuse verified cached artifacts when available; do not assume `pub get --offline` makes every build step offline. |
| Copied SDKs and repeated test compiler output exhausted temporary filesystem space. | Check free space, avoid unnecessary full copies, bound work, clean owned artifacts, and stop repeated environment failures promptly. |
| Temporary SDK/cache paths entered generated project metadata during validation. | Restore normal dependency/configuration paths before handoff; do not leave the project dependent on `/tmp` tool installations. |
| Rollback existed mainly as in-process memory and exception handling; process interruption required manual restoration. | Do not claim crash-safe rollback. Persist and verify recovery state before writes if an installer must survive termination. Test interruption, rollback, lockfile/generated metadata, and exact preservation of original bytes. |
| Diagnostic output and rollback data were transient, making recovery harder after interruption. | Preserve scoped recovery evidence until successful completion; distinguish cleanup after success from destroying the only failure/recovery record. |
| Technical preparation was discussed in chat instead of delivered as the requested standalone handoff. | Deliver the requested repository artifact with complete context, evidence, backlog, and actionable contributor instructions. |

Never bypass a baseline mismatch by deleting validation, changing hashes to accept arbitrary files, or overwriting the workspace blindly. A reviewed adaptation must still reject genuinely unknown changes.

## 14. Safe change, migration, and artifact workflow

1. Establish the actual baseline, including local modifications and data/schema versions. If Git is unavailable, take a scoped file snapshot before mutation and do not pretend there is commit-based recovery.
2. Read the relevant ADRs, contracts, tests, and current implementation.
3. Define the requested change, invariants, acceptance tests, and explicit non-goals.
4. Preserve exact source bytes, lockfile, relevant generated metadata, and any required native configuration before installing a multi-file update.
5. For patch delivery, validate payload hashes and path safety. Test application to the expected baseline, idempotency, known compatible changes, unknown-edit rejection, and failure restoration.
6. Keep source rollback distinct from database rollback. A source installer does not undo a database migration performed on next launch. Back up application data before schema changes/pilots.
7. Apply additive, versioned migrations with legacy-data tests. No destructive reset or unsupported downgrade disguised as recovery.
8. Make the smallest cohesive implementation and update relevant documentation.
9. Run appropriate checks, then the required suite and target build. Do not keep rerunning identical environment-blocked tests.
10. Review the final diff/artifact and remove accidental temporary paths, unrelated formatting, secrets, debug data, and unused files.
11. Report changed behavior, exact validation scope, remaining risks, and next acceptance step. Keep logs/backups out of the user's Downloads directory; use scoped temporary/application-support locations.

Do not run `flutter create .`, rename the package/database, reset a database, update major dependencies, enable checkout, or activate a fiscal market as an incidental “cleanup.” These require a concrete task and reviewed migration/acceptance plan.

## 15. Recommended continuation order

1. **Baseline acceptance:** current-tree analysis, full tests, Linux build, and 1D.1 manual acceptance; reconcile documentation and milestone names.
2. **Preferences/visual completion:** resolve custom-symbol/position scope, token consistency, dark-state accessibility, motion/effects, responsive navigation, and global formatting/localization gaps.
3. **Exact quantity and sale contracts:** establish Quantity, finalized-sale snapshots, tax/payment policies, inventory ledger, and atomic transaction tests.
4. **Core local checkout:** implement real sales, payment recording/change, stock/cash effects, recovery, and non-fiscal receipts without prematurely claiming legal compliance.
5. **Backup/restore and pilot safeguards:** complete before use with real shop data.
6. **Remaining local modules:** cash shifts/reports, customers/credit, purchasing, expiry, imports, images, currencies, documents/devices according to reviewed dependencies.
7. **Windows/MSIX and public release:** platform tests, hardware, licensing/docs, privacy, Store requirements, validated launch markets.
8. **Optional services and fiscal packs:** synchronization/license service and country-specific fiscal adapters as separately accepted increments.

The owner may change priorities. Preserve safety dependencies even when a roadmap table lists a feature later.

## 16. Reading list and primary references

### Read in this repository

- `pubspec.yaml`, `pubspec.lock`, `.fvmrc`, `analysis_options.yaml`, `l10n.yaml`.
- `docs/ADR/0001-local-first-modular-monolith.md`.
- `docs/ADR/0002-catalog-workspace-and-draft-cart.md`.
- `docs/ADR/0003-recoverable-catalog-deletion.md`.
- `docs/IMPLEMENTATION_PLAN.md` and relevant `docs/PHASE_*.md` files, interpreted as dated milestone records.
- `docs/FIX_001_AUDIT.md` and `docs/QUALITY_AUDIT_FLUTTER_3_50.md`.
- `lib/core/domain/money.dart`, `lib/core/data/app_database.dart`, and relevant feature domain/repository contracts.
- `lib/app/providers.dart`, `workspace_shell.dart`, `app_router.dart`, and `kiosk_app.dart`.
- `tool/check_*.py`, associated tests, and `.github/workflows/quality.yml`.

### Consult when a task requires current external facts

- Flutter architecture: <https://docs.flutter.dev/app-architecture>
- Flutter performance: <https://docs.flutter.dev/perf/best-practices>
- Flutter API reference: <https://api.flutter.dev/>
- Flutter breaking changes: <https://docs.flutter.dev/release/breaking-changes>
- Effective Dart: <https://dart.dev/effective-dart>
- Dart language reference: <https://dart.dev/language>
- Dart linter rules: <https://dart.dev/tools/linter-rules>
- Drift documentation: <https://drift.simonbinder.eu/>
- Riverpod documentation: <https://riverpod.dev/>
- Official package/version documentation for any changed dependency.
- Current Microsoft Store/Windows packaging documentation and jurisdiction-specific authority sources before platform/legal commitments.

Competitive POS references supplied by the owner support the separation of catalog management from selling. They are product inspiration, not specifications of Mikiosk's current implementation and not permission to copy proprietary assets or layouts.

## 17. First response expected from the next AI agent

After reading the actual repository and the requested task:

1. Briefly state the current milestone and any material difference from this snapshot.
2. Identify the existing contracts/files to extend and the invariants to preserve.
3. Carry out the requested bounded change without restarting unrelated modules.
4. Deliver code/documentation/artifacts in the requested form.
5. Report implemented behavior, verification actually executed, explicit blocked/pending checks, and remaining acceptance work.

Do not answer by promising the entire roadmap, pasting a generic Flutter tutorial, or declaring Mikiosk production-ready. Continue from the evidence and preserve the product's local-first, exact-money, text-centered, open-source design.
