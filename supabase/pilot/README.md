# Synthetic school pilot on Supabase

Use only a fresh disposable local Supabase stack. adapter.sql closes the direct
client path to all history. It is intentionally outside migrations. Do not link,
push, deploy or apply it to a populated hosted project. The one exception is
named under the hosted demonstration below. The regular game is
unchanged without both pilot variables. No emails are delivered.

The rules, the API and their tests live in [backend](../../backend/README.md).
This directory holds only what is specific to Supabase: the service-role entry,
the guards on Auth, the backfill of existing accounts and the way back.

## Run with disposable local Auth

1. Copy supabase/, backend/ and config/ to an empty directory. In its
   supabase/config.jsonc choose a unique project_id, disable public signup and
   require eight password characters. The test suite signs in often from one
   address, so also raise sign_in_sign_ups, token_refresh and
   token_verifications there. Write supabase/functions/.env:

       TET4D_SYNTHETIC_SCHOOL=1
       TET4D_IDENTITY_ISSUER=http://127.0.0.1:54321/auth/v1

   The test suites also need TET4D_PATH_PREFIX there, as for a hosted project.
   The addresses in steps 4 and 7 then end in `/tet4d/<prefix>`.

2. Start the stack and install the backend as the project's postgres user.

       supabase start
       cd backend && npm ci
       TET4D_OWNER_DB=<DB_URL> node tools/install.mjs \
         --provider ../supabase/pilot/adapter.sql --issuer http://127.0.0.1:54321/auth/v1

3. Seed a test institution from the local SQL console.

       insert into tet4d.domains values ('school.test');

4. Launch the normal Godot Game with the native extension built.

       export TET4D_SYNTHETIC_SCHOOL=1
       export TET4D_API_URL=http://127.0.0.1:54321/functions/v1/tet4d
       godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn

5. Choose Teacher email and request a code for staff@school.test. Read the held
   mailbox in the local SQL console. Enter the proof and password, register and
   approve that teacher separately after verifying their role.

       select proof from tet4d.proofs where recipient='staff@school.test';
       update tet4d.people set approved=true
         where origin='teacher' and email='staff@school.test';

6. Sign in by email. Create a class with a future UTC date and capacity.
   Sign out, join using that code and a username, then use class sign-in.
   For independent enrolment use Student email and a fresh @school.test
   address. Use the Account panel to move to a new @personal.test address with
   the current password and the mailbox proof. Sign in again by email. Check the
   same owner, saved game count and highest level on a second installation.
7. For teacher recovery issue a ticket from the teacher's own class, then use it
   with a replacement password. Run the schedule by hand with the service key.
   It expires proofs, removes accounts past grace and retries unfinished work.

       curl -X POST -H "Authorization: Bearer <SERVICE_ROLE_KEY>" \
         http://127.0.0.1:54321/functions/v1/tet4d/maintenance

## Rehearse on two computers

Keep the stack on the first computer. On the second, forward its port, so that
the game still uses its own 127.0.0.1 and nothing is exposed to the network.
This needs SSH access to the first computer. Then launch as in step 4.

    ssh -N -L 54321:127.0.0.1:54321 <user>@<first computer>

## Settings for one hosted demonstration

Hosting needs the owner's approval and a project that holds synthetic data only.
On 2026-12-26 the owner approved reusing the development project
lkuyquydxbrqndmvxvsc, without a backup. Its 5 accounts and 7 records are synthetic
and stay. Accounts in builds of the ordinary game stop working there meanwhile.
Do not delete that project afterwards. The function answers there only with both settings.

| Setting | Value |
| --- | --- |
| TET4D_HOSTED_URL | The project address, exactly as the platform reports it |
| TET4D_PATH_PREFIX | A new random value, for example from `openssl rand -hex 24` |

The game's address becomes `https://<host>/functions/v1/tet4d/<prefix>`, given
in TET4D_API_URL. Allow the host in a copy of the project with
`tools/release/stage_demo_host.py`.

The prefix only keeps strangers away. Request logs record it, and anyone who has
the address can pass it on. Send it privately, keep it out of screenshots,
tickets and recorded evidence, and change it after any doubt. Never use it to
protect real accounts.

Check direct access with `npm run accept:hosted` in backend/. Its operator sets
these in their own shell and never records them. The keys and the database are
reached through the signed-in CLI, so neither a key nor a password is needed:

| Setting | Value |
| --- | --- |
| TET4D_HOSTED_PROJECT | The approved project's reference |
| TET4D_PATH_PREFIX | As above |
| TET4D_SUPABASE_CLI | The path of the signed-in Supabase CLI |

The reference fixes the address, the keys and the database, but it is no approval.
The owner approves the project once, before the first run:

    npm run approve:hosted                       # prints every account and a digest
    npm run approve:hosted -- --digest <digest>  # records exactly those accounts

A digest stands for one exact set, so an account that is added or swapped after the
review is refused. Approve only when every one of those accounts is known to be
disposable. Their addresses cannot show it: a real pupil in a class has none. The
approval creates the schema `tet4d_test`, which names the project and lists the
accounts. Each run is refused, before it writes, if the project holds an account
that is not on the list, or an obvious stranger. A run adds the accounts it
registers and leaves them there. A run that stops early may leave some unlisted.
Then look at them, and approve again. It does not measure sign-in limits.

### Accept new piece sets

The project checks a game in two places, and each has its own list of sets. Apply
new files in supabase/migrations for the ordinary path. Then run the output of
`node tools/install.mjs --update --print` for the backend. The migrations alone
leave the backend refusing those games. Both were rehearsed on a local stack in
the state of the hosted project. Neither is applied there, and each needs the
owner's approval.

## Finish

Discard the stack to finish. rollback.sql restores the ordinary direct path on
a stack that must be kept. The separate user://school-pilot directory is never
read by ordinary builds. Use a disposable OS profile for testing.

Release gates are in [the login plan](../../docs/plans/login_landing_plan.md)
and [the architecture record](../../docs/architecture/portable_backend.md).
