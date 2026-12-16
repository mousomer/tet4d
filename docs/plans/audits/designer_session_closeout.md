# Game and Designer delivery inventory

Role: audit
Status: active
Source of truth: docs/BACKLOG.md
Supersedes: none

## Delivery on 15 December 2026

Use the delivery manifest (`docs/plans/post_010_delivery_manifest.json`) for dependencies
and the acceptance plan (`docs/plans/game_designer_acceptance.md`) for product evidence.
This snapshot grants no approval to merge, remove a checkout or change defaults.

| PR | Observed state | Next action |
| --- | --- | --- |
| [268](https://github.com/mousomer/tet4d/pull/268) | Merged into master | Preserve baseline and check retirement eligibility |
| [269](https://github.com/mousomer/tet4d/pull/269) | Clean against master, 34 successful checks | Review and integrate foundation |
| [270](https://github.com/mousomer/tet4d/pull/270) | Clean against foundation, 14 successful checks | Confirm child diff and seeded parity after 269 |
| [271](https://github.com/mousomer/tet4d/pull/271) | Run 49425461266 failed on an unassigned macOS runner; numeric and Faint commits now pushed | Confirm the fresh run, then integrate after 270 |
| [272](https://github.com/mousomer/tet4d/pull/272) | Independent draft behind master, four successful checks | Refresh and review audio evidence separately |

1. Integrate 269 → 270 → 271. After each merge verify the child's base,
   remaining diff and required checks, especially after squashing. Keep the
   parent until its dependents are safe. Skipped checks provide no acceptance.
2. Investigate the [cancelled macOS Universal package](https://github.com/mousomer/tet4d/actions/runs/49425461266/job/152136785775),
   [cross-layer gate](https://github.com/mousomer/tet4d/actions/runs/49425461266/job/152152109363)
   and [required gate](https://github.com/mousomer/tet4d/actions/runs/49425461266/job/152152404182).
   Cause confirmed on 15 December: the macOS job never received a runner (no
   steps, cancelled after 15 minutes queued). Both gates failed only because
   that platform lane reported `abandoned`; every code lane passed. The
   reconciled push starts a fresh run.
3. Reconcile Claude's uncommitted Faint candidate on claude/locked-opacity-faint
   with the local numeric work. Review both RDS edits, shell settings registry,
   display controls and the overlapping visual grammar test. Preserve the
   registry-driven consumer check and independent product review. Done in
   0c0b48fa: the registry, display-control and RDS edits were kept; the
   candidate's visual-grammar literal (0.35 → 0.2) was dropped because
   c3f36a10 removes that check and the policy pack forbids the literal.
   Owner acceptance of the Faint floor stays open in the acceptance plan.
4. Publish selected changes in separate logical commits. At local base
   83290b9b the numeric change covered 14 files (+209/−20) before this
   documentation pass. It externalizes pitch, indicator tolerance and file
   budget, expands opacity coverage and guards four Godot consumers. Seven
   policy tests, 122 Godot scripts and 59 parity cases passed locally.
   Reintroducing the old pitch bound failed at both ends. The prior full gate
   was ineligible for reuse. Published as c3f36a10 (numeric ownership, 11
   files), 0c0b48fa (Faint, 4 files) and this planning commit; generated
   `.uid`/`.import` files stay untracked. Verify the outgoing revision and CI.
   Follow-up fixes from the numeric review: b4cddd5b splits the locked-opacity
   invalid-config fixture into registry-derived range and order cases (the old
   fixture passed with range validation deleted); 3339b912 makes preferred-view
   saves enforce the reader's byte budget.
5. Apply the retirement checks (`docs/plans/cleanup_master_plan.md`). Review 272
   independently. Complete device checks, review C and close remaining debt
   before deciding on a new baseline. Prioritizing integration over additional
   features is a recommendation, not an imposed development freeze.

## Already included in 271

Retain the corrected dependency matrix, Game independence, HUD separation,
optional replay and diagnostics, extractor cycle removal, shared cockpit
and panel host, P1 configuration workspace, Game Settings, Fit Board,
inspection, preferred views, interactive indicator, dimension-specific Help
and Concept C brief. Avoid repeating these implementations. A/B comparison
matched game hashes. C remains a proposal.

## Debt closure

Use the [original assessment](post_010_technical_debt.md) and
[foundation evidence](td_foundation.md) for provenance.

| Track | Remaining evidence or action |
| --- | --- |
| TD-A | Measurement merged. Retain the baseline and retirement evidence. |
| TD-B | Independently calibrate B1 prompts and scoring key, run matched trials, then decide whether retrieval automation is justified. |
| TD-C | Cover scanner blind spots and negative controls across loading and build paths. Check neutral presentation and native edges against C1. No blanket API extension. |
| TD-D | Measure residual HUD duplication, review progression serialization, follow through on numeric ownership and migrate static piece data under the `docs/plans/professional_godot_game_programme.md` (Configuration independence and static piece catalog debt). Preserve gameplay. |
| TD-E | Preserve E1 named-ref recovery evidence for both AV9 revisions. Gather E2 performance, CI timing, audio and platform evidence. |
| TD-F | Review policy consistency, shared numeric enforcement and fleet adoption. Keep memory improvements conditional on B1 results. |
| TD-G | Verify integrated revisions, collect human and platform acceptance and record the baseline decision. |

Player services and research remain outside this delivery scope.
