# Portable backend

Role: architecture record
Status: active, synthetic pilot only
Source of truth: this file for backend boundaries, provider dependencies and
replacement steps. [The login plan](../plans/login_landing_plan.md) owns the
account rules and stages P0 to P3. [The v1 contract](../../backend/contract/v1.json)
owns requests, replies, errors and retries.
Last updated: 2026-12-25

## Dependency inventory at 3894f6ba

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

## Bounded plan

| Stage | Change | Exit evidence |
| --- | --- | --- |
| P0 | Contract and a black-box suite, run against the untouched pilot | Suite passes on real local Supabase |
| P1 | Player and binding tables, portable rules, application, adapters, backfill, Godot client, boundary check | Same suite passes through v1. Backfill keeps identifiers |
| P2 | Plain PostgreSQL host with a test issuer, direct-access probes, issuer replacement, one Godot revision on both | Same suite passes on both |
| P3 | Export, import, verification, provisioning, freeze and rollback | Rehearsal in both directions with synthetic accounts |

Outside this work: production identity or mail providers, hosted deployment,
progression restore, reminders, ordinary-build cutover and the assessment platform.
