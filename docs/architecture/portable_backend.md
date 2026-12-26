# Portable backend

Role: architecture record
Status: active, synthetic pilot only
Source of truth: this file for backend boundaries, provider dependencies and
replacement steps. The login plan (`docs/plans/login_landing_plan.md`) owns the
account rules and stages P0 to P3. The v1 contract (`backend/contract/v1.json`)
owns requests, replies, errors and retries.
Last updated: 2026-12-25

## Dependency inventory at 3894f6ba

This is the state before the work. Files under supabase/functions/school,
supabase/pilot/school.sql and supabase/pilot/tests exist only in history.

Classes: **App** portable application logic. **SQL** portable PostgreSQL.
**Vendor** provider infrastructure. **Debt** existing defect or shortcut.

| Dependency | Where | Class | Disposition |
| --- | --- | --- | --- |
| Password check, admin user create and update, token refresh, logout | school/gateway.js, account_session.gd | Vendor | One identity adapter. The pilot client stops calling Auth |
| `auth.users` as parent of people, history, short_totals and rate | school.sql, migrations 20261220* | Vendor | Replace with a Tet4D player table and verified bindings |
| Enrolment inside an `auth.users` insert trigger | school.sql `enrol` | Vendor, App inside | Portable registration with write-ahead cleanup. The trigger becomes a guard |
| `auth.uid()`, `auth.jwt()->>'session_id'`, `auth.sessions` | school_access, history_sync, policies | Vendor | Adapter verifies the token. SQL receives issuer, subject and session |
| Decoding `session_id` from the JWT | gateway.js `sid` | Vendor | Inside the identity adapter |
| PostgREST RPC and table reads | gateway.js, history_sync.gd, local_auth.py | Vendor | One persistence adapter. Table reads become contract operations |
| `PT413` and `PT429` error codes, 42501 to 403 mapping | history_budget.sql, history_sync.gd | Vendor | Tet4D SQLSTATEs and stable contract codes |
| Edge Functions `school`, `delete-own-account` | supabase/functions | Vendor | One Edge host for the shared application. Self-deletion moves into it |
| `pg_jsonschema` | valid_game_history | Vendor extension | Portable validator in PL/pgSQL, used on every backend |
| Roles anon, authenticated, service_role | migrations, school.sql | Vendor | Adapter grants. Portable SQL knows `tet4d_backend` only |
| Project reference, `sb_publishable_` prefix, `apikey`, port 54321 | policy.json, account_session.gd | Vendor | Provider file for ordinary builds. The pilot needs one address |
| `user.id`, `access_token`, `refresh_token`, `expires_in` | account_session.gd, school_landing.gd | Vendor | Contract account and session types |
| Auth verification link format | account_session.gd `verify_email` | Vendor | Ordinary path only, in the provider file |
| Operator mailbox table | school.inbox | Vendor stand-in | Mail port. The held table remains the synthetic mailbox |
| Class limits, tickets, conversion, expiry, preference, limiter | school.sql `school_command` | App in SQL | Moved, kept atomic, freed of provider names |
| Receipts, tombstones, revisions, quotas | history_sync, tet4d_history | SQL | Moved with owner as an argument |
| Local profile store, queue, recorder, exporter | player_store.gd, history_sync.gd, activity_recorder.gd, tools/history | App | Unchanged. Files keep schema 6 |
| Account suspended for good if Auth fails mid-reset | gateway.js, README | Debt | Fixed: a reset window that expires |
| Lost reply after registration, orphan Auth users | gateway.js, README | Debt | Fixed: idempotency key and reconciliation |
| A pilot access token can change its Auth password without the old one | direct `/auth/v1/user` | Debt | Fixed: Auth guard in the adapter |
| Exact submitted text is not stored, only jsonb and its digest | public.history | Debt | Stored from now on. Earlier rows cannot be recovered |
| Every refusal is 403 `unavailable` | gateway.js | Debt | Stable codes, still without reasons before sign-in |
| Assessment platform, exporter notebook, gameplay, rendering | docs/plans, tools, godot | Unrelated | Not touched |

The ordinary (non-pilot) build keeps its Supabase path until its cutover is
approved. That path is confined to one provider file.

## Target

```text
Godot screens, queue, store        Tet4D types only
  tet4d_api.gd                     v1 transport          provider_api.gd (ordinary build)
        | HTTPS /v1
  backend/src/app.js               routes, validation, sagas. No vendor names
        | identity port            | store port          | mail port
  adapters: Supabase Auth          PostgREST, direct pg  held mailbox
        |                          |
  provider                         backend/sql           players, rules, history
```

| Port | Methods | Owner of the rule |
| --- | --- | --- |
| identity | create, authenticate, verify, renew, revoke, setPassword, remove | Provider adapter proves who, never what is allowed |
| store | command(op, args, identity) | PostgreSQL decides every transition in one transaction |
| mail | deliver(message) | Adapter sends. The proof row records the outcome |
| schedule | maintain() | Any scheduler may call it. Repeats are harmless |

There is one deployable. No ORM, no provider registry, no second service.

## Evidence

Synthetic accounts on local disposable services, 2026-12-25. Commands are in
the backend guide (`backend/README.md`).

| Stage | Proof |
| --- | --- |
| P0 | One black-box suite passed on the untouched pilot, on real local Auth, before any change |
| P1 | The same scenarios pass through v1. Backfill keeps every UUID, record, receipt and marker, and rollback.sql restores the direct path |
| P2 | They pass on Supabase and on PostgreSQL 17 without extensions. A player changes issuer and subject and returns. One exported game pack completes the account journey on both, with only TET4D_API_URL changed |
| P3 | Supabase to PostgreSQL to Supabase, and between two plain databases, including both ways back and damaged exports |
| Hosting readiness | Admission rule, rate-limit reports and disconnects pass without a provider. The game completes the class and school journeys on both backends, and an empty second installation shows the same account |

The test issuer proves the port, not a product. A replacement provider needs its
own integration run. CI repeats the plain PostgreSQL suites and the boundary
check. The Supabase and game journeys are run by hand on a local stack.

## What still depends on Supabase

- Pilot: `supabase_auth.js`, `postgrest_store.js`, `supabase/functions/tet4d`
  and `supabase/pilot`. Nothing else knows the provider.
- Ordinary build: `scripts/history/provider`, `supabase/migrations` and
  `delete-own-account`. Its history rules remain in the frozen migrations, so
  two copies exist until its cutover. Change neither without the other.
- `test_backend_provider_boundary.py` fails when a vendor term, an undeclared
  operation or an unmapped error code appears anywhere else.

## Replace the provider

Another PostgreSQL service changes these and nothing in the game, the account
rules or stored records:

1. Write one identity adapter with the seven methods listed in `app.js`, and
   run the shared suite and the direct-access probes on the real service. The
   provider must allow a password sign-in, an operator password change and
   deletion, and must not let a user change a password or login by itself.
2. Choose `postgres_store.js`, or write a store adapter for a database that is
   reached another way. Write a host that calls `app.fetch` and a schedule that
   calls `app.maintain`. Provide a mail adapter.
3. Install the schema with `tools/install.mjs` and give the host a login that
   is only a member of `tet4d_backend`.
4. Move the data as below, then change the address and host in `policy.json`.

## Move the data

Run with the owner connection of each side. Keep exports outside the repository.

| Step | Side | Command or action |
| --- | --- | --- |
| 1 | Source | `transfer.mjs freeze`. Every request and the schedule now answer 503. Clients keep their queue |
| 2 | Source | `transfer.mjs export --dir DIR --identities FILE` |
| 3 | Target | `install.mjs`, then `transfer.mjs import --dir DIR`. It checks and stays frozen |
| 4 | Target | `transfer.mjs provision --identity MODULE`. Omit it and pass `--identities FILE` in step 3 when the issuer stays |
| 5 | Target | `transfer.mjs verify --dir DIR`, then `release`, then change the address |
| 6 | Target | Teachers recover by mailbox, then issue class tickets |

Before the target is released, the way back is `release` on the source. Nothing
there has changed. After the target accepts writes, freeze it, export it, run
`import --replace` on the source, `provision` the newcomers and `release`. The
source keeps its own logins. Players erased meanwhile lose theirs on the next
schedule run. Never release both sides.

The export is a directory of JSON lines, one file per table, with a manifest of
format version, schema version, payload schema checksum, row counts and
SHA-256. PostgreSQL writes and reads each row. Verification exports the target
again and compares checksums, so owners, receipts, revisions, markers,
memberships, deadlines and preferences are identical or the import is undone.
Checksums detect damage, not a deliberate forgery.

### Credentials and other limits

- Passwords cannot be exported. Everyone needs a new one after an issuer
  changes: by mailbox, or by teacher ticket for a pupil without one. Someone
  with neither needs an operator who has checked who they are.
- Excluded: sessions, mailbox codes, tickets, open registrations, limits and
  cleanup work. All expire. Provider handles are only in the identities file.
- An export contains email addresses, usernames and play history in the clear.
  Files are readable by their owner only. Encrypt them in transit and delete them.
- After `import --replace` an earlier password works again on the source. If
  any was replaced because it leaked, run `provision --all` before release.
- The old provider keeps its users until they are deleted there.
- Records from before this work have no exact text. Their receipts are carried
  over but cannot be recomputed. The manifest counts them.
- `retire.sql` removes the locked copies in `public` and `school`. Deleting one
  record does not reach them, so do not keep them longer than the way back.

## Open risks

| Risk | State |
| --- | --- |
| No real mail, mailbox addresses limited to `.test` | Deliberate until the release gate |
| Held codes are readable by a database operator | Acceptable while mail is held and only the teacher uses a `.test` alias. Store only a hash once real mail is sent. The retry reads the code back, so it must then issue a new one |
| No scheduler, reminder, audit log or operator console | Open in the login plan |
| A teacher can use a ticket issued for a pupil, then convert the account | Require a recovery code held by the pupil before real pupils. A log alone does not prevent it |
| Conversion keeps the password, and class sign-in works until the class ends | A teacher who knows it keeps access. Require a new password before conversion is switched on |
| A teacher who ever created a class cannot be deleted, and erasure leaves no record | Remove or hand over classes. Record deletions so that a restore can repeat them |
| A demonstration's secret path prefix reaches request logs | Synthetic data only, never access control. Seen in the local gateway log. Discard it with the project |
| Provider rate limits per address can block every class | The provider sees the backend's address, not the school's, so classes may share one limit. Its 429 is now reported as `rate_limited`. Measure on the real service |
| Auth may rehash a password at sign-in, which the guard would refuse | Not seen locally. Test before any change of hash cost |
| Sign-in time may reveal that a name exists | Limited to eight attempts in five minutes per name |

The first school pilot keeps school email and conversion in place but switched off.
The activation plan (`docs/plans/backend_activation_plan.md`) owns that sequence.
The research tables stay outside this installation.

Outside this work: production identity or mail providers, hosted deployment,
progression restore, ordinary-build cutover and the assessment platform.
