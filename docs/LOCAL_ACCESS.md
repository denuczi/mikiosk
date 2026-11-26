# Local access — stage 20A foundation

This stage is intentionally dormant. No workspace authentication gate, session,
commercial authorization, or settings UI is installed. Existing shops continue
unchanged. Do not expose enrollment before completing the release gates below.

## Security model and contracts

- The owner uses a passphrase (15–128 Unicode code points, bounded to 256 UTF-16
  code units); cashiers use 6–8 ASCII digits. Common sequential or repeated
  PINs are rejected. A broader common/compromised password blocklist is deferred.
- `cryptography: 2.9.0` provides Argon2id (19,456 KiB, 2 iterations, 1 lane,
  16-byte random salt, 32-byte verifier). Credential version 1 maps to these
  fixed parameters. Unknown versions and malformed verifiers are rejected.
  One KDF operation per service is allowed at a time, in a separate isolate.
- Recovery uses 16 secure random bytes encoded in canonical unpadded Base32.
  The database retains only a SHA-256 verifier. This is appropriate for a
  uniformly random 128-bit secret, not for passwords or PINs. The owner must
  store the key outside the device and confirm the replacement before rotating.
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
