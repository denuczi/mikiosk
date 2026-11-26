# Local access — stage 20A foundation

This stage is intentionally dormant. No workspace authentication gate, session,
commercial authorization, or settings UI is installed. Existing shops continue
unchanged. Do not expose enrollment before completing the release gates below.

## Security model and contracts

- The owner uses a password (8–128 Unicode code points, bounded to 256 UTF-16
  code units); cashiers use 6–8 ASCII digits. Common sequential or repeated
  PINs are rejected. The owner minimum of eight is a usability tradeoff for
  local operational access, not NIST single-factor password compliance. Longer
  unique passwords are recommended. A common/compromised password blocklist is deferred.
- `cryptography: 2.9.0` provides Argon2id (19,456 KiB, 2 iterations, 1 lane,
  16-byte random salt, 32-byte verifier). Credential version 1 maps to these
  fixed parameters. Unknown versions and malformed verifiers are rejected.
  One KDF operation per service is allowed at a time, in a separate isolate.
- Recovery uses 16 secure random bytes encoded in canonical unpadded Base32.
  The database retains only a SHA-256 verifier. This is appropriate for a
  uniformly random 128-bit secret, not for passwords or PINs. The owner must
  store the key outside the device and confirm the replacement before rotating.
  Explicit clipboard copying is supported; the OS clipboard/history may retain
  the secret. Copying does not confirm that the owner stored the key safely.
- Attempts are charged in SQLite before verification (including a crash during
  KDF). At 5/10/15/20 consecutive attempts, the delay is 30/120/300/900 seconds
  after each failure. Owner password and recovery key have independent scopes.
  The persistent wall-clock high-water mark rejects backward clock movement
  until corrected; forward clock manipulation and file tampering by an OS user
  are outside this guarantee. No trusted offline clock is assumed.
- Owner enrollment, recovery, and credential changes are transactional, including
  the operational audit event and credential epoch. The epoch is available for
  future session invalidation; no live session enforcement exists yet.
- Administration requires current owner credentials, not a caller-supplied role.
  Deactivated cashiers cannot authenticate. At most 100 profiles (including
  inactive ones) are supported; no profile deletion is implemented.
- Secrets are not logged or put in ordinary preferences. Dart strings and
  runtime-managed memory cannot be guaranteed to be securely erased.

## Persistence

Use `LocalAccessService` only under the existing OS process lock, with one
instance in the main isolate for the storage root. Its independent SQLite file
is `access-control.sqlite` in the root returned by `resolveStorageRoot()`, never
inside a business generation. The service uses explicit exclusive creation and
opens an existing file without creating a replacement. A missing, invalid or
unsupported existing store must surface as an error. Do not catch it and fall
back to unrestricted access. A failed initial creation can leave an incomplete
file; preserve it and diagnose rather than automatically deleting it.

Existing business backup generation/snapshot code uses an allowlist (database,
preferences and referenced images). The new file is excluded; business restore
and generation cleanup do not replace it. A new machine needs a separately
configured owner. A stolen unencrypted commercial backup still exposes data.
No portable credential transfer, encryption at rest, device pepper, or secure
storage plugin is implemented.

## Release gates for subsequent stages

1. Define a persistent installation marker outside business generations and an
   explicit startup state machine. Missing expected security data must lock the
   application. A complete deletion of all control files by an OS administrator
   cannot be detected reliably without an external trust anchor. Specify reset,
   disable/re-enable, migration to a new PC and damaged-file recovery before UI.
2. Integrate access gate ahead of WorkspaceShell, session lifecycle, credential
   epoch checks, screen/dialog disposal, reauthentication, and safe switching.
3. Enforce all reads/writes, including alternate sale details and exports,
   manual discounts, saved carts, payments and existing transaction recovery.
   Never treat `OperatorProfile` or the policy helper as proof of a session.
4. Bind one-time owner approvals to exact commercial requests and persist their
   consumption/attribution in the business transaction; preserve idempotency.
5. Validate backup/reset and interrupted operations; measure KDF cost and RAM on
   Windows and Linux. Confirm native packaging and accessibility. Review OS
   directory permissions and a bounded audit-retention policy.
6. Do not activate security until all above checks and tests are passing.

This is operational access control, not protection against a privileged OS
user, a modified executable, or direct edits of SQLite. No master key exists.
If both owner credentials are lost, there is no authenticated recovery. Existing
commercial backups can be restored separately; this does not authenticate the
former owner.

## Verification

Resolve the pinned dependency with `flutter pub get` and retain the generated
`pubspec.lock`; CI enforces it. Run `dart format lib/features/access
test/features/access`, `flutter analyze --no-pub`, `flutter test --no-pub
test/features/access`, then the full test suite and existing quality scripts.
The Argon2id test vector uses an independently computed Argon2id v19 reference.

## Stage 20B: isolated graphical access preview

The graphical flows are implemented but **not** mounted by `main.dart`,
`StoreEntryScreen`, or `WorkspaceShell`. Commercial access is not enforced yet.
Use the dedicated development entry point only with invented test credentials:

```sh
flutter run -d linux -t tool/access_preview.dart
```

It creates a unique temporary directory and a real independent access database,
never resolving the commercial storage root. A new run starts from enrollment;
closing the window or terminating the process may leave a temporary directory
named `mikiosk-access-preview-*`. Normal widget disposal waits for pending
credential work, closes the handle and attempts to remove that directory. Do
not enter actual credentials. The normal application is unchanged.

The preview reuses `PosPalette`, the brand asset and generated ES/EN/PT
localizations. Its toolbar switches the language and theme for visual QA. It
supports owner enrollment with explicit recovery-key acknowledgement, profile
selection, password/PIN entry (physical or on-screen numeric keyboard), owner
recovery, adding and deactivating cashiers, resetting PINs, changing the owner
password, and replacing the recovery key. Deactivated profiles remain visible
only in the owner administration view. Credential mutations require the current
owner password and deliberately lock the preview after success. Recovery also
requires a fresh sign-in. There is no unrestricted emergency access.

`AccessController` owns in-memory identity, credential epoch and a five-minute
idle timer. It serializes requests and invalidates pending authentication
results when locked or disposed. It reloads persisted state before commands
and clears stale sessions. `AccessScreen` observes input with a single keyboard
handler and pointer listener; both its listener and all form controllers are
removed on disposal. The preview's idle policy is not yet a business-operation
coordinator: no sales, payments, drafts or commercial dialogs are attached.

A persistent installation marker, fail-closed production startup, optional
security activation, commercial permissions, approvals, backup/reset handling,
and transaction-aware idle locking remain release gates. Do not wire the
preview into the normal workspace or distribute it as an access-control feature
until those gates are complete. No business schema changes or additional
packages are necessary for this preview.

Run `flutter gen-l10n`, `dart format lib/features/access test/features/access
 tool/access_preview.dart`, `flutter analyze --no-pub` and `flutter test --no-pub
 test/features/access` before manual QA. Validate setup, recovery, lock, role
switching, failed credentials, PIN reset, deactivation, both themes, three
locales, window resizing, and keyboard/touch interaction. The tests exercise
real temporary access databases; they never open the commercial store.

## Stage 20C — Commercial enforcement (not enabled in production)

Commercial repositories require an explicit `CommercialAccess` scope. The
composition root still selects `unprotected()` for existing installations until
20D/20E. A session scope captures one identity and generation; it must never be
reused for another operator. The final access gate must discard the workspace,
its dialogs, providers and caches when changing identity, and coordinate locking
with in-flight commercial operations. A locked scope denies all commercial
operations. Bootstrap store configuration reads remain intentionally available.

Cashiers retain selling, product lookup, saved carts, configured promotions and
taxes, customer registration and payment, operational history, receipts, drawer
opening/closing, and reconciliation of previously persisted checkouts/returns.
They cannot initiate manual discounts, refunds/voids, manual drawer movements
or manual customer debts until scoped owner approval is introduced in 20D.
Existing discounted drafts can be edited or have their manual discounts removed;
starting a new discounted checkout is denied. A cashier draft save validates
new/changed prices against the catalog and existing captured prices against the
previous persisted draft; it does not reprice unchanged lines on every scan.
This adds one indexed draft read and batched reads only for new/repriced lines.

Cashier catalog and sales projections omit acquisition costs. Original costs
remain in authoritative SQLite snapshots and are used by checkout and restocking.
The return plan's public comparison token omits costs; persisted return signatures
retain their existing format and continue to be checked during recovery. Reporting,
bulk exports, catalog administration, supplier purchases, expenses, backup and
reset controls are reserved for the owner. Single receipts and individual customer
account documents remain available for operational use. Customer archiving is
owner-only. Navigation and UI restrictions complement repository guards; they
are not the authorization boundary.

This is in-process authorization, not protection against arbitrary Dart execution,
OS administrators, direct SQL or copies of unencrypted commercial data. The
final integration must guard bootstrap/storage maintenance entry points, dispose
old session providers, drain or safely reconcile pending writes, and bind
approvals and audit attribution to immutable commercial requests. Operations
already admitted before a lock can finish; 20E must serialize session transitions
with commercial transactions. No security state or commercial schema migration
is introduced in 20C. No production activation until all of these conditions
and the regression suite pass on supported platforms.


## Stage 20D — Operation approvals and historical attribution

Production access remains dormant until 20E. The workspace must override both
`commercialAccessProvider` and `ownerApprovalControllerProvider` with the same
live controller/session. The controller caches a capability per generation;
locking, switching, credential mutations and disposal revoke it. A cashier never
receives the owner role. A fresh owner password check uses the same rate-limited
Argon2id verifier as login. The result is an opaque process-local, single-use
approval bound to the exact scope, action and canonical request, expiring after
120 seconds of monotonic elapsed time. A failed SQL write burns the approval;
a new approval is required to retry an uncommitted operation. No approval or
credential is stored in preferences or exported.

- Refund/cancellation previews are read-only and available to operational users.
  Approval is required at preparation, before any money is handed out. Exact
  return plan, selection signature, attempt ID, currency, total and reason are
  bound. The historical full-cost signature stays unchanged. Retries of the
  same persisted attempt do not need another approval. Confirmation and
  finalization retain their existing separate durable transitions.
- Manual cash movement and customer debt bind the exact session/customer
  revision, amount, currency, direction and note. Repayments, opening and closing
  cash, automatic promotions and ordinary sales do not require approval.
- Manual discounts in drafts are **proposals**, not an authorization or a sale.
  Prices remain validated by 20C. The final checkout quote (including every
  operational line, discount, currency, customer/credit and initial tender
  plan) is independently rebuilt. A cashier must obtain approval before stock
  is reserved or any money is collected; direct `finalize` is also guarded.
  Existing pending attempts already passed the admission boundary and are
  recoverable without another approval, including replacement of unpaid tenders.
  A change to the draft/quote before admission requires a new approval.

Commercial schema v25 adds `commercial_audit_events`, an append-only table
with a unique event/resource key, historical operator ID/name/role and optional
approver ID/name. No credentials or customer notes are duplicated in the audit
rows. Legacy transactions remain unattributed. Audit rows commit or roll back
with business writes, including checkout start, tender confirmation, replacement,
completion/abandonment; return preparation/confirmation/completion/abandonment;
manual cash movement and drawer open/close; manual debt/repayment; bulk catalog
operations and purchase receipt. Sale detail displays the recorded finalizer.
Other audit rows are persisted for later historical views; no separate audit
browser or permission-customization system is shipped. Replacement attempts
retain the original approval via the existing `replaces_id` chain. Recovery
records the operator completing the operation without rewriting earlier events.

Commercial backups include v25 and later audit rows but not `access-control.sqlite`.
Validated v23, v24 and v25 backups can be upgraded on the staged copy. Earlier
backups contain no attribution rows; they cannot restore retired credentials.
A restore rolls back commercial history including attribution to the backup
point, not the independent security state. There is no automatic audit purge;
retention and privacy handling must be reviewed before public activation.

The final integration must still coordinate idle locking, pending commercial
writes, navigation/dialog disposal, installation marker, backup/reset policy,
and credential epoch invalidation across the application. Do not enable
production access until all 20E release gates pass. No claim is made against
OS administrators, arbitrary in-process code or direct SQLite tampering.

## Stage 20E — Application integration (release candidate)

The normal `main.dart` opens the independent access installation under the
existing process lock. The commercial workspace is no longer mounted while
access is locked or unavailable. Existing stores start unprotected unless
access was explicitly configured. The **Users and security** entry in Settings
opens setup or owner administration. Setup requires the recovery key to be
saved before committing. A protected owner can change the password, replace
recovery keys, add/reset/deactivate cashiers, configure a 1/5/10/15/30 minute
idle timeout, or disable protection after verifying the current password.
Disabling keeps profiles and credentials; enabling again requires owner login
and password verification. Credential mutations require a new login. The
password minimum remains eight characters; cashier PIN policy is unchanged.

The installation's security schema upgrades from version 1 to version 2 in an
independent transaction, retaining credential digests and security events.
Commercial schema v26 adds an insert guard to prevent replacement of audit
events even with recursive triggers disabled. `access-installation.id` records the installation
identity and is not included in commercial backups. If the marker exists but
its database is missing, mismatched or unreadable, bootstrap fails closed.
A completed temporary marker can be published after an interrupted startup;
an inconsistent or corrupt marker requires preserving the files for diagnosis.
A person able to remove or alter *all* installation state remains outside the
threat model. This is not disk encryption, anti-tamper protection or forensic
logging. Review OS filesystem permissions separately.

`AccessApplication` owns the commercial database and authentication service for
its lifetime, and creates a new root `ProviderScope` and GoRouter when switching
between a commercial session and access screens. An authenticated scope or
legacy scope captured by a previous workspace is revoked. Authentication,
approvals and policy share the same controller. The desktop rail contains an
operator menu; narrow layouts place it above the workspace. Owner-only account
management is not mounted for cashiers.

Manual transitions drain the persisted draft write queue and refuse to switch
from a workspace with a live checkout/modal. An idle transition drains draft
writes and passes a commercial database transaction boundary before revoking
access, then discards the workspace/navigation tree. An already admitted
transaction can finish under the original actor; recoverable checkout/return
attempts remain in SQLite. Unconfirmed edits in other open forms may be lost on
idle lock. Backup/restore/reset progress is an explicit exception: the automatic
lock waits until the maintenance dialog ends (or the process terminates); an
expired idle request is retried when maintenance releases. This exception is
necessary because storage replacement is staged outside Drift. Verify that the
native file picker, printing and external-document operations cannot expose
privileged application state after locking. These platform scenarios and the
complete pending-operation/lock matrix still require runtime QA.

Backups contain commercial data and audit records, not credentials or access
settings. Restore and factory reset retain the independent access installation
(including disabled profiles and the owner password). After reset the owner
must authenticate to configure or restore a store; a cashier cannot initialize
one. A fresh installation restoring a commercial backup may configure a new
owner. No downgrade to a version predating access enforcement is supported for
protected installations: older binaries do not honor the access gate.

Release gate: analyze, full tests, actual Windows/Linux packages, backup and
restore, accessibility and UI layout, suspend/resume, native print/file picker,
lock during split tender and pending returns, wrong-password/recovery, and
memory/latency benchmarks. Do not claim public-release readiness solely from
static checks. Test activation with disposable data before using real credentials.

### Stage 20 audit hardening

Idle expiry is checked before renewing activity and on application resume,
using both monotonic elapsed time and UTC elapsed time. A forward clock jump
may conservatively lock a session. Authentication, PIN and recovery fields
reject oversized or invalid edits instead of silently truncating secrets.
Queued privileged writes recheck the captured scope inside their transaction.
Document exports and native printing check the captured scope again before
writing or submitting bytes. Already submitted native jobs cannot be recalled.
The v26 audit insert guard preserves old event rows, even when SQLite recursive
triggers are disabled; restoring older commercial backups still rolls back
commercial history, not security credentials.
