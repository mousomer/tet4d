# Game and Designer session handoff

Status: delivery inventory, 14 December 2026. Snapshot, not merge approval.
The branch stack and the local working copy have different contents.

## Published and still open

| PR | Head at review | Base | What remains |
| --- | --- | --- | --- |
| [268](https://github.com/mousomer/tet4d/pull/268) | codex/td-a-baseline · 91db15b3 | master | Draft. Review baseline, retrospective and bounded programme. |
| [269](https://github.com/mousomer/tet4d/pull/269) | codex/td-foundation · cea56de2 | codex/td-a-baseline | Draft. Review dependency inventory, recovery evidence and pilot design. |
| [270](https://github.com/mousomer/tet4d/pull/270) | codex/game-first · bf988761 | codex/td-foundation | Draft. Review Game independence and seeded parity. |
| [271](https://github.com/mousomer/tet4d/pull/271) | codex/designer-composition · 5096c8cd | codex/game-first | Open for review. Decide which local increments to publish. |
| [272](https://github.com/mousomer/tet4d/pull/272) | codex/audio-lifecycle · 72bde8a3 | master | Independent draft. Review audio evidence and repeat on an audio-enabled target. |

All five heads matched their live branches. All reported checks were
successful or skipped. Skips are not product acceptance. Keep every head
and base until its PR is integrated or withdrawn. Review 268 → 269 → 270 →
271 in order. Check the child base and remaining diff before retiring a
parent, particularly after squash merges. Audio is independent.

PR 271 already contains the dependency direction correction, HUD separation,
optional replay and live diagnostics split, extractor cycle removal, shared
cockpit and Designer host (P0), Game Settings, Fit Board, temporary inspection
and preferred views. Do not repeat these changes. The original A/B comparison
used the P3 sequence and found matching current game hashes across layouts.

## Local increments at the 5096c8cd checkpoint

The following items were local at the checkpoint. They are now included in the
four follow-up commits on PR 271. Retain the acceptance tasks below.

1. **Designer P1.** Task navigation, detached setup drafts, combined local
   presets, undo and redo. Include both new configuration scripts. Test
   preview, cancel, validation, history and explicit launch across dimensions.
2. **Interactive indicator.** Hover, three named view targets and drag
   handoff. Check usability at compact sizes, overlap, orientation after
   re-slicing and the intuitiveness of the axis mappings.
3. **Full Help.** Play and Explore by dimension, Mac key guidance, pointer
   and menu actions. Keep the matching Help-only label counts. Test the
   physical backtick on available Mac layouts and trackpads.
4. **Review documents.** This inventory and Gameplay-focused Concept C (`docs/plans/gameplay_focused_cockpit_c.md`)
   are included here. Claude already has the proposal for review.

The first three increments share documents, HUD code and typography evidence.
Keep the 274 pre-existing
untracked import and UID sidecars out of source commits until reviewed.
The combined product gate passed 122 Godot scripts and 59 parity cases.
Run the outgoing gate and CI on the actual revision selected for publication.

## Decisions and acceptance still outstanding

- Wait for Claude's Concept C findings. Keep A/B available. Compare slider
  and presets in VIEW on dense boards before selecting a control. No C
  implementation, promotion or replacement of A/B has been approved.
- Playtest Game Settings, saved control frames, reset scopes, game-over motion,
  visibility, camera recovery and preferred views in both cockpit layouts.
  Keep explicit recall, one slot per dimension, inspection without pausing
  and the current bindings unless playtesting supports a change. Opposite
  axis toggles, an orientation cube and alternate inspection keys are ideas.
- Preserve master and effects volume. Music remains future work. The audio
  study found no sustained accumulation in its sample. Recheck cancellation,
  output and shutdown on real hardware and after engine changes.
- Follow the [programme](post_010_technical_debt.md) and [foundation review](td_foundation.md).
  B1 still needs independent calibration and matched trials before a memory
  decision. C still needs coverage of scanner blind spots and negative
  controls across loading and build mechanisms. Verify residual boundaries
  including neutral presentation and native edges. No blanket API extension.
- D covers measured HUD duplication and progression serialization. E1 recovery
  was rehearsed. E2 performance, CI timing and platform evidence remain.
  F governance review and any conditional memory work follow the evidence.
  G needs integrated verification, human and platform acceptance and a
  baseline decision. Player services and research remain outside this scope.

## Retirement boundary

The detached settings-publication, camera-publication and preferred-publication
checkouts point to c06ef82f, 270b3bf8 and 5096c8cd. Each is reachable from
PR 271. They were retired after approval and receipt preservation. No branch was
deleted. Retire the PR checkouts only after verifying integration and activity. Leave Claude's review and unrelated worktrees untouched.
