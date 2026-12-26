# Login landing screen and educational accounts

Role: spec
Status: active
Source of truth: this file for educational onboarding, transfer and delivery sequencing
Supersedes: the classroom-only proposal at a7b5e414
Last updated: 2026-12-25

The owner clarified that a student may enrol under a teacher's verified email
or with an educational email and later move to a personal account. The first
implementation is an opt-in local experiment. No live accounts are authorised.
Operating instructions and limitations (`supabase/pilot/README.md`).
Design reference, and how the game differs from it
(`docs/design/graphical_language/login_landing/README.md`).

## 1. Player experience

In an enabled Game build, start at sign-in. Offer class code, username and
password, or email and password. Guest play reaches the last board in one
action even during an outage. A fresh installation starts in Play 2D.
The Designer and normal builds retain current startup. Sign-out returns to
the landing screen. Keyboard navigation, Enter, readable errors, password
clearing, portrait scrolling, 44-unit targets and 700 × 480 support are
acceptance requirements. Input must never reach gameplay behind the form.

| Entry | Eligibility | Recovery |
| --- | --- | --- |
| Join class | Teacher-created code, open registration, capacity, unique class username | Teacher can issue a short-lived reset ticket. Before real pupils it also needs the pupil's own recovery code |
| Educational email | Exact approved domain and mailbox proof | Student uses the verified mailbox |
| Teacher | Verified email plus operator approval | Verified mailbox |
| Direct personal registration | Disabled, including direct API registration | None |
| Guest | Always available | No profile, recording or upload |

A teacher verifies one mailbox and receives administrative access to assigned
classes. Students never share that login or password. Teacher-operated classrooms
allow students without email to register. The pilot also requires an approved
domain for teachers. An operator must explicitly approve any exception before
a future release. Check educational eligibility at registration. Graduation
does not by itself delete an email account.

## 2. Ownership and recovery

Keep one Tet4D player UUID for the lifetime of the account. The current pilot
uses the Auth UUID as its initial value. Conversion keeps both identifiers.
A provider migration may change the external subject only. Store registration origin,
current recovery authority, membership and suspension independently. A learner
can have one current class in V1. Username uniqueness is case-insensitive
within that class. Do not copy history, progress or credentials to a second user.

| Transition | Required result |
| --- | --- |
| Classroom → personal | Confirm current password and new mailbox, preserve class login until expiry, cancel outstanding teacher reset rights |
| Educational → personal | Same proof, retire the school mailbox for login and recovery |
| Active class → expired | End classroom gameplay access. Allow an unconverted learner to sign in only for conversion during grace |
| Grace → personal | Restore ordinary use through email with the same UUID |
| Grace → 90 days elapsed | Deny conversion, remove the unclaimed account and dependent data |
| Converted class expires | Preserve personal login, membership history and progress |
| Teacher closes registration | Prevent new members only |

The provisional 90 days needs school confirmation. Remind students 30 days
before expiry and before losing institutional mailbox access. Define a manual
recovery procedure for a lost school mailbox. Never infer identity from a
matching name. A teacher must never receive student recovery email addresses,
passwords, demographics or administrative keys. A ticket authorises a password
replacement only, expires after ten minutes and is single-use. The current
pilot trusts the issuing teacher until conversion. A teacher can redeem their own
ticket and then convert the account to their own mailbox. Before real pupils a
reset must also need a recovery code that only the pupil holds. Conversion keeps
the current password, so one that a teacher knows still works until the class
ends. Conversion must set a new password. The
[activation plan](backend_activation_plan.md) schedules both.

## 3. Server contract

### 3.1 Target architecture and scope

Keep Supabase as the first implementation. Target portability between managed
and self-hosted PostgreSQL and between identity services. Keep transactions,
constraints and row security. Supporting arbitrary database engines is outside
this release. Use one deployable application with internal modules. Do not
require a second production service or a new framework.

Godot calls a configurable Tet4D HTTPS endpoint under /v1. One client module
owns transport and session handling. Screens and offline storage use Tet4D
types. Publish a versioned OpenAPI contract covering class entry, verification,
sign-in, renewal where allowed, sign-out, recovery, conversion, teacher actions,
upload preferences, history, totals, summary and deletion. Specify payloads,
stable error codes, retry safety, idempotency keys and version compatibility.
Treat session tokens as opaque. No client parsing of provider claims, table
names, RPC names, vendor errors or provider-specific configuration in this path.
Keep the ordinary build unchanged until its separate cutover is approved.

The application owns the rules in sections 1, 2 and 4. Define narrow interfaces
for credential and session verification, account transactions, history storage,
mail delivery and scheduled work. Keep SQL enforcing atomic rules such as seat
allocation. Expose one atomic command per transition instead of generic CRUD.
For external calls, persist pending state and retry or reconcile failures.
Keep provider SDKs, Auth schema references, role setup, token validation details,
PostgREST and extension-specific validation inside adapters and their migrations.
Require equivalent payload validation on every backend.

Map each verified (issuer, subject) uniquely to a player UUID. Resolve ownership
server-side on every protected request. Reject missing, revoked or ambiguous
bindings. Never link by email or accept a caller-supplied owner as authority.
Reference the player table from memberships, history, preferences and progress.
Backfill existing UUIDs unchanged before replacing Auth foreign keys, deletion
cascades and policies. Verify isolation and explicit account erasure before
retiring old links. Provider unlinking alone must never delete gameplay data.

### 3.2 Current Supabase implementation

The portable backend (`docs/architecture/portable_backend.md`) now implements 3.1
for the pilot, with Supabase as its first provider. A new account has a Tet4D
player UUID that is unrelated to its Auth UUID. Backfilled accounts keep theirs.
The isolated pilot retains a random internal Auth address throughout.
Verified login aliases live in the private tet4d schema. This avoids
requiring a message to an undeliverable old address. Auth handles passwords.
An operator-only table of held codes substitutes for mail. No real addresses.
The backend validates a bearer with Auth before using its subject or session.
Only the backend calls the privileged command RPC. The database enforces
eligibility, class limits under a row lock, conversion, recovery, ownership,
revocation and upload policy. Direct email changes are forbidden. Auth alone
cannot grant history access. Recheck account state at every protected endpoint,
including deletion. Verify all of this with the actual local Auth service
before promoting the overlay into an ordinary migration.

Before release, disable public signup, enforce matching password policies,
provide transactional registration retries and orphan reconciliation,
exercise interrupted resets, and verify rate limits with 60 students behind
one address. Keep request bodies, passwords and codes out of logs. Test
duplicate requests, concurrent final seats, stale JWTs, direct Auth changes,
failed email delivery, replayed codes and cancellation during conversion.

## 4. Local identity and progress

Shared computers always start unselected. No saved sessions, prior-player
picker, named local imports or cached username. Select a profile by owner
before accepting the session. Reuse it after conversion. Ignore stale replies
after guest or account changes. The pilot signs out after 15 minutes of inactivity. Verify this and establish a
device cleanup policy before shared deployment. Personal devices may later
offer Keychain persistence on macOS, off by default.

Registered pilot accounts default to future uploads with a visible opt-out.
Persist that choice on the server across devices. Do not retroactively send
excluded records. The initial cross-device summary counts uploaded play
records and their highest level. It excludes short totals. It does not resume a
board or restore unlocks. Specify and test a versioned progression record for
unlocks and achievements before claiming full restoration. Preserve the
existing immutable history format and separate research enrolment.

## 5. Delivery and evidence

The [activation plan](backend_activation_plan.md) owns the order of work. Its first
pilot is one class using class codes. Educational email and conversion are kept,
switched off by feature flags, and activated in a later stage before that class
reaches its conversion deadline. The release gates below remain in force.

### Portability work before pilot promotion

P0 to P3 are implemented and rehearsed locally with synthetic accounts.
Evidence, procedure and limits (`docs/architecture/portable_backend.md`).
Progression, reminders and a real provider remain outside that evidence.

1. **P0.** Capture current gateway and history (`docs/architecture/game_history_sync.md`)
   behaviour as black-box tests. Freeze the v1 contract and example requests.
2. **P1.** Introduce player bindings and the Supabase adapters. Route the
   pilot through v1. Block direct provider paths that bypass policy. Add a CI
   check for vendor dependencies outside adapters in the migrated code.
3. **P2.** Run the same suite against local Supabase and plain PostgreSQL
   with a test identity issuer and fake mail. Change issuer and subject for
   the same player. Use the same Godot build with only endpoint configuration
   changed. Verify both conversions, teacher revocation, expired sessions,
   cross-player denial, registration races, idempotent retries, history conflicts,
   upload opt-out, deletion and guest offline play. A test issuer proves the
   interface only. Require real integration tests for any replacement provider.
4. **P3.** Rehearse export, import and rollback using disposable synthetic data.
   Document a versioned manifest, schema version, file checksums and row counts.
   Preserve UUIDs, verified aliases, roles, memberships, deadlines, preferences,
   record keys, exact submitted bytes and receipts, daily revisions, tombstones
   and any implemented progression. Keep research data separate. Exclude secrets,
   passwords, sessions and live tickets. Protect identity exports separately.
   Pre-provision verified bindings or require identity proof and credential
   reset, including a tested no-mailbox recovery path for classroom users.
   Never restore teacher rights after conversion.

Freeze writes and scheduled jobs, snapshot the source, then import into an
empty target. Compare counts and checksums, check for orphan rows, and replay
owner summaries, denied reads and deleted-record retries. Invalidate old
sessions and tickets. Require fresh login. Keep the target closed to ordinary
writes until checks pass. On failure restore routing and jobs to the unchanged
source. After target writes begin, require tested reverse reconciliation before
switching back. Record evidence and update the history authority before cutover.

### Existing pilot stages

| Stage | Local implementation | Remaining acceptance |
| --- | --- | --- |
| A0 | Portable backend, tested with real local Supabase Auth and sessions | Real email and a hosted project |
| A1 | Domain, teacher, membership and recovery model | Promotion from overlay to ordinary migrations |
| A2 | Classroom and verified synthetic email registration | Real sender. Delivery failures and retries are tested with a test sender |
| A3 | Tickets, transfer, grace and maintenance function | Scheduler, reminders, audit, operator recovery and retention approval |
| A4 | Separate local store, guest isolation, no Keychain | Idle timeout, full shared-device and offline tests |
| A5 | Owner summary and upload preference | Cross-installation tests and progression restoration |
| A6 | Functional Godot landing and account forms | Visual review, accessibility, tablet and packaged Windows checks |
| A7 | Teacher creation, class closure and ticket controls | Code rotation, extensions, teacher succession and operator tooling |
| A8 | Blocked | Production and school approval |

Use a disposable local stack and synthetic users. Verify the two transfer
routes on two installations, guest after sign-out, no other player's data,
old teacher ticket rejection, expiry at both boundaries, loss of connectivity,
one class of 30 simultaneous registrations and a second class sharing its IP.
Run the repository verifier and Godot tests separately. Roll back by disabling
the pilot on client and server and discarding the disposable stack. Do not
apply the overlay to a populated project, except the one that the owner approved
in `docs/plans/backend_activation_plan.md`.

## 6. Gate before real players

- [ ] Approve purpose, lawful basis, child safeguards, privacy notice, retention,
      access, export and deletion with the school and appropriate advisers.
- [ ] Approve optional `age_at_enrolment` in completed years at classroom
      registration, for educational evaluation. This replaces the earlier
      month/year decision. Never ask for a birthday, birth month or birth year.
      Registration works without it, and it is never a credential. Collect no
      handedness or gender. No research participation by default.
- [ ] Confirm the grace period, audit teacher actions, test backup, key rotation,
      account deletion and recovery with a named operator.
- [x] Attach P0–P3 evidence including the rollback rehearsal, local and synthetic:
      portable backend (`docs/architecture/portable_backend.md`).
- [ ] Provide an isolated production project and approved email transport.
      Complete the acceptance work above and update the history authority.
- [ ] Approve the release separately. No public personal signup, leaderboard,
      concurrent classroom memberships or teacher access to individual histories.

Branch record: claude/login-landing-plan continues a7b5e414 toward master for
educational onboarding and transfer. Keep the synthetic work isolated from
live checkouts until integration review. Retire only after acceptance.
