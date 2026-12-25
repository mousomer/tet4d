# Synthetic school pilot

Use only a fresh disposable local Supabase stack. This overlay changes access
to all history. It is intentionally outside migrations. Do not link, push,
deploy or apply it to a populated database. The regular game is unchanged
without both pilot variables. No emails are delivered.

## Reproduce the isolated tests

Use Node 22+ with @electric-sql/pglite 0.6.3 installed outside the checkout.
Set PGLITE_MODULE to its absolute dist/index.js if needed. From the repo root:

    node supabase/pilot/tests/gateway.mjs

This creates an in-memory PostgreSQL database and runs auth.sql, fixture.sql, school.sql,
lifecycle.sql and the gateway with a simulated HTTP/Auth adapter. The fixture
uses stub history tables and a dummy upload function. It must never be applied
to a Supabase stack. This test exercises the SQL and gateway together. It
does not exercise GoTrue, PostgREST or network delivery. A second database
loads the actual history migration chain except the unsupported pg_jsonschema
extension. It checks totals and revocation as the authenticated role.
Full gameplay payload validation still requires Supabase.

## Run with disposable local Auth

1. Start a fresh local stack with the project's normal history migrations.
   In the disposable configuration disable public signup, require eight
   password characters and use the local publishable key. Keep all ports
   local. Apply only supabase/pilot/school.sql as the database owner.
2. Seed a test institution from the local SQL console.

       insert into school.domains values ('school.test');

3. Set TET4D_SYNTHETIC_SCHOOL=1 for the local Edge runtime via its ignored
   environment file. Serve only school, with JWT verification at the gateway
   disabled for pre-login requests. The function itself validates signed-in
   operations with Auth. Only local HTTP hosts kong, localhost and 127.0.0.1
   are accepted. Never expose the privileged key to Godot.

       supabase functions serve school --no-verify-jwt --env-file supabase/functions/.env

4. Launch the normal Godot Game with the native extension built, the local
   TET4D_DEV_PUBLISHABLE_KEY and these additional environment variables.

       export TET4D_SYNTHETIC_SCHOOL=1
       export TET4D_DEV_URL=http://127.0.0.1:54321
       godot --path godot/Tet4D.Godot

5. Choose Teacher email and request a code for staff@school.test. In the
   local SQL console read the simulated mailbox. Enter the proof and password,
   register and approve that teacher separately after verifying their role.

       select proof from school.inbox where recipient='staff@school.test';
       update school.people set approved=true
         where origin='teacher' and email='staff@school.test';

6. Sign in by email. Create a class with a future UTC date and capacity.
   Sign out, join using that code and a username, then use class sign-in.
   For independent enrolment use Student email and a fresh @school.test
   address. Only synthetic .test mailboxes are supported. Sign in after
   registration. Use the Account panel to verify a new @personal.test
   address with the current password and the new mailbox proof. Sign in
   again by email. Check the same owner, saved game count and highest level
   on a second installation. The summary refreshes at sign-in.
7. For teacher recovery issue a ticket from the teacher's own class, then
   use the ticket with a replacement password. Verify single use and refusal
   after transfer. Exercise expiry and deletion only on disposable fixtures.
   Run SELECT school.maintain() as operator to purge expired proofs and
   accounts past grace. No automatic job is installed.

Disable both pilot variables, stop the local function and discard the
disposable stack to roll back. The separate user://school-pilot directory
is never read by ordinary builds. Use a disposable OS profile for testing.

## Unresolved release gates

The proof inbox is operator-readable. Resets trust the teacher and suspend the
account if Auth fails mid-reset. The Auth insert trigger enrols the account in
the same transaction. An interrupted request can still leave a pending
reservation for two minutes or a committed registration with a lost reply.
Try sign-in before retrying. Verify trigger compatibility with live local
Auth and provide idempotent retries before deployment.
Real sender integration, audit and operator approval tools, reset recovery,
signup hardening, deletion endpoint review, session races, network limits,
shared-device data removal and full progress restoration remain open.
See [the delivery and privacy gates](../../docs/plans/login_landing_plan.md).
