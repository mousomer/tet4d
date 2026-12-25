# Visual cleanup completion

Role: planning
Status: records reconciled; master integrated into design; human acceptance pending
Source of truth: this file for the bounded cleanup sequence and delivery gates
Last updated: 2026-12-03

## Decision and scope

Owner update (2026-12-06): both current Concepts A/B are approved for this
stage. The adoption plan controls design sequencing. This cleanup plan
retains applicable defects and baseline evidence; legacy Stage 56/58/59 rows
must be reviewed against current design rather than carried forward as a
serial gate. The original 190/200 choice is superseded. No runtime or platform
acceptance is implied by layout approval.

The owner wants to retain Tron elements as a future graphical language.
Luminous and Concepts A/B remain the design integration baseline. Retiring the
legacy theme ID does not discard the Tron direction. The owning visual rule is
`docs/design/godot_visual_system.md`; the design branch's graphical-language
spec and adoption plan continue to own its detailed layout and material rules.
No new palette, effect, theme ID, or rendered acceptance is approved by this plan.

This plan dispositions the applicable bounded Stage 56H/58/59 and
graphical-language integration requirements individually, rather than closing
those historical stages wholesale. The [legacy audit](audits/design_ab_legacy_requirements.md)
maps every remaining cleanup row C01–C06 and the current baseline sheet S1–S6.
Current visual/human acceptance remains pending. This does not declare the
wider product, research programme, platform matrix or structural cleanup ledger
complete. Codex and Claude share this delivery.

Branch record: reuse `claude/backlog-board-refresh`, based on and targeting
`master`, for backlog/board reconciliation and this owner-direction record.
There is no need for a second documentation branch. Remove it after its PR merges
or closes. Product implementation requires its own applicable branch reason and
normal verification; this plan does not authorize an unverified merge or release.

## 0. Reconcile the records

Claude synchronized the live board on 2026-12-03: six version-pinned writes
were accepted and read back, producing 12 cards. The original 58B card is Done;
Stage 59, P4, future Tron and overall visual cleanup remain open. Owner notes
and unrelated statuses were preserved. Repository definitions mirror that result.

- Correct the 58B card: `574f8900` fixed the original 1440x900 Live 3D rail
  scrolling defect. Master tests no scrolling at 1440x900 and 1280x720.
  Design exercises A/B at both sizes but asserts no scrolling only at 1440x900.
- Remove that stale open defect from the backlog, retaining the fix reference.
  Claude closed the original card; the record-cleanup full gate passes.
- 2026-12-25: the cut-off slices and drifting labels are repaired. Slices are
  sized to the camera's fitted screen area through every `B`/`L` turn, and each
  label hangs below its slice's lowest drawn corner. Covered by
  `test_live_4d_view_fit.gd`, which measures drawn corners and label text; owner
  acceptance is still needed.
- Keep Stage 59 open until the owner has accepted the rotated views.
- Describe P4 as implemented experimentally on design, pending owner playtest,
  even though its adoption-plan heading still says deferred.
- Preserve Stage 58C acceptance and its documented tradeoffs. Dark-hue contrast,
  background visibility and grid-mode semantics require separate dispositions.
- Record the future Tron direction on the board. Sync agent-owned fields;
  existing card status changes require explicit database updates, not just JSON.

Exit: backlog, local card definitions and published board describe the same
bounded statuses. Database synchronization and current verification are evidenced
separately; editing this plan does not establish either.

## 1. Reconcile master into design

Use a regular master-to-design merge after the shared record cleanup is delivered.
Do not repeat changes already consolidated under other commit IDs. Setup docs,
branch reasons, cleanup exemptions, runtime 1.0.4, native formatting, clang-format
18 and the 1,000-line diagnostic are already represented on design.

Bring forward the remaining legacy learning-file removals, README routing and
master-targeted CI guard with its deletion allowance. Confirm the maintained
learning branch contains the material before removing design's copies.

Integration uses master `abacca74` and design `a2161d86`, after verifying the
record cleanup. The actual merge has 13 conflicted files: seven documentation
files and six native session/API files. Native conflicts preserve design's
shared lifecycle, serialization helpers and dimension-dispatched API unchanged.
Documentation combines current master guards and cleanup with design's cockpit,
P4, compact-window and replay-geometry scope. Generated metrics are regenerated
from the merged tree. All 23 removed learning paths exist on the maintained
`learning` branch at `b5f0d98d`; its independently versioned material is retained.
The newer Tron direction is recorded in the visual specification and adoption
plan without restoring retired theme IDs. Integration verification is required
before the merge commit and publication.

Exit: master is an ancestor of design; all intended design behavior survives;
native/API/parity and CI-routing checks plus the canonical full gate pass.
Record any platform or owner acceptance still pending. Local and remote branch
pairs match after the reviewed delivery. No history rewriting is required.

## 2. Resolve remaining baseline defects

Use the integrated design build and repeatable fixtures. For each item, capture
the reproduction first, implement only a demonstrated defect, and add direct
regression coverage. If no longer reproducible, retain the evidence and obtain
the relevant visual acceptance instead of inventing a code fix.

| Item | Work | Exit evidence |
| --- | --- | --- |
| Stage 59 W identity | Sweep default, oblique, near-axis, front/back and zoomed-out views; include signed bases, five/seven slices, A/B at 1440x900 and 1280x720, compact fallback | Labels retain the correct slice identity, stay associated with their slice, and fit in the viewport; projected text bounds are covered, with real captures |
| Legend scrolling | Record the intended no-scroll policy for each reference size; preserve the existing 1440x900 A/B assertion | Either restore explicit 1280x720 coverage where required or document and review the allowed fallback; do not claim an assertion that is absent |
| Designer A/B refresh | Replace the currently displayed snapshot slot | Stored and displayed values update together; shown-slot regression passes |
| Dark active hues | Compare blue/red/purple active pieces against same-hue settled cells in Luminous and surviving styles | Record measurements and owner disposition; retain accepted historical tradeoffs without presenting them as new measurements |
| Tron Grid Flow background | Check whether background competes with the board under its Luminous mapping | Bounded intensity/occlusion correction if needed, or an explicit accepted disposition; preserve source material for future Tron |
| Catalog grid_mode | Trace preset values versus the independent grid preference | Remove or explain inert preset fields according to the existing independent-grid contract; do not silently make styles override grid choice |

Exit: every row has a demonstrated fix, accepted current behavior, or a named
explicit deferral. No generic "redesign replaced it" closures. Any accepted
deferral stays visible and is not reported as resolved.

## 3. Complete human baseline acceptance

Publish one revision-identified build and a test sheet with exact launch steps.
Master uses its menu/quick-entry paths; design opens the cockpit, restores the
selected Play/Explore mode and dimension, and waits for Start in Play. Do not mix
those entry contracts on one unlabeled test sheet.

Exercise Start, movement/rotation, Hold, pause, Restart/Play Again, setup changes,
guides and resizing. Include repeated 4D hard drops at 1280x720 with a steady
helper column, Stage 59 rotations, both layouts and the visual rows above.
Compare fresh and saved profiles, High Contrast and Reduced Motion. Record
device, revision, fixture and result for each failed or accepted item.

Exit: the owner signs off the reviewed applicable baseline rows (including
adapted Stage 56H/58/59 requirements), or explicitly defers named rows. macOS acceptance does not close the Windows/Linux card.
Automated geometry, historical acceptance and owner playtesting stay distinct.

## 4. Deliver and close the cleanup

Integrate only reviewed design scope into master. Inventory every design-only
change first: do not send the opt-in P4 experiment to ordinary Play implicitly.
Preserve it on design or in an explicitly scoped experimental delivery.
Update owning authorities, backlog, board and restart context. Run focused
checks, `CODEX_MODE=1 ./scripts/verify.sh` and required publication/platform gates;
serialize full gates. Record external pending results without polling.

Exit: delivered behavior and remaining deferrals are explicit; corresponding
local/remote branches match; no stale open 58B defect or premature Stage 59/P4
acceptance remains. Permanent branch purposes remain intact. Remove temporary
branches only after their work is delivered and recovery requirements are met.

## Follow-up A. P4 experiment

Continue the existing design-branch P4 playtest independently of baseline cleanup.
Use its fixture-derived identification tasks and per-view pass/stop rules.
W slices remain the baseline. Accept each candidate separately, restrict it to
Explore if approved there, or drop it if it fails. Experimental inspection tags
do not close ordinary W-slice label defects without matching evidence.

## Follow-up B. Future Tron graphical language

First inventory the old theme, Tron Grid Flow style and historical captures.
Make a keep/adapt/drop sheet for proposed cyan accents, luminous edges, grid
flow, geometric framing and motion. These are candidates, not owner selections.
Retain source references even where an old runtime theme is retired.

Then present matching seeded 2D/3D/4D captures beside Luminous in A and B. Use
existing semantic roles and configuration ownership. Select the theme/profile
identity and migration behavior only after choosing the visual direction.
Prototype the selected language without changing deterministic gameplay or
forking cockpit layout logic. Test accessibility and motion fallbacks, contrast,
slice identity and background competition before owner acceptance.

Exit: an owner-approved visual specification, bounded implementation, regression
evidence and human acceptance. This remains planned work after cleanup; neither
Luminous adoption nor retirement of `tron` marks it complete.
