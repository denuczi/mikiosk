# ADR 0003 — Recoverable catalog deletion

Status: Accepted for catalog milestone 1A.5

## Context

A retail user needs to remove discontinued products and obsolete categories without erasing sale history or creating orphaned catalog references. Data loss is particularly costly in an offline-only deployment.

## Decision

Use soft deletion with `deleted_at` and optimistic concurrency via `row_version`. Product and barcode writes are atomic. Deleting a category never cascades into deleting products; instead the operator must explicitly approve unassigning linked products. This updates their row versions and preserves their identities. All undo operations verify state inside SQLite transactions. Archival views are separate from current catalog views. No permanent purge action exists until accounting, backups, data retention, and synchronization requirements have been defined.

## Consequences

Archived records consume storage and category names can be reused after archive, so category restoration may be blocked by an active name collision. Restoring a product may fail when its prior barcode has been reused; the UI offers explicit restoration without that barcode. The read API remains intentionally simple but will require SQL pagination for very large catalogs. Distinguish soft-deleted from merely inactive products.
