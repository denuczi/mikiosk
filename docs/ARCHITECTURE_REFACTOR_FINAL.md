# Stage 20F.4B — Focused debt closure

This change is based on 20F.4A plus its analyzer and PageStorage corrections. It does not change the commercial schema (v27), credential schema, dependency set, receipt format, or monetary formulas.

## Ownership and contracts

- `pos_checkout_flow.dart`: gates a new checkout on a fresh matching cash session and the absence of pending operations, but lets an authorized locked draft enter recovery. Checks the same commercial scope before and after the asynchronous cash preflight. The screen retains the busy gate, draft reload and receipt presentation; the durable repository retains the write/authorization boundary. It does not retain a widget context or provider reference beyond the invocation.
- `sale_return_selection.dart`: ephemeral selection, quantities, stock destination, exact `ReturnAllocation` and cash cap. `sale_return_review.dart` owns the review and confirmation display. The dialog retains repository preview/prepare/commit/abandon and owner approval. Confirmation cannot be duplicated while an abandon prompt is open.
- `product_management_selection.dart`: explicit rows or a matching-all count/revision token, never a loaded catalog. Filter and page changes still clear selections. Archive actions acquire their guard before showing confirmation and do not start commands after disposal.
- `app_database_legacy_guards.dart`: moves 11 historical index/trigger helpers into a private part of `AppDatabase`. No DDL text, invocation order, migration transaction, table declarations, or schema version changes. Do not regenerate Drift solely for this move.
- Catalog label reads and sale-quote reads revalidate commercial access before publishing results.
- Checkout confirmation prompts and quick customer creation reject duplicate admissions. A prompt result cannot replace or discard a different checkout attempt. No payment is confirmed by opening or cancelling a prompt.
- Independent bounded PageStorage namespaces cover inventory stock/general history, purchases history/suppliers, and labels outer/inner list. Product-specific movement history does not reuse a scroll offset from another product. Existing chart expansion and horizontal-scroll keys stay intact.

## Verification and limits

New tests cover checkout preflight (including session revocation and recovery), matching-all and page selection, return validation/cash cap and completed quantities, and duplicate unpaid-checkout confirmation. The inventory widget test now checks distinct scroll identifiers and clearing product history scope. Existing repository, migration, widget and security tests remain mandatory.

The POS screen still coordinates multiple UI interactions; the large repositories retain the coherent atomic write paths. Splitting those methods just to meet a line count would increase coupling and risk. The scroll changes are best-effort: a different data set or temporary loading layout can clamp the restored offset; exact position across every layout is not guaranteed. Expense/inventory cursor history is not expanded here, and FTS5, export streaming and performance measurements are intentionally deferred to 20F.5. No new periodic work or persistent state is introduced.

Run Flutter analyze and the complete Dart test suite on the target SDK before committing. Run the Windows CI backup/restore and widget suites before closing the broader release. No real-device latency, CPU, RAM, visual-equivalence or Windows claims follow from this structural refactor.
