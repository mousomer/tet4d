# Gameplay audiovisual feedback (P5)

Role: spec
Status: active
Source of truth: this file for the approved audiovisual design, AV0–AV9 sequencing and feature acceptance
Supersedes: none
Owner approval: 2026-12-06

## Scope and decisions

The owner approved sound, sequential completion popping/falling and an intact-cell
endgame explosion, including board-confined motion first and screen-wide release
second. Deliver on design after applicable baseline defects and playability
are dispositioned under graphical_language_adoption.md. Review legacy Stage
56 requirements; blanket Stage 56H/56I completion is not a prerequisite. P5 is graphical-language phase numbering, not the
spatial-intuition programme's research P5. P4 projections remain an independent
experiment; ordinary W slices are the baseline. Luminous and Concept A/B remain
the visual baseline; do not reopen cockpit layout or invent another theme.

This is approved planning, not implementation, numerical parity or rendered
acceptance. All timing, envelope, resource and restitution values below are
initial tuning proposals. Use configuration ownership and measure before
locking them. No native gameplay rules, gravity, input cadence, scoring, topology,
board coordinates, replay hashes or camera/basis semantics may change.
Explorer, replay playback audio, Designer effects, physics-lab UI, new topology
games and future Tron styling are outside initial delivery.

## Legacy baseline reconciliation

The [individual legacy audit](audits/design_ab_legacy_requirements.md) records
Stage 56–59 dispositions and the adapted baseline sheet S1–S6. Its completed
requirement review does not accept untested baseline rows or satisfy AV0.
A/B direction is approved; no obsolete 190/200 winner, fixed deck allocation
or blanket Stage 56H/56I completion is a prerequisite. Applicable baseline
defects need demonstrated fixes or explicit owner acceptance/deferral.

## AV0 — Audit and contract

Started on design after PR #252 merged as `27031f74`. The
[technical inventory and candidate contract](audits/gameplay_feedback_av0_inventory.md)
records mutation paths and the AV0 exit evidence: reviewed contract, reproducible
clear/lifecycle/point fixtures and a real Metal rendered baseline. AV0 is complete
as an audit. The [contract](https://github.com/mousomer/tet4d/blob/design/docs/architecture/gameplay_feedback_transition_contract.md)
and [baseline](https://github.com/mousomer/tet4d/blob/design/docs/design/av0_rendered_performance_baseline.md) preserve slow/resource
failures and bind AV1/3/6 implementation; they do not claim missing APIs already
exist or effects meet their future acceptance.

Reuse rather than replace:
- config/audio/sfx.json and src/tet4d/ui/pygame/runtime_ui/audio.py: existing
  synthesis and sound events (16 definitions in the pinned AV0 inventory;
  the preliminary estimate of 15 is superseded).
- src/tet4d/ui/pygame/endgame_animation.py and locked_cell_explosion/model.py,
  simulation.py and audio.py: lifecycle, deterministic seeding, N-dimensional
  velocities and boundary behavior. Existing collision, seam, diagnostics and
  relic-field presets are not all required for the first live port.
- Godot scripts/rendering/particle_renderer.gd, cell_renderer.gd,
  trace_scene_renderer.gd, scripts/ui/replay_visuals.gd and
  scripts/presentation/board_presentation_model.gd: existing render/material
  ownership and particle projection; reuse their boundaries, not spherical
  particle appearance for released cells.
- scripts/app/trace_replay_app.gd: shared live command/snapshot paths,
  especially _live_command, _dispatch_live_command and _refresh_live_snapshot.
- scripts/ui/live_game_over_banner.gd: final score and restart prompt.
- Existing shell settings registry and AccessibilityPolicy; add only missing
  sound preferences. Keep Reduced Motion and High Contrast.
- Gameplay clear and endgame traces in migration/golden_traces and exported
  bundle, plus tests/unit/endgame and existing Godot renderer/geometry tests.

Audit every native mutation entry, including gravity, hard drop and held input.
Determine which accepted/rejected commands and lock/clear events are exposed;
do not infer exact cleared cells from post-clear occupancy. Inspect fractional
4D mapping and existing endgame trace geometry. Record current frame-time
baseline and maximum supported board sizes, chosen ownership and scope matrix.
Exit: reviewed provider/consumer contract and reproducible fixtures, not a new
framework or an assertion that the native event data is already available.

## AV1 — Shared feedback routing

AV1 is merged into design through PR #254 as `27ae5fa2`, after all 17 CI
checks passed (learning guard skipped). Native receipts, detached adapter
accessor, transaction routing and lifecycle cancellation are integrated under
`gameplay_feedback_transition_contract.md`. Reviewed geometry/compatibility,
actual native/app integration and all canonical Godot partitions passed.

One presentation-level feedback owner for 2D/3D/4D, consuming authoritative
transitions. Proposed event vocabulary: piece_moved, piece_rotated,
action_rejected, piece_dropped, piece_locked, layers_completed, piece_held,
level_changed, game_over, session_reset. Reuse existing identifiers where
available. Carry session/transition identity, accepted status, event kind and
necessary payload; deliver once per applicable event, not per snapshot redraw.
Separate player actions from automatic gravity and presentation refresh.
Keep effects out of deterministic gameplay state and RNG. No event on resize,
camera changes, repeated snapshot reads or replay scrubbing. Cancel state on
restart, new game, mode switch, session destruction and failed snapshot parse;
respect pause/focus behavior. Preserve native state and replay hashes.

## AV2 — Sound

Started on `codex/av2-sound` from merged PR #254. The first playable slice adds
cached synthetic PCM streams, a config-owned event/priority/rate policy, an
eight-player pool and immediate AV1 invalidation. The existing Godot shell store
now exposes Audio controls; appearance imports preserve them. Focused policy,
PCM, persistence and actual app tests pass; final automated evidence is recorded
in the AV2 PR. Listening quality, physical silent-device behavior and future
AV3/AV6 synchronized wave/impulse hooks remain open. No visual effect is added.

Use existing event definitions and cached Godot audio streams, with one
configuration authority (include canonical source in export through existing
bundle machinery). Reuse settings persistence; add master/effects volume and
mute only as needed. Sound should be restrained and synthetic: move and rotate
ticks, quiet rate-limited rejected action, low hard-drop impact, lock click,
Hold cue, bubble-wrap layer completion, level-up and glass-shattering endgame cue.
Owner amendment (2026-12-07) supersedes the earlier tonal clear/terminal timbres;
noise/fragment textures remain cached and fully configured in the same SFX file. Automatic gravity
and repeating soft drop are silent. Avoid duplicate hard-drop/lock sound.
Completion pops and terminal impulses receive synchronized sounds, aggregated
rather than one uncontrolled voice per cell. Initial budget: eight simultaneous
voices, 50 ms repeat-move interval, priority for clear/terminal sounds, no
continuous rejection spam. Validate listening quality, settings persistence,
silent mode and export availability; no gameplay latency.

## AV3 — Exact completion geometry

Implementation: AV1 native receipts already own the complete data. AV3 adds the
single-transition detached geometry consumer, current-basis projection and app
query seam; twelve clear-fixture and real native/app regressions cover it.
AV4/AV5 animation is not part of this geometry slice.

For board B with gravity axis g, a completed layer is L_k = {x in B: x_g = k}.
Use the native lock/clear result and its exact pre-clear cell coordinates,
colors, layer indices and survivor displacements, including the just-locked
piece. If the result does not expose these, extend transition metadata at the
owning native boundary, with reviewed parity/conformance evidence; do not change
state hashes or reimplement clearing in Godot. Occupancy set subtraction cannot
recover cleared cells when survivors fall into their coordinates. Cover one,
multiple and nonadjacent clears, asymmetric extents and signed 4D view bases.
Preserve existing native/Python semantics. A presentation event must not claim
cell identity or movement that is not supported by the owning transition.

## AV4 — Sequential popping

Implementation: a config-owned single-transition overlay preserves intact cleared
cells and holds moving survivors at their sources while suppressing destination
duplicates. Existing cell materials/geometry are reused; current projection is
reapplied without resetting timing. Synchronized wavefront bubbles replace the
aggregate completion cue during motion. Reduced Motion uses a static cue and
one aggregate sound. AV5 survivor movement remains deferred.

Locked cells in completed layers pop in a spatial sequence, not a simultaneous
flash or generic particle dissolution. A cell briefly expands/brightens and
disappears as an intact cell; preserve the hue and geometry until removal.
Proposed default order: diagonal wavefront in transverse board coordinates.
Let q(x) = sum(x_j for j != g), with q normalized to [0,1] over the board's
transverse extent (zero if degenerate). Pop starts at T_pop * q.
Ties are simultaneous wavefronts; stable coordinate ordering for equal ranks.
In 2D this traverses a line, in 3D a plane, in 4D a hyperplane across the
existing slices. Never reorder slices or derive rank from the camera.
For multiple layers, use the same transverse phase across them initially.
Proposed wave 300 ms, individual pop 90 ms. No duration proportional to number
of cells. Render via existing cell materials, presentation coordinates and a
bounded overlay; no mutation of live cells or collision data.

## AV5 — Sequential falling

Implementation extends the existing pooled completion timeline with configured
survivor fall wave/duration/exponent and strict endpoint interpolation within a
supported slice. Owner-requested board cleanup reuses the canonical1500-point
Python rule in native2D/3D/4D, with native reward metadata and a cached celebration
following visual completion. Score is applied immediately, never by Godot.

Only after all pop animations complete, surviving locked cells that must move
fall in the same transverse wave order. For survivor x, fall begins at
T_pop + pop_duration + T_fall * q(x). Same transverse column falls together;
use exact authoritative source/destination or displacement, including several
cleared layers, not a guessed one-cell fall. Unaffected cells remain stationary.
Proposed fall wave 250 ms and individual movement 140 ms, total 780 ms.
Render continuous trajectories and suppress corresponding final-state duplicate
cells during the effect. The active piece, ghost, score and authoritative state
are current; animation does not block input or gravity. When rapid transitions
would create stale visual state, finish/shorten the old effect before displaying
the new one; do not queue unbounded delays. Validate repeated hard drops,
camera changes and interruption. Reduced Motion: static cue and immediate
settlement, without animated displacement or bright flashing.

## AV6 — Intact-cell endgame physics

On terminal transition, freeze authoritative gameplay and release the locked
cells as individually moving objects with the same geometry, size, colors,
bevels and materials. No sparks, spherical substitutes, shattering into
fragments or automatic fade/disappearance. Use the existing Python model as
reference; full simulator parity is not claimed or required for this bounded
port. Positions and velocities remain N-dimensional (N=2,3,4). Initial
velocity is a normalized combination of outward radial direction and seeded
random direction, scaled by a configured speed. Separate presentation seed
from gameplay RNG, stable coordinate ordering, finite values and fixed-step
integration (initial 1/60 s). The cells move and may spin, with configurable
damping. Do not truncate 4D coordinates to 3D.
Board-confined motion first: elastic/damped boundary bounce in each physical
axis, including W, using restitution e: v_j' = -e*v_j. Use proper cell extent
in the collision bounds and handle large timesteps/edge contacts. Escape mode
is the second delivery. Particle-particle collisions, alternate topology
transport, energy diagnostics and alternate relic presets are deferred from
the first delivery; review optional collisions in AV8 with measured cost.

Amended by the owner (2026-12-08/09; current contract in
`docs/architecture/av6_endgame_release.md`, which supersedes the text above
where they differ): every final locked cell enters the effect; at most 10% of
board volume stays confined and bounces without slowdown (damping 0,
restitution 1); the remaining cells escape in straight lines and are retired
at viewport exit or the configured distance cutoff. Retirement is deliberate,
not silent sampling: no source cell is omitted or replaced at initialization.
The distance cutoff does not prove viewport exit. Confined cells never auto-fade. In 4D the selected
`slice_set.transition` style (`simple`, `fade`, `resize`) controls how cells
move between slices, in the release and in live play.

## AV7 — Boundary and rendering modes

Implementation scope and acceptance are recorded in
`docs/architecture/av7_av8_boundary_lifecycle.md`: persisted confined/escape
selection alongside the unchanged mixed default, with existing slice styles.

A: board-confined release, retaining the board shell and all physical axes.
B: screen-wide release, cells escape the board into the available viewport;
(AV6 now delivers a mixed form: escaping cells leave the view while at most
10% of board volume stays confined; AV7 owns a full screen-wide mode.)
distinguish physical N-dimensional bounds from visual projection/clipping.
Use existing board/cell rendering and mapper. Continuous fractional fourth
coordinate movement must visibly travel between displayed slices, including
signed bases; verify existing geometry before adding a mapping. No new slice
layout, camera override or altered board semantics. Keep the cockpit and
terminal overlay legible; no clipping or fitting feedback loop caused by
released objects. Screen-wide mode requires its own presentation acceptance,
not an assertion that a screen edge is a physical 4D boundary. Preserve
identity across projection changes or cancel cleanly if unsupported.

## AV8 — Persistent lifecycle, collisions and resource controls

The AV7/AV8 follow-up uses stable-ID bulk retirement and reuses hidden-board
and release resources, with repeated-cycle and rendered capacity evidence.
The provisional 512 figure below is historical sizing, not a runtime cap.

Terminal event occurs once; release begins from the actual final locked cells.
Reuse the existing terminal lifecycle concept (playing, release, persistent
field, terminal ready) without imposing a delay on Restart/Play Again. Final
score and restart remain immediately accessible. Cells remain animated until
leaving/restarting, with configurable damping; do not auto-fade after three
seconds (confined cells; escaping cells are retired once they leave the view,
as in AV6). Start with a provisional 512 independently simulated cell budget,
one cell per locked cell where possible; the AV6 retention rule already bounds
long-lived cells to 10% of board volume. If larger boards exceed the budget,
use batching/LOD and retain all source cell identities; do not silently drop
cells or replace cubes with generic particles. Retiring an escaped cell after
it leaves the view is not dropping it. Any sampling or lower-detail
fallback requires explicit owner review. Existing ParticleRenderer creates
multiple nodes per particle; profile and reuse geometry via batching/pooling
where required. Bound work per frame and memory; no unbounded trails, event
queues or pairwise collision work. Assess optional cell collisions separately
from boundary bounce; first implementation does not require them.
Restart, switching dimension/mode, loading replay and leaving the session
must remove all transient resources and sounds. Reduced Motion keeps the final
board/static terminal cue without flying cells.

## AV9 — Integration and acceptance

Synchronize pop/fall/terminal audio with presentation events, including
rate-limited pop sequences and mute. Run both A/B layouts and ordinary
2D/3D/4D, standard 1440x900 and compact 1280x720, with fresh/saved profiles,
High Contrast and Reduced Motion. Test camera/basis changes, terminal restart,
pause, focus loss, settings changes, replay/live transitions, rejected commands
and rapid repeated clears. Record exact revision, fixture, device, timing,
frame-time comparison with effects off, maximum live resource count and results.
Assert identical native/replay hashes for identical input sequences with
effects enabled/disabled, exact completion coordinates and survivor motion
endpoints, one event per transition and no stale session effects. Test
deterministic initialization and finite positions, physical boundary response,
continuous fractional 4D mapping and stable resource usage in persistent field.
Human approval of sound, popping order, falling order, intact-cell appearance
and each boundary mode is separate from automated evidence. Platform
acceptance remains separate. Update owning visual/accessibility authorities
when behavior actually lands; no premature transfer of Python authority.

## Delivery sequence

AV0 audit/contract -> AV1 routing. After AV1, AV2 audio, AV3–AV5 completion
and AV6–AV8 explosion may proceed independently only when shared paths do not
conflict. AV9 integrates verified work. Each PR has one objective, explicit
scope and focused regression evidence; full canonical verifier and required
publication gates before delivery. No new product behavior in this plan PR.
The current visual cleanup remains its own gate; do not hold its otherwise
accepted delivery hostage to unfinished new features. Include only accepted
P5 scope in later master integration. P4 and future Tron remain independent.
