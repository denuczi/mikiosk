# Mikiosk 1D.1 — Application settings and tax labeling

## Functional boundary

This release introduces **per-device UI preferences**. They are completely independent of store initialization, the store currency ISO code, customer/order data, tax calculation, and the SQLite v4 schema.

- Appearance: light, dark, or system; optional reduction of decorative effects.
- Language: system, Spanish, English, Portuguese; updates live without relaunching.
- Amount display: decimal grouping follows selected app language or an explicit number-format preference. Currency symbols may be compact or unambiguous (`US$`, `AR$`, etc.) but **never change the currency identity**.
- About: Mikiosk, Ignacio Sanguina · 2026 and the installed package version read from platform metadata.
- Tax estimate rows: display tax name, actual configured rate in basis points, included/added mode, and exact calculated amount.
- Navigation: the former decorative computer icon is replaced with functional application settings.

## Persistence and safety

Preferences are serialized to a separate JSON file under the platform's application support directory. The file uses a validated schema version. Changes are committed only when persistence succeeds. A corrupt preferences file is not silently overwritten; the settings screen offers an explicit reset. Writes stage changes and use a temporary recovery copy on Windows. They leave no backups in `~/Descargas`.

No migration or write to the store SQLite database is required. The existing package name `kiosk_pos` stays internal to preserve imports and app storage paths; visible product identity is **Mikiosk**.

## Appearance

Dark mode uses a separate high-contrast color palette and neutral low-glare surfaces. A subtle radial gradient appears only in application settings; the Reduce effects setting removes it. Expensive blurs and continuous animations are not used. Existing cards, rails, inputs and panels now prefer theme surface tokens.

## QA release gates

The guarded installer checks exact source baselines, runs Flutter pub get, generates localization, validates import boundaries and localization parity, checks Dart formatting, runs Flutter analyzer, executes **every test under `test/`** in a sequential run, and builds Linux release. Existing integrations tests, if present outside `test/`, must be run separately. On failure it restores modified sources, generated files and package lock state and prints a diagnostic excerpt. Temporary logs and snapshots are deleted.

Acceptance requires verifying live theme and language changes, the correct unchanged currency ISO code, reopening the app to verify saved settings, presence of visible package version, and tax rate labels, including rates with fractional percent. Runtime tests and Linux build **must run on the user's pinned Flutter 3.50.0 SDK** before the release is accepted.
