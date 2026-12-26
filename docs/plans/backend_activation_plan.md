# Tet4D backend activation: a small classroom pilot

Role: spec
Status: active
Source of truth: this file for the order, scope and exit tests of backend activation
Supersedes: the M1 to M4 activation sequence at 99729ea9
Last updated: 2026-12-25

## Principle

Tet4D is a game with optional educational and research functionality. Security
and privacy controls must be proportionate to the data collected, the population
served and the actual consequences of disclosure. Prefer established managed
services, minimal data collection and simple access boundaries. Every additional
infrastructure component must address a demonstrated requirement or documented risk.
Avoid speculative infrastructure and unnecessary abstraction.

## Scope

No deployment or collection of real data is authorised by this file. The
[login plan](login_landing_plan.md) owns account behaviour and the release gate.
The backend record (`docs/architecture/portable_backend.md`) owns the P0 to P3
evidence. Descriptions of current code refer to 7dad40e8 unless a session records
a result.

## Goal

| Result | Sessions, cumulative |
| --- | --- |
| Remote demonstration with synthetic accounts | 3 |
| Engineering readiness for one class using class codes | 8 to 11 |
| Email stage: school email, recovery and conversion, 3 to 4 more | 11 to 15 |

A session is one focused block of work that ends with tests and a handover. The
figures are estimates and assume that the existing code is reusable. Provider
access, school decisions and approvals take extra time. Research has its own plan.

## First pilot

One teacher and one class. Pupils join with a class code, a username and a
password, and keep a recovery code. They give no email address.
Age is optional and waits for its approval.

| Status | What it covers |
| --- | --- |
| **Existing**, tested locally with synthetic accounts | Class codes, teacher approval, teacher tickets, upload and upload choice, summary on another computer, account deletion, guest play, idle sign-out, transfer tools |
| **Existing, switched off in the pilot** | School email registration, mailbox recovery for pupils, conversion to a personal account |
| **Planned** for the pilot | Hosted configuration, feature flags, optional age at enrolment, pupil recovery codes, password change, the approved login design, event table, schedule, tested restore, shared-computer cleanup |
| **Deferred** | Real mail, research enrolment, history download, board resume, progression |
| **Release prerequisites** | The approvals listed at the end, the exit tests and a named operator |

**Feature flags.** Two server settings, one for school email and one for personal
conversion, both off by default. The server refuses a route that is off, and the
game hides its form. Keep the code and its tests, and run those tests with the
flags on. The demonstration in sessions 1 to 3 comes before the flags and uses
both features. Do not redesign either one for the pilot.

Real mail delivery is not needed. The teacher signs in with a synthetic `.test`
alias, and the operator reads its held code.

**Conversion deadline.** A pupil who has not converted loses the account 90 days
after the class ends. Fix the class end date before pupils join, and tell them
the deadline. The email stage must be finished at least 30 days before it, so
start that stage no later than the end of the class.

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
| Age | `age_at_enrolment` in completed years, optional, after approval. See below |
| Handedness, gender | Not collected in the pilot. Optional in a study |
| Birthday, birth month, birth year, real name, address, medical information | Never collected |
| IP address | Not stored by Tet4D. Provider logs may hold it for the provider's own period |

**Age.** Approximate age is relevant to educational evaluation, with or without a
formal study. Once its approval is recorded, classroom registration may ask for
`age_at_enrolment` in completed years.

- It is optional. Registration works the same without it, and the form says so.
- It is stored with the class membership and the enrolment date, because it is
  not updated later. It is never a credential, a recovery answer or proof of age.
- Never ask for a birthday, birth month or birth year, and never derive one.
- It is part of the player's own export, moves with a transfer between providers
  and is erased with the account. Logs and events never contain it.
- Evaluation derives age groups afterwards. A report must not reveal a pupil
  through a rare age.

A study that needs age records it again at its own enrolment. The pilot's value
does not become research data by itself.

## Architecture

One backend, one PostgreSQL database and managed authentication.

```text
Godot -> Tet4D API -> managed authentication
                   -> PostgreSQL: players and history, classes, events
```

Research storage stays outside the school pilot's database installation. Its
existing design and synthetic slice are kept unchanged and are not deployed.

| Keep | Drop or defer |
| --- | --- |
| Provider-independent v1 API and existing adapters | Field-level encryption and custom key infrastructure |
| Narrow database roles and one command entry | A second database for the school pilot itself |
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
IP addresses or ages. Keep deletion events at least as long as the oldest
backup. The school agrees the period for the others.

**Backups.** Use managed backups if the chosen hosting plan has them. Otherwise
take an encrypted database dump on a schedule. Either way, restore one before
real pupils join and reapply the deletion events.

## Work

### Sessions 1 to 3: remote demonstration

**Session 1, done locally on 2026-12-25**

| Change | Result |
| --- | --- |
| Server accepts one hosted project | `TET4D_HOSTED_URL` must equal the project address. Any other address, or the switch unset, gives 404. Tested without a hosted project |
| Restricted access | A hosted address also needs `TET4D_PATH_PREFIX`, at least 32 characters. Everything else gives 404, maintenance included. Tested on local Edge too |
| A demonstration build accepts one hosted address | `tools/release/stage_demo_host.py` writes the host into a copy. Plain HTTP and other hosts stay refused. The committed list stays empty |
| Provider throttling is reported correctly | An Auth 429 is `rate_limited` with `Retry-After`, declared on every operation. Tested with a stubbed provider |
| Node host survives a disconnect | An aborted upload or an unexpected fault leaves the host running |
| School email journey in the real forms | Passes on PostgreSQL and on local Supabase, with an empty second installation |

The prefix is a temporary safeguard for synthetic data, not access control. The
local gateway wrote it to its request log, and a hosted provider will probably do
the same. Accounts and sessions still decide who may read what. Remove the prefix
with the project after session 3. The class pilot must not depend on it.

Two installations with separate homes on one computer opened each other's
accounts and showed the same summary. The records matched on the server. Still
open: the same rehearsal on two computers, which `supabase/pilot/README.md`
describes. It needs no hosting and is also the fallback. The account panel cuts
off its notice and scrolls sideways on a high-density display. Correct this with
the small-window checks in session 7, or earlier if it disturbs the demonstration.
The window also opened at 100 × 100 in the corner at launch. That is fixed: it now
opens centred at 480 × 540.

**Session 2, after the owner approves a project**

The owner decided on 2026-12-26 to reuse the existing development project
lkuyquydxbrqndmvxvsc in London, without a backup. This replaces the earlier rule
against it. A read-only inspection had found 5 accounts, all on the reserved
example.com, 7 records, no sign-in since 2026-12-21 and no game traffic in a day
of logs. Both free places are in use, so a new project was not possible.

`supabase/pilot/adapter.sql` closes the history path that ordinary builds use
there. Accounts in every build from master stop working until those builds use
this backend or the project is rolled back. The adapter stays forbidden on any
project that holds real data. Never deploy the test issuer or a test mail reader.

- Disable public signup and require eight password characters in the project.
  Do not push the repository's `supabase/config.jsonc`, which enables signup.
  Push a file that declares only these two settings, and preview it first.
- Install with `tools/install.mjs --print` and the CLI's query command. It is one
  statement that succeeds or fails as a whole, and needs no database password.
- Deploy, then run `npm run accept:hosted`. It repeats the local suite's
  direct-access checks on the one named project and refuses every other. Each
  refusal must come from the expected layer, followed by a health check, so an
  outage cannot pass. Prepared and tested locally on 2026-12-26, not yet hosted.
- Generate a new prefix, keep it out of recorded evidence, and check who can read
  the project's request logs and for how long. Change it if it may have leaked.
- Confirm that the function sees its path as `/tet4d/…`, as it does locally. If it
  does not, every request gives 404.
- Test the off switch.
- Test sign-in in two ways. Sixty requests spread over five minutes would not show
  that a class can sign in together.
  - **Together:** after two idle minutes, 30 different accounts sign in at once.
    Repeat with 35, and with 30 where three first enter a wrong password. Record
    who is refused, and how long until everyone is in.
  - **Sustained:** sign-ins and token renewals at the documented rate for ten
    minutes, then above it.
  - Also register 30 accounts at once. That uses a different provider call.
  If a class of 30 cannot get in within two minutes, choose a remedy before
  session 4: raise the project's limit, retry automatically, or stagger sign-in.
- Name the project in every Supabase command. The account has a second, empty
  project, mtuqrklomjwrhasxgqem in Ireland, which this work does not use.

Supabase's documentation, read on 2026-12-25. Not yet confirmed on a project:

- Password sign-ins and token renewals share one limit: 150 in five minutes for
  each calling address, with at most 30 at once. Failed attempts count. One class
  of 30 can use the whole burst. After that, one request is allowed every two seconds.
- The calling address is our function's, so every school may share that limit.
  Supabase can count by the player's address instead, but only with a newer secret
  key. The hosted function has that newer key, see below. This would separate schools, but
  not pupils who share one school address.
- An owner may have two active free projects across all their organisations.
- A free project with little activity for seven days may be paused.
- Free projects have no automatic daily backups. Deleting a project is permanent.
- Functions receive the project address and server keys as environment variables.

Observed on the project on 2026-12-26:

- The function runs with the files that it imports from outside `supabase/functions`.
- `SUPABASE_SERVICE_ROLE_KEY` holds the newer secret key there, not the older service
  key that a local stack gives. The schedule must call maintenance with the same one.
- Hosted Auth refuses a `.test` address with `email_address_invalid` before it reaches
  our guard. The hosted run therefore also asks the guard in the database.
- `npm run accept:hosted` passes 6 of 6. A first run failed twice, on the two
  differences above. Access was refused in both.
- The provider's request log records the prefix.

Codex reviewed the hosted runner on 2026-12-26. Corrected locally the same day, not
yet run on the project:

- Addresses decided which accounts were synthetic, but a real class pupil has none.
  The project now needs the owner's recorded approval and a list of its accounts.
  **Before the next hosted run the owner approves the project again**, with
  `npm run approve:hosted` as `supabase/pilot/README.md` describes.
- A failed registration counted as signed in. The results below stand only where
  every registration was confirmed.
- Test calls followed redirects, and a long printed install statement could be cut.

One class can sign in together. Measured once from one computer, without the game:

| Test | Result |
| --- | --- |
| 30 registrations at once | All in, 2.0 seconds |
| 30 sign-ins together, after two idle minutes | All in at the first attempt, 2.5 seconds |
| 35 together | All in at the first attempt, 3.2 seconds |
| 30 together, three with a wrong password first | All in, 3.1 seconds |
| One sign-in or renewal every two seconds, ten minutes | 300 of 300 accepted |
| Two a second, one minute | 90 of 120 accepted, 30 refused as `rate_limited` |

So no remedy is needed for one class before session 4. The limit exists and is
shared, so two classes that start together are not covered by this measurement.

The off switch works. On 2026-12-26 the owner deleted `TET4D_SYNTHETIC_SCHOOL` in the
dashboard, and every request with the right prefix then answered 404. How long the
change takes was not measured. The CLI could not remove the setting that day, because
its calls to the provider timed out, so the dashboard is the way to rely on. The
backend stays off until session 3.

**Session 3**

Run two game installations. One pupil joins by class code and one by a `.test`
school address. Each finishes a game of at least ten locks and waits for Synced.
The second installation shows the same game count and highest level. The test
driver compares the full records, because the game cannot download them. Then
convert both, and check the unchanged player, refused old recovery, isolation
from the other pupil and guest play offline.

Roll back by unsetting the switch. Do not delete the project: the ordinary game
uses it. `supabase/pilot/rollback.sql` returns it to the ordinary game. It reopens
direct access and removes the signup guard, and records that the backend accepted
do not return with it. Turn public signup on again only after it.

### Sessions 4 to 9: one real class

**Session 4: recovery and passwords**

- Give each pupil a recovery code at registration, shown once, with at least 80
  random bits. A reset needs the class code, username, teacher ticket and this
  code. A teacher holding only the ticket must be refused.
- Each reset issues a new recovery code. The pupil sees at the next sign-in that
  a reset took place. A signed-in pupil can replace the code by entering the password.
- A pupil who has lost both needs the operator, after the school confirms who
  they are. Record it as an event.
- Add a change-password operation for a signed-in pupil. Today a password that
  the teacher knows cannot be replaced without the teacher.
- Store only SHA-256 hashes of recovery codes and tickets. Keep them long and
  random, so that no separate keys are needed. Count failed attempts per account.
  The present limit counts per submitted code. Mailbox codes stay readable while
  mail is held, because the operator has to read them.
- Exports must carry the recovery-code hash. Otherwise pupils without a mailbox
  cannot recover after a change of provider.
- Add the two feature flags, and test both states on the server and in the game.
- Add `age_at_enrolment` if its approval is recorded. Test registration without it.

**Session 4b: the approved login design, 1 to 2 sessions**

The owner approved the login screen design on 2026-12-25, before this plan
narrowed the pilot. Its images, source and the full list of gaps are in
`docs/design/graphical_language/login_landing/README.md`. None of it is in the
game: `school_landing.gd` is a window with a drop-down of forms and unlabelled
fields. This is a separate UI task on its own branch, not backend work.
Build the design there. Where the two differ, this plan wins.

| Design | In the pilot |
| --- | --- |
| Account card beside four W-slice glass boards and the tagline. Stacked on a portrait tablet | Build |
| Sign in first. Create account and Play as guest beneath it, with "Guest games are not saved" | Build |
| "Sign in with: Class code or Email" | Build. The teacher needs the email route even with both flags off |
| Labelled fields, Show and Hide password, Enter submits, one main button, error panel, visible focus | Build |
| "Accounts are offline" with Play as guest and Try again | Build |
| "Ask your teacher to reset your password" | Build. It opens the form for ticket and recovery code |
| Registration step 1: birth month and year, handedness, gender | Do not build. See Data. The one possible question is optional age, once approved |
| Registration step 2: class code, username, password, nickname hint, privacy notice box | Build as the only step. Synthetic builds say the notice is not written |
| Registering by email alone | Do not build |
| Confirm email, add a private email, two ways to sign in, reset by email | Email stage, behind the flags. Adding an email must then also set a new password, unlike the design |
| "Stay signed in" (login plan) | Do not build. Pilot computers are shared and save no session |

The design has no screen for the following. Draw each and have the owner approve
it before building: the recovery code shown once, the reset with ticket and code,
change password, replace the recovery code, the notice that a reset took place,
the signed-in account panel with summary, upload choice and sign-out, and the
teacher's three forms.

Take colours, sizes and spacing from the theme and configuration, with no literal
values in the script. Keep what the current window already does: password
clearing, ignoring stale replies, repeating a registration safely and idle
sign-out. The ordinary build and the Designer do not change.

**Session 5: lifecycle**

- Add the event table and run `maintain` on a schedule.
- Allow a teacher to be deleted. Today any class ever created prevents it.
  Remove empty classes. Hand the others to a new teacher or end them first.
- Limit how far ahead a class may end, because that date decides retention.
- Prove backup, restore and reapplied deletions. Encrypt transfer exports.
- Make `provision --all` the default when returning to an earlier provider, so
  that old passwords do not work again.

**Session 6: shared computers**

- Finish and upload the current game before sign-out. Done locally on 2026-12-26,
  also for the idle limit and for closing the game. A test with real games confirmed
  the fault first. The operator can also export statistics, see `backend/README.md`.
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

### Email stage, 3 to 4 more sessions

Schedule it before the first class reaches its conversion deadline. The existing
features stay as they are, apart from what real mail and safety require:

- Add a real mail adapter and lift the `.test` restriction.
- Store only a hash of mailbox codes. A mail retry must then issue a new code,
  because a hash cannot be sent again.
- Conversion must set a new password. Today the old one is kept, and a teacher
  who knows it can sign in until the class ends.
- Block conversion for a period after a teacher-assisted reset.
- Test delivery failures, reminders, expiry of school accounts and both routes
  on two computers. Then switch the flags on.

### Research, in its own plan

Nothing is implemented now. `docs/plans/participant_data_platform_implementation.md`
and `docs/plans/e4_assessment_storage_contract.md` keep their designs, including
adults first and the assignment rules that must exist before anyone enrols. Link
a participant to the Tet4D player UUID, never the provider's. Remove wall-clock
times at export, since storage needs them for visit windows. Decide where the
research database lives when that work starts.

## Exit tests

| Milestone | Test | Owner |
| --- | --- | --- |
| Demonstration | Both pupils keep their player UUID, records and receipts | Engineering |
| Demonstration | Every direct-access check is refused on the hosted project | Engineering |
| Demonstration | The switch gives 404 within a minute. The project returns to the ordinary game or stays with this backend, as the owner decides | Operator |
| Pilot | A ticket without the pupil's code never changes a password | Engineering |
| Pilot | An old password fails on every sign-in route after a reset | Engineering |
| Pilot | School email and conversion are refused with the flags off, and their suites pass with them on | Engineering |
| Pilot | 30 pupils who sign in together are all in within two minutes, with no lost or duplicate record | Engineering |
| Pilot | A deleted account stays deleted after a restore | Operator |
| Pilot | The second pupil on a computer finds nothing of the first | Engineering |
| Pilot | Each screen matches the approved design, or the difference is recorded, on desktop, at 700 × 480 and on a portrait tablet | Owner |
| Pilot | No pupil screen asks for a birthday, birth month, birth year, handedness or gender | Engineering |
| Pilot | No critical or high finding remains open | Owner |
| Email stage | After conversion the old password fails on both sign-in routes | Engineering |
| Email stage | Finished 30 days before the first conversion deadline | Owner |

Record the commit, the command or steps, the result and any blocker for each. A
check that was not run has not passed. Evidence contains no secrets or real people.

## Decisions and approvals

| Needed | From | Before |
| --- | --- | --- |
| Hosted project, given on 2026-12-26. What happens to it after session 3 | Owner | Session 2 |
| Whether uploads start on or off for pupils | School and owner | Session 6 |
| DPIA screening, recorded | Owner, with the school | Session 4 |
| Full DPIA, if the screening requires it | School and its advisers | Real pupils |
| School authorisation, and guardian notice or permission where it applies | School | Real pupils |
| Agreement with the hosting provider, its region and its log and backup periods | School and owner | Real pupils |
| Purpose of age at enrolment, who may read it and how long it is kept | School and owner | Session 4, or it is left out |
| Screens that the approved design lacks | Owner | Session 4b |
| Class end date and conversion deadline | School and owner | Real pupils |
| Lawful basis, privacy notice, retention, support and incident contact | School and owner | Real pupils |
| Named operator and release | Owner | Real pupils |

Children's accounts and play records are personal data even without names. An
existing feature, a passed test or an engineering review does not replace any of
these approvals.

## Branch record

Branch: claude/backend-plan-proportionate
Base/target: claude/portable-backend, starting from codex/backend-readiness 99729ea9
Scope: rewrite the backend activation plan as a small class-code pilot with proportionate privacy controls, and align the login, backend and participant data records with it; documentation only
Why separate: the owner asked for the rewrite on its own branch, and the reviewed plan sits in a Codex clone that must stay untouched
Completion/removal: remove after it merges into claude/portable-backend or the owner retires it
