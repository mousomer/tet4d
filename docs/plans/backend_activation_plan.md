# Tet4D backend activation and research readiness

Proposed sequence for review, 25 December 2026. Baseline 7dad40e8 on
claude/portable-backend. No deployment or real data collection is authorised.
The [login plan](login_landing_plan.md) owns educational behaviour and release
conditions. The backend record (`docs/architecture/portable_backend.md`) owns
P0–P3 evidence. The participant platform (`docs/architecture/participant_data_platform.md`)
owns E4 isolation. Resolve conflicts with those owners before implementation.

The backend record reports local synthetic rehearsals. Hosted operation,
ordinary-build cutover, real mail and research integration remain unverified.
Budget 3 sessions for a hosted demonstration, 8 cumulative for adult readiness,
14 for school readiness and 18 for research readiness. These are estimates.
Provider access, school decisions and external review have no assumed duration.
Proceed with independent local work if hosting is blocked.

## Rules across all milestones

- Keep one deployable application and the v1 contract. Retain PostgreSQL,
  Supabase as first adapter, permanent player IDs and independent guest play.
  Keep vendor details out of the migrated Godot path. Track ordinary-build
  migration separately. Do not silently change its recording or upload defaults.
- Use isolated disposable synthetic fixtures until the applicable approval.
  No paid service, hosted changes or release without explicit scope. Never
  deploy the disposable pilot overlay, local test issuer or test mail reader.
- Record each check with commit, environment, command or manual procedure,
  expected and observed result, redacted evidence, blocker and next owner.
  Use NOT_STARTED, IN_PROGRESS, IMPLEMENTED, VERIFIED_LOCAL, VERIFIED_HOSTED,
  BLOCKED or ACCEPTED. A missing dependency leaves the check unverified.
  Keep approval decisions separate from technical results.
- Each session starts with governance and a baseline check. End with scoped
  commits for implementation work, relevant tests, updated owning documents
  and a handover. Never include secrets or identifiable examples in evidence.

## M1 — Hosted synthetic demonstration

1. **Verify baseline.** Inventory worktrees and changes. Reproduce the
   suites in `backend/README.md` on fresh disposable stores.
   Distinguish real local Auth from the test issuer. Check the same Godot build,
   both transfer directions, stale sessions and legacy receipt limitations.
   Record failures before changing code.
2. **Prepare isolated hosting.** Identify the application host, database,
   identity provider, free limits and rollback owner. Require explicit permission
   for the target. Before exposure, verify restricted network access, TLS,
   server-only secrets, redacted logs, disabled public signup, synthetic-only
   enrolment, non-delivering mail and a private verification path. Test health
   checks, clean install, teardown and rollback. If isolation is unavailable,
   keep the demonstration local and mark M1 blocked.
3. **Run two installations.** Create an approved synthetic teacher and class.
   Register one pupil without mail and another by verified synthetic school
   address. Save play, fetch history elsewhere, convert each to personal access,
   verify unchanged owner and history, rejected old recovery, clean sign-out,
   other-player isolation and offline guest launch.

**Exit evidence:** hosted run log and rollback result. A history summary does
not demonstrate restoration of unlocks or a saved board.

## M2 — Private adult testing readiness

4. **Protect authentication.** Replace readable codes with single-use,
   expiring keyed verifiers and attempt limits. Keep lookup and verification
   keys separate. Require independent proof for pupil recovery or disable that
   route pending a safe design. Audit alone cannot prevent impersonation.
   Test concurrent redemption, stale sessions, final-seat races, provider
   policy bypass, password rehash and account enumeration controls.
5. **Map data and permissions.** Inventory every field, purpose, reader,
   retention owner and deletion path, including logs, queues and backups.
   Test denied reads with actual service roles. Keep research ingestion off.
6. **Protect storage and transfers.** Use managed credential handling and
   established authenticated encryption for sensitive application fields,
   exports and backups. Stream exports without plaintext staging. Keep keys
   outside data stores and clients. Test rotation, restore, wrong-key failure
   and cleanup after interruption. Checksums only verify integrity.
7. **Complete lifecycle.** Implement expiry, reminders, grace, suspension,
   correction, export and deletion with configurable deadlines. Test a restore
   against deletion records, locked migration copies and old provider users.
   Prevent rollback from reviving old passwords or sessions. Validate real mail
   separately in an approved test environment before relying on it.
8. **Independent review.** Recheck isolation, recovery, migration and logs.
   Require a named operator, minimum privacy notice, processing purpose,
   retention decisions, incident procedure and approval for adult testing.
   Resolve critical and high findings and repeat affected tests.

**Exit evidence:** redacted test matrix and approval for a defined adult cohort.
No pupils or research. If adult testing is skipped, retain the technical gates.

## M3 — Educational readiness

9. **Shared devices.** Run two successive users, idle expiry, crash, restart,
   late replies and guest entry. Inspect caches and local files. Verify class
   closure, code rotation, succession and assisted recovery. Check accessibility,
   tablets and packaged Windows builds against the login plan.
10. **Progression.** Version mutable unlocks, achievements, tutorials and
    preferences separately from immutable history. Test offline conflicts,
    retries, upgrades and clean-install restoration after conversion. Specify
    board resume separately if required.
11. **Classroom load.** With explicit target permission, run two classes of
    30 behind one address under realistic provider limits. Record success,
    latency, throttling, storage and cost. Predefine acceptable thresholds with
    the pilot owner. Exercise lost replies, delayed mail, database interruption,
    duplicate saves and conversion retries. Require consistent ownership and
    no duplicate effects. Local raised limits cannot certify hosted capacity.
12. **School review.** Start external discussions during M1. Complete role
    allocation, lawful basis, DPIA, agreements, safeguards, child and guardian
    notices, support, retention, rights, incident handling, hosting and transfer
    review. Record school decisions including the provisional grace period.
13. **Fresh release review.** Reconcile every login A0–A8 criterion, service
    dependency and outstanding finding with evidence. Identify any missing
    ordinary-build work. No inferred approval from passing tests.
14. **Remediate and rehearse.** Repeat failed checks, verify backups, monitoring,
    mail, scheduler, rollback and stop procedure. Name the operator and limit
    initial scope to one approved class. Require separate release authority.

**Exit evidence:** signed scope, operational runbook, school approvals and
a release decision. A conditional verdict never permits pupil data collection.

## M4 — Optional research track

15. **Enrolment.** Require approved protocol, documented lawful basis, ethics
    review and applicable guardian authorisation and pupil assent. Record notice
    version, purpose, withdrawal and dates. Conversion never expands permissions.
16. **Observation filter.** Allowlist protocol fields, use elapsed time and
    justified age precision. Exclude email, username, IP, free text, exact school
    and unnecessary wall-clock times. Test for linkage through rare combinations.
17. **Reproducible export.** Version schemas, extraction code, data dictionary,
    conditions, missingness and manifests. Test withdrawal-aware regeneration.
    Require disclosure review before publication. Treat linkable records as
    pseudonymous even where the direct identifiers have been removed.
18. **Independent research review.** Verify negative access tests, withdrawal
    during queued uploads, dataset reproducibility and approval scope. Require
    a separate decision before any real observations are collected.

**Exit evidence:** synthetic end-to-end rehearsal, approved protocol and
documented research release. Ordinary classroom play must work without enrolment.

## Data boundaries to verify

| Domain | Allowed contents | Required isolation test |
| --- | --- | --- |
| Identity | Verified issuer and subject, login aliases, recovery | No gameplay or research observations in identity exports |
| Gameplay | Player UUID, history, progression, upload choice | No other player's records or retroactive upload of excluded play |
| Education | Class, membership, limited teacher authority | Teacher cannot retrieve pupil recovery email, study status or history |
| Private linkage | Restricted mapping from player to independent random study ID | Research reader cannot resolve a player or join studies by stable ID |
| Permissions | Protocol, purpose, notice, authorisation and withdrawal | Refusal or withdrawal blocks new research ingestion without blocking play |
| Assessment | Study IDs, conditions and approved measurements | No player IDs, provider subjects or direct identifiers |
| Audit | Minimal events, actor references and outcomes | No passwords, tokens, codes or raw request bodies |

Reuse E4 private linkage where suitable. Do not duplicate identity mappings.
Document whether common administrators, keys or backups can bypass logical
separation. Decide physical isolation before real research. Account deletion,
study withdrawal and publication removal have different procedures. Record
what remains recoverable and why for each.

## Planning branch record

Branch: codex/backend-readiness
Base/target: claude/portable-backend at 7dad40e8
Scope: Sequence staged activation and independent Claude assessment of hosted classroom readiness.
Why separate: Preserve the implementation checkout while preparing a reviewable planning patch.
Completion/removal: Retire after plan integration and handoff.
