# ADR 0001: Offline-first modular monolith

Status: Accepted (foundation implementation, 2026-11-21)

## Context

Small retail stores must remain operational without a network connection.
Financial history, stock movements, and cash ledgers require atomic writes.
A future paid synchronization service must not restrict local use.

## Decision

- Flutter UI with feature-scoped domain/data/presentation layers.
- Domain code does not depend on Flutter or Drift.
- Drift/SQLite owns local transactions; features access persistence through repositories.
- Monetary values use exact signed-64-bit minor units and explicit currency precision.
- Country Packs are versioned; unknown schemas and unaudited fiscal modes fail closed.
- Generated schema upgrades must be explicitly implemented and migration-tested.
- Each app installation has one store profile; the first profile has a unique slot.
- UUIDv7 will identify records that may be synchronized in later versions.
- Every local feature remains available without a license or account.

## Known limitations

- In phase 0, only the generic, non-fiscal, no-tax pack is recognized.
- No POS, backup/restore, fiscal authorization, import, or sync has been implemented.
- New schema migration scenarios have not yet been created (schema version 1 only).
- Windows runner and pinned transitive lockfile must be generated with Flutter SDK.

## Risks and follow-up work

- Store backups must use SQLite's safe backup mechanisms, not raw file copying
  while writes are active.
- Outbox records must commit in the same transaction as the local business event.
  Network sending and fiscal provider calls must happen only after commit.
- Financial data must never be mutated destructively to reverse a completed sale.
- Region-specific tax and fiscal definitions need compliance validation before sale.
