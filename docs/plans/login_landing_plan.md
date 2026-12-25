# Login landing screen and educational accounts

Role: spec
Status: active
Source of truth: this file for educational onboarding, transfer and delivery sequencing
Supersedes: the classroom-only proposal at a7b5e414
Last updated: 2026-12-25

The owner clarified that a student may enrol under a teacher's verified email
or with an educational email and later move to a personal account. The first
implementation is an opt-in local experiment. No live accounts are authorised.
[Operating instructions and limitations](../../supabase/pilot/README.md).
[Design reference](https://claude.ai/artifact/T3Mk8EYbTmaAPmRLaNRpXW).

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
| Join class | Teacher-created code, open registration, capacity, unique class username | Teacher can issue a short-lived reset ticket |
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

Keep one Auth UUID for the lifetime of the account. Store registration origin,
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
pilot trusts the issuing teacher until conversion. Resolve the risk of a
teacher redeeming their own ticket before deployment.

## 3. Server contract

The isolated pilot retains a random internal Auth address throughout.
Verified login aliases live in the private school schema. This avoids
requiring a message to an undeliverable old address. Auth handles passwords.
An operator-only synthetic inbox substitutes for mail. No real addresses.
The gateway validates a bearer with Auth before using its subject or session.
Only the gateway calls the privileged command RPC. The database enforces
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

| Stage | Local implementation | Remaining acceptance |
| --- | --- | --- |
| A0 | Local-only gateway and disposable schema | Real Supabase Auth, email and session probes |
| A1 | Domain, teacher, membership and recovery model | Concurrency, direct API and deletion tests on actual migrations |
| A2 | Classroom and verified synthetic email registration | Real sender, delivery failures and retry reconciliation |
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
apply the overlay to a populated project.

## 6. Gate before real players

- [ ] Approve purpose, lawful basis, child safeguards, privacy notice, retention,
      access, export and deletion with the school and appropriate advisers.
- [ ] Preserve the earlier month/year decision and optional handedness and gender
      only if justified. Collect separately after eligibility, never as credentials.
      The pilot collects none of these. No research participation by default.
- [ ] Confirm the grace period, audit teacher actions, test backup, key rotation,
      account deletion and recovery with a named operator.
- [ ] Provide an isolated production project and approved email transport.
      Complete the acceptance work above and update the history authority.
- [ ] Approve the release separately. No public personal signup, leaderboard,
      concurrent classroom memberships or teacher access to individual histories.

Branch record: claude/login-landing-plan continues a7b5e414 toward master for
educational onboarding and transfer. Keep the synthetic work isolated from
live checkouts until integration review. Retire only after acceptance.
