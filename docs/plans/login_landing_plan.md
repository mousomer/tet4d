# Login Landing Screen and Player Accounts

Role: spec
Status: active
Source of truth: this file for landing-screen and username-account sequencing
Supersedes: none
Last updated: 2026-12-25

State: approved by the owner on 2026-12-25, including the decisions in
section 10. No code exists. Real player accounts stay blocked by section 8.
Design reference:
[Tet4D Login Landing Screen](https://claude.ai/artifact/T3Mk8EYbTmaAPmRLaNRpXW)
(private to the owner). Current behaviour is owned by
`docs/architecture/game_history_sync.md` and
`docs/rds/RDS_MENU_STRUCTURE.md`.

## 1. Outcome

The Godot Game opens on a sign-in screen. Registration and guest play are
secondary choices. Personal details are asked for only during registration.
The Designer product is unchanged.

Done means:

1. A student registers with a class code, username and password, without an
   email, and signs in with them on another computer.
2. The student can later add a private email to the same account. Username,
   history and progress stay, and both ways of signing in work.
3. When the class ends, the email way still works.
4. A player with a confirmed email resets their own password. A class player
   without one gets a temporary password and must replace it.
5. A guest reaches the board with one action, and nothing is recorded.
6. No network, or a failing service, never prevents guest play.
7. One player cannot see another player's profile or history on a shared
   computer through the game.

## 2. Owner decisions already made

| Topic | Decision |
| --- | --- |
| Default action | Sign in. Register and guest are optional paths |
| Birth | Month and year, required. No day |
| Handedness, gender | Optional. "Both", "Non-binary" and "Prefer not to say" are offered |
| Sign-in | Two ways: class code, or email. One account can hold both |
| Moving out of a class | Optional. The player keeps their identity and adds a private email |
| Email | Optional with a class code. Without it a teacher resets the password |
| Age | No restriction |
| Release | First version is educational and protected |

## 3. What the code does today

| Fact | Where | Consequence |
| --- | --- | --- |
| The Game opens directly into the last Play or Explore view | `trace_replay_app.gd`, `_open_launch_view`; RDS "Godot game startup" | The landing screen changes a written product rule |
| Login, signup and recovery require an email | `account_session.gd` | Username login needs new server code |
| "Display name" is a local label, up to 40 characters | `player_store.gd` | It is neither unique nor a login name |
| Changing the active local profile signs the session out | `account_session.gd`, `store.changing` handler | The profile must be selected before a session is accepted |
| Signing in binds whichever unowned profile is active | `account_session.gd`, `accept_session` | A new login could claim somebody else's local games |
| Saved sessions exist only on macOS | `godot/history_macos/session.mm` | Windows and Android players sign in at each launch |
| Exported builds read the public key only on macOS | `account_session.gd`, `setup` | Accounts cannot work in Windows or Android packages |
| The Android preset has no internet permission entry | `export_presets.cfg` | Requests would fail on tablets |
| The profile picker lists every local player | `profile_dialog.gd`, `refresh` | It exposes names and history on shared computers |
| Upload is off until the player opts in | `history_sync.gd`, `enable` | Signing in alone saves nothing online |
| The project permits synthetic accounts only | `game_history_sync.md`, "Development only" | Real players need the gate in section 8 |

## 4. Player flow

```text
launch
  no account service in this build -> current startup, no landing screen
  saved session for the active player -> board (session renews in background)
  otherwise -> Sign in
Sign in
  Class code: code + username + password  -> board
  Email:      email + password            -> board
  temporary password      -> Choose a new password -> board
  Forgot password         -> email code, or "ask your teacher"
  Create an account       -> About you -> Your sign-in
       with a class code  -> board
       with an email      -> Check your email (can be skipped) -> board
  Play as guest           -> board, nothing recorded
  service unreachable     -> Accounts are offline: guest, or try again
Account panel, class player
  Add a private email     -> email + current password -> code
                          -> Two ways to sign in
Sign out (from the menu)  -> Sign in
```

A class code alone is not a login. It is shared by the whole class, so it only
identifies the class; the username and password identify the player. A device
may remember the class code, never the username or password.

Registration needs a class code or an email. With neither, nobody could recover
the account.

"Board" is the existing `_open_launch_view`: the last view, or Play 2D for a
fresh install. Opening it keeps
the current rule and needs one less step than the main menu.

Changes to the mock-up:

- Add "Stay signed in on this device", off by default, shown only where secure
  storage exists. Classroom computers are shared.
- Add the "Choose a new password" screen.
- Add "Skip for now" to "Check your email". The account already exists by then.
- Put "Add a private email" in the account panel. The mock-up reaches it from
  its end screen only to make the flow playable.

## 5. Server

### 5.1 Approach

Supabase password accounts need an email or phone. Every account is therefore
created with a random, undeliverable internal address
(`<uuid>@accounts.invalid`), already marked confirmed. A real email is attached
afterwards through the normal email-change flow, so it takes effect only once
the player proves it.

Moving to a private email is that same step, done later. The account keeps its
`owner` id, which every history row references, so nothing is copied or
migrated. Both ways of signing in open one auth user with one password:

| Way | Resolved by | Works until |
| --- | --- | --- |
| Class code | Function `class-sign-in`: code and username give the `owner` | The class ends, or the player leaves it |
| Email | Supabase's own password sign-in | The account is deleted |

The internal address is never displayed. Clients never receive a service key.

Rejected: a second account for the private email, with history copied across.
It splits the identity, can lose records and leaves two passwords.

### 5.2 Data

One migration adds a private schema `tet4d_accounts`, with all direct access
revoked from `public`, `anon` and `authenticated`.

| `classes` column | Rule |
| --- | --- |
| `id` | uuid, primary key |
| `code` | 6 random letters and digits, without look-alikes such as O and 0; unique |
| `label` | For the operator, such as "Year 9 maths". No student names |
| `registration_open` | Turned off once the class has joined |
| `max_players` | Refuses registrations beyond the class size |
| `ends_at` | Class sign-in stops after this date |

| `players` column | Rule |
| --- | --- |
| `owner` | uuid, primary key, references `auth.users(id)` on delete cascade |
| `class_id` | Null for an email-only player; references `classes` |
| `username` | 3 to 24 letters, digits, `_`, `-` or `.`; unique within a class ignoring case |
| `birth_year`, `birth_month` | Required. The server rejects a future month |
| `handedness` | null, `left`, `right`, `both` |
| `gender` | null, `female`, `male`, `non_binary`, `undisclosed` |
| `notice_version`, `accepted_at` | Which privacy notice was accepted, and when |
| `must_change_password` | Set by an operator reset |
| `created_at` | Server time |

Usernames may repeat between classes, so students need not hunt for a free
name. Email players sign in by email, so their username is only a label.
Whether an email has been added is read from the auth user, not stored twice.

Null means not answered; `undisclosed` means the player chose "Prefer not to
say". A second private table, `attempts`, holds short-lived counters keyed by a
keyed hash of the class and username, or of the network address, never the plain value. Expired
rows are deleted by the same function that writes them.

These fields stay out of `public.history` and out of the exporter. Account
deletion already removes the auth user, so the cascade removes this row too.

### 5.3 Interfaces

| Interface | Caller | Input | Result |
| --- | --- | --- | --- |
| Function `register` | public key | password, username, class code or email, birth month and year, optional answers, notice version | Session, or `code_invalid`, `username_taken`, `invalid`, `busy`, `closed` |
| Function `class-sign-in` | public key | class code, username, password | Session, or one generic failure |
| Auth password sign-in | public key | email, password | Session, as today |
| Function `add-email` | signed-in player | private email, current password | Sends a code to the new address |
| Function `set-password` | signed-in player | new password | Updates the password and clears the flag |
| RPC `my_account` | signed-in player | none | Username, class label and end date, `has_email`, `must_change_password`, own answers |
| RPC `update_my_answers` | signed-in player | handedness, gender | Changes or clears them |
| Auth `/verify`, `/recover` | client | email, code | Existing Auth endpoints |
| Function `delete-own-account` | signed-in player | unchanged | Unchanged |

Rules:

- `register` creates the auth user and then the row. If the row fails, it
  deletes the user. A test forces that failure.
- `class-sign-in` gives the same answer, after the same work, for an unknown
  code, an ended class, an unknown username and a wrong password.
- `add-email` checks the current password again and refuses while
  `must_change_password` is set, so nobody who knows a temporary password can
  take the account.
- An email already used by another account gets the same reply as a new one, and
  that address is not told which player asked.
- Client requests to change an email directly must fail; `add-email` is the only
  route. If Auth cannot enforce this, record it as an accepted risk.
- Request bodies are never logged. Unknown fields are rejected.
- A class code limits class registration. Email registration has its own off
  switch and a daily cap, because anyone holding a build can call it.
- The minimum password length is 8 in the client policy and 6 in the local
  server configuration. Set both to 8, with a test that compares them.
- Turn direct public signup off, so `register` is the only way in.

### 5.4 Classes, password resets and moving out

Version 1 has one operator, you or a named person at the school. Teachers ask
the operator. Scripts under `tools/accounts/`:

| Script | Does |
| --- | --- |
| `create_class.py` | Creates a class with a label, size and end date, and prints its code |
| `edit_class.py` | Closes registration, replaces a leaked code or changes the end date |
| `reset_password.py` | Takes a class code and username, sets a random temporary password, ends existing sessions and prints the password once |

Replacing a code changes nothing for existing accounts except what students
type. Every action writes an audit line without the password. The service key
comes from the operator's environment and is never stored.

**After a private email is confirmed, class resets are refused.** Otherwise a
teacher could set a new password and enter an account that is now private. The
player resets it by email instead, and the form says so before they agree.

**When a class ends**, class sign-in stops. From 30 days before, class players
without an email see a reminder to add one. Accounts are kept for a grace
period, during which the operator can extend the class or put the player in
another one. The privacy notice must state when unclaimed accounts are deleted.

Teacher logins are version 2. The class table already gives them the rule they
need: a teacher can act only on their own classes. Do not give teachers the
operator key as a shortcut: it can read and change every account.

### 5.5 Prove first on the local stack

These are assumptions. Test them before writing the migration; each has a
fallback.

| Assumption | If false |
| --- | --- |
| Auth accepts an `accounts.invalid` address | Use a subdomain the owner controls that receives no mail |
| Admin creation and email change work with public signup off | Leave signup on; accounts without a `players` row cannot upload |
| With "secure email change" off, only the new address confirms, and `add-email` can start the change | Send the code from an own function, then set the email as admin |
| An operator password change ends old sessions (public reports conflict) | Delete the player's sessions explicitly |
| Auth limits can see the player's address behind `class-sign-in` | Rely on the `attempts` limits and raise the Auth limit |

Turning off "secure email change" means a stolen session could replace the
recovery email. `add-email` therefore asks for the current password.

Limits must allow a whole class behind one school address. The local
configuration allows 30 sign-ins per interval; a second class arriving would
hit it. Test 60 sign-ins from one address, and make username lockouts short.

## 6. Godot client

### 6.1 New files

Under `godot/Tet4D.Godot/scripts/ui/landing/`:

| File | Responsibility |
| --- | --- |
| `landing_model.gd` | Screen state, validation and transitions. No nodes, so tests are fast |
| `landing_screen.gd` | Builds the controls from the model and the Luminous theme roles |
| `glass_board_art.gd` | Draws the four W-slice boards once; no animation |

Layout numbers and the username rule live in `config/landing.json` behind a
validated loader. Use the game's current font. The mock-up's Outfit and Inter
are not in the project, and adding fonts is a separate decision.

### 6.2 Changed files

| File | Change |
| --- | --- |
| `trace_replay_app.gd` | Choose landing or `_open_launch_view`; return to landing on sign-out |
| `account_session.gd` | Call `register`, `class-sign-in`, `add-email` and `set-password`; load the public key on every platform; save a session only when asked |
| `player_store.gd` | `open_for_owner(id, username)`: find or create the local profile for an account |
| `profile_dialog.gd` | Show only the active player. Remove the email and password form. Add "Add a private email", sign-in methods and the class end date |
| `history_sync.gd` | Turn upload on for a profile created by registration or first sign-in |
| `replay_hud.gd` | Menu entry opens landing when signed out and the account panel when signed in. No other growth; the file has over 4,500 lines |
| `export_presets.cfg` | Internet permission for Android |
| `RDS_MENU_STRUCTURE.md`, `game_history_sync.md` | Update the startup rule and account contract |

### 6.3 Details that are easy to get wrong

- **Order at sign-in.** Select the local profile first, then accept the
  session. The reverse order signs the player out immediately.
- **Existing local profiles.** Never bind one silently. If unowned profiles
  exist after sign-in, offer "Add saved games from this device?" with the
  profile named, and default to No.
- **Guest.** Select the empty profile explicitly. Otherwise the previous
  player stays active and records the guest's games.
- **Keyboard.** The landing screen consumes input while open. Typing `2` or
  `P` in a username must not start a game or open a dialog.
- **Same player, second way.** Signing in by email finds the existing local
  profile through `owner`. It must not create another one.
- **Late replies.** Ignore a sign-in reply that arrives after the player chose
  guest. The existing `generation` counter covers this; keep using it.
- **Tablet.** Keep the focused field visible above the on-screen keyboard, and
  put the form above the art in portrait.
- **Small windows.** The form scrolls at 700 x 480 and the art hides first.
- **Accessibility.** Tab order follows the screen, Enter submits, errors are
  text as well as colour, and touch targets are at least 44 units.
- **Passwords.** Clear the field after every request and on every screen change.

## 7. Delivery

Two pull requests, server first. The first can merge without affecting players.

### PR 1: server

1. Run the five checks in 5.5 on a disposable local stack and record results.
2. Add the migration, four functions, two RPCs and the three operator scripts.
3. Extend `supabase/tests/history.sql` and `local_auth.py`.

Accept when these pass locally:

- register and sign in with a class code; register and sign in with an email;
- add a private email, then sign in both ways and get the same `owner` and the
  same history;
- after the class ends, class sign-in fails and email sign-in works;
- a class reset is refused once a private email is confirmed, and still allowed
  while the change is unconfirmed;
- `add-email` fails with a wrong or temporary password;
- the same username works in two classes; within one class it is refused even
  when only the case differs or two requests arrive at once;
- a closed, full or ended class refuses registration;
- one player cannot read or change another's row, and `anon` can read nothing;
- wrong password, username or class code give the same response;
- a failed registration leaves neither a user nor a row;
- an operator reset ends old sessions and forces a new password;
- account deletion removes the row;
- logs contain no passwords, usernames or emails.

### PR 2: client

Start after `claude/playable-game-fixes` lands. It changes
`trace_replay_app.gd`, `replay_hud.gd` and the first 2D screen.

Accept when:

- `test_landing_model.gd` covers every transition and validation message;
- `test_landing_screen.gd` covers focus, Enter, typed shortcuts, layout at
  1280 x 720, 800 x 1280 and 700 x 480, and a late reply after guest;
- `test_player_store.gd`, `test_account_session.gd` and `test_account_entry.gd`
  cover two accounts on one computer, guest after a player, and offline start;
- a build without the public key starts exactly as today;
- the locked layout test passes, with only an approved menu-entry change;
- `CODEX_MODE=1 ./scripts/verify.sh` and the Godot suite both pass. The first
  does not run the second;
- signing in by class code and later by email uses one local profile;
- a packaged Windows build registers, adds an email, signs in both ways and
  plays against the development project, and the owner accepts the screen by eye.

### Rollback

Remove the public key from the package. The landing screen disappears and
startup returns to today's behaviour. The tables can stay.

## 8. Gate before real players

Development uses synthetic accounts until every item is done.

- [ ] Privacy notice written: what is stored, why, for how long, who can see
      it, and how to have it deleted. It replaces the placeholder in the form.
- [ ] A stated purpose for birth month and year, handedness and gender. If a
      field has no purpose, remove it.
- [ ] Consent from the school or parents where players are children. No age
      limit in the game does not remove this duty. Get advice for the
      countries involved.
- [ ] Mail provider configured. The built-in sender delivers only to project
      team addresses, at about two messages an hour.
- [ ] A separate production project. The current one is for development.
- [ ] Rules for ended classes: grace period and deletion date.
- [ ] A named operator, and a tested backup, deletion and key-replacement path.
- [ ] `game_history_sync.md` amended to permit real accounts.

These accounts do hold personal data: a username with a birth month and
optional email can identify a person. Joining a research study remains a
separate decision and is not part of registration. The
[participant platform overview](participant_data_platform_overview.md) describes
the same sign-in for general readers.

## 9. Out of scope

Teacher logins, joining a class from an email-only account, one player in
several classes, saved sessions on Windows and Android, social
sign-in, changing a username, research consent, leaderboards, and the older
pygame front end.

## 10. Decisions approved on 2026-12-25

| # | Question | Decision |
| --- | --- | --- |
| 1 | What opens after sign-in? | The last board, as today |
| 2 | Is online saving on after registering? | Yes, stated in the notice, with a switch to turn it off |
| 3 | Who resets passwords in version 1? | One operator, using the script |
| 4 | May someone register by email with no class? | Keep it switched off for the first release. Class players can still add an email |
| 5 | Is staying signed in offered? | Yes on macOS, off by default. Windows and Android later |
| 6 | How long is an ended class kept? | 90 days, then delete accounts with no email. The school must still confirm this period |

## Sources

Supabase: [admin user creation](https://supabase.com/docs/reference/javascript/auth-admin-createuser),
[configuration](https://supabase.com/docs/guides/cli/config),
[mail sender limits](https://supabase.com/docs/guides/auth/auth-smtp),
[rate limits](https://supabase.com/docs/guides/auth/rate-limits).
