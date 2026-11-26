# Workspace flow and purchase receipts (20F.3)

## Session boundaries

The original session context checks its idle deadline as well as its generation.
An expired deadline is latched until the session is cleared. The workspace
blocks new input while an automatic lock is pending, except that an admitted
storage maintenance operation must be allowed to finish. Existing database
transactions are not forcibly interrupted. Commercial audit actor capture
rejects a revoked context; it must follow action/grant validation.

## Navigation and recovery

Catalog and customer search, filters and page; sales-history search and date
period; and report period, tab and trend preferences are lightweight in-session
state. They do not retain result lists or selections for bulk actions. History
returns to its first page. No cross-session persistence is used. Scroll offsets
and the remaining module filters are not yet retained.

POS recovery reuses the existing cash access notice and opens the exact pending
return instead of requiring the operator to search the history. A persisted
attempt retains its existing authorization; no automatic payment or refund is
performed. Checkout and return recovery retain their domain-specific dialogs.

## Activity history

The owner can browse recorded commercial activity via Settings / Users and
security. The query uses a stable descending cursor and retrieves at most 41
records (40 displayed and one lookahead). Search and date/type filters are
parameterized. Historical names and resource identifiers are shown as recorded;
amounts and missing historical identities are not inferred. The journal belongs
to the commercial database and is replaced when a commercial backup is restored.
Direct links to the corresponding resource are not included in this phase.

## Purchase receipts

A purchase receipt is not a fiscal invoice. The sale receipt uses a compact
centered header and a non-invoice clarification, a larger total, pre-added-tax
line gross amounts, and grouped historical taxes by name, rate and treatment.
Included taxes are informational and are not added again. Historical totals,
discounts and payments remain authoritative. The existing sale QR encodes the
complete identifier and is enabled by default for new preferences; an explicitly
saved disabled setting is respected. The complete human-readable reference is
retained. Verify thermal printer output and 2D scanner compatibility locally.

No database migration or dependency change is needed. Run Flutter analyze and
all tests; verify session expiry during maintenance, cashier permissions, filter
restoration, both pending-operation paths, receipt PDF layout at 58/80 mm,
multiple tax rates and included taxes, and scanning the QR in sales history on
Linux and Windows. No performance measurements or fiscal certification are
claimed by this implementation.
