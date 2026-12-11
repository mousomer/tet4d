# AV7/AV8 boundary modes and persistent resource lifecycle

This follow-up extends AE-0057 and `av6_endgame_release.md`; it does not add a
second simulator or change gameplay, topology, score, gravity, or RNG ownership.
Native EndgameField owns physical motion and stable cell identities. Godot owns
projection, visibility, settings and intact-cell batches.

## Boundary selection

`endgame.boundary_mode` is a persisted, style-independent presentation setting:
`mixed` (the unchanged AV6 default), `confined`, and `escape`. The config owner
`config/ui/gameplay_feedback.json#/endgame_boundary_modes` supplies policy
overrides. Confined retains every source cell; escape releases every source cell;
mixed retains the existing volume cap and minimum escaping share. All cells
enter the native field before deliberate retirement; no 512-cell sampling cap.
Mode changes cancel the current field through the existing profile lifecycle;
the next terminal receipt uses the new mode. No delayed or duplicate terminal
event is manufactured. Invalid mode policy fails closed.

Escape means no physical board walls on any axis, including W. It is not a
screen-edge bounce or a new topology. Existing gameplay viewport clipping and
the approved weighted neighbouring-slice presentation remain in force. Missing
displayed slices clip escaping cells; that is projection, not a physical wall.
Supported signed bases/resize retain identities; unsupported experimental
projections cancel cleanly. The board shell and camera fit do not follow flying
objects. The score and restart stay immediately available.

## Resource and lifecycle contract

Native retirement uses a bounded identity-domain mark table, preserving source
order and ignoring unknown/negative IDs and confined cells. Work is linear in
the original source count plus the reported IDs and current cells; there is no
per-cell scan of the retirement list. The identity domain is reset on begin and
cancel, and remains independent of presentation RNG.

Ordinary board roots are hidden as roots during release. Release frame updates
must not rebuild hidden ordinary board instance buffers. Existing release
MultiMeshes, geometry and material descriptors are reused while counts shrink.
Only each ordinary appearance prototype owns mesh-part nodes; other source
identities retain lightweight transform/visibility/inspection nodes. Keeping
hidden per-cell meshes still exhausts engine instance capacity and is forbidden.
Release uploads one native-packed 3D/color instance buffer per mesh part instead
of calling setters for every instance. The adapter only serializes already
projected transforms/weights; Godot keeps projection/appearance ownership.
Packing capacity is bounded by the source identity domain times two adjacent
slice copies; invalid/nonfinite values fail closed. The 16-float record is the
engine's transform-and-color format, not a configurable tuning value.
Restart/navigation/session replacement clear field state and release resources;
pause/focus/UI suspension freezes state; Reduced Motion retains the static final
board. The first-run Guide freezes unattended gravity only: player moves keep
feedback and the terminal field advances while Guide is open, as specified by
`gameplay_feedback_transition_contract.md`.
There is no automatic time-based fade of confined cells. Retirement is explicit
viewport/projection culling or the configured distance safety cutoff; the cutoff
does not prove that the cell has left the screen.

No pairwise collisions, spin, sampling, LOD substitution or experimental P4 port
is included. Limits/tuning and benchmark sample counts belong to config/fixtures.

## Acceptance and evidence

Fixtures cover all three modes in 2D/3D/4D, stable IDs, batched retirement,
signed-basis mapping, supported resize, unsupported projection cancellation,
suspension, Reduced Motion and repeated teardown. Tests must prove that a release
frame does not synchronize the hidden ordinary board, and that gameplay hashes
and timing remain unchanged. Actual rendered measurements record exact revision,
engine/device, fixture, effects off/on frame intervals, source/remaining cells,
batch/node counts and repeated-cycle resources at ordinary and dense/maximum
sizes using the AV0 capacity owner. Failed or unavailable capacity measurements
remain explicit; frame intervals are not GPU execution time or input latency.
Full repository/native and canonical Godot verification remain required. Owner
visual approval of each mode and broad device acceptance remain separate.

## AV9 measured batch execution

Maximum-density profiling separates physics/snapshot export, projection/grouping
and GPU-buffer packing. The measured baseline retained all 20,736 fixture cells;
most CPU time was repeated per-part Dictionary decoding and per-cell projection.
AV9 batches those operations without changing EndgameField, its policy, timestep,
launch velocities, damping, bounce rules or source order/identities.

Godot continues to own projection: it supplies validated signed axis slots,
visible center/cell size, local orientation, existing ordered slice anchors and
singleton travel to a thin native batch evaluator. The evaluator executes the
same centered-point and adjacent-slice weight formula as the retained Godot
`render_continuous_layers` oracle. It chooses no topology, layout or camera.
Viewport retirement still uses the supplied Godot camera's own behind/unproject
queries and the same expanded rectangle, before simple-mode nearest-copy choice.
No sampling, LOD, new cap, interpolation policy or motion timing change is allowed.

Projection returns packed positions/float64 weights per color in source order.
One packing call decodes each group once and produces every existing mesh-part
buffer. The old single-part API and snapshot/advance accessors remain compatible.
The renderer advances the same native field in place and snapshots lazily for
inspection; hot-path active checks must not force a full cell Dictionary export.
A diagnostic snapshot always reflects the current native state. Cancellation,
unsupported projection and resize/basis behavior keep their existing contracts.

Conformance must compare batch copies and packed buffers to the retained Godot
and native reference APIs for 2D/3D/4D, signed bases, singleton/multiple slices,
all three transition styles, escaped points and invalid inputs. Rendered before/
after profiling retains every source identity and the same fixed simulation step.
Full native/Godot gates and remaining AV9 matrix/lifecycle tests remain required;
human listening/appearance and untested devices are reported separately.

Recovery compatibility checks: an off-tree renderer has no camera and must use
identity global transform without reading an unavailable scene-tree transform.
A valid Godot descriptor may have zero singleton travel when slice spacing is
zero; preserve the reference projection in that case. The mapper still rejects
a zero configured singleton direction and native inputs must remain finite.

The off-tree regression must observe engine diagnostics, not only field liveness:
Godot can log an unavailable-transform error while returning identity and
continuing the field. Register a scoped Godot Logger around off-tree execution,
remove it synchronously, then assert no captured engine/script/shader errors.
Expected error-path diagnostics from other tests must remain unaffected. An
isolated mutation that removes the transform guard must fail this assertion.
