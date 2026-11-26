# POS and storage stabilization — stage 20F.1

## Ownership and persistence

- The production `AccessApplication` lazily prepares one product image store
  for its process and storage generation, independent of operator sessions.
  The initial orphan sweep includes archived product references and finishes
  before any caller can import images. Cleanup remains best effort. Restore
  and reset activate a new generation on restart, so the next process owns a
  new store. This is not a session-wide cache of catalog or financial data.
- The POS restores only the active draft and a SQL count of parked drafts at
  entry. The saved-carts panel requests pages of 30 snapshots in stable order
  (last update descending, ID ascending). Closing the panel releases the
  snapshots. Deleting a row refreshes the page and clamps an out-of-range page.
  A failed list refresh does not undo a committed park or deletion. Corrupt
  snapshots remain stored and fail explicitly on read, not during the initial
  count. Each displayed page still needs its complete snapshots to compute
  exact subtotals; no schema or duplicated financial summary is introduced.
- Drafts and line values are immutable. Exact price breakdowns and line amounts
  are memoized within each snapshot; measured additions use their exact steps
  in one operation. Full draft serialization, price validation, optimistic
  row versions, currency epochs, and transaction boundaries remain intact.
  No debounced or volatile persistence is introduced.

## Scanner and interaction

- The focused POS search field accepts scanner input ending in Enter (the same
  submit action used for manual barcode searches). Submit captures the code
  and clears the field synchronously; a FIFO of up to 64 outstanding requests
  performs exact lookups and serialized durable additions. Repeated codes are
  distinct requests. New manual text is never overwritten by an older result.
- A nonmatching latest code is restored as a manual search; a superseded miss
  shows an operator notice. Overflow is rejected visibly, with the field
  retained for retry. A failed write keeps the previous committed cart and
  does not poison subsequent work. Audio is best effort after a successful
  durable write, not an acknowledgement that a lookup was queued.
- Checkout, save, resume, deletion and edits cannot overtake pending scans.
  Repeated direct product-card additions can still enter the bounded durable
  write queue; absolute quantity edits are disabled while changes are pending.
  Measured products still need a quantity dialog; finish it before scanning
  more products. Manual access/currency transitions reject pending scan work.
  Automatic locking invalidates scans not yet admitted to persistence, then
  drains already admitted writes without waiting for a quantity dialog.
  Uncommitted scans must be repeated; only saved items appear in the cart.
  No scanner support is added for raw serial, HID POS or Tab-suffix devices.

## Verification

Run the repository quality scripts, Flutter analysis and the full test suite.
The queue, draft arithmetic, database pagination and POS widgets have targeted
regression tests. For performance QA use a local test store, never live data:

- Compare initial POS entry with 0, 30 and 500 parked carts. The initial path
  must issue a count without materializing parked payloads; the panel should
  fetch at most 30 rows per page, with correct count after resume and deletion.
- Repeat owner/cashier switching with a large image directory. The first image
  store access may perform recovery; subsequent sessions must reuse it. Import
  and replace an image, then verify the referenced files after restart.
- Scan 100 known products, repeated codes, unknown codes, a stock limit and a
  measured product. Count durable units, verify the queue error on overflow,
  and check recovery after a simulated write failure. Do not expect an OS
  scanner or native audio to be tested by a widget test.
- Compare median and p95 scan-to-persist latency with 20, 100 and 500 cart
  lines in profile/release mode on Windows and Linux. Record RSS after repeated
  sessions. These are suggested workloads, not measured targets or guarantees.
