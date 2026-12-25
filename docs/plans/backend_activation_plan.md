# Tet4D backend activation: a small classroom pilot

Role: spec
Status: active
Source of truth: this file for the order, scope and exit tests of backend activation
Supersedes: the M1 to M4 activation sequence at 99729ea9
Last updated: 2026-12-25

No deployment or collection of real data is authorised by this file. The
[login plan](login_landing_plan.md) owns account behaviour and the release gate.
The backend record (`docs/architecture/portable_backend.md`) owns the P0 to P3
evidence. Descriptions of current code refer to 7dad40e8.

## Principle

Tet4D is a game with optional educational and research functionality. Security
and privacy controls must be proportionate to the data collected, the population
served and the actual consequences of disclosure. Prefer established managed
services, minimal data collection and simple access boundaries. Every additional
infrastructure component must address a demonstrated requirement or documented risk.

## Goal

| Result | Sessions, cumulative |
| --- | --- |
| Remote demonstration with synthetic accounts | 3 |
| Engineering readiness for one class using class codes | 7 to 9 |
| School email and personal conversion, a later step | 10 to 13 |

A session is one focused block of work that ends with tests and a handover. The
figures are estimates and assume that the existing code is reusable. Provider
access, school decisions and approvals take extra time. Research has its own plan.

## First pilot

One teacher and one class. Pupils join with a class code, a username and a
password, and keep a recovery code. They give no email address.

| In the first pilot | Not in the first pilot |
| --- | --- |
| Class code registration and sign-in | School email registration |
| Recovery with a teacher ticket and the pupil's own code | Mailbox recovery for pupils |
| Upload, and a summary on another computer | History download or board resume in the game |
| Upload choice, account deletion, guest play | Conversion to a personal account |
| Birth year, once its purpose is approved | Research enrolment or observations |

Real mail delivery is not needed. The teacher signs in with a synthetic `.test`
alias, and the operator reads its held code. The server, not only the screens,
must refuse the routes that are switched off.

Without conversion a pupil loses the account 90 days after the class ends. Tell
pupils this at registration. Either enable conversion before then or let the
accounts expire as announced.

The ordinary build keeps its own path, recording and upload defaults. Its move
to this backend is separate work.

## Data

| Data | Treatment |
| --- | --- |
| Password | Held by the authentication provider only |
| Provider login | A random address that names nobody. The provider never receives a real one |
| Email | None from pupils. Later held in `tet4d.people` and not by the provider, which keeps the provider replaceable |
| Username | Chosen for the class. Ask pupils not to use their real name |
| Player identity | Random UUID |
| Gameplay history | Linked to the player UUID. Records carry a UTC start time |
| Birth year | Year only. See below |
| Handedness, gender | Not collected in the pilot. Optional in a study |
| Full birthday, real name, address, medical information | Never collected |
| IP address | Not stored by Tet4D. Provider logs may hold it for the provider's own period |

**Birth year.** One private value on the player's account, checked against a
plausible range and asked once after the first sign-in. It is never a credential
or proof of identity. Teachers cannot see it, and logs and events never contain
it. It is part of what the player can export and is erased with the account. It
gives age only to within a year, so it cannot prove that an exact age has been
reached. If the only purpose is research, ask at study enrolment instead.
Research exports group rare years.

## Architecture

One backend, one PostgreSQL database and managed authentication.

```text
Godot -> Tet4D API -> managed authentication
                   -> PostgreSQL: players and history, classes, events
Later, with research:  restricted participant mapping, observations, export
```

| Keep | Drop or defer |
| --- | --- |
| Provider-independent v1 API and existing adapters | Field-level encryption and custom key infrastructure |
| Separate schemas, narrow database roles, one command entry | Separate physical databases |
| HTTPS and the provider's encryption at rest | Dedicated consent or audit services |
| Random identifiers, and separate ones for research | Custom backup service |
| Existing transfer tools, with export files encrypted | Repeating both transfer directions for the pilot |
| One release review | Several independent architecture reviews |
| Shared-computer isolation, deletion, upload choice | Unlock and achievement sync. The game has none to restore |

**Event table.** One append-only table replaces an audit service. It records
time, event, acting player UUID, affected player UUID and outcome for teacher
approval, class creation and closure, reset tickets, password resets, conversion
and deletion. It has no foreign key to players, so a deletion event remains and
can be applied again after a restore. It never holds usernames, addresses, codes,
IP addresses or birth years. Keep deletion events at least as long as the oldest
backup. The school agrees the period for the others.

**Backups.** Use managed backups if the chosen hosting plan has them. Otherwise
take an encrypted database dump on a schedule. Either way, restore one before
real pupils join and reapply the deletion events.

## Work

### Sessions 1 to 3: remote demonstration

**Session 1, local, no approval needed**

| Change | Now | Done when |
| --- | --- | --- |
| Server accepts one hosted project | `supabase/functions/tet4d/index.ts` accepts local addresses only | The named project works. Any other address, or the switch unset, gives 404 |
| Game accepts one hosted address | `hosts` is empty in the game's `scripts/history/policy.json` | The named host works. Plain HTTP and other hosts are refused |
| Restricted access | The function is public once deployed | Requests without an unguessable path prefix give 404 |
| Provider throttling is reported correctly | An Auth 429 becomes 503 | The reply is `rate_limited` with `Retry-After` |
| Node host survives a disconnect | `backend/src/node_host.js` ends the process when an upload is cut off | An aborted upload leaves the host running |
| School email journey in the real forms | Only the class journey is automated | The game completes it with a held code |

Rerun the portable, Supabase and Godot suites first and record any failure.
Finish with a rehearsal on two computers. Run the stack on one and forward its
port over SSH to the other. The game already accepts `127.0.0.1`, so nothing is
exposed. This rehearsal is also the fallback if hosting is unavailable.

**Session 2, after the owner approves a project**

Use a new, empty project that holds only synthetic data. Never use the existing
development project. `supabase/pilot/adapter.sql` closes the history path that
ordinary builds use there. The adapter may be installed on this disposable
project and stays forbidden on any populated one. Never deploy the test issuer
or a test mail reader.

- Disable public signup and require eight password characters in the project.
  Do not push the repository's `supabase/config.jsonc`, which enables signup.
- Deploy, then run the direct-access checks of `backend/tests/supabase.test.mjs`
  against it. That suite accepts only a local stack today, so allow this one project.
- Test the off switch.
- Measure 60 sign-ins from one address in five minutes. The provider sees the
  backend's address and not the school's, so all classes may share its limit.
  If fewer than 30 succeed, choose a remedy before session 4: raise the
  project's limit, forward the client address, or stagger sign-in.

Confirm these before the session. None has been checked: a free project slot,
pausing rules, included backups, how functions receive the service key, and
whether deployment includes files outside `supabase/functions`.

**Session 3**

Run two game installations. One pupil joins by class code and one by a `.test`
school address. Each finishes a game of at least ten locks and waits for Synced.
The second installation shows the same game count and highest level. The test
driver compares the full records, because the game cannot download them. Then
convert both, and check the unchanged player, refused old recovery, isolation
from the other pupil and guest play offline.

Roll back by unsetting the switch, then delete the project. Do not run
`supabase/pilot/rollback.sql` there. It reopens direct access and removes the
signup guard.

### Sessions 4 to 9: one real class

**Session 4: recovery and passwords**

- Give each pupil a recovery code at registration, shown once, with at least 80
  random bits. A reset needs the class code, username, teacher ticket and this
  code. A teacher holding only the ticket must be refused.
- Each reset issues a new recovery code. The pupil sees at the next sign-in that
  a reset took place. A signed-in pupil can replace the code by entering the password.
- A pupil who has lost both needs the operator, after the school confirms who
  they are. Record it as an event.
- Add a change-password operation. Conversion must also set a new password,
  because today a password known to the teacher still works afterwards.
- Store only SHA-256 hashes of recovery codes, tickets and mailbox codes. Keep
  them long and random, so that no separate keys are needed. Count failed
  attempts per account. The present limit counts per submitted code.
- Retrying mail must issue a new code, because a hash cannot be sent again.
- Exports must carry the recovery-code hash. Otherwise pupils without a mailbox
  cannot recover after a change of provider.
- Add birth year once its purpose is approved.
- Refuse the school email and personal conversion routes on the server.

**Session 5: lifecycle**

- Add the event table and run `maintain` on a schedule.
- Allow a teacher to be deleted. Today any class ever created prevents it.
  Remove empty classes. Hand the others to a new teacher or end them first.
- Limit how far ahead a class may end, because that date decides retention.
- Prove backup, restore and reapplied deletions. Encrypt transfer exports.
- Make `provision --all` the default when returning to an earlier provider, so
  that old passwords do not work again.

**Session 6: shared computers**

- Finish and upload the current game before sign-out. Today the session closes
  first, so the last game appears to wait until the same pupil returns to that
  computer. Confirm this with a test before changing it.
- Remove synced local files at sign-out. Keep unsent ones and say so.
- Test idle sign-out, a crash, a restart, late replies and two pupils in turn.

**Session 7: class rehearsal**

Run 30 synthetic pupils on the packaged Windows build behind one address, with
lost replies, duplicate saves and a short database outage. Check keyboard use,
readable errors and small windows as the login plan requires.

**Session 8: one release review**

Recheck isolation, recovery, deletion and logs. Write the privacy notice, the
operator's steps and the stop procedure. Fix what the review finds.

**Session 9: contingency**

### Later, separately

- **School email and personal conversion:** a real mail adapter, lifting the
  `.test` restriction, delivery failures, expiry of school accounts and reminders.
- **Research:** its own plan. Adults come first, as
  `docs/plans/participant_data_platform_implementation.md` says. The assignment
  rules in `docs/plans/e4_assessment_storage_contract.md` must exist before
  anyone enrols. Link a participant to the Tet4D player UUID, never the
  provider's. Remove wall-clock times at export, since storage needs them for
  visit windows. The tables may later share this database, but they are not
  installed during the pilot.

## Exit tests

| Milestone | Test | Owner |
| --- | --- | --- |
| Demonstration | Both pupils keep their player UUID, records and receipts | Engineering |
| Demonstration | Every direct-access check is refused on the hosted project | Engineering |
| Demonstration | The switch gives 404 within a minute. The project is deleted by the agreed date | Operator |
| Pilot | A ticket without the pupil's code never changes a password | Engineering |
| Pilot | An old password fails on every sign-in route after a reset | Engineering |
| Pilot | 30 pupils sign in within five minutes, with no lost or duplicate record | Engineering |
| Pilot | A deleted account stays deleted after a restore | Operator |
| Pilot | The second pupil on a computer finds nothing of the first | Engineering |
| Pilot | No critical or high finding remains open | Owner |

Record the commit, the command or steps, the result and any blocker for each. A
check that was not run has not passed. Evidence contains no secrets or real people.

## Decisions and approvals

| Needed | From | Before |
| --- | --- | --- |
| Hosted project, region, exposure dates, deletion date and any cost | Owner | Session 2 |
| Purpose of birth year, in one sentence | Owner | Session 4 |
| Whether uploads start on or off for pupils | School and owner | Session 6 |
| DPIA screening, recorded early, and a full DPIA if required | School and its advisers | Real pupils |
| Lawful basis, privacy notice, retention, support and incident contact | School and owner | Real pupils |
| Named operator and release | Owner | Real pupils |

Children's accounts and play records are personal data even without names. An
engineering review does not replace these approvals.

## Branch record

Branch: claude/backend-plan-proportionate
Base/target: claude/portable-backend, starting from codex/backend-readiness 99729ea9
Scope: Rewrite the backend activation plan as a small class-code pilot with proportionate privacy controls, and align the login plan and backend record with it; documentation only
Why separate: the owner asked for the rewrite on its own branch, and the reviewed plan sits in a Codex clone that must stay untouched
Completion/removal: remove after it merges into claude/portable-backend or the owner retires it
