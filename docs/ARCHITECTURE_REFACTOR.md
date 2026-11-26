# Workspace architecture and maintenance (20F.4)

## Scope and invariants

This phase separates the POS write queue, search debounce, and durable draft
projection from widget orchestration. The dock and compact cart use one
presentation component. The catalog pane owns its subscriptions; cart tax and
promotion updates do not require the screen to subscribe to those providers.
The FIFO remains bounded, serializes persisted edits, and stops admitting work
after disposal. A completed repository write publishes the returned snapshot,
not an optimistic copy. An admitted write is not forcibly interrupted.

Workspace navigation uses a common section/permission mapping and destination
metadata for the rail and compact navigation. Session-local view state retains
filters for stock, inventory history, purchases, labels, expenses, customer and
product management, sales history and reports, including selected historical
report currency and sales-history cursor stack. Scroll offsets for selected
lists use a session-local PageStorage bucket; actual restoration depends on
layout and available rows. No result lists, bulk selections, credentials or
print jobs are retained by these view-state objects. They are not persisted to
SQLite or transferred between operators. A changed filter starts a new query.

DocumentSources remains the public adapter for exports; its catalog, customer,
sales and financial source families share a private context with identical
formatting, transaction and access checks. Catalog and sales read operations
are extracted into private parts, retaining the existing repository APIs and
transactional write implementations. Selected asynchronous reads recheck the
original session permission before returning results. Product/category editors,
product rows and cash dialogs separate presentation responsibilities without
changing their validation contracts. Category saving captures the input before
awaiting the command provider and does not start a command after unmounting.

No migration, dependency, financial formula, receipt layout or backup format
change is intended. SQLite remains at v27 and access storage at v2.

## Lifecycle and QA

Run the existing Flutter analysis and complete test suite; focused tests cover
bounded write admission, errors, disposal/revocation, debounce cancellation,
draft revisions and park/resume, and matching role-based navigation controls.
Manually verify compact and desktop POS, rapid scanning, interrupted payments,
cart saving and restoration, role changes, filters and scroll positions, cash
editor dialogs, product image handling, and PDF/XLSX exports. Do not treat
static checks as runtime or performance evidence.

## Remaining debt

The POS screen still coordinates several async checkout and recovery flows.
Further extraction should follow runtime regression testing rather than an
arbitrary line target. The product management screen, sales and catalog write
repositories remain substantial; their transactional responsibilities should
not be split without focused regression evidence. The return dialog and the
Drift schema/migration entrypoint remain candidates for a subsequent targeted
refactor. Exact scroll restoration for every module, and cursor persistence in
all histories, are not guaranteed by this change. Benchmark widget rebuilds,
RSS, query latency and repeated session transitions in 20F.5. No performance
improvement percentage is asserted without measurements.
