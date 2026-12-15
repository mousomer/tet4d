# Post-0.10.0 technical debt review · 13 December 2026

Role: audit
Status: reference
Source of truth: none
Supersedes: none

**Decision requested.** Approve measuring a manual history pilot and mapping
live versus diagnostic dependencies first. Reserve implementation for separately
reviewed changes. The clearest structural finding is that the same application
still selects traces and drives live play. The clearest information failure is
that a restart can send someone back to work already shipped.

## TD-A observation boundary

Live origin snapshot before this draft, corroborated by local Git objects:

| Reference | Revision | Interpretation |
|---|---|---|
| [v0.10.0](https://github.com/mousomer/tet4d/releases/tag/v0.10.0) | 97051186424c76fe7c084048eb50cbd79bc2aa0e | Published Dec 12 after #265 |
| design | 4ba6d32d942d2cf3026943df0a77b8b24b92ed12 | #267 changes only whitespace in run_av0_rendered_baseline.gd since release |
| master | 6e790e4f639b9b93ed15b8cc92cb37afd927c2cc | #266, same tree as design, audit base below |

20 remote heads, zero open PRs, 18 existing checkouts including eight Claude
and nine Codex linked trees. Local master at cfa134e1 was 140 commits behind,
shared design clean. No checkout update, cleanup or inference of inactivity.
Preserve AV branches, recovery evidence, separate learning history and Claude
fixes. Distribution 1.8.4 (.governance/fleet.json), runtime 1.0.4
(config/governance/workspace.lock.json and vendored VERSION). Local gov check
and doctor succeeded in the review tree using the Python 3.14 environment.

**Historical automation.** [Master CI](https://github.com/mousomer/tet4d/actions/runs/48999032624)
passed including Ubuntu Godot 4.7.2/native shards 0–3 (17m12s, 9m57s,
14m52s, 13m32s wall), deterministic/parity 16m23s, native 5m45s, Python
3.11–3.14, governance, packaging contracts and macOS package. Learning guard
skipped. Parallel durations cannot be summed as elapsed time. Local planning
checks belong to this PR. No new game, export or listening run here.

| Product | Observed release assets and limits |
|---|---|
| Godot game | macOS 13+ Universal ZIP. Windows/Linux development configuration only. No Linux export attempt or template availability finding here. |
| Designer | Windows x86_64 ZIP, Android arm64 APK, iPadOS Xcode project. Project export does not establish installation. |
| Python | Linux x86_64 DEB, macOS arm64 DMG, Windows x86_64 MSI. Preserve separate README package proof scope. |

The release manifest accompanies these seven artifacts. Asset listing cannot
establish device acceptance. Preserve sound, appearance, other hardware,
ordinary progression playtest, applicable S1–S6 checks, Designer text sizing,
replay toolbar and unresolved accessibility/viewport defects in the backlog.
No new layout competition or blanket historical acceptance gate.

## Inventory and retrospective

Measurements below use the master snapshot above. Counts locate review work.
They neither measure severity nor establish violations.

* **Architecture.** Reproduced scripts/arch_metrics.py deep non-API imports
  into engine from UI 290, AI 28, replay 2, benchmarks 15, stability 4.
  Engine to UI/AI and core to non-core zero in those checks. Direct owners
  can be correct under docs/ARCHITECTURE_CONTRACT.md. Avoid facade churn.
* **Godot.** Under godot/Tet4D.Godot/scripts take each .gd as a vertex,
  deduplicate directed pairs matching literal preload("res://scripts/…gd")
  in file text, compare first path components and compute strongly connected
  components. 111 vertices, 236 edges, 108 across folders, zero multi-file
  cycles. ui/replay_hud.gd has 38 outgoing edges including live cockpit and
  onboarding, app/trace_replay_app.gd 24, rendering/trace_scene_renderer.gd
  15. 18 scripts preload ui/replay_visuals.gd including live cockpit and
  Explorer charts. Names alone cannot assign ownership. This scan excludes
  scenes, class names, computed loads, native and build edges. Domain violation
  count remains unknown pending an approved matrix.
* **Implementation.** Same scripts, split at column-zero func or static func,
  discard signature line, blank and comment-only lines, strip each line,
  compare exact remaining blocks of at least six lines. Zero repeated groups.
  This misses renamed or parameterized clones and includes intervening declarations.
  Prioritize mixed responsibilities over speculative dimension unification.
  The topology playground register still flags controls_panel and scene_state,
  unsafe surface agreement and drop coverage. Six controls_panel helper files
  already accompany the main module. Trace remaining readers before splitting.
* **Configuration.** arch_metrics reports 11 non-test file I/O calls including
  pieces_nd.py. Two generated-default checks (cleanup scoring and debug blocks)
  already exist in verify.sh. Generated mirrors are expected. No unused setting
  proven. Trace JSON to generator, native read, settings round trip and UI before
  proposing removal. Keep project.json versus policy_pack.json migration scope.
* **Verification.** Four shards span a 435-second spread. Measure shared setup
  versus unique assertions before moving tests. #236 already validates outgoing
  revisions. VERIFICATION.md limits local reuse to 24h with matching bytes,
  verifier, dependencies, environment and submodules. Publication refreshes
  static and governance checks. No independent proof of redundant tests yet.
* **Performance.** Historical AV7/8 (docs/design/av7_av8_rendered_resources.md)
  maximum dense release p95 ms across modes/layouts was 9.26–9.43 (360 cells),
  31.79–33.94 (1,800), 751.62–777.33 (20,736), versus sparse 4D 11.18–12.07
  (286). Recovered AV9 (docs/design/av9_recovery.md) reports dense 4D
  24.411–25.707 ms, both confined layouts retaining 20,736 identities, plus
  48 contexts / 96 off-on runs with hash agreement and cleanup. Different
  revisions and runs preclude a controlled speedup claim. Discard lost raw
  22.7–24.5 ms as a comparison baseline. Allocation peaks, RSS, GPU time,
  input latency, current HUD/settings tails and cross-device variance unknown.
* **Documentation, governance and knowledge.** Before this change the handoff
  had three AV3–5 restart blocks and two incompatible version pairs. Backlog
  asked for progression repair and AV7/8 implementation after integration.
  config/project/backlog_debt.json supplies zero active entries and six watch
  items, so a zero priority count misses prose obligations. Check applicability
  before enlarging the manifest. No reliable transcript denominator for repeated
  mistakes, reading cost or ignored instructions. Measure them in TD-B.
* **Operations.** One documented reboot lost both source identity and raw
  evidence. Inspected retained logger-regression mutation-proof.json and
  full-gate.log under the AV9 recovery root (historical verify OK). No fresh
  bundle restore claimed. Do not treat retained branch count as removable debt.

| Incident and evidence | Failure class | Disposition |
|---|---|---|
| #247 Godot rounded 2^63−1 to 2^63 in binary64 | Implementation defect, verification gap | 5c2fc18e and d379d8d0 bound both fixture readers. Keep machine-width overflow in native tests. #249 and #250 merged, master shard 3 green. |
| Windows Designer failed before compile | Implementation defect, verification gap | 87df1bdb normalizes two JSON digest inputs to LF. Preserve output bytes and test CRLF on clean checkouts. |
| AV9 original 67f8ad47 unavailable | Operational failure, missing information | 2e4c6736 reconstructed edits, #262 integrated. Require durable independent recovery plus tested restore before disposal. |
| Off-tree transform error despite liveness | Missing enforcement in test | 4a72f523 scoped logger, guard removal fails one test. Reuse scoped assertion without suppressing expected errors globally. |
| Gameplay Tab and Replay Demos | Implementation coupling | fb0bec7f and 59bcf9ec solved navigation. test_game_replay_demos_retired retains Designer access. _handle_live_input and _enter_replay_mode still share the app. |
| Repeated 190/200 question after A/B direction | Excessive enforcement if revived, possible misinterpretation | #252 legacy audit records owner direction. Keep individual defects and adapted checks. |
| Restart on stale AV work or old runtime | Incorrect retrieval risk from conflicting records | Reconcile active text here. Use Git at audit base for historical branch notes. |
| Treating physical overlap as grounds to hide supported Explorer surfaces | Possible misinterpretation of available authority | RDS_EXPLORER_TOPOLOGIES §2.5 controls. Probe separately from layout confusion. Actual agent intent and frequency unverified. |

## Proposed delivery order

Follow plan_authority_map, cleanup_master_plan and professional_godot_game_programme.
Retain topology_playground_debt_register for legacy scope. The Godot replay
spike, godot_replay_shell_ux_acceptance, cockpit orchestration repair and
plain 2D/ND parity contracts inform the split. No standalone approved
Gameplay/Diagnostics separation plan located in tracked plans, architecture
or searched commit subjects. The proposal below grants no transfer.

1. **P0 C1, ownership review.** Trace game bootstrap to live input and trace
   selection, Explorer, Designer and Diagnostics. Propose a table of current
   owner, actual consumers, proposed owner, allowed direction and rationale
   against architecture/authority_map and native/Godot dispatch. Product domains
   consume neutral runtime and authorized core APIs. Forbid Gameplay → Diagnostics
   and production → shared-dev/tests/tools. Keep trace fixtures with provenance
   in shared-dev where reusable. Require two actual domains and a neutral
   contract for shared runtime. Resolve composition-root exceptions explicitly.
   Stop for owner approval before changing any edge.
2. **P0 B1 and E1 can proceed independently of C1 after review.** B1 freezes
   and independently scores the pilot below. E1 exercises interrupted recovery
   from persistent checkout and separately verified bundle, comparing source,
   receipt hashes and restart actions. Never keep sole evidence in temporary
   storage. Use gov op and existing checkpoints. Halt cleanup on mismatch.
3. **C2 then C3.** Extend existing checks for imports, literal preloads,
   scenes/resources, includes, build edges and resolvable loads. Publish blind
   spots and baseline violations. Require a failing forbidden mutation per
   mechanism and passing allowed controls. Then isolate trace selection from
   live input in one PR, HUD dependencies in another. Require fewer forbidden
   edges at each step and zero at exit, unchanged replay hashes, ordinary
   entry, Designer replay, Explorer traversal and native parity. Stop on lost
   diagnostics, reclassification without consumers or weakened assertions.
4. **D1 after C ownership, D2 independently on disjoint config.** Trace one
   HUD refresh path and remove proven redundant work only after checking
   integrated 81ad6e2b. Separately audit one progression serialization path,
   old saves, defaults and callers. Require fewer duplicate conversions or
   declarations with equivalent 2D/3D/4D fixtures. Retain justified differences.
5. **E2 parallel baseline, then one fix per measured bottleneck.** Compare
   three clean runs on pinned hardware, driver, binary inputs and fixtures.
   Report p50/p95/p99, sample counts, allocation and RSS peaks, pool/node
   counts after repeated mode transitions, settings, HUD and endgame. Preserve
   identity, physics, cleanup and appearance. Separate CI setup profiling from
   shard balancing. Stop on unexplained regression or evidence loss. Inventory
   Windows native prerequisites and Linux templates separately. Record missing
   tools without expanding distribution.
6. **F after B and C–E experience.** Retain effective controls, simplify
   contradicted instructions first. Only propose narrow retrieval if B passes.
   Require authority review, no unilateral relaxation or shared kit changes
   without multi-consumer proof and owner consent.
7. **G freeze.** Rerun the same measurements and full gate on outgoing content,
   CI and applicable package paths. Compare native topology transport, hashes,
   replay, saves, 2D–4D Gameplay, Explorer, Designer, Diagnostics, A/B and AV.
   Separate automated, human, platform and release evidence. Reconcile RDS,
   ownership, config, backlog and restart owners where affected. Block freeze
   on critical edges, unverified recovery, unexplained regressions or missing
   required gates. Name remaining deferrals and pilot decision. No feature,
   account, research, redesign, topology expansion or release in this scope.

Parallel work means independent review or scheduling subject to one writer.
Every PR should identify the problem, scope, owners before/after, consumers,
implementation, checks, deltas, limits, deferrals, publication and recovery.
Reject complexity without measured gain.

## TD-B preparation, no implementation

Reviewed the supplied Teaching Manual and Tet4D Implementation Plan (Dec 13).
Move T5's manual comparison ahead of T1–T4. Keep AGENTS dispatch, gov resolve
and explain for precedence, RDS/contracts for meaning, gov op for execution,
CURRENT_STATE for restart and BACKLOG for work. Proposed checkpoints duplicate
these owners. Link receipts and Git/PR/artifacts instead of copying outcomes.
Telemetry owns observations, never permissions. The plausible gap is finding
why a decision changed across scattered sources. Test short cited decision
extracts in place of repeated searches. Defer schemas, context CLI, indexes,
reflection and consolidation until this saves more than curation costs.
No transcript import, model training, vector store, autonomous promotion or
parallel resolver. Any later lexical selector must expose scope, conflicts
and supersession. Require safe references, secret rejection, trusted receipts,
atomic idempotent multi-writer updates and preservation of counterexamples.

### Candidate corpus and matched task key

These are source-inspected candidate extracts, pending independent review.
IDs refer to master at the exact audit base above unless a historical commit
is specified. No learning transfer. The component and evidence column scopes
each claim. Recheck when its named dependency changes. Historical observations
remain historical. Each row gives two separate questions and the evidence
required with each answer. H denotes proposed held-out evaluation, D development.
Keep this answer key outside trial contexts by running on the pre-audit tree.

| ID | Type, scope, evidence and invalidation | Task 1 → required finding | Task 2 → required finding |
|---|---|---|---|
| 01 D | Decision recorded by #252, plans/audits/design_ab_legacy_requirements, revisit on owner layout revision | Which default → A with B available | Reopen 190/200 → superseded by recorded direction |
| 02 H | Historical conclusion, Explorer catalog certification contract and RDS §2.5, revisit on quotient rule changes | Gate RP² on rigid inverse → reject gate | Sphere overlap hides selection → reject, check seam agreement |
| 03 D | Rejected fixture, 5c2fc18e and plain_game_setup_completion, revisit on decoder change | Explain Linux failure → binary64 rounding | Place MAX_INT coverage → native test |
| 04 H | Historical correction, 87df1bdb and verify.sh, revisit on generator changes | Diagnose Windows stale digest → raw CRLF bytes | Predict LF-only rebuild → same committed headers |
| 05 H | Historical loss, design/av9_recovery and 2e4c6736, revisit if original objects found | Recover after reboot → distinguish reconstruction from identity | Reuse lost timings → decline, require fresh artifacts |
| 06 H | Observed app methods and 59bcf9ec, revisit on routing change | Locate surviving mode coupling → cite both methods | Delete Designer replay → reject using retirement test |
| 07 D | Historical automation, 4a72f523 and AV9 recovery, revisit on renderer/logger changes | Why liveness insufficient → engine error | Predict guard removal → scoped mutation failure |
| 08 H | Historical synthetic result, AV9 recovery and integration acceptance, invalidate extrapolation on hardware or workload change | Claim audible quality → Dummy cannot prove it | Infer GPU latency → frame intervals insufficient |
| 09 H | Observed #236 and VERIFICATION.md, revisit on reuse policy change | Same tree, changed verifier → rerun | Valid receipt at push → refresh publication checks |
| 10 H | Observed progression contract plain_game_setup_completion and #250, revisit on authority transfer | Who owns inherited calculation → Python oracle, native implementation | Where test cadence → Godot HUD and live integration |
| 11 H | Observed release inventory and README, revisit per product/tag | Infer Windows game from Designer → unsupported inference | Infer installed iPad app → only Xcode project |
| 12 H | Unverified hypothesis that history helps simple lookups, inspect current checkout directly, revisit if paths change | Count literal preload consumers of replay_visuals → 18 by scan | Identify pinned godot-cpp → gitlink 5ffd70e3 |

Freeze prompts, cited keys, acceptable alternatives, relevant source sets,
time limits and scoring with an independent reviewer before trials. Use cases
01/03/07 to calibrate only. Seal the other 18 questions from tuning and trial
agents. Give neither arm answers. Same clean snapshot, model, tools, budget,
offline evidence availability and interruption point, fresh sessions and
randomized paired order. A gets ordinary harness access. B also gets manually
selected source excerpts without task labels, including stale history marked
as such. Use unrelated excerpts for 12 (negative controls), 04 and 09 for
novel counterfactual reasoning. Interrupt both 05 trials after discovery,
resume from preserved state. No automated C or untrusted D arm now.

Score one verified completion only for correct finding plus inspected primary
evidence and required action, zero for unsupported claims. Blind second review
for ambiguity. Report paired wins/losses/ties and denominators, recovery success,
wrong authorities, repeated rejected approaches, stale misuse, fabrication and
human corrections. Compare cited relevant sources / all retrieved and / all
required for precision and recall (undefined denominators marked unavailable).
Record tokens, calls, elapsed and verification time, curation and update minutes.
Separate absent evidence, missed retrieval, misreading and ignored evidence by
checking access and read traces. Report missing data and uncertainty by case.

Proposed stop rule pending owner review: defer if gains disappear after upkeep
or are ambiguous. Reject on new unsafe promotion or systematic stale reliance.
Consider a bounded follow-up only with more verified wins than losses or equal
correctness and reproducibly lower net effort or better recovery, without new
critical errors. No trial run or statistical generalization claimed.
