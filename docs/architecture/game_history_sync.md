# Optional game history sync

The isolated school pilot (`supabase/pilot/README.md`) uses a separate local store, session-only access and account-level upload preferences, initially enabled for future records. It permits synthetic accounts only. It reaches history through the [portable backend](portable_backend.md), which keeps the receipts, revisions, markers and limits below. The rest of this file describes ordinary builds, which still call the provider directly through scripts/history/provider.

The local profile owns completed schema 6 aggregates. Guest and offline play
require no service. Recording and upload are independent, with upload off by
default. Previously completed files need separate consent. The macOS game uses Keychain for the rotating refresh token of the active linked profile. Without Keychain support, sign in again after restart. Never put a privileged key in a build.

This product boundary is independent of the E4 assessment schemas. Supabase
Auth supplies the owner. PostgREST calls restricted functions for mutations.
Authenticated reads use row security and exclude tombstones. An immutable
record's receipt is its SHA-256 over the exact submitted text. Daily totals
replace an earlier revision for the same source and UTC day. Profile deletion
serializes against writes and reserves a marker day outside the valid range.
Individual deletion retains only the owner and record key. Neither profile nor record deletion deletes the authentication account. A separate account deletion requires explicit confirmation. Test with synthetic data only.

Acceptance requires local replay, conflict, isolation and deletion tests,
then a packaged client check against the designated development project.

## Local ownership and timing

Run the game scene with
`godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn`.
On the main menu press P or select Player profiles. Enter a display name
and choose Create. The Sign in / Create account entry, or I, opens the same
dialog at its account section. A build without an account service keeps the
entry and says accounts are unavailable. Under Guest the section asks for a
profile first, because guest games are not saved. Names are local labels. Guest has no recording folder.
The recording checkbox discards the open buffer when switched off. Switching
players finalizes the previous player's activity. The game setup store stays
at version 5. The Designer scene does not record games.

The player index lives in `user://players/profiles.json`. Completed files
are written atomically in the UUID subdirectory. Play below ten locks updates
one daily totals file. Schema 6 stores the effective piece-set key with
the game build. Window offsets and durations are active milliseconds.
Action vectors contain attempts, rejections, reversals, repeats, interval
count, sum and squared sum. Planning vectors contain count, sum and squared
sum. A null peak means unavailable. The native transition receipt supplies
lock and layer evidence before presentation filtering. Missing receipt
evidence marks a window incomplete. Only aggregates leave the recorder.

## Development only

Set TET4D_DEV_PUBLISHABLE_KEY in the process environment to the publishable
key of project lkuyquydxbrqndmvxvsc. The endpoint is fixed to this project.
The development packager may provide the public key in the signed app resources. Without either source the account fields are replaced by an unavailable notice. Use synthetic accounts
only. Sign in, then opt into upload and choose whether to include old files.
Future-only keeps an existing cumulative UTC day local. A later sign-in
must match the bound account. An offline deletion stays pending until the
owner signs in again. With no remaining profiles, use Guest to sign in
for pending deletion. The sync index contains file references and digests,
never passwords, access tokens or duplicate payloads.

A refused upload keeps its local file and is tried again. An ended session
signs the player out and the queue continues after the next sign-in. A denied
request or an unavailable service is retried with a delay, without signing out.
A rejected record is tried once more at each sign-in or renewal, because the
server may accept it by then. In the school pilot an ended session also finishes
the pupil's game and selects nobody, so the next player starts from the sign-in
window. A lost connection alone changes neither.

In the school pilot, signing out, the idle limit and closing the game first end the
current game and send what is queued, for up to `leave_seconds` in policy.json. What
could not be sent stays queued under that pupil, and the sign-in window says how much.

Switching upload off is a choice and cancels what was waiting. Those results stay on
the computer for good, also after upload is switched on again, which applies to later
games only. The account window says so while upload is off.

For disposable local integration use a new directory containing copies of
supabase/config.jsonc, migrations and functions only. Use a unique local
project ID. Enable local email confirmations for mailbox tests. Start
the local stack with `npx supabase start`. Run supabase/tests/local_auth.py
from that directory. The script requires the default loopback API port,
provisions synthetic owners with local Admin credentials and tests REST.
Set TET4D_DISPOSABLE_DB to that stack's disposable Docker database container
name to include the rollback SQL and self-deletion checks. The SQL test
uses the two local subjects supplied by the script. Never run these
destructive checks on the hosted project.

## Export

Use Python with jsonschema and Jupyter installed. Run
`"$PYTHON_BIN" tools/history/export_history.py PROFILE_DIRECTORY EMPTY_OUTPUT`
for one UUID-named folder. The same decoder accepts the downloaded payloads
of one profile saved individually under its source UUID. Copy
`tools/history/history.ipynb` beside the CSVs and open it in Jupyter.
`tools/history/export_server.py` writes the same files for all players of a backend, see
`backend/README.md`. Its scope is the whole database and its codes repeat with the same key.
Both tools add `tools/history/data_dictionary.csv`, which describes every column.
Here identifiers are random within each export. Exact dates and display names
are omitted. The notebook uses the native 0.10.0 production catalogue and
flags unknown versions. Run `"$PYTHON_BIN" -m pytest tests/unit/history`
for the exporter checks.

## Coverage at design 9d7a552b

The available origin/master reference was 07785fd6. Its extra changes
included a preferred view store. No profile or game history owner was
present there or on design. No later configuration, piece-module or camera
PR was pulled into the checkout. The development project is in eu-west-2.
The proposed Ireland region in the separate assessment plan does not
describe this project.

| Scope | Before | New owner | Executable checks |
| --- | --- | --- | --- |
| M1 | Setup store and safe replacement only | PlayerStore in scripts/history/player_store.gd and the game profile dialog | test_player_store.gd, test_history_game.gd |
| M2 | Native receipts and feedback, no activity sink | scripts/history/activity_recorder.gd and TraceReplayApp | test_activity_recorder.gd, test_history_game.gd |
| M3 | No product tables or client | public.history_sync and scripts/history/history_sync.gd | test_history_sync.gd, supabase/tests/history.sql and local_auth.py |
| M4 | No scoped aggregate exporter | tools/history/export_history.py and history.ipynb | test_export_history.py and notebook execution |

The contextual guide counts as help. It is not a standalone lesson.
The decoder supports Tutorial records for a future dedicated activity.
Restart, profile switch and quit share one finalizer. A profile
can show the selected record's date, set, duration, score, layers and
two-minute rows. Pointer selections in Explorer count as replacements
without retaining the selected piece.

## Account lifecycle

The account dialog uses Supabase Auth signup and password login. It accepts
an email verification code or the complete confirmation link, extracting
only the expected verification token and sending it to the fixed Auth host.
Recovery requests a recovery email and accepts a recovery code or link and
a new password. No account is created by a client-side administrator.

Signing in while a named profile is selected binds that profile to the
verified subject. Sync is independently opt-in. The macOS development
package contains a Keychain extension and the publishable key. Only the
refresh token is persisted, keyed by local profile and verified subject.
Sign-out and switches clear local session state. The logout call revokes
the current remote session when reachable. Offline startup preserves
local play and retries restoration without uploading under a different owner.

The self-deletion Edge Function validates the bearer with Auth, ignores
client identity claims and calls the Auth Admin API for that subject only.
Foreign keys on the two product tables cascade removal and reject stale
uploads from deleted users. Existing legacy synthetic fixtures remain
untouched. No client receives administrative credentials. Only the
explicit account action removes all linked local profiles and records.

Acceptance includes a cold restart, offline play followed by reconnect,
independent REST receipt checks, two-owner isolation and ordinary signup
separate from Admin provisioning. Only disposable local tests exercise
destructive actions. Use scripts/package_history_macos.sh with the matching
macOS export template and a built native debug framework.


## Packaged acceptance

The previous package hid all account controls without an external key.
The development package now provides the public configuration on launch.
The game menu P shortcut opens Profiles. Select a named profile, then
use Sign in and link. A second owner needs another profile. Verify an
ordinary account with the unused confirmation link or code. To recover,
request the email with Forgot password, paste the unused link or code,
enter a new password and choose Reset password. For account deletion
the confirmation explicitly covers all linked profiles and history.

The local signup test uses the ordinary mail flow. It does not use admin
provisioning. Hosted password verification uses two separate confirmed
synthetic users. The test driver invokes the packaged controls and native
gameplay in isolated application storage, with credentials supplied by
private stdin. Admin calls and independent downloads run outside Godot.
Only the public key is part of the uninstrumented app. See
test_account_session.gd for the offline, rotation and mismatch tests.

## Development abuse limits

Serialize by authenticated owner before accounting. Accept up to 30 successful
RPCs per UTC minute per account, including retries. Reject bodies above 512 KiB,
more than 360 windows or over 500,000 aggregate actions or transitions per
record. Charge 256 bytes per row including deletion markers plus stored payload
bytes against 4 MiB per owner. Allow quota-neutral and reducing changes. These
are application limits, independent of physical database overhead. Keep the
rate ledger private and cascade it with the account. Validate each legacy FK
only after its own orphan check. Never discard historical records to pass it.
Scan working sources and exported macOS bundles without logging matched data.

Run `"$PYTHON_BIN" tools/governance/scan_secrets.py --history` in a full
clone for a redacted audit of all locally reachable Git objects. The regular
verification command checks Git working files and state/m3 app bundles.
The export script also scans its output when given a custom path.

## Budget evidence and operations

Eleven distinct archived synthetic Godot files measured 633–1,006 bytes each
and covered one window. For a longer stress test the same recorder advanced
in 200 or 100 ms steps with a synthetic lock every 30 actions. Schema 6
decoding and local RPC ingestion passed for all four files using integer game configuration.

| Active hours | Action types | Attempts | Serialized bytes |
|---:|---:|---:|---:|
| 1 | 3 | 18,000 | 13,492 |
| 12 | 3 | 216,000 | 156,660 |
| 12 | 12 | 216,000 | 329,819 |
| 12 | 12 | 432,000 | 339,177 |

A 256 KiB cap would lose both mixed 12-hour uploads. 250,000 attempts would
exclude the 10 Hz case. The larger ceilings preserve these workloads, with
360 two-minute windows. These synthetic samples do not predict player behavior.
The client spaces attempts at least two seconds apart and pauses its whole
queue on HTTP 429. Keep rejected files locally for review. After freeing
space, re-enable sync with existing files to retry them.

The [Supabase Free plan](https://supabase.com/pricing) lists 500 MB database
size. Use 500,000,000 bytes for conservative planning. The 4 MiB charge is a
logical upper bound per player, not reserved capacity. Indexes, Auth, other
schemas, bloat and compression affect total consumption. Before every test
batch and weekly during active testing, run the following as an administrator
through MCP or SQL Editor and record the time, totals and band. No client
grant, scheduled job or automatic deletion is involved.

```sql
select * from tet4d_history.storage_monitor;
```

- Below 70% continue synthetic testing.
- At 70% (350 MB) warn the maintainer, inspect growth and defer new batches.
- At 85% (425 MB) pause uploads by test operators and review capacity or
  explicitly authorized retention before resuming. Never purge automatically.

Cross-check the provider dashboard for disk usage and any additional
databases. The view covers the project Postgres database, including non-game
relations. It does not measure object storage or WAL.

## Recording boundaries
A successful transition to Explorer ends the previous activity with switch.
A setup board used only to enter Explorer has no independent play exposure.
Reconfiguration and restart end the prior activity. Close and shutdown finish
once. A visit to the Main Menu sets the record aside: returning to the same
game continues it, and starting another game or closing ends it with quit. If a
handheld system pauses the app at the menu, the record is saved at once and a
game that is returned to continues in a new one. Profile changes finish under the old identity and do not assign
the remainder to the new player. Explicit recording opt-out discards the buffer.

## Damaged days and refused deletions
A daily totals file that cannot be read is moved to `<file>.damaged` and the
day starts again, so later short games are still saved. If that day was already
queued or uploaded it stays local, because its smaller count must not replace
the server total. Removing the profile also removes the set-aside file.

A refused deletion (400, 409, 413 or 422) never signs the player out. It stays
queued and is retried after `backoff_seconds`. The exception is 413 for one
record: deleting a stored record cannot increase usage, so the server never
held it and the request is dropped.

The prompt about existing files turns sync on only for `Include existing` or
`Future only`. Cancel, Esc and the close button leave it off.

## Schema 6 conformance
config/schema/game_history_v6.schema.json owns the interchange format. Its
description defines positional units and the separate daily reduction. The
deployed SQL embeds a frozen validation copy. New identifiers require a
conformance test and a forward migration before a producer can emit them.
The notebook consumes named export columns. Catalogue sizes there describe
a particular build, never determine upload validity. An absent action means
no observation, which cannot distinguish an unavailable control from disuse.
Planning starts at spawn or resume and ends with the first manual action,
including camera input. Drag counts use presses, keys and notches count steps.
Travel is measured input, not a device-normalized effort measure. Only level
changes are logged mid-game. Daily totals use the UTC finish day. Explorer
is activity, so any positive exposure qualifies independently of game locks.

## Application ownership
TraceReplayApp owns the store, recorder, account session and queue. A replacement
HUD receives references without restarting the services. Session renewal and
queue scheduling run on app children even with no visible profile controls.
The recorder emits a stable player ID and path only after atomic persistence.
The queue checks that player's consent even during a profile switch. Store,
recording and synchronization failures remain distinct. A lost deletion reply
does not prove an account was removed. Pending deletions remain retryable and
are scoped by profile, with explicit local abandonment under Guest.

The shipped scripts/history/policy.json owns recording policy and client pacing.
scripts/history/provider/provider.json owns the development project reference. The only endpoint override accepted by the
client is TET4D_DEV_URL=http://127.0.0.1:54321, with a separate Keychain service.
Keep the eight-character client floor even when the disposable server permits six.
SQL independently enforces the budgets. Schema 6 keeps the legacy allowlist,
reserved null peak, lesson and tutorial fields for wire and CSV compatibility.
Count only observed travel receipts. A keyboard camera command is an attempt,
not a measured distance. Treat missing measurements as unavailable.

Run `eval "$(./gov env)"` before using the Python commands above. Standard
pytest discovers exporter and schema tests. The full Godot verifier produces a
private temporary corpus on shard zero and runs tests/integration/test_history_corpus.py.
CI starts a disposable local Supabase CLI project there. To include that check
locally set TET4D_DISPOSABLE_DB to its database container, TET4D_SUPABASE_CLI
to the CLI executable and TET4D_STACK_DIR to the disposable project directory.
Never use a persistent project. Without this selection the DB check reports a skip.

Interpret a drag as one action on press, and a key or wheel notch as one
discrete action. Basis turns contribute a nominal quarter-turn. Do not compare
travel across devices as if coverage were identical. Planning ends on the first
manual action including camera input. Transition counts include camera actions.
Missing actions cannot distinguish unused from unavailable controls such as hold.
A profile change closes the previous player's activity. The replacement player
starts recording with their next game.
