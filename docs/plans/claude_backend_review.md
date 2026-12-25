# Claude Code — independent Tet4D backend plan review

Role: reference
Status: reference
Source of truth: none
Supersedes: none

Completed 2026-12-25 against the plan at 99729ea9. The milestones, questions and
estimates below describe that version. The [current plan](backend_activation_plan.md)
replaces them and includes one release review.

Use a fresh session with Opus and Max effort if available. Review only.
Do not implement fixes, apply patches, switch branches, edit files, commit,
push, provision infrastructure, contact services or use real accounts.
Return the report in chat. Treat repository reports as claims to verify.

## Establish scope

Read AGENTS.md and follow local governance. Record worktree, branch, HEAD,
dirty paths and review date. The implementation baseline is 7dad40e8 on
claude/portable-backend. If HEAD differs, identify relevant drift and review
the current implementation. If running in the implementation worktree before
the planning patch lands, read the proposed roadmap at
the sibling backend_activation_plan.md next to this prompt
without applying it. Otherwise use docs/plans/backend_activation_plan.md.
If a source is missing, identify the resulting evidence gap.

Review the proposal against the login landing plan, portable backend record,
backend README, v1 contract, application, adapters, SQL, transfer tools, tests,
Godot account and history clients, ordinary build, pilot and E4 assessment
authorities. Follow actual code paths. Distinguish proposed work, implemented
behaviour, historical test reports and checks you personally reproduced.
Use read-only inspection. Run only non-mutating local checks with no external
dependencies. For other tests specify exact prerequisites and reproduction steps.

## Answer these questions

1. Can M1 safely run in three sessions? Trace the deployable entry point,
   application hosting, authentication, PostgreSQL, configuration, restricted
   synthetic verification, logging and rollback. Identify which prerequisites
   must move ahead of exposure. Explain what happens if free hosting is unavailable.
2. Trace one mailbox-free pupil and one school-email user from registration
   through play, conversion, expiry, recovery and deletion. Check teacher
   impersonation, revocation, provider-side changes, retries, stale responses,
   shared computers, class capacity and same-IP rate limits. Identify any
   missing independent proof for recovery.
3. Identify remaining provider coupling. Compare the migrated pilot with the
   ordinary build. Verify what P0–P3 actually demonstrate about unchanged
   clients, subject replacement, immutable history, legacy receipts, progression,
   encrypted transfer, source passwords, locked copies and rollback after writes.
4. Trace identifiers from client to storage, logs, backups and exports. Check
   role grants and privileged functions against the proposed boundaries. Can
   teachers infer study participation or researchers link identities across
   studies? Check whether existing E4 constraints conflict with this plan.
   Distinguish pseudonymisation from anonymisation and key custody from storage
   encryption. Identify unnecessary data and opportunities to reduce scope.
5. Check every milestone for measurable exit tests, owner, prerequisites,
   missing approvals and recovery actions. Distinguish essential blockers from
   deferrable features. Challenge the 3/8/14/18 session estimates. Do not treat
   engineering review as legal, school, ethics or release approval.

## Required response

- Lead with a verdict on the plan: ACCEPT, REVISE or BLOCK, and why.
- List findings in descending severity. For each give the affected milestone,
  repository path and line or symbol, evidence, consequence, smallest correction
  and a test that would demonstrate resolution. Label uncertainty explicitly.
- Give M1–M4 separately a technical status of READY, BLOCKED or UNVERIFIED.
  Show approval status separately. Missing evidence cannot count as a pass.
- Provide the revised critical path, realistic effort ranges, work that can
  be deferred and the exact first session scope. Identify the smallest safe
  hosted synthetic demonstration and a local fallback.
- List checks actually run and skipped, with reasons. End with proposed
  documentation edits only. Do not start implementation.
