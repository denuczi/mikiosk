# Mikiosk workspace visual system

Dark mode is intentionally neutral: canvas `#0C0D0D`, work surfaces `#161717`,
editor surface `#1B1C1C`, input surface `#242525`, and action accent `#A4ED64`.
Use the existing `ThemeData` / `ColorScheme` for foregrounds, borders and
semantic colors. Do not use dark ink on an unselected dark surface. Light mode
keeps its existing palette.

`WorkspaceBackground` owns the static radial glows on the workspace, initial
setup and store-profile routes. In dark mode only, nested scaffolds inherit a
transparent canvas; cards and dialogs stay opaque. Reduced effects removes the
decorative glows without changing the layout or disposing the workspace.
Avoid per-feature background gradients, blur filters and animation controllers.

Administrative rules use `ManagementRuleList`: aligned desktop headings and
rows, compact labeled values at narrow widths / enlarged text, and explicit
action controls. The tax and promotion editors use `CommerceEditorDialog` with
scrollable fields, fixed actions, and a blocked dismissal while saving.
Product fields use external wrapping labels, and the stock input is available
only for creation. Existing stock is changed through Inventory.

This change does not introduce a database migration, dependency, or change in
price, tax, promotion, inventory or store-profile persistence contracts.

Run `flutter gen-l10n`, format the affected Dart sources, run the four existing
static project checks, `flutter analyze --no-pub` and `flutter test --no-pub`.
Exercise the POS, catalog, inventory, customers, history, promotions, taxes,
settings and store profile in both themes; resize the window, enlarge text,
open dialogs, toggle reduced effects and verify that the draft cart remains.
