# Commercial receipts — Stage 17

## Scope

Mikiosk produces local, non-fiscal receipts, not country-specific tax invoices.
The receipt action is available after a committed checkout and from the sale
history detail. Recorded returns/cancellations and account repayments have their
own document actions. A repayment is an account entry, not proof of an external
payment: its method is not recorded by the ledger.

Settings → Application → Point of sale → Printers and receipts configures the
receipt printer independently of barcode labels. Default paper is 80 mm, with
manual receipt action after checkout. Other formats: 58 mm, A4, Letter, and
custom rolls 48–112 mm (0.5 mm steps in the UI). Side and vertical margins are
separate. Customer name is opt-in, including credit purchases. The sale identification QR is enabled for new configurations and respects existing saved preferences. The store
profile owns the logo, identity and footer; settings do not duplicate these.

## Architecture and guarantees

- `ReceiptPreferences` is serialized by the existing v1 device preferences
  repository; legacy files without the optional `receipts` field load defaults.
- `ReceiptDocument` carries presentation-ready data into `renderReceipt` via
  `compute`. Amounts originate from immutable sale/return/account values, use
  exact money formatting and never disclose product cost or payment references.
- `receipt_ledger_source.dart` reads sealed return allocations in one read
  transaction with bound IDs and checks both totals and tender reconciliation.
- The commercial identity and repayment customer name are current, not
  historical. Receipt settings disclose this limitation; the receipt footer
  retains only a brief non-fiscal notice and the optional merchant message.
  The schema does not snapshot issuer identity. No invented history.
- Purchase receipts use customer-facing wording in ES/EN/PT. A single cash
  payment shows received cash and change only when nonzero; a single noncash
  payment identifies its method without repeating the total. Mixed payments
  disclose their individual applied amounts.
- Credit purchases use the original sale lines and settlement snapshot. The
  paid amount and unpaid amount at purchase are explicit; later repayments and
  returns are not included. From Customers → account history → View sale →
  Receipt, the original document can be reprinted. Account repayment receipts
  show the balance after that specific movement, not the current balance.
  Manual debt entries without a linked sale have no itemized purchase receipt.
- The non-invoice notice is a smaller line at the end of the document; it is
  not the title. User-entered product names, tax names and store text remain
  historical or merchant-entered data, not translated UI strings.
- Checkout still returns `true` to existing callers. The optional completion
  callback provides the actual committed sale. Receipt generation and print
  submission take place after checkout and draft recovery, never inside their
  transaction. Nothing auto-reprints after process restart.
- Roll lengths adapt to the content up to 240 mm per segment. Longer documents
  paginate with numbered segments; a single job uses a consistent media size.
  A 200-page bound protects memory. Amounts never truncate; an amount that
  cannot fit or a job exceeding the limit fails visibly. PDF preview rasterizes
  one selected page at 120 DPI; save and print use identical bytes.
- QR encodes `MIKIOSK:SALE:<full canonical UUID>` only. A 2D scanner configured
  as a keyboard can paste this value into the sales history search. The POS
  excludes this namespace from barcode lookup, to avoid adding a product.
- Native printing uses the existing `printing` dependency. Manual print opens
  the system dialog; automatic mode and supported test jobs use the selected
  device or system default, only if capabilities and enumeration permit it.
  A missing or ambiguous device is not silently redirected. One print submission
  per process and one automatic render at a time; busy or uncertain automatic
  submissions remain recoverable from history, never auto-retried. System
  submission does not prove physical delivery. `forceCustomPrintPaper` requests
  roll media in direct printing; actual driver support must be tested.

## Validation required before acceptance

Run `flutter gen-l10n`, `dart format`, the four receipt test files, checkout and
sales repository regression tests, existing PDF preview tests, architecture
and localization checks, then the full Flutter suite. Use the pinned SDK.

Manual QA on Linux and Windows:

1. Print a test receipt in 58 mm and 80 mm on physical printers, and A4/Letter
   on a conventional printer; verify actual margins, height, no scaling/crop.
2. Test custom 57, 76 and 82.5 mm widths, and different driver paper settings.
3. Verify mixed payment, cash received/change, discount/tax, fractional units,
   credit, historical currency, very long product names and ES/EN/PT accents.
4. Change a product's price, reprint, and verify original sale values. Change
   store identity; verify the current identity on reprinted receipts and the
   disclosure in receipt settings. Verify the concise non-fiscal footer.
5. Verify return and cancellation allocations and account repayments against
   their ledger, including original sale reference and no inferred payment type.
6. Test printer unavailable, cancelled dialog, ambiguous result, rapid clicks,
   two rapid sales and closure during generation. No duplicated sale or stock
   movement and no automatic print retry. Reprint manually when needed.
7. Check long documents, selected-page raster navigation, PDF save, QR scan in
   history and rejection in POS, and monitor process RAM on a 4 GB machine.
8. Restart: receipt preferences remain; a completed sale is never printed
   automatically merely because the application restarted.

Native driver behavior, physical QR readability, PDF text/layout, full suite and
resource benchmarks require execution with Flutter 3.50 and real hardware.
Direct ESC/POS, physical cut/cash-drawer control, per-printer hardware capability
profiles, and immutable issuer snapshots require separate follow-up work.
