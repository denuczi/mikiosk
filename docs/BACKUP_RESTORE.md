# Backup, restore and factory reset

Mikiosk stores business data in SQLite, application preferences in JSON and managed product images in application support storage. Store logos are part of SQLite. Backup files (`.mikiosk-backup`) preserve the complete database, including committed WAL changes, plus preferences and referenced product images. The version-1 format is a bounded JSON manifest followed by streamed file bytes, with SHA-256 for each payload. It is not encrypted or authenticated; only restore backups you trust. Store exported backups outside app storage and ideally on another device.

Settings → Backup and restore: create a backup, or select a backup to restore. First-run setup also offers restore. A backup is published only after read-back verification. Existing files are not overwritten. Restore validates the file, exact supported schema, schema objects, SQLite integrity and foreign keys, preferences and image references, then creates a verified preventive backup in `recovery-backups`. The user must close and reopen Mikiosk to activate the new data. The control database commits one selected storage generation; startup removes obsolete managed generations before opening business repositories. The old database is not overwritten while open. Concurrent current-version instances are blocked by an OS file lock. Pending checkout/refund operations must be resolved first. External older versions and direct database editors are not covered by this lock.

Factory reset requires two dialogs and the localized phrase (case sensitive; surrounding whitespace is ignored) (`ELIMINAR TODO`, `DELETE EVERYTHING`, `EXCLUIR TUDO`). Reset selects an empty database and purges previous managed data, preferences, images and internal recovery backups on the next launch. Exported documents, external backups and legacy data outside the current application-support directory are not deleted. This is logical deletion, not secure erasure of storage media. Do not downgrade to versions that predate the storage-generation mechanism: they do not understand the selected generation.

Schema v27 accepts v27 backups and compatible v23/v24/v25/v26 backups. The v27 upgrade adds reporting and catalog indexes without changing commercial rows. Older compatible backups are validated against their original schema, then upgraded in the staged copy before selection. Historical commercial attribution is included in v25 and later backups; the independent access-control database is excluded. Other schema versions remain incompatible. A damaged live database that cannot be read or backed up requires manual recovery; the restore operation fails closed. Unsaved in-memory carts are not persisted by backup; save them before exporting. No scheduled backups, encryption or cloud sync are included. Limits: 16 GiB payload, 16 MiB manifest, 5 MiB per image, 1 MiB preferences. Multiple temporary copies require free space. Full filesystem power-loss durability and native Linux/Windows end-to-end testing remain to be verified. Never remove the control database independently of the active data directory.

The maintenance dialogs distinguish work, completion, failure and shutdown. Reset never creates an automatic backup. After a replacement has been successfully staged, the close action attempts to close Drift for up to five seconds, then exits the process even if the executor has not responded. This does not rerun backup, restore or reset. Reopen Mikiosk manually to activate the selected generation. Native shutdown behavior still requires desktop testing.

## Local access protection

Commercial backups do not contain `access-control.sqlite` or
`access-installation.id`. Restore and factory reset preserve the local owner,
cashiers and access settings; they do not recover old credentials or disable
protection. On a new installation, restoring a commercial backup does not
transfer authentication identities. Configure protection separately. Keep the
owner recovery key outside the device. After enabling protection, do not use an
older executable that does not enforce local access.
