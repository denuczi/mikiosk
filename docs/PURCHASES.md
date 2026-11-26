# Suppliers and received purchases — stage 18A

## Scope

The Purchases workspace contains supplier management and a separate received-purchase history. Create, edit, archive or restore a supplier; enter a supplier document reference and contact details as optional text. Select existing catalog products by name/barcode through a paged search, enter exact quantities and unit acquisition costs, and confirm physical receipt. Inactive (but not archived) products may be received. Each product appears once in a receipt; selecting it again edits its line.

Receipt recording is not a supplier payment, payable, purchase order, or tax document. It affects stock and optionally the catalog acquisition cost only. No cash movement or expense is created. Existing expense records must not be mistaken for payment against a procurement receipt. The next stage must define supplier balances, payment allocation, cash integration, orders, partial receipt, returns and compensating corrections. Do not delete committed purchases to correct them. The optional document reference is not unique; a single supplier document can have multiple physical receipts. There is no automatic recovery of unconfirmed in-memory purchase forms.

## Cost policy

The default leaves catalog cost unchanged. The explicit switch sets the last acquisition unit cost for each received product; the existing cost-history trigger records actual changes. No weighted-average or FIFO accounting is claimed. Neither selling prices nor prior sales or cost snapshots are updated. Quantities use existing unit precision; multiplication uses BigInt and half-up rounding per line, then bounded Money addition. Unit cost is the acquisition cost entered by the operator; no input-tax or landed-cost allocation is inferred.

## Integrity

A transaction verifies the current currency epoch, pending checkout/return state, supplier version and active status, product revision, unit, currency precision and stock limit. It inserts an immutable receipt, updates the existing catalog, links the automatic inventory movement and its receipt metadata, and stores historical line snapshots. A duplicate receipt ID is rejected before stock changes. No automatic retry occurs after an uncertain result; check history before starting a new receipt. If any line fails, the entire transaction rolls back. Stock, reserved stock and selling price guards remain active. Existing purchase history keeps historical supplier names, product names, units, costs and currencies even after catalog edits or currency conversion. The reference and receipt ID appear in inventory movement details.

## Storage and limits

Schema v24 adds three explicit SQL tables, indexes and immutable-history guards, without rebuilding v23 inventory or regenerating Drift tables. v23 backup restoration validates the original schema and payload hashes, then upgrades only the staged copy before selection; other schema versions remain rejected. Supplier lists and history are fetched in pages of 30 rows. Product selection uses existing paged catalog provider. A purchase is limited to 100 distinct products. No new dependencies or external services.

## Acceptance

- Create/edit/archive/restore suppliers and verify persisted data after restart.
- Receive two products, including a measured unit; check stock and inventory history.
- Enable and disable acquisition cost updates; verify price and past sales unchanged.
- Submit a stale product or archived supplier and verify that no partial receipt survives.
- Attempt duplicate submission and verify no additional stock movement.
- Test maximum stock and monetary amounts and multiple currencies/precision.
- Back up v23 and restore into v24, then back up and restore v24 with purchase history.
- Verify supplier and purchase views on compact and wide windows, both themes and ES/EN/PT.
- Confirm no cash or customer ledger movement on receipt and no network calls.
- Verify Flutter analyze, specific tests, full suite and actual desktop operation before release.
